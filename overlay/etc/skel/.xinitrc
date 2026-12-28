#!/bin/sh
# Start D-Bus session if needed
if [ -z "$DBUS_SESSION_BUS_ADDRESS" ]; then
    eval $(dbus-launch --sh-syntax --exit-with-session)
fi

# Launch background helpers
nm-applet &
xfce4-power-manager &

# Launch Tanay-OS process suspension daemon (freezes minimized apps)
/usr/local/bin/tanay-freezer &

# Autostart Brave Browser as the primary workstation application
brave-browser --start-maximized --enable-features=HighEfficiencyModeAvailable,VaapiVideoDecoder &

# Launch Tanay-OS pruned XFCE desktop session
exec startxfce4
