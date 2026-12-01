   .syntax unified
    .cpu cortex-m0plus
    .thumb

//https://ftp.gnu.org/old-gnu/Manuals/gas/html_chapter/as_7.html#SEC86
// .equ is the ams equlivant to #define in C
//https://pip-assets.raspberrypi.com/categories/814-rp2040/documents/RP-008371-DS-1-rp2040-datasheet.pdf
    .equ SIO_BASE, 0xd0000000
    .equ IO_BANK0_BASE, 0x40014000
    .equ RESETS_RESET,      0x4000c000
    .equ RESETS_RESET_DONE, 0x4000c008
    .equ RESET_IO_BANK0,    (1 << 5)
    .equ RESET_PADS_BANK0,  (1 << 8)
    .equ RESET_TIMER,       (1 << 21)
    .equ WATCHDOG_TICK,     0x4005802c
    .equ TICK_1US,          ((1 << 9) | 12)   // ENABLE | 12 cycles of 12 MHz clk_ref = 1 us


    .global main
    .extern clock_init_125mhz
	.extern reset_iobank0_pads

    .extern project

    .section .text.main, "ax", %progbits
    .thumb_func
    
main:
	bl clock_init_125mhz
	bl init_iobank0_pads

	// TIMER out of reset (hw5 reads TIMERAWL)
	ldr r0, =RESETS_RESET
	ldr r1, [r0]
	ldr r2, =RESET_TIMER
	bics r1, r2
	str r1, [r0]
	ldr r0, =RESETS_RESET_DONE
2:
	ldr r1, [r0]
	tst r1, r2
	beq 2b

	// start the 1 us tick that makes TIMERAWL count microseconds
	ldr r0, =WATCHDOG_TICK
	ldr r1, =TICK_1US
	str r1, [r0]

	bl project
1:
	b 1b
