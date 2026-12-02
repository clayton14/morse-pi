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






