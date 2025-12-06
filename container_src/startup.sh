#!/bin/sh
set -e

# ParFuse mount point
MOUNT_PATH="/parfuse/mnt"
export MOUNT_PATH

echo "Starting ParFuse in-memory filesystem..."
cd /parfuse
node dist/index.js &
PARFUSE_PID=$!

# Wait for the mount to be ready
sleep 3

# Verify mount
if mountpoint -q "$MOUNT_PATH"; then
    echo "ParFuse mounted successfully at $MOUNT_PATH"
else
    echo "Warning: ParFuse mount not detected, but continuing..."
fi

echo "Starting server on :8080"
exec /server
