#!/bin/bash
setxkbmap -layout us,ru -option grp:win_space_toggle
picom --config "$HOME/.config/picom/picom.conf" &

# Give Chromium a recognized desktop so it reliably uses the freedesktop
# ScreenSaver D-Bus interface for its "Video Wake Lock".
export XDG_CURRENT_DESKTOP="${XDG_CURRENT_DESKTOP:-XFCE}"

# Blur lock on idle / suspend (xss-lock delays suspend until the lock is up).
xset s 300 300
xss-lock --transfer-sleep-lock -- "$HOME/.local/bin/blur-lock" &

# Keep the lock paused while VLC / browsers hold a screensaver inhibitor.
"$HOME/.local/bin/idle-inhibit" &
