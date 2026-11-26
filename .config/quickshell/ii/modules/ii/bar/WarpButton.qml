import QtQuick
import Quickshell.Io
import qs.modules.common
import qs.modules.common.widgets

CircleUtilButton {
    id: root

    property string status: "Checking…"
    property string toggleError: ""
    readonly property bool connected: status === "Connected"
    readonly property bool connecting: status === "Connecting"
    readonly property bool canToggle: connected || connecting || status === "Disconnected"

    buttonRadius: Appearance.rounding.full
    toggled: connected
    Accessible.name: "Cloudflare WARP"
    Accessible.description: "WARP: " + status
        + (toggleError ? "\n" + toggleError : "")
        + (canToggle && !toggleProcess.running ? "\nClick to " + (connected || connecting ? "disconnect" : "connect") : "")

    MaterialSymbol {
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: "shield"
        iconSize: 16
        fill: root.connected ? 1 : 0
        color: root.connected ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer0
        opacity: root.connecting || toggleProcess.running ? 0.5 : 1
    }

    onClicked: {
        if (!canToggle || toggleProcess.running)
            return;

        toggleError = "";
        toggleProcess.command = ["timeout", "10s", "warp-cli", connected || connecting ? "disconnect" : "connect"];
        toggleProcess.running = true;
    }

    property Timer refreshTimer: Timer {
        interval: 3000
        running: true
        triggeredOnStart: true
        repeat: true
        onTriggered: {
            if (!toggleProcess.running)
                statusProcess.running = true;
        }
    }

    property Process statusProcess: Process {
        command: ["timeout", "5s", "warp-cli", "--no-ansi", "status"]
        stdout: StdioCollector { id: statusOutput }
        onExited: exitCode => {
            const match = /^Status update:\s*([^\r\n]+)/m.exec(statusOutput.text);
            root.status = exitCode === 0 && match ? match[1].trim() : "Unavailable";
        }
    }

    property Process toggleProcess: Process {
        onExited: exitCode => {
            root.toggleError = exitCode === 0 ? "" : "Could not change WARP connection";
            statusProcess.running = true;
        }
    }
}
