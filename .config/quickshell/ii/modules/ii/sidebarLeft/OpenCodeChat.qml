import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: root
    property real padding: 4
    property var inputField: messageInputField

    readonly property string serverBase: "http://127.0.0.1:4096"

    property string sessionId: ""
    property bool serverOnline: false
    property bool loading: false
    property var messages: []

    // ID of the user message we're waiting a reply for
    property string pendingAfterMessageId: ""

    onFocusChanged: focus => {
        if (focus) root.inputField.forceActiveFocus()
    }

    Keys.onPressed: event => {
        messageInputField.forceActiveFocus()
        if (event.modifiers === Qt.NoModifier) {
            if (event.key === Qt.Key_PageUp) {
                messageListView.contentY = Math.max(0, messageListView.contentY - messageListView.height / 2)
                event.accepted = true
            } else if (event.key === Qt.Key_PageDown) {
                messageListView.contentY = Math.min(
                    messageListView.contentHeight - messageListView.height / 2,
                    messageListView.contentY + messageListView.height / 2)
                event.accepted = true
            }
        }
    }

    // ── Health check ──────────────────────────────────────────────────────────
    Process {
        id: healthProc
        property string output: ""
        command: ["curl", "-sf", "--max-time", "2", `${root.serverBase}/global/health`]
        stdout: SplitParser { onRead: data => healthProc.output += data }
        onExited: code => {
            root.serverOnline = (code === 0)
            if (root.serverOnline && root.sessionId === "") {
                createSessionProc.output = ""
                createSessionProc.running = true
            }
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            healthProc.output = ""
            healthProc.running = true
        }
    }

    // ── Session creation ──────────────────────────────────────────────────────
    Process {
        id: createSessionProc
        property string output: ""
        command: ["curl", "-sf", "--max-time", "5",
                  "-X", "POST", "-H", "Content-Type: application/json",
                  "-d", "{}", `${root.serverBase}/session`]
        stdout: SplitParser { onRead: data => createSessionProc.output += data }
        onExited: code => {
            if (code === 0) {
                try { root.sessionId = JSON.parse(createSessionProc.output).id ?? "" } catch(e) {}
            }
        }
    }

    // ── Send via prompt_async ─────────────────────────────────────────────────
    Process {
        id: sendProc
        onExited: code => {
            if (code !== 0) {
                root.loading = false
                root.messages = [...root.messages, {role: "assistant", content: "_Failed to send. Is OpenCode running?_"}]
            }
            // On success (204) the poll timer was already started before running
        }
    }

    // ── Fetch messages to find reply ──────────────────────────────────────────
    Process {
        id: fetchProc
        property string output: ""
        command: ["curl", "-sf", "--max-time", "5",
                  `${root.serverBase}/session/${root.sessionId}/message`]
        stdout: SplitParser { onRead: data => fetchProc.output += data }
        onExited: code => {
            if (code !== 0) {
                pollTimer.stop()
                root.loading = false
                return
            }
            try {
                const msgs = JSON.parse(fetchProc.output)

                // Find the index of the message we sent
                let afterIdx = -1
                if (root.pendingAfterMessageId !== "") {
                    for (let i = 0; i < msgs.length; i++) {
                        if (msgs[i].info.id === root.pendingAfterMessageId) {
                            afterIdx = i
                            break
                        }
                    }
                }

                // Look for an assistant message after our user message
                let assistantMsg = null
                for (let i = afterIdx + 1; i < msgs.length; i++) {
                    if (msgs[i].info.role === "assistant") {
                        assistantMsg = msgs[i]
                        break
                    }
                }

                if (!assistantMsg) return  // not arrived yet, keep polling

                const text = assistantMsg.parts
                    .filter(p => p.type === "text")
                    .map(p => p.text ?? "")
                    .join("")

                const isDone = assistantMsg.parts.some(p => p.type === "step-finish")

                // Update the last bubble if it's already an assistant one, else append
                const last = root.messages[root.messages.length - 1]
                if (last && last.role === "assistant") {
                    const updated = [...root.messages]
                    updated[updated.length - 1] = {role: "assistant", content: text}
                    root.messages = updated
                } else if (text.length > 0) {
                    root.messages = [...root.messages, {role: "assistant", content: text}]
                }

                Qt.callLater(() => messageListView.positionViewAtEnd())

                if (isDone) {
                    pollTimer.stop()
                    root.loading = false
                    root.pendingAfterMessageId = ""
                }
            } catch(e) {}
        }
    }

    Timer {
        id: pollTimer
        interval: 800
        repeat: true
        running: false
        onTriggered: {
            fetchProc.output = ""
            fetchProc.running = true
        }
    }

    // ── Send a message ────────────────────────────────────────────────────────
    function sendMessage(text) {
        if (text.trim() === "" || root.sessionId === "" || root.loading) return

        // First fetch current messages so we know what index to look after
        preSendFetch.pendingText = text
        preSendFetch.output = ""
        preSendFetch.running = true
    }

    // Fetch message list first so we know the last message ID before sending
    Process {
        id: preSendFetch
        property string output: ""
        property string pendingText: ""
        command: ["curl", "-sf", "--max-time", "5",
                  `${root.serverBase}/session/${root.sessionId}/message`]
        stdout: SplitParser { onRead: data => preSendFetch.output += data }
        onExited: code => {
            // Record the last message ID (could be empty for fresh session)
            let lastId = ""
            if (code === 0 && preSendFetch.output.trim() !== "") {
                try {
                    const msgs = JSON.parse(preSendFetch.output)
                    if (msgs.length > 0) lastId = msgs[msgs.length - 1].info.id
                } catch(e) {}
            }

            const text = preSendFetch.pendingText
            root.messages = [...root.messages, {role: "user", content: text}]
            root.loading = true
            Qt.callLater(() => messageListView.positionViewAtEnd())

            const body = JSON.stringify({parts: [{type: "text", text: text}]})
            sendProc.command = [
                "curl", "-sf", "--max-time", "10",
                "-X", "POST", "-H", "Content-Type: application/json",
                "-d", body,
                `${root.serverBase}/session/${root.sessionId}/prompt_async`
            ]
            sendProc.running = true

            // Now fetch the actual user message ID after a short delay so we can anchor the poll
            Qt.callLater(() => {
                anchorFetch.lastKnownId = lastId
                anchorFetch.output = ""
                anchorFetch.running = true
            })
        }
    }

    // Fetch again briefly after sending to get the user message ID we just created
    Process {
        id: anchorFetch
        property string output: ""
        property string lastKnownId: ""
        command: ["curl", "-sf", "--max-time", "5",
                  `${root.serverBase}/session/${root.sessionId}/message`]
        stdout: SplitParser { onRead: data => anchorFetch.output += data }
        onExited: code => {
            if (code === 0) {
                try {
                    const msgs = JSON.parse(anchorFetch.output)
                    // Find the user message that appeared after lastKnownId
                    let foundNew = false
                    for (let i = msgs.length - 1; i >= 0; i--) {
                        if (msgs[i].info.id === anchorFetch.lastKnownId) break
                        if (msgs[i].info.role === "user") {
                            root.pendingAfterMessageId = msgs[i].info.id
                            foundNew = true
                            break
                        }
                    }
                } catch(e) {}
            }
            pollTimer.start()
        }
    }

    function clearChat() {
        root.messages = []
        root.sessionId = ""
        root.pendingAfterMessageId = ""
        pollTimer.stop()
        root.loading = false
        createSessionProc.output = ""
        createSessionProc.running = true
    }

    // ── UI ────────────────────────────────────────────────────────────────────
    ColumnLayout {
        anchors { fill: parent; margins: root.padding }
        spacing: root.padding

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ScrollEdgeFade { z: 1; target: messageListView; vertical: true }

            ListView {
                id: messageListView
                z: 0
                anchors.fill: parent
                spacing: 10
                clip: true
                model: root.messages.length
                bottomMargin: 4

                onContentHeightChanged: {
                    if (atYEnd) Qt.callLater(positionViewAtEnd)
                }

                delegate: Item {
                    required property int index
                    width: messageListView.width
                    height: bubbleCol.implicitHeight

                    readonly property var msg: root.messages[index]
                    readonly property bool isUser: msg.role === "user"

                    Column {
                        id: bubbleCol
                        width: parent.width
                        spacing: 2

                        StyledText {
                            leftPadding: isUser ? 0 : 8
                            rightPadding: isUser ? 8 : 0
                            anchors.right: isUser ? parent.right : undefined
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.colors.colSubtext
                            text: isUser ? "You" : "OpenCode"
                        }

                        Rectangle {
                            anchors.right: isUser ? parent.right : undefined
                            width: Math.min(bubbleText.implicitWidth + 20, messageListView.width - 16)
                            height: bubbleText.implicitHeight + 16
                            radius: Appearance.rounding.small
                            color: isUser ? Appearance.colors.colSecondaryContainer : Appearance.colors.colLayer2

                            StyledText {
                                id: bubbleText
                                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                                text: msg.content
                                wrapMode: Text.Wrap
                                font.pixelSize: Appearance.font.pixelSize.normal
                                color: Appearance.m3colors.m3onSurface
                                textFormat: Text.MarkdownText
                                onLinkActivated: link => Qt.openUrlExternally(link)
                            }
                        }
                    }
                }
            }

            PagePlaceholder {
                z: 2
                shown: root.messages.length === 0 && !root.loading
                icon: "code"
                title: "OpenCode"
                description: root.serverOnline
                    ? "Ask me anything about your code"
                    : "Start OpenCode with:\nopencode serve"
                shape: MaterialShape.Shape.PixelCircle
            }
        }

        Rectangle {
            Layout.fillWidth: true
            radius: Appearance.rounding.normal - root.padding
            color: Appearance.colors.colLayer2
            implicitHeight: Math.max(inputRow.implicitHeight + inputRow.anchors.topMargin + controlRow.implicitHeight + controlRow.anchors.bottomMargin + 5, 45)
            clip: true

            Behavior on implicitHeight {
                animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
            }

            RowLayout {
                id: inputRow
                anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 5 }
                spacing: 0

                StyledTextArea {
                    id: messageInputField
                    wrapMode: TextArea.Wrap
                    Layout.fillWidth: true
                    padding: 10
                    color: activeFocus ? Appearance.m3colors.m3onSurface : Appearance.m3colors.m3onSurfaceVariant
                    placeholderText: "Message OpenCode…"
                    background: null
                    enabled: !root.loading

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            if (event.modifiers & Qt.ShiftModifier) {
                                messageInputField.insert(messageInputField.cursorPosition, "\n")
                                event.accepted = true
                            } else {
                                const t = messageInputField.text
                                messageInputField.clear()
                                root.sendMessage(t)
                                event.accepted = true
                            }
                        }
                    }
                }

                RippleButton {
                    id: sendButton
                    Layout.alignment: Qt.AlignTop
                    Layout.rightMargin: 5
                    implicitWidth: 40
                    implicitHeight: 40
                    buttonRadius: Appearance.rounding.small
                    enabled: messageInputField.text.length > 0 && !root.loading
                    toggled: enabled

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: sendButton.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            const t = messageInputField.text
                            messageInputField.clear()
                            root.sendMessage(t)
                        }
                    }

                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        horizontalAlignment: Text.AlignHCenter
                        iconSize: 22
                        color: sendButton.enabled ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer2Disabled
                        text: "arrow_upward"
                    }
                }
            }

            RowLayout {
                id: controlRow
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 5; leftMargin: 10; rightMargin: 5 }
                spacing: 4

                ApiInputBoxIndicator {
                    icon: "code"
                    text: "OpenCode"
                    tooltipText: root.sessionId !== "" ? `Session: ${root.sessionId}` : "Not connected"
                }

                Item { Layout.fillWidth: true }

                MaterialSymbol {
                    visible: root.loading
                    text: "pending"
                    iconSize: Appearance.font.pixelSize.huge
                    color: Appearance.colors.colSubtext
                    RotationAnimator on rotation {
                        from: 0; to: 360; duration: 1200
                        loops: Animation.Infinite
                        running: root.loading
                    }
                }

                Item { Layout.fillWidth: true }

                ApiCommandButton {
                    buttonText: "clear"
                    downAction: () => root.clearChat()
                }
            }
        }
    }
}
