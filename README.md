# PoliSynth

**A 10-voice MIDI synthesizer written in VHDL for the Terasic DE1-SoC board (Intel Cyclone V FPGA).**

PoliSynth is inspired by tone-wheel organs and by classic subtractive synthesizers. It plays up to 10 notes at once, each built from 9 oscillators laid out like organ drawbars. You can shape the sound with an ADSR envelope, two state-variable filters, vibrato and pitch bend. Everything runs in programmable logic: there is no processor and no software in the audio path.

NOTE: This implementation is far from optimized, as it is intended as a proof of concept.

[![Short project explanation](https://img.youtube.com/vi/sPbcfAmP6JQ/hqdefault.jpg)](https://youtu.be/sPbcfAmP6JQ)

[![Short project demo](https://img.youtube.com/vi/4P86nnmPAGU/hqdefault.jpg)](https://youtu.be/4P86nnmPAGU)

[![Charlie's Angels Theme - cover](https://img.youtube.com/vi/1npJk_yBz3o/hqdefault.jpg)](https://youtu.be/1npJk_yBz3o)


---

## Features

- **10-voice polyphony.** When all voices are busy, a new note takes the least recently used one.
- **9 oscillators per voice**, laid out on the organ drawbar registers 16′, 5⅓′, 8′, 4′, 2⅔′, 2′, 1⅗′, 1⅓′ and 1′. They range from one octave below the fundamental (8′) to three octaves above it.
- **Per-oscillator settings:** waveform (sine, triangle, square or saw-tooth), level, and duty cycle for the square wave.
- **Detune.** The 16′ and 4′ oscillators can be moved to 8′ and detuned with two potentiometers, which gives a chorus effect.
- **Factory presets** with classic organ drawbar settings, plus an optional key click.
- **Amplitude envelope:** exponential ADSR, from about 1 ms to 16 s.
- **Two second-order state-variable filters** (low-pass, high-pass or band-pass). Cut-off frequency and damping come from potentiometers, with a separate filter envelope on top. Filter 2 can follow filter 1 or work on its own.
- **Vibrato** through a modulated delay line. The MIDI modulation wheel (CC 1) sets the rate and the slider (CC 7) sets the depth.
- **Pitch bend** from the MIDI pitch wheel.
- **Optional anti-aliasing filter.** The synthesis engine runs at 50 MHz, then the signal is downsampled and filtered by a 10-tap FIR before the codec. A switch turns this stage on or off.
- **Audio output** through the on-board WM8731 codec: 48 kHz, 24-bit.

The MIDI decoder handles only part of the MIDI protocol: note on/off, pitch bend, and control change messages for controllers 0–7.

---

## Hardware

| Item | Notes |
|---|---|
| Terasic DE1-SoC | Revision F or later, which has the LTC2308 ADC the design uses. |
| MIDI controller | Any keyboard with a 5-pin DIN MIDI OUT. Tested with an Alesis Q49 Mark-I. |
| MIDI input adapter | Optocoupler interface between the MIDI DIN socket and the FPGA. The MIDI serial line goes to `GPIO_1[35]`. |
| Potentiometers | 6 of the 8 ADC channels are used (0–3 and 6–7); channels 4 and 5 are free for future use. |
| Headphones or speakers | On the board's Line Out jack. |

---

## Repository layout

```
rtl/        VHDL sources (top level: polisynth.vhd)
third_party/uart_for_fpga/  UART receiver (git submodule, see Third-party code)
hardware/   MIDI input adapter schematic (if published)
```


## Using it

### Push buttons

| Button | Action |
|---|---|
| `KEY1` / `KEY0` | Next / previous menu item |
| `KEY3` / `KEY2` | Increase / decrease the selected value |
| `KEY3` + `KEY0` together | Reset |

The menu, shown on `HEX5`–`HEX3`, gives access to the output gain, the waveform, level and duty cycle of each drawbar register, the amplitude ADSR, the filter type and on/off, and the filter envelope. The selected value is shown on `HEX2`–`HEX0`.

### Switches

| Switch | Function |
|---|---|
| `SW9` | Anti-aliasing filter: `0` = on, `1` = bypassed |
| `SW8` | Move the 16′ oscillator to 8′ (for detune) |
| `SW7` | Move the 4′ oscillator to 8′ (for detune) |
| `SW6` | Key click on/off |
| `SW5`–`SW3` | Output level shift |
| `SW2`–`SW0` | Preset (`000` = manual drawbar settings) |

### LEDs

- `LEDR9`–`LEDR2`: output level meter. The more LEDs are lit, the closer the signal is to clipping.
- `LEDR1`–`LEDR0`: off when the two detunable oscillators are in tune.

### ADC channels

| Channel | Controls |
|---|---|
| 0, 1 | Filter 1 cut-off and damping (also filter 2 when it follows filter 1) |
| 2, 3 | Filter 2 cut-off and damping, when it works on its own |
| 6, 7 | Detune of the 16′ and 4′ oscillators |

---

## Third-party code

The UART receiver comes from **[uart_for_fpga](https://github.com/jakubcabal/uart_for_fpga)** by Jakub Cabal. It is used unmodified, as a git submodule pinned to release **v1.0**, and is distributed under its own MIT License. PoliSynth sets the MIDI baud rate (31 250 bit/s) through the UART's generics.

---


## License

PoliSynth's own code (everything except `third_party/`) is released under the [Solderpad Hardware License v2.1](LICENSE) (`SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1`).

Copyright 2026 Maurizio MARTINA, Politecnico di Torino.
