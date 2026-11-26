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

| Control   | Function                                              |
|-----------|-------------------------------------------------------|
| SW[3:0]   | Root note (0 = C ... 11 = B)                          |
| SW[5:4]   | Number of octaves (2, 3 or 4)                         |
| SW[9:6]   | Scale preset                                          |
| KEY[0]    | Starting octave down (C1 minimum)                     |
| KEY[1]    | Starting octave up (C5 maximum)                       |
| KEY[2]    | Toggle pitch lock                                     |
| KEY[3]    | Toggle sharp/flat naming of the root note             |
| KEY[3]+KEY[0] | Reset                                             |

## Clocks

- `CLOCK_50`: audio synthesis and codec interface, touch controller
- 12.288 MHz (PLL `pll_audio`): WM8731 master clock

## License

Copyright 2026 Maurizio Martina, Politecnico di Torino.
Licensed under the Solderpad Hardware License v2.1
(`SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1`). See `LICENSE`.
