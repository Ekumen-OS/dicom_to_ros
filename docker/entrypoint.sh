#!/bin/bash
# This script is the entrypoint for the dicom_listener container.
# It handles user permissions, setup, build, and launching of the ROS 2 nodes.
set -e

if [ "$(id -u)" = "0" ]; then
    echo "--- Entrypoint: Running as root, fixing permissions ---"
    # Fix ownership of the workspace and any mounted volumes
    chown -R appuser:appuser /ros2_ws
    # Ensure the entrypoint script is executable by the appuser
    chmod +x /ros2_ws/entrypoint.sh
    # Re-launch this script as the appuser
    exec gosu appuser "$0" "$@"
fi

echo "--- Entrypoint: Running as appuser ---"

# Generate security keystore on first run
# This script is idempotent and handles corrupted/incomplete keystores.
echo "[Step 1/4] Checking for security keystore..."
GEN_SCRIPT="/ros2_ws/src/dicom_to_ros/dicom_to_ros/security/generate_keystore.sh"
chmod +x "$GEN_SCRIPT"
"$GEN_SCRIPT"

# Source the ROS 2 environment
source /opt/ros/jazzy/setup.bash

# Build the ROS 2 workspace
echo "[Step 2/4] Building the workspace with colcon..."
cd /ros2_ws
colcon build --symlink-install

# Source the local workspace
echo "[Step 3/4] Sourcing the local workspace..."
source /ros2_ws/install/setup.bash
# Also add it to bashrc so that 'docker exec' sessions work out-of-the-box
if ! grep -q "source /ros2_ws/install/setup.bash" ~/.bashrc; then
  echo "source /ros2_ws/install/setup.bash" >> ~/.bashrc
fi

# Launch the application
echo "[Step 4/4] Launching the DICOM to ROS pipeline..."
exec ros2 launch dicom_to_ros dicom_nodes.launch.py
