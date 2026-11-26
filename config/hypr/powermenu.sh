#!/usr/bin/env bash
# Power menu in fuzzel.
set -eu
choice=$(printf 'Lock\nSuspend\nLog out\nReboot\nShut down\n' | fuzzel --dmenu -p 'Power ') || exit 0
case "$choice" in
  Lock) hyprlock ;;
  Suspend) systemctl suspend ;;
  "Log out") hyprctl dispatch exit ;;
  Reboot) systemctl reboot ;;
  "Shut down") systemctl poweroff ;;
esac
