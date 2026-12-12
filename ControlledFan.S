// This program is designed to read in the temperature of a thermistor in contact 
// with a heat source and adjusts the speed of a controlled fan in response.
// Ryan Hardy
// Dec 4, 2026

// Set the register offset to 0 for accessing AVR hardware registers
#define __SFR_OFFSET 0

// Include definitions for AVR hardware registers
#include "avr/io.h"

// Make these assembly functions accessible to other files
.global ASMstart
.global ADCdata
.global GoHome
.global upSpeed
.global downSpeed

 // Starts an ADC conversion by calling SC, then creates a short delay.
ADCdata:
  call SC
  ldi R20, 10
  call delay_n_ms
EOC: // checks the ADIF flag in ADCSRA. continues looping until the ADC conversion is complete.
  lds R16, ADCSRA
  sbrs R16, ADIF
  jmp EOC
ret

// Initialize all three serial ports and configure the LCD display
ASMstart:
  FCPU = 16000000
  baud = 9600
  bps = (FCPU/baud/16)-1
  call initSerial0
  call initADC
  call Clearscreen
  call initPWM
ret

// Starts a new analog-to-digital conversion
SC:
  lds R16, ADCSRA
  ori R16, 0b01000000
  sts ADCSRA, R16
ret


// Create a delay using a counting loop
// R20 determines how many delay intervals are performed
delay_n_ms:
  ldi R31, 3200>>8
  ldi R30, 3200&255
delayloop:
  sbiw R30, 1
  brne delayloop
  subi R20, 1
  brne delay_n_ms
ret

// Move LCD cursor to the home position (1,1) without clearing the LCD buffer.
GoHome:
  ldi R18, 0xFE
  call send0
  ldi R18, 0x48
  call send0
  ldi R20, 10
  call delay_n_ms
ret

// Initializes Timer0 for PWM operation and sets the fan
// to approximately 50% duty cycle to overcome initial inertia.
initPWM:
  sbi DDRG, 5
  ldi R16, 0b00100011
  out TCCR0A, R16
  ldi R16, 0b00000101
  out TCCR0B, R16
  ldi R23, 128  // Load 128 into R23 (50% duty cycle)
  out OCR0B, R23// Set PWM duty cycle
ret

// Increases the PWM duty cycle by 2 without
// exceeding the maximum duty cycle of 100%.
upSpeed:
  in R23, OCR0B       // Get current fan speed
  cpi R23, 253        // Compare current speed to maximum
  brsh maxSpeed       // If speed is 253 or higher, go to maxSpeed
  jmp increaseSpeed   // Otherwise, increase fan speed

increaseSpeed:
  ldi R24, 2       // Load 2 into R24
  add R23, R24        // Increase fan speed by 2
  out OCR0B, R23      // Update PWM duty cycle
ret

maxSpeed:
  ldi R23, 255        // Set duty cycle to maximum (100%)
  out OCR0B, R23      // Update PWM duty cycle
ret

// Decreases the PWM duty cycle by 2 without
// falling below the minimum duty cycle of 25%.
downSpeed:
  in R23, OCR0B       // Get current fan speed
  cpi R23, 66        // Compare current speed to minimum
  brsh decreaseSpeed  // If speed is 66 or higher, decrease speed
  jmp minSpeed        // Otherwise, set speed to minimum

decreaseSpeed:
  subi R23, 2         // Decrease fan speed by 2
  out OCR0B, R23      // Update PWM duty cycle
ret

minSpeed:
  ldi R23, 64       // Set duty cycle to minimum (25%)
  out OCR0B, R23      // Update PWM duty cycle
ret



// Sets up the ADC to read voltage from the thermistor.
initADC:
  ldi R16, 0x00
  sts ADMUX, R16
  ldi R16, (1<<ADEN)|(1<<ADPS2)|(1<<ADPS1)|(1<<ADPS0) // Enable receiver and transmitter
  sts ADCSRA, R16
  ldi R16, 0x00
  sts ADCSRB, R16
ret

// Send the character stored in R18 through serial port 0
// Waits until the transmit buffer is ready before sending
send0:
  lds R0, UCSR0A // Load serial port 0 status register
  sbrs R0, UDRE0 // Skip the next instruction if the UDRE0 bit in register R0 is set
  jmp send0 //Keep checking until buffer is ready
  sts UDR0, R18 //send character through serial port 0
ret

// Initialize serial port 0 for communication
initSerial0:
  ldi r16, (1<<RXEN0)|(1<<TXEN0) // Enable receiver and transmitter
  sts UCSR0B, r16

  //Set the baud rate, low and high bytes
  ldi r16, bps&255
  ldi r17, bps>>8
  sts UBRR0L, r16
  sts UBRR0H, r17

  ldi r16, 0b00000110 //8-bit character size
  sts UCSR0C, r16
ret

// Clears the LCD buffer and places the cursor at position (1,1).
Clearscreen:
  ldi R18, 0xFE
  call send0
  ldi R18, 0x58
  call send0
  ldi R20, 10
  call delay_n_ms
ret