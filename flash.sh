#!/usr/bin/env bash
# flash.sh -- build the firmware and copy firmware.uf2 to a Pico in BOOTSEL mode (WSL)
#
# Usage:
#   ./flash.sh        find the RPI-RP2 drive letter by itself
#   ./flash.sh E      use drive E: (if the auto search does not work)
#
# Steps:
#   1. make, make uf2      (in src/)
#   2. wait for the Pico's RPI-RP2 drive to show up in Windows
#   3. sudo mount -t drvfs <letter>: /mnt/pi
#   4. copy firmware.uf2, sync, unmount (the Pico reboots and runs the code)

set -e

SRC_DIR="$(cd "$(dirname "$0")/src" && pwd)"
MOUNT_DIR=/mnt/pi
UF2="$SRC_DIR/firmware.uf2"

# ---- 1. build ----
echo "== make =="
make -C "$SRC_DIR"
echo "== make uf2 =="
make -C "$SRC_DIR" uf2

# ---- 2. find the Pico drive letter ----
# Windows gives the Pico a drive letter with the volume label RPI-RP2.
# Ask Windows (powershell) which letter that is. tr removes the Windows \r.
find_letter() {
    powershell.exe -NoProfile -Command \
        "(Get-Volume -FileSystemLabel 'RPI-RP2' -ErrorAction SilentlyContinue).DriveLetter" \
        2>/dev/null | tr -d '\r\n '
}

LETTER="$1"
if [ -z "$LETTER" ]; then
    echo "== waiting for the Pico (hold BOOTSEL and plug it in) =="
    # each powershell call takes about 3 s, so 15 tries is about 45 s
    for i in $(seq 1 15); do
        LETTER="$(find_letter)"
        if [ -n "$LETTER" ]; then
            break
        fi
    done
fi

if [ -z "$LETTER" ]; then
    echo "No RPI-RP2 drive found."
    echo "Check File Explorer for the drive letter and run: ./flash.sh <letter>"
    exit 1
fi
echo "Pico found on drive $LETTER:"

# ---- 3. mount it in WSL ----
sudo mkdir -p "$MOUNT_DIR"
if ! mountpoint -q "$MOUNT_DIR"; then
    sudo mount -t drvfs "$LETTER:" "$MOUNT_DIR"
fi

# INFO_UF2.TXT is always on the Pico's boot drive; if it is missing,
# the wrong drive got mounted.
if [ ! -f "$MOUNT_DIR/INFO_UF2.TXT" ]; then
    echo "$MOUNT_DIR does not look like a Pico (no INFO_UF2.TXT). Stopping."
    sudo umount "$MOUNT_DIR"
    exit 1
fi

# ---- 4. copy, then unmount ----
echo "== copying firmware.uf2 =="
cp "$UF2" "$MOUNT_DIR/"
sync

# The Pico reboots as soon as the copy finishes and the drive disappears,
# so a lazy unmount (-l) is used in case the drive is already gone.
sudo umount -l "$MOUNT_DIR" || true
echo "Done. The Pico should be running the new firmware."
