#!/bin/bash
set -euo pipefail

[ "$#" -eq 0 ] && { echo "Usage: $0 <magnet> [...]"; exit 1; }

RPC="127.0.0.1:9091"

transmission-daemon --foreground &
TRANS_PID=$!

# Wait up to 60s for the RPC port instead of a fixed sleep
for i in $(seq 1 60); do
  transmission-remote "$RPC" -l >/dev/null 2>&1 && break
  kill -0 "$TRANS_PID" 2>/dev/null || { echo "transmission-daemon exited early"; exit 1; }
  sleep 1
done
transmission-remote "$RPC" -l >/dev/null || { echo "RPC never came up after 60s"; exit 1; }

for MAGNET_LINK in "$@"; do
  transmission-remote "$RPC" --add "$MAGNET_LINK"
done

echo "Added $# magnet link(s). Waiting for all downloads to finish..."

while true; do
  PERCENTS=$(transmission-remote --torrent all --info | grep "Percent Done:" | awk '{print $3}')
  COUNT=$(echo "$PERCENTS" | grep -c . || true)
  DONE=$(echo "$PERCENTS" | grep -cx "100%" || true)
  if [ "$COUNT" -gt 0 ] && [ "$DONE" -eq "$COUNT" ]; then
    echo "All downloads finished."
    break
  fi
  sleep 10
done
