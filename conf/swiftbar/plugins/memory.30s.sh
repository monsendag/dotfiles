#!/bin/zsh

# swiftbar plugin to show swap usage, color coded by memory pressure

if [[ $1 == "open-activity-monitor" ]]; then
  # SelectedTab 1 = Memory; only applies when Activity Monitor isn't already running
  defaults write com.apple.ActivityMonitor SelectedTab -int 1
  open -a "Activity Monitor"
  exit 0
fi

SWAP=$(sysctl vm.swapusage | sed -nE 's/.*used = ([0-9.]+)M.*/\1/p')
SWAP_GB=$(awk "BEGIN { printf \"%.1f\", $SWAP / 1024 }")

# 1 = normal, 2 = warn, 4 = critical (same levels as Activity Monitor)
case $(sysctl -n kern.memorystatus_vm_pressure_level) in
  1) COLOR="green";  PRESSURE="Normal" ;;
  2) COLOR="yellow"; PRESSURE="Warning" ;;
  4) COLOR="red";    PRESSURE="Critical" ;;
  *) COLOR="";       PRESSURE="Unknown" ;;
esac

echo "💾 ${SWAP_GB}G${COLOR:+ | color=$COLOR}"
echo "---"
echo "Memory Pressure: ${PRESSURE}${COLOR:+ | color=$COLOR}"
echo "Swap Used: ${SWAP_GB} GB"
echo "---"
echo "Open Activity Monitor (Memory) | bash='${0:A}' param1=open-activity-monitor terminal=false"
