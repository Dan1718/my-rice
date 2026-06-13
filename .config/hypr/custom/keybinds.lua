hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"} )

-- Edit shell config
hl.bind("CTRL+SUPER+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/illogical-impulse/config.json"), {description = "Edit shell config"})

-- Wallpaper quick-select (F1-F12 -> ~/Pictures/Wallpapers/N.jpg)
local switchwall = "~/.config/quickshell/ii/scripts/colors/switchwall.sh"
for i = 1, 12 do
    hl.bind("SUPER + F" .. i, hl.dsp.exec_cmd(switchwall .. " /home/dan/Pictures/Wallpapers/" .. i .. ".jpg"))
end

hl.unbind("SUPER + Slash")

-- Alt+Tab window cycling (maximize/fullscreen state follows the switch)
hl.bind("ALT + Tab", hl.dsp.exec_cmd("~/.config/hypr/custom/scripts/cycle_keep_fullscreen.sh next"), { description = "Window: Cycle next" })
hl.bind("ALT + SHIFT + Tab", hl.dsp.exec_cmd("~/.config/hypr/custom/scripts/cycle_keep_fullscreen.sh prev"), { description = "Window: Cycle prev" })

