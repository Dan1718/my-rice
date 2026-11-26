-- Keep the first six workspaces on the external monitor when it is connected.
for workspace = 1, 6 do
    hl.workspace_rule({ workspace = tostring(workspace), monitor = "HDMI-A-1" })
end

-- Keep the remaining standard workspaces on the laptop display.
for workspace = 7, 10 do
    hl.workspace_rule({ workspace = tostring(workspace), monitor = "eDP-1" })
end
