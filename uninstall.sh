#!/bin/bash
# Remove videots2mkv. Leaves your ripped MKVs and the log alone.
set -euo pipefail
SERVICE="Rip VIDEO_TS to MKV.workflow"
removed=0
for d in "$HOME/.local/bin" "$HOME/bin" /usr/local/bin /opt/homebrew/bin; do
  for f in videots2mkv videots2mkv-smoke; do
    [ -e "$d/$f" ] || continue
    rm -f "$d/$f" 2>/dev/null || sudo rm -f "$d/$f"
    echo "removed $d/$f"; removed=1
  done
done
if [ -d "$HOME/Library/Services/$SERVICE" ]; then
  rm -rf "$HOME/Library/Services/$SERVICE"; echo "removed the Finder service"; removed=1
fi
rm -rf /usr/local/share/videots2mkv 2>/dev/null || true
/System/Library/CoreServices/pbs -flush >/dev/null 2>&1 || true
killall Finder >/dev/null 2>&1 || true
[ "$removed" = 1 ] && echo "Done." || echo "Nothing to remove."
echo "Your log is still at ~/Library/Logs/videots2mkv.log"
