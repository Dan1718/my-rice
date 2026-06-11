hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"} )

-- Edit shell config
hl.bind("CTRL+SUPER+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/illogical-impulse/config.json"), {description = "Edit shell config"})

-- Wallpaper quick-select (F1-F12 -> ~/Pictures/Wallpapers/N.jpg)
local switchwall = "~/.config/quickshell/ii/scripts/colors/switchwall.sh"
for i = 1, 12 do
    hl.bind("SUPER + F" .. i, hl.dsp.exec_cmd(switchwall .. " /home/dan/Pictures/Wallpapers/" .. i .. ".jpg"))
end
