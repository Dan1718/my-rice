-- Custom general config (preserved from old .conf config)
-- https://wiki.hypr.land/Configuring/Variables/

-- Inactive window transparency
hl.config({
    decoration = {
        inactive_opacity = 0.95
    }
})

-- Monitor setup
-- Primary monitor with 0 transform
hl.monitor({
    output = "",
    mode = "preferred",
    position = "auto",
    scale = 1,
    transform = 0
})
-- HDMI port: mirror the laptop display (EDP-1)
hl.monitor({
    output = "HDMI-A-1",
    mode = "2560x1440@144",
    position = "1920x0",
    scale = 1,
})
