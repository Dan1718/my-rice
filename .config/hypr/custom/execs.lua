-- Custom autostart entries (preserved from old .conf config)
-- https://wiki.hypr.land/Configuring/Keywords/#executing

-- Polkit (mate authentication agent)
hl.on("hyprland.start", function()
    hl.exec_cmd("/usr/libexec/polkit-mate-authentication-agent-1")
end)
