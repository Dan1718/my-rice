-- Custom environment variables (preserved from old .conf config)
-- https://wiki.hypr.land/Configuring/Environment-variables/

-- Nvidia
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("NVD_BACKEND", "direct")
