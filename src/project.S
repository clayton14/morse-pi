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


/****************NOTES***********************

----Pin Map----
https://pico.pinout.xyz/#l=09dWPM-Timer;10gEnd-char;14cDips-A;15cDisp-B;16cDisp-C;17cDisp-D;19cDisp-E;20cDisp-F;21cDisp-G;29aKey&i=pl


*/


	.include "init.inc"


.equ RESET_DISP_BASE, 	  0x7f // 0111 1111
.equ CLEAR_DISP, 		      (RESET_DISP_BASE << 10)
.equ DOT_UNIT_US,         800000
.equ DASH_MIN_US,          (DOT_UNIT_US * 2)   // press >= 2 units = dash
.equ LETTER_GAP_US,        (DOT_UNIT_US * 2)   // key up 2 units = letter done

//------------ Key settings START -------------
// 20 ms of no edges
.equ DEBOUNCE_US,         20000

// key_events bits (set by timer_irq2_handler, cleared by the main code)
.equ EVT_PRESS,      (1 << 0)
.equ EVT_RELEASE,    (1 << 1)
.equ EVT_DOT,        (1 << 2)
.equ EVT_DASH,       (1 << 3)
.equ EVT_LETTER,     (1 << 4)

// mores_table index 0-30; 31 = too many symbols
.equ MORSE_LAST,     30
.equ MORSE_BAD,      31
//------------ Key settings END -------------


	.data
  .align 2
    // EVT_* bits set by the ISRs
    key_events: .word 0
    // where we are in mores_table (0 = root)
    morse_idx:  .word 0
    // time (TIMERAWL) of the next metronome beat
    tick_next: .word 0

    // ---- key (GP22) ----
    // last settled level: 0 = up, 1 = down
    key_level:  .word 0

    t_down:     .word 0
    t_up:       .word 0
    // length of the last press: t_up - t_down (us)
    press_len:  .word 0

    // last decoded letter: 'A'..'Z', 0 = none / bad
    cur_letter: .word 0

  

	.section .vectors, "a"
	.align 8
	.global _vector_table_start
//page 133 of datasheet
_vector_table_start:	
	.word __stack_top         /* 0: Initial stack pointer */
	.word reset_handler       /* 1: Reset */
	.word default_handler     /* 2: NMI */
	.word default_handler     /* 3: HardFault */
	.word 0                   /* 4 */
	.word 0                   /* 5 */
	.word 0                   /* 6 */
	.word 0                   /* 7 */
	.word 0                   /* 8 */
	.word 0                   /* 9 */
	.word 0                   /* 10 */
	.word default_handler     /* 11: SVCall */
	.word 0                   /* 12 */
	.word 0                   /* 13 */
	.word default_handler     /* 14: PendSV */
	.word default_handler     /* 15: SysTick */

	/* External IRQs start here */
	
	/* IRQ 0: TIMER_IRQ_0, used by TIMER ALARM0 */
	.word timer_irq0_handler

	/* IRQ 1 to IRQ 12 */
	.word timer_irq1_handler     /* IRQ 1: TIMER_IRQ_1 */
	.word timer_irq2_handler  /* IRQ 2: TIMER_IRQ_2, key debounce */
	.word default_handler     /* IRQ 3: TIMER_IRQ_3 */
	.word default_handler     /* IRQ 4: PWM_IRQ_WRAP */
	.word default_handler     /* IRQ 5: USBCTRL_IRQ */
	.word default_handler     /* IRQ 6: XIP_IRQ */
	.word default_handler     /* IRQ 7: PIO0_IRQ_0 */
	.word default_handler     /* IRQ 8: PIO0_IRQ_1 */
	.word default_handler     /* IRQ 9: PIO1_IRQ_0 */
	.word default_handler     /* IRQ 10: PIO1_IRQ_1 */
	.word default_handler     /* IRQ 11: DMA_IRQ_0 */
	.word default_handler     /* IRQ 12: DMA_IRQ_1 */

	/* IRQ 13: IO_IRQ_BANK0, used by GPIO interrupts */
	//.word io_irq_bank0_handler
	.word io_irq_bank0_handler /* IRQ 13: key GP22 edges */

	/* IRQ 14 to IRQ 31 */
	.word default_handler     /* IRQ 14: IO_IRQ_QSPI */
	.word default_handler     /* IRQ 15: SIO_IRQ_PROC0 */
	.word default_handler     /* IRQ 16: SIO_IRQ_PROC1 */
	.word default_handler     /* IRQ 17: CLOCKS_IRQ */
	.word default_handler     /* IRQ 18: SPI0_IRQ */
	.word default_handler     /* IRQ 19: SPI1_IRQ */
	.word default_handler     /* IRQ 20: UART0_IRQ */
	.word default_handler     /* IRQ 21: UART1_IRQ */
	.word default_handler     /* IRQ 22: ADC_IRQ_FIFO */
	.word default_handler     /* IRQ 23: I2C0_IRQ */
	.word default_handler     /* IRQ 24: I2C1_IRQ */
	.word default_handler     /* IRQ 25: RTC_IRQ */

//Chars are 4 bytes
.align 4 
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
	.byte 0x54 // N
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

//-------------------------- Mores code BST --------------------

//https://thumb.wikimedia.org/wikipedia/commons/thumb/c/ca/Morse_code_tree3.png/1920px-Morse_code_tree3.png?utm_source=en.wikipedia.org&utm_campaign=imageinfo&utm_content=thumbnail 
//dot child = 2i + 1
//dash child = 2i + 2
// 0 = empty (root, or no letter). 
// Load with ldrb (unsigned).
	.align 2
mores_table:
	.byte 0x00 // root  (0)
	.byte 0x45 // E  (1)  .
	.byte 0x54 // T  (2)  -
	.byte 0x49 // I  (3)  ..
	.byte 0x41 // A  (4)  .-
	.byte 0x4e // N  (5)  -.
	.byte 0x4d // M  (6)  --
	.byte 0x53 // S  (7)  ...
	.byte 0x55 // U  (8)  ..-
	.byte 0x52 // R  (9)  .-.
	.byte 0x57 // W  (10)  .--
	.byte 0x44 // D  (11)  -..
	.byte 0x4b // K  (12)  -.-
	.byte 0x47 // G  (13)  --.
	.byte 0x4f // O  (14)  ---
	.byte 0x48 // H  (15)  ....
	.byte 0x56 // V  (16)  ...-
	.byte 0x46 // F  (17)  ..-.
	.byte 0x00 // -  (18)  ..--  no letter
	.byte 0x4c // L  (19)  .-..
	.byte 0x00 // -  (20)  .-.-  no letter
	.byte 0x50 // P  (21)  .--.
	.byte 0x4a // J  (22)  .---
	.byte 0x42 // B  (23)  -...
	.byte 0x58 // X  (24)  -..-
	.byte 0x43 // C  (25)  -.-.
	.byte 0x59 // Y  (26)  -.--
	.byte 0x5a // Z  (27)  --..
	.byte 0x51 // Q  (28)  --.-
	.byte 0x00 // -  (29)  ---.  no letter
	.byte 0x00 // -  (30)  ----  no letter

	// pad to a multiple of 4 so .data's load address stays aligned
	.align 2

	.text
	.syntax unified
	.cpu cortex-m0plus
	.thumb    
    .global project

	.section .text.project, "ax", %progbits
	.thumb_func
project:

	/*------------------ Interrupt hw6 START -------------------------*/

	// vector table offset register
	ldr	r0, =VTOR
	ldr	r1, =_vector_table_start
	str	r1, [r0, #0]

	// IRQ0 + IRQ1 clear and enable
	movs r0, #(NVIC_TIMER_IRQ0 | NVIC_TIMER_IRQ1)
	ldr	r1, =NVIC_ICPR
	str	r0, [r1, #0]
	ldr	r1, =NVIC_ISER
	str	r0, [r1, #0]

	//allow interrupts
	
  ldr	r0, =TIMER_BASE
  movs	r1, #3
  str	r1, [r0, #TIMER_INTE]

	// start the blink, now + period
	ldr	r0, =DOT_UNIT_US
  // branch

	// IRQ13: clear pending, then enable
	// 1 << 13 = 8192 > 255, so ldr = instead of movs
	// thumb is 16 bit isa
	ldr	r0, =NVIC_IO_IRQ_BANK0
	ldr	r1, =NVIC_ICPR
	str	r0, [r1, #0]
	ldr	r1, =NVIC_ISER
	str	r0, [r1, #0]

//------------------ Interrupt hw6 END ---------------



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


//------------ WPM-Timer LED (GP6) START -------------
  ldr  r0,  =WPM_TIMER
  movs r1, #GPIO_FUNC_SIO
  str r1, [r0]

  // GP6 is an output, starts off
  ldr r0, =GPIO_OE_SET
  ldr r1, =WPM_LED_MASK
  str r1, [r0, #0]

  ldr r0, =GPIO_OUT_CLR
  str r1, [r0, #0]

//------------ WPM-Timer LED (GP6) END -------------



/*------------Interrupt setup START-----------------

*/

  
  ldr r0, =VTOR
  ldr r1, =_vector_table_start
  str r1, [r0]

    // clear old ALARM1 + ALARM2 flags (INTR), then enable both (INTE)
    // INTE is written once with every alarm used: a later write would overwrite it
    ldr r0, =TIMER_BASE
    movs r1, #(TIMER_ALARM0_BIT | TIMER_ALARM1_BIT | TIMER_ALARM2_BIT)
    str r1, [r0, #TIMER_INTR]
    str r1, [r0, #TIMER_INTE]
    //NVIC: clear pending IRQ1 + IRQ2, then enable them
    ldr r0, =NVIC_ICPR
    movs r1, #(NVIC_TIMER_IRQ0 | NVIC_TIMER_IRQ1 | NVIC_TIMER_IRQ2)
    str r1, [r0]
    ldr r0, =NVIC_ISER
    str r1, [r0]

//-----------Interrupt setup END------------------- 


//------------ metronome init START --------------------
  
    /*
      inital tick = current_time + 1 unit
    */
    ldr r0, =TIMER_BASE
    ldr r1, [r0, #TIMERAWL]
    ldr r2, =DOT_UNIT_US
    
    adds r1, r1, r2
    ldr r2, =tick_next
    
    str r1, [r2]
    str r1, [r0, #ALARM1]

//-------------metronome init END ----------------------


/*-------------------------- Enable Key GP22 START ----------------------------

  Moved from hw6 
  GP22 -> INTR2 bits 26, 27 (> 255, so ldr = instead of movs)
*/
	// GP22 is an input
	ldr  r0, =SIO_OE_CLR
	ldr  r1, =KEY_MASK
	str  r1, [r0, #0]

	// FUNCSEL 
	ldr  r0, =KEY_CTRL
	movs r1, #GPIO_FUNC_SIO
	str  r1, [r0, #0]

	// Pad stuff: input enable + pull-down 
	ldr  r0, =PAD_KEY
	movs r1, #PAD_IN_PULLDOWN
  str  r1, [r0, #0]

	// clear latched edges (write 1 to clear)
	ldr  r0, =KEY_INTR
	ldr  r1, =KEY_EDGES
	str  r1, [r0, #0]

	// enable GP22 rising + falling edge
	ldr  r0, =KEY_INTE
	str  r1, [r0, #0]

/*-------------------------- Enable Key GP22 END ----------------------------*/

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


//--------------------------MAIN----------------------

/*
Assign registers: 
  r0 - r3 pointer or tmp
  r4 event
  r5 idx

*/

    ptr0       .req r0
    ptr1       .req r1
    
    //pattern		.req r2
    //reg_addr  .req r3
    event 	 	.req r4
    idx		    .req r5
  
  .thumb_func
  loop_main:

      wfi
    //dot: idx = 2*idx + 1
   
      //event is the current event
      //disable interrupts for load and clear
      cpsid i
      ldr ptr0, =key_events
      ldm ptr0!, {event, idx}

      // key_events = 0  
      ldr ptr0, =key_events
      movs r1, #0
      str r1, [ptr0, #0]
      // interrupts back on
      cpsie i

      movs r1, #EVT_DOT
      tst event, r1 //ands no update
      beq not_dot
      
      // 2 * idx + 1
      lsls idx, idx, #1 
      adds idx, idx, #1
      
    not_dot:

      movs r1, #EVT_DASH
      tst event, r1
      beq not_dash
      // 2 * idx + 2
      lsls idx, idx, #1
      adds idx, idx, #2

    not_dash:

      // more than 4 symbols: bad (2*31 + 1 > 30, so it stays bad)
      cmp idx, #MORSE_LAST
      bls idx_ok
      movs idx, #MORSE_BAD

    idx_ok:

      movs r1, #EVT_LETTER
      tst event, r1
      beq not_letter

      // letter = (idx <= 30) ? mores_table[idx] : 0
      movs r2, #0
      cmp idx, #MORSE_LAST
      bhi save_letter
      ldr ptr0, =mores_table
      ldrb r2, [ptr0, idx]

    save_letter:
      ldr ptr0, =cur_letter
      str r2, [ptr0, #0]

      // show it, next letter starts at the root
      movs r0, r2
      bl show_letter
      movs idx, #0

    not_letter:

      ldr ptr0, =morse_idx
      str idx, [ptr0, #0]
      b loop_main
  //time > wpm time 
  //  disp_char()
 


//------------ show_letter START -------------
/*
  show_letter(r0 = 'A'..'Z', anything else = blank), uses r0-r3 only
  C: seg = (c >= 'A' && c <= 'Z') ? siekoo_chars[c - 'A'] : 0;
     GPIO_OUT_CLR = CLEAR_DISP;  GPIO_OUT_SET = seg << 10;
*/
  .thumb_func
  show_letter:
    // r0 = c - 'A'; unsigned compare also catches c < 'A'
    movs r2, #0
    subs r0, r0, #'A'
    cmp r0, #26
    bhs show_out
    ldr r1, =siekoo_chars
    ldrb r2, [r1, r0]

  show_out:
    // segments off, then the new ones on
    ldr r0, =GPIO_OUT_CLR
    ldr r1, =CLEAR_DISP
    str r1, [r0, #0]
    lsls r2, r2, #10
    ldr r0, =GPIO_OUT_SET
    str r2, [r0, #0]
    bx lr
//------------ show_letter END -------------

  .unreq ptr0 
	.unreq ptr1
	.unreq event
	.unreq idx
//------------------------MAIN-----------------------


//------------ disp TEST -----------	
/*
letter 	 	.req r4
	offset  	.req r1
	pattern		.req r2
	reg_addr  .req r3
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

spin:
  b spin
*/



//------------ disp TEST END-----------	


/*
================= INTERRUPT HANDLERS =================
idx use ONLY r0-r3
the hardware saves only r0-r3, r12 
r4-r7 hold the main loop's event  
======================================================
*/

//------------ letter gap ISR (IRQ0) START -------------
  .thumb_func
timer_irq0_handler:
  // ack ALARM0
  ldr  r0, =TIMER_BASE
  movs r1, #TIMER_ALARM0_BIT
  str  r1, [r0, #TIMER_INTR]

  // key_events |= EVT_LETTER
  ldr  r0, =key_events
  ldr  r1, [r0, #0]
  movs r2, #EVT_LETTER
  orrs r1, r2
  str  r1, [r0, #0]
  bx   lr
//------------ letter gap ISR (IRQ0) END -------------


//------------ metronome ISR (IRQ1) START -------------
  .thumb_func
timer_irq1_handler:
  // ack ALARM1, or the ISR runs again as soon as it returns
  ldr r0, =TIMER_BASE
  movs r1, #TIMER_ALARM1_BIT
  str r1, [r0, #TIMER_INTR]

  /*
    add to the last target so the beat does not drift
    tick_next = tick_next + 1 unit
  */

  ldr r1, =tick_next
  ldr r2, [r1]
  ldr r3, =DOT_UNIT_US
  adds r2, r2, r3
  str r2, [r1]

  // enable ALARM1 for the next beat
  str r2, [r0, #ALARM1]

  // toggle the WPM-Timer LED
  ldr r0, =GPIO_OUT_XOR
  ldr r1, =WPM_LED_MASK
  str r1, [r0]

  bx lr
//------------ metronome ISR (IRQ1) END -------------


/*------------ key edge ISR (IRQ13) START -------------
*/
	.thumb_func
io_irq_bank0_handler:
	// r1 = enabled GP22 edges that fired
	ldr  r0, =KEY_INTS
	ldr  r1, [r0, #0]
	ldr  r2, =KEY_EDGES
	ands r1, r2
	beq  key_edge_done

	// ack: write 1 to the edge bits in INTR2 (write-1-to-clear)
	ldr  r0, =KEY_INTR
	str  r1, [r0, #0]

	// restart debounce window: ALARM2 = now + 20 ms
	ldr  r0, =TIMER_BASE
	ldr  r1, [r0, #TIMERAWL]
	ldr  r2, =DEBOUNCE_US
	adds r1, r1, r2
	str  r1, [r0, #ALARM2]

key_edge_done:
	bx   lr

//------------------------ Button press State ---------------------
/*
IRQ2 used for detecting the rising and falling edge of button
Update the key even to be used in main
  Get timer
  Get button state
  compare
  update event state
*/


.thumb_func
timer_irq2_handler:
  // ack ALARM2
  ldr  r0, =TIMER_BASE
  movs r1, #TIMER_ALARM2_BIT
  str  r1, [r0, #TIMER_INTR]

  // key_level = GP22 pin 
  ldr  r0, =SIO_GPIO_IN
  ldr  r1, [r0, #0]
  lsrs r1, r1, #KEY_PIN
  //1 = pressed with pull-down
  movs r2, #1
  ands r1, r2

  // same level as last time: bounce, ignore
  ldr  r0, =key_level
  ldr  r2, [r0, #0]
  cmp  r1, r2
  beq  done
  str  r1, [r0, #0]

  // r3 = now (us): used for t_down / t_up below
  ldr  r0, =TIMER_BASE
  ldr  r3, [r0, #TIMERAWL]

  // 1 = pressed, 0 = released
  cmp  r1, #0
  beq  key_released


  key_pressed:
    // t_down = timer.now()
    // event = PRESSED (like an enum)
    ldr r0, =t_down
    str r3, [r0, #0]

    // same letter: cancel the letter gap alarm
    ldr r0, =TIMER_BASE
    movs r1, #TIMER_ALARM0_BIT
    str r1, [r0, #TIMER_ARMED]
    movs r2, #EVT_PRESS

    b update_event


  key_released: 

    ldr r0, =t_up
    str r3, [r0, #0]
    movs r2, #EVT_PRESS

    //press_len = t_up - t_down
    ldr r0, =t_down
    ldr r1, [r0, #0]
    subs r1, r3, r1

    ldr r0, =press_len
    str r1, [r0, #0]

    // letter gap: ALARM0 = now + LETTER_GAP_US (writing arms it)
    ldr r0, =TIMER_BASE
    ldr r2, =LETTER_GAP_US
    adds r2, r3, r2
    str r2, [r0, #ALARM0]
  
    //update event bits
    // #(EVT_RELEASE | EVT_DOT) 00010 | 00100 = 00110
    movs r2, #(EVT_RELEASE | EVT_DOT) 
    ldr  r3, =DASH_MIN_US
    //if(press_len >= dot_len)
    cmp r1, r3
    blo update_event
    //else
    movs r2, #(EVT_RELEASE | EVT_DASH)


    b update_event



  update_event:
  //key_events |= r2
    ldr r0, =key_events 
    ldr r1, [r0, #0]
    orrs r1, r2
    str r1, [r0, #0] 


  done:
    bx   lr

  

//------------------------ Button press State END ---------------------

//------------ key edge ISR (IRQ13) END -------------

  .thumb_func
  default_handler:
    b default_handler
