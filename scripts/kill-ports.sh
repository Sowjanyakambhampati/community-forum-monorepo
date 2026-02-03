#!/usr/bin/env bash
# Kill processes listening on ports 3000-3010.
# Skips Cursor/IDE processes so only server processes (e.g. node) are killed.

set -e

# First, kill any next/ts-node-dev processes
echo "Killing dev server processes..."
pkill -9 -f "next dev" 2>/dev/null || true
pkill -9 -f "ts-node-dev" 2>/dev/null || true
pkill -9 -f "next-router-worker" 2>/dev/null || true

sleep 1

for port in 3000 3001 3002 3003 3004 3005 3006 3007 3008 3009 3010; do
  # Get PIDs of processes using this port (listening or connected)
  pids=$(lsof -ti :$port 2>/dev/null || true)
  if [ -z "$pids" ]; then
    continue
  fi
  for pid in $pids; do
    # Skip Cursor (IDE) - don't kill the editor (matches "Cursor", "Cursor Helper", etc.)
    cmd=$(ps -p "$pid" -o comm= 2>/dev/null || true)
    if [[ "$cmd" == *"ursor"* ]]; then
      echo "Skipping port $port: PID $pid is Cursor (IDE)"
      continue
    fi
    echo "Killing PID $pid ($cmd) on port $port"
    kill -9 "$pid" 2>/dev/null || true
  done
done

echo "Done. Dev servers stopped and ports 3000-3010 cleared."
