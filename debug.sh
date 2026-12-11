#!/usr/bin/env bash
# debug.sh -- build, start OpenOCD on the Pico debug probe, open gdb-multiarch (WSL)
#
# Usage:
#   ./debug.sh          build, load the code over SWD, stop at "project"
#   ./debug.sh attach   do not load or reset: just halt the running code
#
# Steps:
#   1. make                         (in src/)
#   2. attach the debug probe (2e8a:000c) to WSL with usbipd, if needed
#   3. start OpenOCD in the background (log in /tmp/openocd-$USER.log)
#   4. run gdb-multiarch with debug.gdb; OpenOCD stops when gdb quits
#
# Wiring: probe SC -> target SWCLK, probe SD -> target SWDIO, probe GND -> target GND.
# Both Picos need their own USB power.

set -e

PROJ_DIR="$(cd "$(dirname "$0")" && pwd)"
SRC_DIR="$PROJ_DIR/src"
ELF="$SRC_DIR/firmware.elf"
USBIPD="/mnt/c/Program Files/usbipd-win/usbipd.exe"
PROBE_ID="2e8a:000c"
LOG="/tmp/openocd-$USER.log"

# ---- 1. build ----
echo "== make =="
make -C "$SRC_DIR"

# ---- 2. make sure WSL can see the probe ----
if ! lsusb -d "$PROBE_ID" > /dev/null 2>&1; then
    echo "== attaching the debug probe to WSL =="
    # tr removes the Windows \r; column 1 = BUSID, column 2 = VID:PID
    BUSID="$("$USBIPD" list 2>/dev/null | tr -d '\r' | awk -v id="$PROBE_ID" '$2 == id { print $1; exit }')"
    if [ -z "$BUSID" ]; then
        echo "Debug probe ($PROBE_ID) not found in Windows. Is it plugged in?"
        exit 1
    fi
    if ! "$USBIPD" attach --wsl --busid "$BUSID"; then
        echo "Attach failed. The first time, share it from an ADMIN PowerShell:"
        echo "    usbipd bind --busid $BUSID"
        exit 1
    fi
    # wait up to 10 s for the device to show up in WSL
    for i in $(seq 1 20); do
        lsusb -d "$PROBE_ID" > /dev/null 2>&1 && break
        sleep 0.5
    done
fi

# ---- 3. start OpenOCD ----
# USE_CORE 0: only core 0 (core 1 is not used), so there is one gdb port, 3333
if pgrep -x openocd > /dev/null; then
    echo "OpenOCD is already running; using it."
    OCD_PID=""
else
    echo "== starting OpenOCD (log: $LOG) =="
    openocd -f interface/cmsis-dap.cfg \
            -c "set USE_CORE 0" \
            -f target/rp2040.cfg \
            -c "adapter speed 5000" > "$LOG" 2>&1 &
    OCD_PID=$!
    trap '[ -n "$OCD_PID" ] && kill "$OCD_PID" 2>/dev/null' EXIT

    # wait until it says it is listening for gdb, or it dies
    for i in $(seq 1 20); do
        grep -q "Listening on port 3333" "$LOG" && break
        if ! kill -0 "$OCD_PID" 2>/dev/null; then
            echo "OpenOCD stopped. Last lines of $LOG:"
            tail -n 15 "$LOG"
            if grep -q "Failed to connect multidrop" "$LOG"; then
                echo
                echo "The probe works but cannot reach the target. Check:"
                echo "  - target Pico has power (its own USB cable)"
                echo "  - probe GND -> target GND"
                echo "  - probe SC (GP2) -> target SWCLK, probe SD (GP3) -> target SWDIO (not swapped)"
                echo "  - the 3 pin SWD header is soldered / pressed in"
            fi
            exit 1
        fi
        sleep 0.5
    done
fi

# ---- 4. gdb ----
if [ "$1" = "attach" ]; then
    START="monitor halt"
else
    START="flash"
fi
gdb-multiarch -q -x "$PROJ_DIR/debug.gdb" -ex "$START" "$ELF"
