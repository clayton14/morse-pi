/***************************************
 * PROJECT:     rp2040 Telegraph Key
 * 
 * NAME:        Clayton Easley
 * 
 * CLASS:       EECE.2170
 *
 * DATE:        2026-12-01
 *
 * DESCRIPTION:  
 *  include file that holds default addresses and masks used. 
 ****************************************/

.syntax unified
.cpu cortex-m0plus
.thumb


// --------------- GPIO related -----------------
.equ IO_BANK0_BASE,         0x40014000
.equ POWER_LED_CTRL,           (IO_BANK0_BASE + 0x0cc)

.equ SIO_BASE,              0xD0000000
.equ GPIO_OE,               (SIO_BASE + 0x20)
.equ GPIO_OUT_SET,          (SIO_BASE + 0x14)
.equ GPIO_OUT_CLR,          (SIO_BASE + 0x18)
.equ GPIO_OE_SET,           (SIO_BASE + 0x24)
.equ GPIO_OUT_XOR,          (SIO_BASE + 0x1c)    

.equ GPIO_FUNC_SIO,         5
.equ IO_BANK0_AND_PADS,     ((1 << 5) | (1 << 8))

//SIO
.equ SIO_GPIO_IN, 0xd0000004
.equ SIO_OE_CLR,   0xd0000028

//----------------- Interrupts --------------------
.equ INTR1,                   (IO_BANK0_BASE + 0x0f4)
.equ INTR2,                   (IO_BANK0_BASE + 0x0f8)

// PROC0_INTE2jx
.equ PROC0_INTE1,            (IO_BANK0_BASE + 0x104)
.equ PROC0_INTE2,            (IO_BANK0_BASE + 0x108)

//------------------- Timer bits (datasheet 4.6.5) ----------------
.equ TIMER_ARMED,        0x20          // write 1 to bit n = cancel ALARMn
.equ TIMER_ALARM0_BIT,   (1 << 0)      
.equ TIMER_ALARM1_BIT,   (1 << 1)



/*

#################### Pin Map #################################
https://pico.pinout.xyz/#l=09dWPM-Timer;10gEnd-char;14cDips-A;15cDisp-B;16cDisp-C;17cDisp-D;19cDisp-E;20cDisp-F;21cDisp-G;29aKey&i=pl

*/


//------------------- LED masks (SIO bit = GP number) -------------
.equ WPM_LED_MASK,       (1 << 6)      // GP 6
.equ END_CHAR_MASK,      (1 << 7)      // GP 7
.equ LEDS_MASK,          (WPM_LED_MASK | END_CHAR_MASK)
 

//--------- Seven Segment Display Pins -------------
.equ DISP_A_CTRL,             (IO_BANK0_BASE + 0x054)    //GP 10
.equ DISP_B_CTRL,             (IO_BANK0_BASE + 0x05c)    //GP 11
.equ DISP_C_CTRL,             (IO_BANK0_BASE + 0x064)    //GP 12
.equ DISP_D_CTRL,             (IO_BANK0_BASE + 0x06c)    //GP 13
.equ DISP_E_CTRL,             (IO_BANK0_BASE + 0x074)    //GP 14
.equ DISP_F_CTRL,             (IO_BANK0_BASE + 0x07c)    //GP 15
.equ DISP_G_CTRL,             (IO_BANK0_BASE + 0x084)    //GP 16
//-------------------------------------------------

//------------- Telegraph Key Pin ------------------
.equ TELEGRAPH_KEY,            (IO_BANK0_BASE + 0x0b4)    // GP 22
//----------------------------------------------------

//------------------- LEDs ---------------------------------
.equ WPM_TIMER,               (IO_BANK0_BASE + 0x034)     // GP 6
.equ END_CHAR,                (IO_BANK0_BASE + 0x03c)     // GP 7
//----------------------------------------------------------


// PROC0_INTSx (read-only status: INTS = (INTR & INTE) | INTF)
.equ PROC0_INTS1,        (IO_BANK0_BASE + 0x124)
.equ PROC0_INTS2,        (IO_BANK0_BASE + 0x128)

//------- Cortex-M0+ core registers (PPB = Private Peripheral Bus) -------
.equ PPB_BASE,          0xe0000000
.equ VTOR,              (PPB_BASE + 0xed08)   // Vector Table Offset Register
.equ NVIC_ISER,         (PPB_BASE + 0xe100)   // Interrupt Set-Enable Register
.equ NVIC_ICPR,         (PPB_BASE + 0xe280)   // Interrupt Clear-Pending Register

// NVIC bit masks: bit n = IRQ n (vector table slot 16 + n)
.equ NVIC_TIMER_IRQ0,   (1 << 0)    
.equ NVIC_TIMER_IRQ1,   (1 << 1)   
.equ NVIC_IO_IRQ_BANK0, (1 << 13)

//------- Timer registers (offsets from TIMER_BASE) -------
.equ TIMER_BASE,        0x40054000
.equ TIMELR,            0x0c
.equ ALARM0,            0x10
.equ ALARM1,            0x14
.equ TIMERAWL,          0x28
.equ TIMER_INTR,        0x34
.equ TIMER_INTE,        0x38

// event bit masks (same position in INTR / INTE / INTS)

.equ BTN_INC_MASK,       (1 << 9)
.equ BTN_DEC_MASK,       (1 << 19)

       

.equ PADS_BANK0_BASE,    0x4001c000
.equ PAD_GPIO9,          (PADS_BANK0_BASE + 0x028)   // 0x04 + 4*9
.equ PAD_GPIO19,         (PADS_BANK0_BASE + 0x050)   // 0x04 + 4*19
.equ PAD_IN_PULLDOWN,    0x56


// reset related
.equ XOSC_BASE,              0x40024000
.equ XOSC_CTRL,              (XOSC_BASE + 0x00)
.equ XOSC_STATUS,            (XOSC_BASE + 0x04)
.equ XOSC_STARTUP,           (XOSC_BASE + 0x0C)

.equ CLOCKS_BASE,            0x40008000
.equ CLK_REF_CTRL,           (CLOCKS_BASE + 0x30)
.equ CLK_REF_SELECTED,       (CLOCKS_BASE + 0x38)
.equ CLK_SYS_CTRL,           (CLOCKS_BASE + 0x3C)
.equ CLK_SYS_SELECTED,       (CLOCKS_BASE + 0x44)

.equ PLL_SYS_BASE,           0x40028000
.equ PLL_SYS_CS,             (PLL_SYS_BASE + 0x00)
.equ PLL_SYS_PWR,            (PLL_SYS_BASE + 0x04)
.equ PLL_SYS_FBDIV_INT,      (PLL_SYS_BASE + 0x08)
.equ PLL_SYS_PRIM,           (PLL_SYS_BASE + 0x0C)

.equ RESETS_BASE,            0x4000C000
.equ RESETS_RESET,           (RESETS_BASE + 0x00)
.equ RESETS_RESET_DONE,      (RESETS_BASE + 0x08)

.equ RESET_PLL_SYS_BIT,      (1 << 12)

.equ XOSC_ENABLE_1_15MHZ,    0xFABAA0
.equ XOSC_STATUS_STABLE,     (1 << 31)

.equ PLL_CS_LOCK,            (1 << 31)

.equ PLL_PWR_PD,             (1 << 0)
.equ PLL_PWR_VCOPD,          (1 << 5)
.equ PLL_PWR_POSTDIVPD,      (1 << 3)
.equ PLL_PWR_DSMPD,          (1 << 2)

.equ CLK_REF_SRC_XOSC,       2
.equ CLK_SYS_SRC_CLK_REF,    0
.equ CLK_SYS_SRC_CLKSRC_CLK_SYS_AUX, 1
.equ CLK_SYS_AUXSRC_PLL_SYS, 0

.global clock_init_125mhz
