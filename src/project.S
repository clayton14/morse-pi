/***************************************
 * PROJECT:     rp2040 Telegraph Key
 * 
 * NAME:        Clayton Easley
 * 
 * CLASS:       EECE.2170
 *  
 * DATE:        2026-11-25
 * 
 * DESCRIPTION: 
 *   Use a raspberry pi pico (rp2040) as a telegraph key and decoder. 
 *   Using a push button as the telegraph key, measure the time between each button press.
 *   The sequence is then decoded using a BST and displayed on <name of the display>
 ****************************************/

	.include "init.inc"

.equ RESET_DISP_BASE, 	0x7f // 0111 1111
.equ CLEAR_DISP, 		(RESET_DISP_BASE << 10)

	.data


.section .rodata
siekoo_chars:
	.byte 0x5f // A
	.byte 0x7c // B
	.byte 0x58 // C
	.byte 0x5e // D
	.byte 0x79 // E
	.byte 0x71 // F
	.byte 0x3d // G
	.byte 0x74 // H
	.byte 0x11 // I
	.byte 0x0d // J
	.byte 0x75 // K
	.byte 0x38 // L
	.byte 0x55 // M
	.byte 0x34 // N
	.byte 0x5c // O
	.byte 0x73 // P
	.byte 0x67 // Q
	.byte 0x50 // R
	.byte 0x2d // S
	.byte 0x78 // T
	.byte 0x1c // U
	.byte 0x2a // V
	.byte 0x6a // W
	.byte 0x14 // X
	.byte 0x6e // Y
	.byte 0x1b // Z

	.text
	.syntax unified
	.cpu cortex-m0plus
	.thumb    
    .global project

	.section .text.project, "ax", %progbits
	.thumb_func
project:

//------------ Power Status LED on -------------
  //ldr r0, =LED_GPIO
  ldr  r0,  =POWER_LED_CTRL
  movs r1, #GPIO_FUNC_SIO
  str r1, [r0]

  ldr r0, =GPIO_OE_SET
  movs r1, #1
  lsls r1, r1, #25
  str r1, [r0, #0]  
  
  ldr r0, =GPIO_OUT_SET
  movs r1, #1
  lsls r1, r1, #25
  str r1, [r0, #0]  

//------------ Power Status LED on END -------------




// 1 1111 1100 0000 0000
// 16     10

/* clear mask
  GPIO_OUT_CLR = 0111 1111 << 10
*/

//--------------- Load Display GPIOs ------------
	ldr r0, =DISP_A_CTRL
	movs r1, #GPIO_FUNC_SIO	
	//skip status and store from display A to G
	str r1, [r0, #0]
	str r1, [r0, #8]
	str r1, [r0, #16]
	str r1, [r0, #24]
	str r1, [r0, #32]
	str r1, [r0, #40]
	str r1, [r0, #48]

	ldr r0, =GPIO_OE_SET
	ldr r1, =CLEAR_DISP // 0x7f
	str r1, [r0] 

//--------------- Load Display GPIOs END ------------
	
//------------ disp TEST -----------	
	letter 	 	.req r4
	offset  	.req r1
	pattern		.req r2
	reg_addr   	.req r3
	index		.req r5

	movs letter, #65
	loop:
		cmp letter, #(65 + 26) // Z
		bhi spin
			// index = letter - 'A'
			movs index, letter
			subs index, index, #65
			
			// offset = letter - 'A'  
			//subs offset, offset, #65 
			
			// char letter = siekoo_cahr[offset];
			ldr r0, =siekoo_chars
			ldrb pattern, [r0, index]
			lsls pattern, pattern, #10 

			ldr reg_addr, =GPIO_OUT_CLR
			ldr r0, =CLEAR_DISP
			str r0, [reg_addr]

			ldr reg_addr, =GPIO_OUT_SET
			str pattern, [reg_addr]

			// subs offset, offset, #1


		delay_set:
			ldr r0, =208333000

		delay:
			subs r0, r0, #1
			bne delay

			adds letter, letter, #1
			b loop
		

	.unreq letter
	.unreq index
	.unreq pattern
	.unreq reg_addr
//------------ disp TEST END-----------	



spin:
	b spin
