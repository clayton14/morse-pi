# debug.gdb -- gdb-multiarch setup for the Pico Morse project
#
# Loaded by debug.sh:  gdb-multiarch -x debug.gdb -ex <start> src/firmware.elf
# By hand:             gdb-multiarch -x ../debug.gdb firmware.elf     (from src/)
#
# OpenOCD must already be running (debug.sh starts it) and listening on :3333.
#
# Extra commands defined below (type "help user-defined" in gdb to list them):
#   flash     make the elf loaded in gdb the code on the Pico, reset, stop at project
#   rst       reset and stop at project, without loading
#   metro     timer / ALARM1 / tick_next state (metronome)
#   nvic      VTOR and NVIC enable / pending bits
#   leds      GPIO output bits for the LEDs and the display
#   vt        print the first 42 words of the vector table
#   key       key (GP22) state: pin, settled level, events, press length

# ---- gdb settings ----
set pagination off
set confirm off
set print pretty on
# Thumb only (Cortex-M0+), so disassembly is always right
set arm force-mode thumb
# history between sessions
set history save on
set history filename ~/.gdb_history_pico


# ---------------------------------------------------------------------------
# flash: write firmware.elf into the Pico's flash, reset, run to project
# (run "make" in another terminal first, then "file firmware.elf" if needed)
# ---------------------------------------------------------------------------
define flash
  monitor reset halt
  load
  monitor reset halt
  tbreak project
  continue
end
document flash
Load firmware.elf into flash over SWD, reset, and stop at the project label.
end

# ---------------------------------------------------------------------------
# rst: reset the chip and stop at project (code already in flash)
# ---------------------------------------------------------------------------
define rst
  monitor reset halt
  tbreak project
  continue
end
document rst
Reset the Pico and run to the project label without loading new code.
end

# ---------------------------------------------------------------------------
# metro: metronome state (TIMER at 0x40054000)
# ---------------------------------------------------------------------------
define metro
  set $timerawl = *(unsigned int *)0x40054028
  set $alarm1   = *(unsigned int *)0x40054014
  set $tick     = *(unsigned int *)&tick_next
  printf "TIMERAWL  = %u us\n", $timerawl
  printf "ALARM1    = %u us\n", $alarm1
  printf "tick_next = %u us   (alarm in %d us)\n", $tick, $alarm1 - $timerawl
  printf "ARMED     = 0x%x   (bit 1 = ALARM1 waiting)\n", *(unsigned int *)0x40054020
  printf "INTR      = 0x%x   (raw flags, bit 1 = ALARM1)\n", *(unsigned int *)0x40054034
  printf "INTE      = 0x%x   (enabled, bit 1 = ALARM1)\n", *(unsigned int *)0x40054038
  printf "DBGPAUSE  = 0x%x   (0x7 = timer stops while halted)\n", *(unsigned int *)0x4005402c
end
document metro
Show TIMERAWL, ALARM1, tick_next, ARMED, INTR, INTE and DBGPAUSE.
end

# ---------------------------------------------------------------------------
# nvic: is the vector table in use and the IRQ enabled?
# ---------------------------------------------------------------------------
define nvic
  printf "VTOR      = 0x%08x   (_vector_table_start = 0x%08x)\n", *(unsigned int *)0xe000ed08, &_vector_table_start
  printf "NVIC_ISER = 0x%08x   (bit 0 IRQ0, bit 1 IRQ1, bit 13 GPIO)\n", *(unsigned int *)0xe000e100
  printf "NVIC_ISPR = 0x%08x   (pending)\n", *(unsigned int *)0xe000e200
  printf "IPSR      = %d          (0 = thread mode, 16+n = in IRQ n)\n", $xPSR & 0x3f
end
document nvic
Show VTOR, the NVIC enable and pending bits, and the active exception number.
end

# ---------------------------------------------------------------------------
# leds: GPIO outputs (SIO at 0xd0000000)
# ---------------------------------------------------------------------------
define leds
  set $out = *(unsigned int *)0xd0000010
  set $oe  = *(unsigned int *)0xd0000020
  printf "GPIO_OUT = 0x%08x   GPIO_OE = 0x%08x\n", $out, $oe
  printf "GP6  WPM-Timer = %d   GP25 power = %d\n", ($out >> 6) & 1, ($out >> 25) & 1
  printf "display pattern (GP10-GP16, bit 0 = A) = 0x%02x\n", ($out >> 10) & 0x7f
  printf "GP22  key pin in = %d\n", (*(unsigned int *)0xd0000004 >> 7) & 1
end
document leds
Show GPIO_OUT / GPIO_OE, the LED bits, the display pattern and the key input.
end

# ---------------------------------------------------------------------------
# vt: dump the vector table (handler addresses should be odd)
# ---------------------------------------------------------------------------
define vt
  x/42wx &_vector_table_start
end
document vt
Dump the 42 word vector table.
end


# ---------------------------------------------------------------------------
# key: GP22 telegraph key state
# ---------------------------------------------------------------------------
define key
  printf "GP22 pin      = %d   (raw, before pull-up inversion)\n", (*(unsigned int *)0xd0000004 >> 7) & 1
  printf "key_level    = %d   (settled: 1 = down)\n", *(unsigned int *)&key_level
  printf "key_events   = 0x%x (bit 0 PRESS, bit 1 RELEASE)\n", *(unsigned int *)&key_events
  printf "t_down       = %u us\n", *(unsigned int *)&t_down
  printf "t_up         = %u us\n", *(unsigned int *)&t_up
  printf "press_len    = %u us\n", *(unsigned int *)&press_len
  printf "INTR0 edges  = 0x%x  (bit 30 low, bit 31 high; latched)\n", *(unsigned int *)0x400140f0 & 0xc0000000
  printf "INTE0 edges  = 0x%x  (0xc0000000 = both enabled)\n", *(unsigned int *)0x40014100 & 0xc0000000
  printf "PAD_GPIO7    = 0x%x  (0x56 pull-down, 0x5a pull-up)\n", *(unsigned int *)0x4001c020
end
document key
Show the GP22 key: raw pin, settled level, events, t_down / t_up, press_len, edge and pad registers.
end

# ---------------------------------------------------------------------------
# connect to OpenOCD -- LAST, so the commands above still exist if it fails
# (gdb stops reading this file at the first error)
# The RP2040 has 4 hardware breakpoints; OpenOCD picks hw breakpoints for
# flash addresses on its own, so plain "break" works.
# ---------------------------------------------------------------------------
target extended-remote :3333
