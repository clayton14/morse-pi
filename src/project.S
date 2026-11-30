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

	.syntax unified
	.cpu cortex-m0plus
	.thumb
        
        .global project

	.section .text.project, "ax", %progbits
	.thumb_func
project:







