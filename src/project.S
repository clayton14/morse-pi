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

	.text
	.syntax unified
	.cpu cortex-m0plus
	.thumb    
    .global project

	.section .text.project, "ax", %progbits
	.thumb_func
project:


	movs r1, #GPIO_FUNC_SIO

	ldr r0, =GPIO25_CTRL
	str r1, [r0]

	ldr r0, =GPIO_OE
	movs r1, #1
	lsls r1, r1, #25

	str r1, [r0, #0]


toggle:
	ldr     r0, =0x01523c8a         // ~0.5 sec

delay:
	adds r0, r0, #-1
	cmp r0, #0
	bne delay

	ldr r2, =GPIO_OUT_XOR
	movs r3, #1
	lsls r3, r3, #25
	str r3, [r2, #0]

	b toggle


