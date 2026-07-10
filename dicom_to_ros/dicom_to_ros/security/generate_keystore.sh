#!/bin/bash
set -e

# Get the directory where this script is located to find permissions.xml
SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

# This script generates the ROS 2 security keystore and keys for all nodes
# in the dicom_to_ros pipeline.


KEYSTORE_DIR="/ros2_ws/keystore"

# Check if the final permissions file exists and if the policy has not changed.
POLICY_FILE="$SCRIPT_DIR/permissions.xml"
CHECKSUM_FILE="$KEYSTORE_DIR/permissions.md5"

if [ -f "$KEYSTORE_DIR/enclaves/dicom_to_ros/permissions.p7s" ]; then
  if [ -f "$CHECKSUM_FILE" ] && md5sum -c --status "$CHECKSUM_FILE"; then
    echo "Complete and up-to-date keystore found. Skipping generation."
    exit 0
  else
    echo "Permissions policy has changed or checksum is missing. Regenerating keystore..."
    rm -rf "$KEYSTORE_DIR"/*
  fi
fi

# If the keystore is incomplete, check if the directory is not empty.
# An incomplete keystore in a non-empty directory represents a corrupted state.
if [ -d "$KEYSTORE_DIR" ] && [ "$(ls -A $KEYSTORE_DIR)" ]; then
    echo "############################################################################" >&2
    echo "## ERROR: Incomplete or Corrupted Security Keystore Detected!             ##" >&2
    echo "############################################################################" >&2
    echo "This can happen if the container was stopped during initial key generation." >&2
    echo "" >&2
    echo "To fix this, please run the following commands from your host machine:" >&2
    echo "  1. docker compose -f docker/docker-compose.yml down" >&2
    echo "  2. docker volume rm <project-name>_keystore" >&2
    echo "     (e.g., 'docker volume rm docker_keystore' if you ran compose from the 'docker' directory)" >&2
    echo "  3. Restart the container." >&2
    echo "############################################################################" >&2
    exit 1
fi

echo "Empty keystore volume detected. Generating fresh security artifacts..."

# WORKAROUND: `create_keystore` requires the target directory to not exist,
# but we can't remove the volume mount point. So, we create it in a temporary
# location and then move the contents into the empty volume.
TMP_KEYSTORE_DIR=$(mktemp -d)
ros2 security create_keystore "$TMP_KEYSTORE_DIR"

# Move the generated CA and initial files into the actual keystore volume
mv "$TMP_KEYSTORE_DIR"/* "$KEYSTORE_DIR"/
rm -rf "$TMP_KEYSTORE_DIR"

ENCLAVE_NAME="/dicom_to_ros"

# The `create_enclave` command in Jazzy is designed to create the enclave
# and all node keys defined in the policy file in a single step.
# In ROS 2 Jazzy, the `create_enclave` command is intended to generate all
# keys and permissions from a policy file in a single step.
echo "Creating enclave and generating keys for all nodes from policy file..."

# The 'create_enclave' command and its arguments have changed in recent ROS 2 versions.
# The modern approach is to create keys for each node individually and then
# create the signed permissions file for the enclave.
echo "Creating enclave and generating keys for all nodes from policy file..."
# The modern `create_enclave` command handles generating all necessary keys and certificates.
ros2 security create_enclave "$KEYSTORE_DIR" "$ENCLAVE_NAME"

# The `create_permission` command then signs the policy file using the generated enclave certificate.
echo "Creating signed permissions for enclave: $ENCLAVE_NAME"
ros2 security create_permission "$KEYSTORE_DIR" "$ENCLAVE_NAME" "$SCRIPT_DIR/permissions.xml"

# Store a checksum of the policy file to detect future changes.
md5sum "$POLICY_FILE" > "$CHECKSUM_FILE"