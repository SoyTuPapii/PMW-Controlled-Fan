# Temperature-Controlled Fan

I built this controller for CS 330 (Microcomputer Architecture) at Northern Michigan University. An Arduino Mega 2560 adjusts a 12 V fan to keep a heated resistor between **23°C and 28°C**. A serial LCD shows the temperature on the first line and the fan’s PWM duty cycle on the second.

In the first version, I adjusted the fan manually with a function generator. For the final version, I replaced it with a feedback loop written in **C++ and AVR assembly**.

## How It Works

A 10 kΩ thermistor touches the 150 Ω resistor that serves as the heat source. As the resistor warms or cools, the thermistor’s resistance changes. The Arduino reads the resulting voltage and adjusts how long the fan receives power during each pulse-width modulation (PWM) cycle.

```mermaid
flowchart TD
    A["Heated resistor"] -->|Temperature| B["Thermistor and voltage divider"]
    B -->|Voltage on A0| C["Arduino Mega 2560"]
    C -->|PWM on D4| D["Transistor pair and MOSFET"]
    D -->|Switched power| E["12 V fan"]
    E -->|Cooling airflow| A
    C -->|Temperature and duty cycle| F["Serial LCD on TX0"]
```

## Fan Control

The fan needed more power to start than to keep spinning. It could keep running at roughly 20% duty but typically needed more than 25% to start. I set the controller to start at **50% duty** and limit subsequent adjustments to **25–100%**.

| Temperature | Action on Each Reading |
| --- | --- |
| Below 23°C | Decrease `OCR0B` by 2, down to 64 |
| 23°C through 28°C | Keep the current duty cycle |
| Above 28°C | Increase `OCR0B` by 2, up to 255 |

For example, at 30°C the controller raises `OCR0B` from 128 to 130, increasing the duty cycle from about 50.2% to 51.0%. It then waits for the cooling to take effect before sampling again.

## Firmware

- **AVR Assembly** configures Timer 0, the analog-to-digital converter (ADC), and serial port 0. The `ADCdata` routine reads the sensor, while `upSpeed` and `downSpeed` adjust the PWM register within its limits.
- **C++** converts the 10-bit ADC reading to volts using `reading * 5.0 / 1024`, then uses a sixth-degree polynomial to calculate temperature in Celsius. It compares the result with the thresholds and updates the LCD.

## Hardware Connections

| Arduino Pin | Connection |
| --- | --- |
| `A0` | Midpoint of the 10 kΩ thermistor and 10 kΩ resistor voltage divider |
| `D4` | PWM output through a 100 Ω resistor to the NPN/PNP transistor pair, which drives the MOSFET gate through a 10 Ω resistor |
| `D1` (`TX0`) | Serial data to the 5 V LCD |

The fan draws power from a separate 12 V supply. A diode across the fan protects the MOSFET from voltage spikes when it switches off.
