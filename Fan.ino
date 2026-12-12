// This program is designed to read in the temperature of a thermistor in contact 
// with a heat source and adjusts the speed of a controlled fan in response.
// Ryan Hardy
// Dec 4, 2026

// Identify the assembly functions used by this program.
extern "C"{
  void ASMstart();
  void ADCdata();
  void GoHome();
  void upSpeed();
  void downSpeed();
}

// Run once when the Arduino starts.
// Calls the assembly function to initialize the hardware.
void setup() {
  ASMstart();
}

 // Constants used in the equation to convert voltage into temperature
float A = 0.2057;
float B = -2.3173;
float C = 8.656;
float D = -7.7806;
float E = -21.92;
float F = 67.33;
float G = -47.154;

// Set the upper and lower temperature thresholds for fan speed adjustment.
int MAX_TEMP = 28;
int MIN_TEMP = 23;

 // Continuously reads the thermistor voltage and calculates its temperature
// displays the temperature and duty cycle, and adjusts the fan speed.
void loop() {
  GoHome(); //puts cursor (1,1) position;
  ADCdata();// Start ADC conversion and wait until complete
  float dutycycle = (OCR0B/255.0)*100; 
  int val = ADC; //Reg. with current result from ADC conversion (10-bit integer)
  float V = val*(5.0/1024);// Convert ADC value into voltage

  // Use the polynomial equation to calculate temperature from voltage
  float temp = A*pow(V, 6) + B*pow(V, 5) + C*pow(V, 4) + D*pow(V, 3) + E*pow(V, 2) + F*pow(V, 1) + G;
  

  // Display the calculated temperature in Celsius
  Serial.print("Temp: ");
  Serial.print(temp);
  Serial.print(" C");
  Serial.println();

  // Display the duty cycle
  Serial.print("Duty: ");
  Serial.print(dutycycle);
  Serial.print("%");

  if(temp > MAX_TEMP) { //check if temp above max
    upSpeed();
  }

  else if(temp < MIN_TEMP){ //check if temp below min
    downSpeed();
  }

  delay(500); // Allow time for heat transfer before taking another reading.
}
