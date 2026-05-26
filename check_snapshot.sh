#!/bin/sh

# --- Load Configuration ---
# Safely resolve the real path of the script, even if run via a symlink
SCRIPT_PATH=$(readlink -f "$0" 2>/dev/null || echo "$0")
SCRIPT_DIR=$(dirname "$SCRIPT_PATH")

if [ -f "$SCRIPT_DIR/config.sh" ]; then
    . "$SCRIPT_DIR/config.sh"
else
    exit 1
fi

SNAPSHOT_VMS=""

# Retrieve all registered VM IDs safely
VM_IDS=$(vim-cmd vmsvc/getallvms | awk 'NR>1 {print $1}' | grep -E '^[0-9]+$')

for VM_ID in $VM_IDS; do
    if vim-cmd vmsvc/snapshot.get "$VM_ID" | grep -q "Snapshot Name"; then
        VM_NAME=$(vim-cmd vmsvc/get.summary "$VM_ID" | grep "name = " | cut -d'"' -f2)
        U_BYTES=$(vim-cmd vmsvc/get.summary "$VM_ID" | grep "uncommitted =" | grep -Eo '[0-9]+')
        
        if [ -n "$U_BYTES" ]; then
            SIZE_MB=$(( U_BYTES / 1048576 ))
            if [ "$SIZE_MB" -gt 1024 ]; then
                SIZE_GB=$(( SIZE_MB / 1024 ))
                SIZE_STR="${SIZE_GB} GB"
            else
                SIZE_STR="${SIZE_MB} MB"
            fi
        else
            SIZE_STR="Unknown"
        fi

        ENTRY="- ${VM_NAME} (ID: ${VM_ID}) | Size: ${SIZE_STR}"
        
        if [ -z "$SNAPSHOT_VMS" ]; then
            SNAPSHOT_VMS="$ENTRY"
        else
            SNAPSHOT_VMS=$(printf "%s\n%s" "$SNAPSHOT_VMS" "$ENTRY")
        fi
    fi
done

if [ -n "$SNAPSHOT_VMS" ]; then
    MSG=$(printf "Active snapshots on ESXi host:\n\n%s" "$SNAPSHOT_VMS")
    wget -qO- --no-check-certificate --header="Title: ESXi Snapshot Alert" --header="Priority: high" --header="Tags: warning,vmware" --post-data="$MSG" "$NTFY_URL" > /dev/null 2>&1
fi