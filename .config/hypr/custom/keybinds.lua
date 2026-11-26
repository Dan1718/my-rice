hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"} )

-- Edit shell config
hl.bind("CTRL+SUPER+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/illogical-impulse/config.json"), {description = "Edit shell config"})

-- Wallpaper quick-select (F1-F12 -> ~/Pictures/Wallpapers/N.jpg)
local switchwall = "~/.config/quickshell/ii/scripts/colors/switchwall.sh"
for i = 1, 12 do
    hl.bind("SUPER + F" .. i, hl.dsp.exec_cmd(switchwall .. " /home/dan/Pictures/Wallpapers/" .. i .. ".jpg"))
end

hl.unbind("SUPER + Slash")

-- Replace the media controls shortcut with a dedicated media workspace.
hl.unbind("SUPER + M")
hl.bind("SUPER + M", hl.dsp.workspace.toggle_special("media"), { description = "Workspace: Toggle media" })
hl.unbind("SUPER + ALT + M")
hl.bind("SUPER + ALT + M", hl.dsp.window.move({ workspace = "special:media", follow = false }), { description = "Window: Send to media" })

-- Alt+Tab window cycling (maximize/fullscreen state follows the switch)
hl.bind("ALT + Tab", hl.dsp.exec_cmd("~/.config/hypr/custom/scripts/cycle_keep_fullscreen.sh next"), { description = "Window: Cycle next" })
hl.bind("ALT + SHIFT + Tab", hl.dsp.exec_cmd("~/.config/hypr/custom/scripts/cycle_keep_fullscreen.sh prev"), { description = "Window: Cycle prev" })

hl.bind("SUPER + SHIFT + I", hl.dsp.exec_cmd("~/.config/hypr/custom/scripts/apply_workspace_monitors.sh"), { description = "Workspace: Apply monitor layout" })

-- Super + side mouse buttons: previous/next workspace on the current monitor.
hl.unbind("SUPER + mouse:275")
hl.bind("SUPER + mouse:275", hl.dsp.focus({ workspace = "r-1" }), { description = "Workspace: Previous (Super + Mouse 4)" })
hl.bind("SUPER + mouse:276", hl.dsp.focus({ workspace = "r+1" }), { description = "Workspace: Next (Super + Mouse 5)" })
