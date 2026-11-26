# PoliSynth 

PoliSynth is a MIDI polyphonic synthesizer for the Terasic
DE1-SoC board. 

## Overview

PoliSynth synthesizes up to **10 simultaneous notes**, each built from **9 independent oscillators** following the classic *drawbar* notation of tone-wheel organs. Sound shaping is provided by an exponential ADSR envelope, two cascaded second-order state-variable filters, a vibrato module and full pitch-bend support. The entire synthesis engine runs at **50 MHz** and outputs 24-bit stereo audio at **48 kHz** via a Wolfson WM8731 codec — no CPU, no operating system, no software DSP.

## Features

| Category | Details |
|---|---|
| **Polyphony** | 10 simultaneous notes (least-recently-used voice allocation) |
| **Oscillators** | 9 per note, registers 16′ → 1′ (drawbar notation), individually settable amplitude |
| **Waveforms** | Sine, triangle, square (5 %–95 % duty cycle), saw-tooth |
| **Detune** | ±20 % on two configurable oscillators for chorus-like effect |
| **ADSR** | Exponential envelope, 1 ms – 16 s (piecewise-linear approximation) |
| **Filters** | 2 × 2nd-order state-variable (LP / HP / BP), cascadable, with dedicated filter ADSR |
| **Vibrato** | Delay-line + DDS sine LFO; depth and rate from MIDI mod wheel and slider |
| **Pitch bend** | Full MIDI pitch-bend wheel support via LUT-based multiplier |
| **Anti-aliasing** | Optional 10-tap linear-phase FIR, cut-off 20 kHz, bypass-able |
| **Presets** | Factory presets for classic tone-wheel organ registrations |
| **MIDI** | Note on/off, pitch bend, controller (mod wheel, slider); UART 31.25 kbps |
| **Audio output** | WM8731 codec, left-justified I²S, 48 kHz, 24-bit stereo |
| **Clock** | 50 MHz synthesis engine; 12.288 MHz codec master clock (fractional PLL) |

---

## Hardware Requirements

| Item | Details |
|---|---|
| **FPGA board** | Terasic DE1-SoC, **revision F or later** (required for LTC2308 ADC) |
| **EDA tool** | Intel Quartus Prime |
| **MIDI controller** | Any class-compliant MIDI keyboard with DIN-5 MIDI OUT (tested: Alesis Q49 Mark-I) |
| **MIDI adapter** | Custom MIDI-UART adapter PCB (optoisolator 6N137, see `hardware/` folder) |
| **Potentiometers** | 4 × linear potentiometer connected to ADC channels 0–3 for filter control |
| **Audio output** | Headphones or powered speakers via 3.5 mm jack |

---
## Repository layout

```
rtl/        VHDL sources (top level: polisynth.vhd)
```

## Controls

## User Interface

The on-board peripherals form a simple live menu system:

| Control | Function |
|---|---|
| `KEY[0]` | Navigate menu (cycle through parameters) |
| `KEY[1]` / `KEY[2]` | Decrement / Increment selected parameter |
| `KEY[3]` | Select / confirm |
| `SW[9:8]` | Coarse volume gain (0 / +6 / +12 / +18 dB) |
| `SW[7:4]` | Preset selection |
| `SW[3:0]` | Waveform mix / engine enable |
| `HEX[5:0]` | Display: active menu, parameter value, waveform type, filter type |
| `LEDR[9:2]` | Output peak level (proximity to saturation) |
| `LEDR[1:0]` | Detune status (off = oscillators in tune) |
| `ADC CH0 / CH1` | Filter 1 cut-off / damping factor |
| `ADC CH2 / CH3` | Filter 2 cut-off / damping factor (independent mode) |

**MIDI controls:**

| MIDI message | Function |
|---|---|
| Note on / off | Voice allocation and release |
| Pitch bend wheel | Smooth pitch modulation (±2 semitones) |
| CC 1 (mod wheel) | Vibrato rate |
| CC 7 (slider) | Vibrato depth |

---

## Clocks

- `CLOCK_50`: audio synthesis and codec interface, touch controller
- 12.288 MHz (PLL `pll_audio`): WM8731 master clock

## License

Copyright 2026 Maurizio Martina, Politecnico di Torino.
Licensed under the Solderpad Hardware License v2.1
(`SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1`). See `LICENSE`.
