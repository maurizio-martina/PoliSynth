--------------------------------------------------------------------------------
-- Copyright 2026 Maurizio MARTINA Politecnico di Torino
-- 
-- Licensed under the Solderpad Hardware License, Version 2.1 (the "License");
-- you may not use this file except in compliance with the License.
-- You may obtain a copy of the License at http://solderpad.org/licenses/SHL-2.1
-- 
-- SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1
-- 
-- Unless required by applicable law or agreed to in writing, hardware and
-- materials distributed under the License is distributed on an "AS IS" BASIS,
-- WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
--------------------------------------------------------------------------------

-------------------------------------------------------------------------------
-- Title      : PoliSynth top module
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : polisynth.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-06-11
-- Last update: 2026-12-21
-- Platform   : Terasic DE1-SoC Board
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: This project aims to implement a synthesizer on the DE1-SoC
-- Board. It has been tested with the Alesis Q49 Mark-I midi controller.
-- Main features are:
-- 1) Able to manage up to 10 notes concurrently
-- 2) Inspired by tone-wheel organs it has 9 oscillators per note
-- 3) Each oscillator can be sine, triangle, square or saw-tooth wave
-- 4) ADSR exponential envelope roughly 1ms - 16s
-- 5) Pitch wheel support
-- 6) Two second order filters with adjustable cut-off frequency and damping factor
-- 7) ADSR control of filters frequency response
-- 8) Vibrato support via modulation wheel and slider
-- 9) Most of the synthesis engine runs at 50 MHz so an optional anti-aliasing
-- filter can be activated in the chain
-- This module contains also:
-- a) the logic to manage press buttons (KEY)
-- b) the logic to manage the interface menu (MODE Counter)
-- c) the logic to manage the UART as part of the MIDI receiver as well as the
-- Finite State Machine (FSM) to decode MIDI commands. NOTE: the MIDI FSM is
-- not implementing all MIDI commands, but only a subset which includes note
-- on/off, bending wheel and slider controller. It also implements some error
-- detection mechanisms to be used for debugging or to implement other functionalities
-- e) the logic to activate/deactivate sound engines. Current version uses a
-- kind of least recently used policy to choose which engine is allocated to a
-- new note
-- f) the logic to monitor output wave peaks, this information is used to give
-- a visual information on the LEDs(9:2) about how close to saturation the wave is
-- g) the logic to detune two oscillators. When the oscillators are tuned
-- LEDs(1:0) are off.
-- h) the logic to manage and select filters and filter ADSR parameters
-- i) the logic to drive the 7-segment displays
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.prj_pkg.all;

entity polisynth is
  port (
    CLOCK_50 : in std_logic;
    KEY : in std_logic_vector(3 downto 0);
    SW : in std_logic_vector(9 downto 0);
    ADC_CONVST : out std_logic;
    ADC_DOUT : in std_logic;
    ADC_DIN : out std_logic;
    ADC_SCLK : out std_logic;        
    FPGA_I2C_SCLK : out std_logic;
    FPGA_I2C_SDAT : inout std_logic;
    AUD_XCK : out std_logic;
    AUD_DACLRCK : in std_logic;
    AUD_ADCLRCK : in std_logic;
    AUD_BCLK : in std_logic;
    AUD_ADCDAT : in std_logic;
    AUD_DACDAT : out std_logic;    
    GPIO_1  : in  std_logic_vector(0 to 35);
    LEDR : out std_logic_vector(9 downto 0);
    HEX0 : out std_logic_vector(0 to 6);
    HEX1 : out std_logic_vector(0 to 6);
    HEX2 : out std_logic_vector(0 to 6);
    HEX3 : out std_logic_vector(0 to 6);
    HEX4 : out std_logic_vector(0 to 6);
    HEX5 : out std_logic_vector(0 to 6));
end entity polisynth;  

architecture beh of polisynth is

  -----------------------------------------------------------------------------
  -- Change it as needed !
  constant DEBUG_MODE : integer := 0;
  constant EXCLUDE_AUDIO_MODULE : integer := 0;
  -----------------------------------------------------------------------------
  constant c48kHZ_50MHz : integer := 1042;  
  -----------------------------------------------------------------------------

  -----------------------------------------------------------------------------
  -- ADC constants
  -----------------------------------------------------------------------------
  constant cADC_NBIT : integer := 12;
  
  -----------------------------------------------------------------------------
  -- MIDI interface constants
  -----------------------------------------------------------------------------
  constant cMIDI_CLK_FREQ : integer := 50e6;   
  constant cMIDI_BAUD_RATE : integer := 31250; 
  constant cMIDI_PARITY_BIT : string := "none";
  
  constant cMIDI_MSG_NOTE_OFF : std_logic_vector(3 downto 0) := conv_std_logic_vector(16#8#, 4);
  constant cMIDI_MSG_NOTE_ON : std_logic_vector(3 downto 0) := conv_std_logic_vector(16#9#, 4);
  constant cMIDI_MSG_BENDING_WHEEL : std_logic_vector(3 downto 0) := conv_std_logic_vector(16#E#, 4);
  constant cMIDI_MSG_CONTROLLER : std_logic_vector(3 downto 0) := conv_std_logic_vector(16#B#, 4);
  constant cMIDI_C1 : std_logic_vector(6 downto 0) := conv_std_logic_vector(24, 7);
  constant cMIDI_C2 : std_logic_vector(6 downto 0) := conv_std_logic_vector(36, 7);
  constant cMIDI_C6 : std_logic_vector(6 downto 0) := conv_std_logic_vector(84, 7);
  constant cMIDI_C7 : std_logic_vector(6 downto 0) := conv_std_logic_vector(96, 7);  
  -- constant cMIDI_NOTE_MIN : std_logic_vector(6 downto 0) := cMIDI_C2;
  -- constant cMIDI_NOTE_MAX : std_logic_vector(6 downto 0) := cMIDI_C6;
  constant cMIDI_NOTE_MIN : std_logic_vector(6 downto 0) := cMIDI_C1;
  constant cMIDI_NOTE_MAX : std_logic_vector(6 downto 0) := cMIDI_C7;  
  constant MIDI_BENDING_NBIT : integer := 14;
  constant NO_BENDING : std_logic_vector(MIDI_BENDING_NBIT-1 downto 0) := conv_std_logic_vector(8192, MIDI_BENDING_NBIT);
  constant cMIDI_CONTROLLER1 : std_logic_vector(6 downto 0) := conv_std_logic_vector(1, 7);
  constant cMIDI_CONTROLLER7 : std_logic_vector(6 downto 0) := conv_std_logic_vector(7, 7);  

  -----------------------------------------------------------------------------
  -- synthesizer constants
  -----------------------------------------------------------------------------
  constant NBIT_PITCH : integer := 8;
  constant NBIT_DFACT : integer := 2*DEBUG_MODE + 9*(1-DEBUG_MODE);  

  constant NBIT_FADSR_IDX : integer := 4;
  constant MIN_FADSR_IDX : integer := 0;
  constant MAX_FADSR_IDX : integer := 14;
  constant MIN_FADSR_LEV_IDX : integer := 0;
  constant MAX_FADSR_LEV_IDX : integer := 10;
  constant NBIT_FADSR_LEVEL : integer := 6;
  type tFADSR_SUS_LEVELS is array (MIN_FADSR_LEV_IDX to MAX_FADSR_LEV_IDX) of std_logic_vector(NBIT_FADSR_LEVEL-1 downto 0);
  constant cFADSR_SUS_LEVELS : tFADSR_SUS_LEVELS := (conv_std_logic_vector(0, NBIT_FADSR_LEVEL), --0%                                                   
                                                    conv_std_logic_vector(6, NBIT_FADSR_LEVEL), --10%                                                   
                                                    conv_std_logic_vector(13, NBIT_FADSR_LEVEL),--20%
                                                    conv_std_logic_vector(19, NBIT_FADSR_LEVEL),--30%
                                                    conv_std_logic_vector(25, NBIT_FADSR_LEVEL),--40%
                                                    conv_std_logic_vector(32, NBIT_FADSR_LEVEL),--50%
                                                    conv_std_logic_vector(38, NBIT_FADSR_LEVEL),--60%
                                                    conv_std_logic_vector(44, NBIT_FADSR_LEVEL),--70%
                                                    conv_std_logic_vector(50, NBIT_FADSR_LEVEL),--80%
                                                    conv_std_logic_vector(57, NBIT_FADSR_LEVEL),--90%
                                                    conv_std_logic_vector(63, NBIT_FADSR_LEVEL));--100%  
  
  constant cFILTER_ADSR_SH_MIN : std_logic_vector(3 downto 0) := conv_std_logic_vector(0, 4);  
  constant cFILTER_ADSR_SH_MAX : std_logic_vector(3 downto 0) := conv_std_logic_vector(6, 4);
  constant cFC_IDX_MAX : std_logic_vector(11 downto 0) := (others => '1');
  
  -----------------------------------------------------------------------------
  -- Audio driver constants
  -----------------------------------------------------------------------------
  constant cAD_NBIT : integer := 24;

  -----------------------------------------------------------------------------
  -- locals
  -----------------------------------------------------------------------------
  type tMidi_FSM is (IDLE_S, LOAD_MSG_S,
                     WAIT_NOTE_S, LOAD_NOTE_S, WAIT_VEL_S, LOAD_VEL_S, CMD_VALID_S, ACTIVATE_S, DEACTIVATE_S,
                     WAIT_BENDING_FINE_S, LOAD_BENDING_FINE_S, WAIT_BENDING_COARSE_S, LOAD_BENDING_COARSE_S,
                     WAIT_CONTROLLER_NUM_S, LOAD_CONTROLLER_NUM_S, WAIT_CONTROLLER_VAL_S, LOAD_CONTROLLER_VAL_S,
                     ERROR_STATUS_S, ERROR_MSG_S, ERROR_DATA1_S, ERROR_NOTE_S, ERROR_DATA2_S, ERROR_VEL_S);

  constant N_CONTROLLER : integer := 8;
  type tMidi_controller_val_regs is array (0 to N_CONTROLLER-1) of std_logic_vector(6 downto 0);

  -- purpose: set free engine
  function set_free_engine (
    signal enabled : std_logic_vector(0 to cN_ENGINES-1))
    return std_logic_vector is
    variable set_enable : std_logic_vector(0 to cN_ENGINES-1);
  begin  -- function set_free_engine
    set_enable := (others => '0');
    for idx in 0 to cN_ENGINES-1 loop
      if (enabled(idx) = '0') then
        set_enable(idx) := '1';
        return set_enable;
      end if;
    end loop;  -- idx
    return set_enable;
  end function set_free_engine;

  -- purpose: set free engine by counting use
  function set_free_engine_by_cnt (
    signal enabled : std_logic_vector(0 to cN_ENGINES-1);
    signal engine_note_cnt_array : tEngine_note_cnt_array)
    return std_logic_vector is
    variable jdx : integer;
    variable cnt_mn : std_logic_vector(3 downto 0);
    variable set_enable : std_logic_vector(0 to cN_ENGINES-1);
  begin  -- function set_free_engine
    set_enable := (others => '0');
    jdx := cN_ENGINES;
    cnt_mn := (others => '1');
    for idx in 0 to cN_ENGINES-1 loop
      if (enabled(idx) = '0') then
        if (engine_note_cnt_array(idx) < cnt_mn) then
          jdx := idx;
          cnt_mn := engine_note_cnt_array(idx);
        end if;
      end if;
    end loop; -- idx
    if (jdx < cN_ENGINES) then
      set_enable(jdx) := '1';      
    end if;
    return set_enable;
  end function set_free_engine_by_cnt;  

  -- purpose: clear the active engine which generates the note
  function clear_note_engine (
    signal enabled : std_logic_vector(0 to cN_ENGINES-1);
    signal engine_note_array : tEngine_note_array;
    signal note_val : std_logic_vector(6 downto 0))
    return std_logic_vector is
    variable clear_enable : std_logic_vector(0 to cN_ENGINES-1);
  begin  -- function clear_note_engine
    clear_enable := (others => '0');
    for idx in 0 to cN_ENGINES-1 loop
      if (enabled(idx) = '1') then
        if (engine_note_array(idx) = note_val) then
          clear_enable(idx) := '1';
          return clear_enable;
        end if;
      end if;
    end loop;  -- idx
    return clear_enable;
  end function clear_note_engine;

  component UART is
    generic (
      CLK_FREQ   : integer;
      BAUD_RATE  : integer;
      PARITY_BIT : string);
    port (
      CLK         : in  std_logic;
      RST         : in  std_logic;
      UART_TXD    : out std_logic;
      UART_RXD    : in  std_logic;
      DATA_IN     : in  std_logic_vector(7 downto 0);
      DATA_SEND   : in  std_logic;
      BUSY        : out std_logic;
      DATA_OUT    : out std_logic_vector(7 downto 0);
      DATA_VLD    : out std_logic;
      FRAME_ERROR : out std_logic);
  end component UART;

  component adc_driver is
    port (
      CLK        : in  std_logic;
      RSTn       : in  std_logic;
      CH0_VAL    : out std_logic_vector(11 downto 0);
      CH1_VAL    : out std_logic_vector(11 downto 0);
      CH2_VAL    : out std_logic_vector(11 downto 0);
      CH3_VAL    : out std_logic_vector(11 downto 0);
      CH4_VAL    : out std_logic_vector(11 downto 0);
      CH5_VAL    : out std_logic_vector(11 downto 0);
      CH6_VAL    : out std_logic_vector(11 downto 0);
      CH7_VAL    : out std_logic_vector(11 downto 0);
      ADC_CONVST : out std_logic;
      ADC_DOUT   : in  std_logic;
      ADC_DIN    : out std_logic;
      ADC_SCLK   : out std_logic);
  end component adc_driver;

  component pitch_gen is
    generic (
      NBIT : integer);
    port (
      -- CLK              : in  std_logic;
      -- RSTn             : in  std_logic;
      IDX_IN           : in std_logic_vector(NBIT-1 downto 0);
      IDX_IS_INC_N_DEC : in std_logic;      
      PITCH_VAL        : out std_logic_vector(NBIT-1 downto 0));
  end component pitch_gen;

  component synth_module_new10 is
    generic (
      DEBUG_MODE : integer;
      NBIT_PITCH : integer);
    port (
      CLK              : in  std_logic;
      RSTn             : in  std_logic;
      INC              : in  std_logic;
      DEC              : in  std_logic;
      PER_ADX_IN       : in  tEngine_note_array;
      PER_ADX_VALID_IN : in  std_logic_vector(0 to cN_ENGINES-1);
      SW               : in  std_logic_vector(8 downto 0);
--      SW               : in  std_logic_vector(6 downto 0);      
      MODE             : in  std_logic_vector(cMODE_NBIT-1 downto 0);
      PITCH_VAL        : in  std_logic_vector(NBIT_PITCH-1 downto 0);
      DETUNE168         : in std_logic_vector(4 downto 0);
      DETUNE48          : in std_logic_vector(4 downto 0);            
      WSEL             : out std_logic_vector(1 downto 0);
      BOUT             : out std_logic_vector(3 downto 0);
      GOUT             : out std_logic_vector(7 downto 0);
      DC               : out std_logic_vector(6 downto 0);
      ADSR_A           : out std_logic_vector(3 downto 0);
      ADSR_D           : out std_logic_vector(3 downto 0);
      ADSR_S           : out std_logic_vector(3 downto 0);
      ADSR_R           : out std_logic_vector(3 downto 0);                          
      DOUT             : out std_logic_vector(23 downto 0));
  end component synth_module_new10;

  component aaf is
    generic (
      NBIT_DFACT : integer;
      NBIT_DATA  : integer;
      NCOEF      : integer;
      NBIT_COEF  : integer);
    port (
      CLK  : in  std_logic;
      RSTn : in  std_logic;
      DIN  : in  std_logic_vector(NBIT_DATA-1 downto 0);
      VIN  : in  std_logic;
      DOUT : out std_logic_vector(NBIT_DATA-1 downto 0));
  end component aaf;

  component second_order_filter is
    generic (
      DEBUG_MODE : integer;
      NBIT_DATA  : integer;
      NBIT_ADC   : integer);
    port (
      CLK    : in  std_logic;
      RSTn   : in  std_logic;
      FC_IDX : in  std_logic_vector(NBIT_ADC-1 downto 0);
      DF_IDX : in  std_logic_vector(NBIT_ADC-1 downto 0);
      DIN    : in  std_logic_vector(NBIT_DATA-1 downto 0);
      VIN    : in  std_logic;
      DOUT_L : out std_logic_vector(NBIT_DATA-1 downto 0);
      DOUT_H : out std_logic_vector(NBIT_DATA-1 downto 0);
      DOUT_B : out std_logic_vector(NBIT_DATA-1 downto 0));
  end component second_order_filter;

  component adsr is
    generic (
      NBIT_DATA : integer;
      NBIT_IDX  : integer;
      MAX_IDX   : integer);
    port (
      CLK     : in  std_logic;
      RSTn    : in  std_logic;
      VIN     : in  std_logic;
      A_T_IDX : in  std_logic_vector(NBIT_IDX-1 downto 0);
      D_T_IDX : in  std_logic_vector(NBIT_IDX-1 downto 0);
      S_LEVEL : in  std_logic_vector(NBIT_DATA-1 downto 0);
      R_T_IDX : in  std_logic_vector(NBIT_IDX-1 downto 0);
      DOUT    : out std_logic_vector(NBIT_DATA-1 downto 0);
      VOUT    : out std_logic);
  end component adsr;

  component vibrato is
    generic (
      DEBUG_MODE    : integer;
      NBIT_WIDTH    : integer;
      NBIT_PHASE    : integer;
      NBIT_FREQ_IDX : integer;
      NBIT_DATA     : integer);
    port (
      CLK     : in  std_logic;
      RSTn    : in  std_logic;
      DIN     : in  std_logic_vector(NBIT_DATA-1 downto 0);
      ENABLE  : in  std_logic;
      ADVANCE : in  std_logic;
      PER_IDX : in  std_logic_vector(NBIT_FREQ_IDX-1 downto 0);
      WIDTH   : in  std_logic_vector(NBIT_WIDTH-1 downto 0);
      DOUT    : out std_logic_vector(NBIT_DATA-1 downto 0));
  end component vibrato;
  
  -- component audio_driver is
  --   port (
  --     CLOCK_50      : in    std_logic;
  --     reset         : in    std_logic;
  --     FPGA_I2C_SCLK : out   std_logic;
  --     FPGA_I2C_SDAT : inout std_logic;
  --     AUD_XCK       : out   std_logic;
  --     AUD_DACLRCK   : in    std_logic;
  --     AUD_ADCLRCK   : in    std_logic;
  --     AUD_BCLK      : in    std_logic;
  --     AUD_ADCDAT    : in    std_logic;
  --     AUD_DACDAT    : out   std_logic;
  --     dac_left      : in    std_logic_vector(23 downto 0);
  --     dac_right     : in    std_logic_vector(23 downto 0);
  --     adc_left      : out   std_logic_vector(23 downto 0);
  --     adc_right     : out   std_logic_vector(23 downto 0);
  --     advance       : out   std_logic);
  -- end component audio_driver;
  
  component wm8731_driver is
    port (
      CLOCK_50      : in    std_logic;
      RESET_n       : in    std_logic;
      FPGA_I2C_SCLK : out   std_logic;
      FPGA_I2C_SDAT : inout std_logic;
      AUD_XCK       : out   std_logic;
      AUD_BCLK      : in    std_logic;
      AUD_DACLRCK   : in    std_logic;
      AUD_ADCLRCK   : in    std_logic;
      AUD_ADCDAT    : in    std_logic;
      AUD_DACDAT    : out   std_logic;
      DAC_LEFT      : in    std_logic_vector(23 downto 0);
      DAC_RIGHT     : in    std_logic_vector(23 downto 0);
      ADC_LEFT      : out   std_logic_vector(23 downto 0);
      ADC_RIGHT     : out   std_logic_vector(23 downto 0);
      ADVANCE       : out   std_logic);
  end component wm8731_driver;

  component dec7seg_hex is
    port (
      DIN  : in  std_logic_vector(3 downto 0);
      DOUT : out std_logic_vector(0 to 6));
  end component dec7seg_hex;

  component dec7seg_wav is
    port (
      DIN   : in  std_logic_vector(1 downto 0);
      DOUT0 : out std_logic_vector(0 to 6);
      DOUT1 : out std_logic_vector(0 to 6);
      DOUT2 : out std_logic_vector(0 to 6));
  end component dec7seg_wav;

  component dec7seg_mode is
    port (
      DIN   : in  std_logic_vector(cMODE_NBIT-1 downto 0);
      ALT   : in  std_logic_vector(1 downto 0);      
      DOUT0 : out std_logic_vector(0 to 6);
      DOUT1 : out std_logic_vector(0 to 6);
      DOUT2 : out std_logic_vector(0 to 6));
  end component dec7seg_mode;

  component dec7seg_adsr_t is
    port (
      DEL_IN : in  std_logic_vector(3 downto 0);
      HEX0   : out std_logic_vector(0 to 6);
      HEX1   : out std_logic_vector(0 to 6);
      HEX2   : out std_logic_vector(0 to 6);
      HEX3   : out std_logic_vector(0 to 6));
  end component dec7seg_adsr_t;

  component dec7seg_adsr_l is
    port (
      LEV_IN : in  std_logic_vector(3 downto 0);
      HEX0   : out std_logic_vector(0 to 6);
      HEX1   : out std_logic_vector(0 to 6);
      HEX2   : out std_logic_vector(0 to 6);
      HEX3   : out std_logic_vector(0 to 6));
  end component dec7seg_adsr_l;

  component dec7seg_on_off is
    port (
      DIN   : in  std_logic;
      DOUT0 : out std_logic_vector(0 to 6);
      DOUT1 : out std_logic_vector(0 to 6);
      DOUT2 : out std_logic_vector(0 to 6));
  end component dec7seg_on_off;

  component dec7seg_filt_type is
    port (
      DIN   : in  std_logic_vector(1 downto 0);
      DOUT0 : out std_logic_vector(0 to 6);
      DOUT1 : out std_logic_vector(0 to 6);
      DOUT2 : out std_logic_vector(0 to 6));
  end component dec7seg_filt_type;
  
  -----------------------------------------------------------------------------
  -- global signals
  -----------------------------------------------------------------------------
  signal sCLK : std_logic;
  signal sRSTn : std_logic;
  signal sReset : std_logic;
  signal sMidi_sin : std_logic;
  signal sData_in : std_logic_vector(7 downto 0);  -- unused
  signal sData_send : std_logic;        -- unused
  -----------------------------------------------------------------------------
  -- key management
  -----------------------------------------------------------------------------
  signal sKey_inc : std_logic;
  signal sKey_dec : std_logic;
  signal sKey_inc_reg : std_logic_vector(1 downto 0);
  signal sKey_dec_reg : std_logic_vector(1 downto 0);
  signal sKey_inc_en : std_logic;
  signal sKey_dec_en : std_logic;
  -----------------------------------------------------------------------------
  -- mode register
  -----------------------------------------------------------------------------
  signal sMode_sel_up : std_logic;
  signal sMode_sel_down : std_logic;
  signal sMode_sel_up_reg : std_logic_vector(1 downto 0);
  signal sMode_sel_down_reg : std_logic_vector(1 downto 0);
  signal sMode_sel_up_en : std_logic;
  signal sMode_sel_down_en : std_logic;
  signal sMode_cnt : std_logic_vector(cMODE_NBIT-1 downto 0);
  -----------------------------------------------------------------------------
  -- ADC
  -----------------------------------------------------------------------------
  signal sADC_ch0_val : std_logic_vector(cADC_NBIT-1 downto 0);
  signal sADC_ch1_val : std_logic_vector(cADC_NBIT-1 downto 0);
  signal sADC_ch2_val : std_logic_vector(cADC_NBIT-1 downto 0);
  signal sADC_ch3_val : std_logic_vector(cADC_NBIT-1 downto 0);

  signal sADC_ch6_val : std_logic_vector(cADC_NBIT-1 downto 0);
  signal sADC_ch7_val : std_logic_vector(cADC_NBIT-1 downto 0);  
  -----------------------------------------------------------------------------
  -- MIDI
  -----------------------------------------------------------------------------
  signal sMidi_data_out : std_logic_vector(7 downto 0);
  signal sMidi_valid_out : std_logic;
  signal sMidi_error : std_logic;       -- unused
  signal sMidi_data_out_reg : std_logic_vector(7 downto 0);
  signal sMidi_valid_out_reg : std_logic;
  -- FSM state
  signal sMidi_FSM_state : tMidi_FSM;
  -- data slicing
  signal sMidi_msg_bit : std_logic;
  signal sMidi_msg_type : std_logic_vector(3 downto 0);
  signal sMidi_channel : std_logic_vector(3 downto 0);  -- unused
  signal sMidi_note_number : std_logic_vector(6 downto 0);
  signal sMidi_note_velocity : std_logic_vector(6 downto 0);  -- unused
  signal sMidi_note_velocity_ok : std_logic;  -- always true
  signal sMidi_bending_wheel_coarse : std_logic_vector(6 downto 0);
  signal sMidi_bending_wheel_fine : std_logic_vector(6 downto 0);  
  signal sMidi_bending_wheel_value : std_logic_vector(MIDI_BENDING_NBIT-1 downto 0);
  signal sMidi_controller_num : std_logic_vector(6 downto 0);
  signal sMidi_controller_val : std_logic_vector(6 downto 0);
  -- FSM debug
  signal sMidi_FSM_error_set : std_logic_vector(7 downto 0);
  signal sMidi_FSM_error : std_logic_vector(7 downto 0);
  -- FSM outputs
  signal sMidi_msg_load : std_logic;
  signal sMidi_note_load : std_logic;
  signal sMidi_vel_load : std_logic;
  signal sMidi_bending_fine_load : std_logic;
  signal sMidi_bending_coarse_load : std_logic;
  signal sMidi_controller_num_load : std_logic;
  signal sMidi_controller_val_load : std_logic;
  -- registers
  signal sMidi_msg_reg : std_logic_vector(3 downto 0);
  signal sMidi_note_reg : std_logic_vector(7 downto 0);
  signal sMidi_vel_reg : std_logic_vector(7 downto 0);  -- unused
  signal sMidi_controller_num_reg : std_logic_vector(6 downto 0);
  signal sMidi_controller_val_regs : tMidi_controller_val_regs;
  -- commands
  signal sMidi_cmd_activate : std_logic;
  signal sMidi_cmd_deactivate : std_logic;
  -- engine activate/deactivate
  signal sEngine_activate : std_logic;
  signal sEngine_deactivate : std_logic;
  -- engine registers
  signal sEngine_set : std_logic_vector(0 to cN_ENGINES-1);
  signal sEngine_clear : std_logic_vector(0 to cN_ENGINES-1);    
  signal sEngine_en : std_logic_vector(0 to cN_ENGINES-1);
  signal sEngine_error : std_logic_vector(0 to cN_ENGINES-1);    
  signal sEngine_note_array : tEngine_note_array;
  signal sEngine_note_cnt_array : tEngine_note_cnt_array;
  -----------------------------------------------------------------------------
  -- Pitch
  -----------------------------------------------------------------------------
  signal sPitch_is_inc_n_dec : std_logic;
  signal sPitch_idx : std_logic_vector(NBIT_PITCH-1 downto 0);
  signal sPitch_value : std_logic_vector(NBIT_PITCH-1 downto 0);
  -----------------------------------------------------------------------------
  -- Detune
  -----------------------------------------------------------------------------
  signal sDetune168 : std_logic_vector(4 downto 0);
  signal sDetune48 : std_logic_vector(4 downto 0);  
  -----------------------------------------------------------------------------
  -- Synth
  -----------------------------------------------------------------------------
  signal sGain_db : std_logic_vector(7 downto 0);
  signal sWsel : std_logic_vector(1 downto 0);
  signal sBar : std_logic_vector(3 downto 0);
  signal sDC : std_logic_vector(6 downto 0);
  signal sSynth_out : std_logic_vector(23 downto 0);
  signal sSynth_out_mx : std_logic_vector(23 downto 0);
  signal sSynth_out_mn : std_logic_vector(23 downto 0);  
  signal sSynth_out_aaf : std_logic_vector(23 downto 0);
  signal sADSR_A : std_logic_vector(3 downto 0);
  signal sADSR_D : std_logic_vector(3 downto 0);
  signal sADSR_S : std_logic_vector(3 downto 0);
  signal sADSR_R : std_logic_vector(3 downto 0);
  -- Filters
  signal sFC_idx1 : std_logic_vector(11 downto 0);
  signal sDF_idx1 : std_logic_vector(11 downto 0);
  signal sFC_idx2 : std_logic_vector(11 downto 0);
  signal sDF_idx2 : std_logic_vector(11 downto 0);  
  signal sFilter1_on_off_active : std_logic;
  signal sFilter1_type_active : std_logic;
  signal sFilter1_on : std_logic;
  signal sFilter1_type : std_logic_vector(1 downto 0);
  signal sFilter1_din : std_logic_vector(23 downto 0);
  signal sFilter1_dout_l : std_logic_vector(23 downto 0);
  signal sFilter1_dout_h : std_logic_vector(23 downto 0);
  signal sFilter1_dout_b : std_logic_vector(23 downto 0);
  signal sFilter1_dout : std_logic_vector(23 downto 0);
  signal sFilter2_on_off_active : std_logic;
  signal sFilter2_type_active : std_logic;
  signal sFilter2_on : std_logic;
  signal sFilter2_type : std_logic_vector(1 downto 0);
  signal sFilter2_dout_l : std_logic_vector(23 downto 0);
  signal sFilter2_dout_h : std_logic_vector(23 downto 0);
  signal sFilter2_dout_b : std_logic_vector(23 downto 0);
  signal sFilter2_dout : std_logic_vector(23 downto 0);
  signal sFilter_on_off : std_logic;
  signal sFilter_type : std_logic_vector(1 downto 0);
  -- Filter ADSR
  signal sFilter_ADSR_sh_amount : std_logic_vector(3 downto 0);
  signal sFilter_ADSR_enable : std_logic;
  signal sFilter_ADSR_active : std_logic;
  signal sFilter_ADSR_valid_in : std_logic;  
  signal sFilter_ADSR_A_T_active : std_logic;
  signal sFilter_ADSR_D_T_active : std_logic;
  signal sFilter_ADSR_S_L_active : std_logic;
  signal sFilter_ADSR_R_T_active : std_logic;  
  signal sFilter_ADSR_A_T_IDX : std_logic_vector(NBIT_FADSR_IDX-1 downto 0);
  signal sFilter_ADSR_D_T_IDX : std_logic_vector(NBIT_FADSR_IDX-1 downto 0);
  signal sFilter_ADSR_S_LEVEL : std_logic_vector(NBIT_FADSR_LEVEL-1 downto 0);
  signal sFilter_ADSR_S_LEVEL_IDX : std_logic_vector(3 downto 0);
  signal sFilter_ADSR_R_T_IDX : std_logic_vector(NBIT_FADSR_IDX-1 downto 0);
  signal sFilter_ADSR_envelope : std_logic_vector(NBIT_FADSR_LEVEL-1 downto 0);  
  signal sFilter_ADSR_valid_out : std_logic;
  signal sFilter_ADSR_idx : std_logic_vector(NBIT_FADSR_LEVEL-1 downto 0);
  signal sFC_idx1_total : std_logic_vector(11 downto 0);
  signal sFC_idx2_total : std_logic_vector(11 downto 0);    
  -----------------------------------------------------------------------------
  -- Vibrato
  -----------------------------------------------------------------------------
  signal sVibrato_din : std_logic_vector(23 downto 0);
  signal sVibrato_dout : std_logic_vector(23 downto 0);    
  -----------------------------------------------------------------------------
  -- Audio driver
  -----------------------------------------------------------------------------
  signal sADC_left : std_logic_vector(cAD_NBIT-1 downto 0);  -- unused
  signal sADC_right : std_logic_vector(cAD_NBIT-1 downto 0);  -- unused
  signal sAdvance : std_logic;
  signal sDAC_left : std_logic_vector(23 downto 0);  
  signal sDAC_right : std_logic_vector(23 downto 0);
  signal sDAC_left_reg : std_logic_vector(23 downto 0);  
  signal sDAC_right_reg : std_logic_vector(23 downto 0);
  -----------------------------------------------------------------------------
  -- output peripherals
  -----------------------------------------------------------------------------
  signal sDC_MSB : std_logic_vector(3 downto 0);
  signal sDC_LSB : std_logic_vector(3 downto 0);
  
  signal sHEX0_gain : std_logic_vector(0 to 6);
  signal sHEX0_wav : std_logic_vector(0 to 6);
  signal sHEX0_dc : std_logic_vector(0 to 6);
  signal sHEX0_bar : std_logic_vector(0 to 6);
  signal sHEX0_ADSR_A : std_logic_vector(0 to 6);
  signal sHEX0_ADSR_D : std_logic_vector(0 to 6);
  signal sHEX0_ADSR_S : std_logic_vector(0 to 6);
  signal sHEX0_ADSR_R : std_logic_vector(0 to 6);
  signal sHEX0_Filter_ADSR_shamt : std_logic_vector(0 to 6);
  signal sHEX0_Filter_ADSR_A : std_logic_vector(0 to 6);
  signal sHEX0_Filter_ADSR_D : std_logic_vector(0 to 6);
  signal sHEX0_Filter_ADSR_S : std_logic_vector(0 to 6);
  signal sHEX0_Filter_ADSR_R : std_logic_vector(0 to 6);  
  
  signal sHEX1_gain : std_logic_vector(0 to 6);
  signal sHEX1_wav : std_logic_vector(0 to 6);
  signal sHEX1_dc : std_logic_vector(0 to 6);
  signal sHEX1_ADSR_A : std_logic_vector(0 to 6);
  signal sHEX1_ADSR_D : std_logic_vector(0 to 6);
  signal sHEX1_ADSR_S : std_logic_vector(0 to 6);
  signal sHEX1_ADSR_R : std_logic_vector(0 to 6);
  signal sHEX1_Filter_ADSR_A : std_logic_vector(0 to 6);
  signal sHEX1_Filter_ADSR_D : std_logic_vector(0 to 6);
  signal sHEX1_Filter_ADSR_S : std_logic_vector(0 to 6);
  signal sHEX1_Filter_ADSR_R : std_logic_vector(0 to 6);    
  
  signal sHEX2_wav : std_logic_vector(0 to 6);
  signal sHEX2_ADSR_A : std_logic_vector(0 to 6);
  signal sHEX2_ADSR_D : std_logic_vector(0 to 6);
  signal sHEX2_ADSR_S : std_logic_vector(0 to 6);
  signal sHEX2_ADSR_R : std_logic_vector(0 to 6);
  signal sHEX2_Filter_ADSR_A : std_logic_vector(0 to 6);
  signal sHEX2_Filter_ADSR_D : std_logic_vector(0 to 6);
  signal sHEX2_Filter_ADSR_S : std_logic_vector(0 to 6);
  signal sHEX2_Filter_ADSR_R : std_logic_vector(0 to 6);    
  
  signal sHEX3_mode : std_logic_vector(0 to 6);
  signal sHEX3_ADSR_A : std_logic_vector(0 to 6);
  signal sHEX3_ADSR_D : std_logic_vector(0 to 6);
  signal sHEX3_ADSR_S : std_logic_vector(0 to 6);
  signal sHEX3_ADSR_R : std_logic_vector(0 to 6);
  signal sHEX3_Filter_ADSR_A : std_logic_vector(0 to 6);
  signal sHEX3_Filter_ADSR_D : std_logic_vector(0 to 6);
  signal sHEX3_Filter_ADSR_S : std_logic_vector(0 to 6);
  signal sHEX3_Filter_ADSR_R : std_logic_vector(0 to 6);    

  signal sHEX0_foo : std_logic_vector(0 to 6);
  signal sHEX1_foo : std_logic_vector(0 to 6);
  signal sHEX2_foo : std_logic_vector(0 to 6);

  signal sHEX0_ftype : std_logic_vector(0 to 6);
  signal sHEX1_ftype : std_logic_vector(0 to 6);
  signal sHEX2_ftype : std_logic_vector(0 to 6);  
  
  signal sHEX4_mode : std_logic_vector(0 to 6);
  signal sHEX5_mode : std_logic_vector(0 to 6);  
  
begin  -- architecture beh

  -----------------------------------------------------------------------------
  -- global signals
  -----------------------------------------------------------------------------
  -- clock
  sCLK <= CLOCK_50;
  -- reset
  sRSTn <= KEY(3) or KEY(0);
  sReset <= not(sRSTn);
  -- midi in
  sMidi_sin <= GPIO_1(35);
  -- Unused inputs
  sData_in <= (others => '0');
  sData_send <= '0';

  -----------------------------------------------------------------------------
  -- key buttons
  -----------------------------------------------------------------------------
  -- Increment/decrement
  sKey_inc <= KEY(3);
  sKey_dec <= KEY(2);
  -- Mode conunter selection
  sMode_sel_up <= KEY(1);
  sMode_sel_down <= KEY(0);  

  -- register key
  process (sCLK, sRSTn) is
  begin  -- process
    if sRSTn = '0' then                  -- asynchronous reset (active low)
      sKey_inc_reg <= (others => '0');
      sKey_dec_reg <= (others => '0');
      sMode_sel_up_reg <= (others => '0');
      sMode_sel_down_reg <= (others => '0');
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      sKey_inc_reg(0) <= sKey_inc after tco;
      sKey_inc_reg(1) <= sKey_inc_reg(0) after tco;
      sKey_dec_reg(0) <= sKey_dec after tco;
      sKey_dec_reg(1) <= sKey_dec_reg(0) after tco;
      sMode_sel_up_reg(0) <= sMode_sel_up after tco;
      sMode_sel_up_reg(1) <= sMode_sel_up_reg(0) after tco;
      sMode_sel_down_reg(0) <= sMode_sel_down after tco;
      sMode_sel_down_reg(1) <= sMode_sel_down_reg(0) after tco;
    end if;
  end process;

  -- generate a pulse when the user is pressing a button
  sKey_inc_en <= '1' after tpd when (sKey_inc_reg(0) = '0' and sKey_inc_reg(1) = '1') else '0' after tpd;
  sKey_dec_en <= '1' after tpd when (sKey_dec_reg(0) = '0' and sKey_dec_reg(1) = '1') else '0' after tpd;  
  sMode_sel_up_en <= '1' after tpd when (sMode_sel_up_reg(0) = '0' and sMode_sel_up_reg(1) = '1') else '0' after tpd;
  sMode_sel_down_en <= '1' after tpd when (sMode_sel_down_reg(0) = '0' and sMode_sel_down_reg(1) = '1') else '0' after tpd;

  -- mode selection counter
  process (sCLK, sRSTn) is
  begin  -- process
    if sRSTn = '0' then                  -- asynchronous reset (active low)
      sMode_cnt <= (others => '0');
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      if (sMode_sel_up_en = '1' and sMode_sel_down_en = '0') then
        if (sMode_cnt = cMODE_MAX) then
          sMode_cnt <= cMODE_MIN after tco;
        else
          sMode_cnt <= sMode_cnt + '1' after tco;
        end if;
      elsif (sMode_sel_up_en = '0' and sMode_sel_down_en = '1') then
        if (sMode_cnt = cMODE_MIN) then
          sMode_cnt <= cMODE_MAX after tco;
        else
          sMode_cnt <= sMode_cnt - '1' after tco;
        end if;  
      end if;
    end if;
  end process;

  -----------------------------------------------------------------------------
  -- ADC driver
  -----------------------------------------------------------------------------

  adc_i : adc_driver
    port map (
      CLK        => sCLK,
      RSTn       => sRSTn,
      CH0_VAL    => sADC_ch0_val,
      CH1_VAL    => sADC_ch1_val,
      CH2_VAL    => sADC_ch2_val,
      CH3_VAL    => sADC_ch3_val,
      CH4_VAL    => open,
      CH5_VAL    => open,
      CH6_VAL    => sADC_ch6_val,
      CH7_VAL    => sADC_ch7_val,
      ADC_CONVST => ADC_CONVST,
      ADC_DOUT   => ADC_DOUT,
      ADC_DIN    => ADC_DIN,
      ADC_SCLK   => ADC_SCLK);

  -----------------------------------------------------------------------------
  -- midi interface
  -----------------------------------------------------------------------------
  
  U1 : UART
    generic map (
      CLK_FREQ   => cMIDI_CLK_FREQ,
      BAUD_RATE  => cMIDI_BAUD_RATE,
      PARITY_BIT => cMIDI_PARITY_BIT)
    port map (
      CLK         => sCLK,
      RST         => sReset,
      UART_TXD    => open,
      UART_RXD    => sMidi_sin,
      DATA_IN     => sData_in,
      DATA_SEND   => sData_send,
      BUSY        => open,
      DATA_OUT    => sMidi_data_out,
      DATA_VLD    => sMidi_valid_out,
      FRAME_ERROR => sMidi_error);      -- unused

  -- load MIDI data out when valid, to avoid shift register effect on data out bits
  process (sCLK, sRSTn) is
  begin  -- process
    if sRSTn = '0' then                 -- asynchronous reset (active low)
      sMidi_data_out_reg <= (others => '0') after tco;
      sMidi_valid_out_reg <= '0' after tco;
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      if (sMidi_valid_out = '1') then
        sMidi_data_out_reg <= sMidi_data_out after tco;        
      end if;
      sMidi_valid_out_reg <= sMidi_valid_out after tco;
    end if;
  end process;

  -- slice MIDI data for the FSM
  sMidi_msg_bit <= sMidi_data_out_reg(7);
  sMidi_msg_type <= sMidi_data_out_reg(7 downto 4);
  sMidi_channel <= sMidi_data_out_reg(3 downto 0);  -- unused
  sMidi_note_number <= sMidi_data_out_reg(6 downto 0);
  sMidi_note_velocity <= sMidi_data_out_reg(6 downto 0);  -- unused
  
  sMidi_bending_wheel_coarse <= sMidi_data_out_reg(6 downto 0);
  sMidi_bending_wheel_fine <= sMidi_data_out_reg(6 downto 0);

  sMidi_controller_num <= sMidi_data_out_reg(6 downto 0);
  sMidi_controller_val <= sMidi_data_out_reg(6 downto 0);
  
  -- assume note velocity always ok
  sMidi_note_velocity_ok <= '1';

  -- MIDI FSM: checks triples of MIDI data to generate commands
  -- Note: the FSM supports only the sequence status -> data1 -> data2
  -- Current version supports only note on/note off and bending wheel
  -- minimum - maximum note is configured as a parameter
  -- assume velocity always ok
  process (sCLK, sRSTn) is
  begin  -- process
    if sRSTn = '0' then                 -- asynchronous reset (active low)
      sMidi_FSM_state <= IDLE_S after tco;
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      case sMidi_FSM_state is
        
        when IDLE_S =>                  -- IDLE
          if (sMidi_valid_out_reg = '1') then
            if (sMidi_msg_bit = '1') then
              sMidi_FSM_state <= LOAD_MSG_S after tco;
            else  
              sMidi_FSM_state <= ERROR_STATUS_S after tco;
            end if;
          end if;

        when LOAD_MSG_S =>              -- load MIDI message and decode
          -- case sMidi_msg_type is
          --   when cMIDI_MSG_NOTE_ON | cMIDI_MSG_NOTE_OFF =>
          --     sMidi_FSM_state <= WAIT_NOTE_S after tco;
          --   when cMIDI_MSG_BENDING_WHEEL =>
          --     sMidi_FSM_state <= WAIT_BENDING_FINE_S after tco;
          --   when cMIDI_MSG_CONTROLLER => 
          --     sMidi_FSM_state <= WAIT_CONTROLLER_NUM_S after tco;
          --   when others =>
          --     sMidi_FSM_state <= ERROR_MSG_S after tco;
          -- end case;          
          
          if ( (sMidi_msg_type = cMIDI_MSG_NOTE_ON) or (sMidi_msg_type = cMIDI_MSG_NOTE_OFF) )  then
            sMidi_FSM_state <= WAIT_NOTE_S after tco;
          elsif ( sMidi_msg_type = cMIDI_MSG_BENDING_WHEEL ) then
            sMidi_FSM_state <= WAIT_BENDING_FINE_S after tco;
          elsif (sMidi_msg_type = cMIDI_MSG_CONTROLLER) then
            sMidi_FSM_state <= WAIT_CONTROLLER_NUM_S after tco;  
          else
            sMidi_FSM_state <= ERROR_MSG_S after tco;
          end if;

        -----------------------------------------------------------------------
        -- NOTE States
        -----------------------------------------------------------------------
          
        when WAIT_NOTE_S =>             -- wait note
          if (sMidi_valid_out_reg = '1') then
            if (sMidi_msg_bit = '0') then
              sMidi_FSM_state <= LOAD_NOTE_S after tco;
            else  
              sMidi_FSM_state <= ERROR_DATA1_S after tco;
            end if;
          end if;

        when LOAD_NOTE_S =>             -- load note
          if ( (sMidi_note_number >= cMIDI_NOTE_MIN) and (sMidi_note_number <= cMIDI_NOTE_MAX) ) then
            sMidi_FSM_state <= WAIT_VEL_S after tco;
          else
            sMidi_FSM_state <= ERROR_NOTE_S after tco;
          end if;

        when WAIT_VEL_S =>              -- wait velocity
          if (sMidi_valid_out_reg = '1') then
            if (sMidi_msg_bit = '0') then
              sMidi_FSM_state <= LOAD_VEL_S after tco;
            else  
              sMidi_FSM_state <= ERROR_DATA2_S after tco;
            end if;
          end if;

        when LOAD_VEL_S =>              -- load velocity
          if (sMidi_note_velocity_ok = '1') then
            sMidi_FSM_state <= CMD_VALID_S after tco;
          else
            sMidi_FSM_state <= ERROR_VEL_S after tco;
          end if;

        when CMD_VALID_S =>             -- check note command (activate/deactivate)
          if (sMidi_cmd_activate = '1' and sMidi_cmd_deactivate = '0') then
            sMidi_FSM_state <= ACTIVATE_S after tco;
          elsif (sMidi_cmd_activate = '0' and sMidi_cmd_deactivate = '1') then            
            sMidi_FSM_state <= DEACTIVATE_S after tco;
          else
            sMidi_FSM_state <= ERROR_MSG_S after tco;
          end if;

        when ACTIVATE_S =>              -- note activate
          sMidi_FSM_state <= IDLE_S after tco;

        when DEACTIVATE_S =>            -- note deactivate
          sMidi_FSM_state <= IDLE_S after tco;

        -----------------------------------------------------------------------
        -- Bending wheel states
        -----------------------------------------------------------------------          

        when WAIT_BENDING_FINE_S =>     -- wait fine part of the bending wheel
          if (sMidi_valid_out_reg = '1') then
            if (sMidi_msg_bit = '0') then
              sMidi_FSM_state <= LOAD_BENDING_FINE_S after tco;
            else  
              sMidi_FSM_state <= ERROR_DATA1_S after tco;
            end if;
          end if;

        when LOAD_BENDING_FINE_S =>     -- load fine part of the bending wheel
          sMidi_FSM_state <= WAIT_BENDING_COARSE_S after tco;

        when WAIT_BENDING_COARSE_S =>
          if (sMidi_valid_out_reg = '1') then
            if (sMidi_msg_bit = '0') then
              sMidi_FSM_state <= LOAD_BENDING_COARSE_S after tco;
            else  
              sMidi_FSM_state <= ERROR_DATA2_S after tco;
            end if;
          end if;

        when LOAD_BENDING_COARSE_S =>
          sMidi_FSM_state <= IDLE_S after tco;          

        -----------------------------------------------------------------------
        -- Controller states
        -----------------------------------------------------------------------          
          
        when WAIT_CONTROLLER_NUM_S =>   -- wait controller number
          if (sMidi_valid_out_reg = '1') then
            if (sMidi_msg_bit = '0') then
              sMidi_FSM_state <= LOAD_CONTROLLER_NUM_S after tco;
            else  
              sMidi_FSM_state <= ERROR_DATA1_S after tco;
            end if;              
          end if;

        when LOAD_CONTROLLER_NUM_S =>   -- load controller number
          sMidi_FSM_state <= WAIT_CONTROLLER_VAL_S after tco;         
          
        when WAIT_CONTROLLER_VAL_S =>   -- wait controller value
          if (sMidi_valid_out_reg = '1') then
            if (sMidi_msg_bit = '0') then
              sMidi_FSM_state <= LOAD_CONTROLLER_VAL_S after tco;
            else  
              sMidi_FSM_state <= ERROR_DATA2_S after tco;
            end if;              
          end if;          
          
        when LOAD_CONTROLLER_VAL_S =>   -- load controller value
          sMidi_FSM_state <= IDLE_S after tco;

        -----------------------------------------------------------------------
        -- ERROR States
        -----------------------------------------------------------------------          

        when ERROR_STATUS_S | ERROR_MSG_S | ERROR_DATA1_S | ERROR_NOTE_S | ERROR_DATA2_S | ERROR_VEL_S => 
          sMidi_FSM_state <= IDLE_S after tco;
          
        when others =>
          sMidi_FSM_state <= IDLE_S after tco;
      end case;
    end if;
  end process;

  process (sMidi_FSM_state) is
  begin  -- process
    sMidi_msg_load <= '0' after tpd;
    sMidi_note_load <= '0' after tpd;
    sMidi_vel_load <= '0' after tpd;
    sMidi_FSM_error_set <= (others => '0') after tpd;
    sEngine_activate <= '0' after tpd;
    sEngine_deactivate <= '0' after tpd;
    sMidi_bending_fine_load <= '0' after tpd;
    sMidi_bending_coarse_load <= '0' after tpd;
    sMidi_controller_num_load <= '0' after tpd;
    sMidi_controller_val_load <= '0' after tpd;
    case sMidi_FSM_state is
      when LOAD_MSG_S => 
        sMidi_msg_load <= '1' after tpd;
      when LOAD_NOTE_S =>
        sMidi_note_load <= '1' after tpd;
      when LOAD_VEL_S =>
        sMidi_vel_load <= '1' after tpd;
      when ACTIVATE_S =>
        sEngine_activate <= '1' after tpd;
      when DEACTIVATE_S => 
        sEngine_deactivate <= '1' after tpd;
      when LOAD_BENDING_FINE_S =>
        sMidi_bending_fine_load <= '1' after tpd;
      when LOAD_BENDING_COARSE_S =>
        sMidi_bending_coarse_load <= '1' after tpd;
      when LOAD_CONTROLLER_NUM_S =>
        sMidi_controller_num_load <= '1' after tpd;
      when LOAD_CONTROLLER_VAL_S =>
        sMidi_controller_val_load <= '1' after tpd;
      when ERROR_STATUS_S =>
        sMidi_FSM_error_set(0) <= '1' after tpd;
        sMidi_FSM_error_set(7 downto 1) <= (others => '0') after tpd;
      when ERROR_MSG_S =>
        sMidi_FSM_error_set(0) <= '0' after tpd;
        sMidi_FSM_error_set(1) <= '1' after tpd;
        sMidi_FSM_error_set(7 downto 2) <= (others => '0') after tpd;
      when ERROR_DATA1_S =>
        sMidi_FSM_error_set(1 downto 0) <= (others => '0') after tpd;
        sMidi_FSM_error_set(2) <= '1' after tpd;
        sMidi_FSM_error_set(7 downto 3) <= (others => '0') after tpd;
      when ERROR_NOTE_S =>
        sMidi_FSM_error_set(2 downto 0) <= (others => '0') after tpd;        
        sMidi_FSM_error_set(3) <= '1'after tpd;
        sMidi_FSM_error_set(7 downto 4) <= (others => '0') after tpd;
      when ERROR_DATA2_S =>
        sMidi_FSM_error_set(3 downto 0) <= (others => '0') after tpd;        
        sMidi_FSM_error_set(4) <= '1' after tpd;
        sMidi_FSM_error_set(7 downto 5) <= (others => '0') after tpd;
      when ERROR_VEL_S =>
        sMidi_FSM_error_set(4 downto 0) <= (others => '0') after tpd;        
        sMidi_FSM_error_set(5) <= '1' after tpd;
        sMidi_FSM_error_set(7 downto 6) <= (others => '0') after tpd;
      when others =>
        sMidi_msg_load <= '0' after tpd;
        sMidi_note_load <= '0' after tpd;
        sMidi_vel_load <= '0' after tpd;
        sMidi_FSM_error_set <= (others => '0') after tpd;
        sEngine_activate <= '0' after tpd;
        sEngine_deactivate <= '0' after tpd;
        sMidi_bending_fine_load <= '0' after tpd;
        sMidi_bending_coarse_load <= '0' after tpd;
        sMidi_controller_num_load <= '0' after tpd;
        sMidi_controller_val_load <= '0' after tpd;
    end case;
  end process;

  -- midi registers: message, note and velocity
  process (sCLK, sRSTn) is
  begin  -- process
    if sRSTn = '0' then                 -- asynchronous reset (active low)
      sMidi_msg_reg <= (others => '0') after tco;
      sMidi_note_reg <= (others => '0') after tco;
      sMidi_vel_reg <= (others => '0') after tco;
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      if (sMidi_msg_load = '1') then
        sMidi_msg_reg <= sMidi_msg_type after tco;       
      end if;
      if (sMidi_note_load = '1') then
        sMidi_note_reg <= '0' & sMidi_note_number after tco;
      end if;
      if (sMidi_vel_load = '1') then
        sMidi_vel_reg <= '0' & sMidi_note_velocity after tco;
      end if;
    end if;
  end process;

  -- midi register: bending value
  process (sCLK, sRSTn) is
    variable tmp_fine : std_logic_vector(6 downto 0);
  begin  -- process
    if sRSTn = '0' then                 -- asynchronous reset (active low)
      sMidi_bending_wheel_value <= NO_BENDING after tco;
      tmp_fine := (others => '0');
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      if (sMidi_bending_coarse_load = '1') then
        sMidi_bending_wheel_value(MIDI_BENDING_NBIT-1 downto 7) <= sMidi_bending_wheel_coarse after tco;
        sMidi_bending_wheel_value(6 downto 0) <= tmp_fine after tco;
      end if;
      if (sMidi_bending_fine_load = '1') then
        tmp_fine := sMidi_bending_wheel_fine;
      end if;
    end if;
  end process;

  -- midi registers: controller number and value
  -- Note: this version supports only up to 8 controllers (0-7)
  process (sCLK, sRSTn) is
  begin  -- process
    if sRSTn = '0' then                 -- asynchronous reset (active low)
      sMidi_controller_num_reg <= (others => '0') after tco;
      sMidi_controller_val_regs <= (others => (others => '0')) after tco;
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      if (sMidi_controller_num_load = '1') then
        sMidi_controller_num_reg <= sMidi_controller_num after tco;
      end if;
      if (sMidi_controller_val_load = '1') then 
        sMidi_controller_val_regs(conv_integer(sMidi_controller_num_reg(2 downto 0))) <= sMidi_controller_val after tco;
      end if;
    end if;
  end process;

  -- check message and set activate/deactivate commands
  sMidi_cmd_activate <= '1' after tpd when (sMidi_msg_reg = cMIDI_MSG_NOTE_ON) else '0' after tpd;
  sMidi_cmd_deactivate <= '1' after tpd when (sMidi_msg_reg = cMIDI_MSG_NOTE_OFF) else '0' after tpd;

  -- error register: set by the FSM, reset only with RSTn
  process (sCLK, sRSTn) is
  begin  -- process
    if sRSTn = '0' then                 -- asynchronous reset (active low)
      sMidi_FSM_error <= (others => '0') after tco;
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      for idx in 0 to 7 loop
        if (sMidi_FSM_error_set(idx) = '1') then
          sMidi_FSM_error(idx) <= '1' after tco;
        end if;
      end loop;  -- idx
    end if;
  end process;

  -- priority encoders to set/clear engine registers
--  sEngine_set <= set_free_engine(sEngine_en);
  sEngine_set <= set_free_engine_by_cnt(sEngine_en, sEngine_note_cnt_array);  
  sEngine_clear <= clear_note_engine(sEngine_en, sEngine_note_array, sMidi_note_reg(6 downto 0));

  -- engine enable/disable registers
  process (sCLK, sRSTn) is
  begin  -- process
    if sRSTn = '0' then                 -- asynchronous reset (active low)
      sEngine_en <= (others => '0') after tco;
      sEngine_error <= (others => '0') after tco;
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      if (sEngine_activate = '1' and sEngine_deactivate = '0') then        
        for idx in 0 to cN_ENGINES-1 loop
          if (sEngine_set(idx) = '1' and sEngine_clear(idx) = '0') then
            sEngine_en(idx) <= '1' after tco;
          elsif (sEngine_set(idx) = '1' and sEngine_clear(idx) = '1') then
            sEngine_error(idx) <= '1' after tco;  
          end if;
        end loop;  -- idx
      elsif (sEngine_activate = '0' and sEngine_deactivate = '1') then
        for idx in 0 to cN_ENGINES-1 loop
          if (sEngine_set(idx) = '0' and sEngine_clear(idx) = '1') then
            sEngine_en(idx) <= '0' after tco;
          elsif (sEngine_set(idx) = '1' and sEngine_clear(idx) = '1') then
            sEngine_error(idx) <= '1' after tco;  
          end if;
        end loop;  -- idx          
      end if;        
    end if;
  end process;

  -- engine note registers
  process (sCLK, sRSTn) is
  begin  -- process
    if sRSTn = '0' then                 -- asynchronous reset (active low)
      sEngine_note_array <= (others => (others => '0')) after tco;
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      if (sEngine_activate = '1' and sEngine_deactivate = '0') then              
        for idx in 0 to cN_ENGINES-1 loop
          if (sEngine_set(idx) = '1') then
            sEngine_note_array(idx) <= sMidi_note_reg(6 downto 0) after tco;
          end if;
        end loop;  -- idx
      end if;
    end if;
  end process;

  -- engine note counters
  process (sCLK, sRSTn) is
    constant clZERO : std_logic_vector(3 downto 0) := (others => '0');
  begin  -- process
    if sRSTn = '0' then                 -- asynchronous reset (active low)
      sEngine_note_cnt_array <= (others => (others => '0')) after tco;
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      if (sEngine_activate = '1' and sEngine_deactivate = '0') then              
        for idx in 0 to cN_ENGINES-1 loop
          if (sEngine_set(idx) = '1') then
            sEngine_note_cnt_array(idx) <= (0 => '0', others => '1') after tco;
          else
            if (sEngine_note_cnt_array(idx) > clZERO) then
              sEngine_note_cnt_array(idx) <= sEngine_note_cnt_array(idx) - '1' after tco;
            end if;
          end if;
        end loop;  -- idx
      end if;      
    end if;
  end process;

  -----------------------------------------------------------------------------
  -- Synthesizer
  -----------------------------------------------------------------------------

  -- get pitch index from bending wheel value
  process (sMidi_bending_wheel_value) is
    variable vPitch_idx : std_logic_vector(MIDI_BENDING_NBIT-1 downto 0);
  begin  -- process
    if (sMidi_bending_wheel_value >= NO_BENDING) then
      -- increase the pitch/decrease the period       
      vPitch_idx := sMidi_bending_wheel_value - NO_BENDING;
      sPitch_is_inc_n_dec <= '0' after tpd;
    else
      -- decrease the pitch/increase the period             
      vPitch_idx := NO_BENDING - sMidi_bending_wheel_value;
      sPitch_is_inc_n_dec <= '1' after tpd;
    end if;
    sPitch_idx <= vPitch_idx(MIDI_BENDING_NBIT-1 downto MIDI_BENDING_NBIT-NBIT_PITCH);
  end process;

  -- pitch generator
  --
  pg : pitch_gen
    generic map (
      NBIT => NBIT_PITCH)
    port map (
      -- CLK       => sCLK,
      -- RSTn      => sRSTn,
      IDX_IN           => sPitch_idx, 
      IDX_IS_INC_N_DEC => sPitch_is_inc_n_dec,
      PITCH_VAL        => sPitch_value);

  -- detuning
  --
  process (sADC_ch6_val) is
    variable tmp : std_logic;
  begin  
    tmp := not(sADC_ch6_val(cADC_NBIT-1));
    for idx in 0 to 3 loop
      sDetune168(idx) <= sADC_ch6_val(cADC_NBIT-2-(3-idx)) xor tmp;
    end loop; 
    sDetune168(4) <= tmp;
  end process;

  process (sADC_ch7_val) is
    variable tmp : std_logic;
  begin  
    tmp := not(sADC_ch7_val(cADC_NBIT-1));
    for idx in 0 to 3 loop
      sDetune48(idx) <= sADC_ch7_val(cADC_NBIT-2-(3-idx)) xor tmp;
    end loop; 
    sDetune48(4) <= tmp;
  end process;           

  -- synthesizer module
  --
  synth_i : synth_module_new10
    generic map (
      DEBUG_MODE => DEBUG_MODE,
      NBIT_PITCH => NBIT_PITCH)
    port map (
      CLK              => sCLK,
      RSTn             => sRSTn,
      INC              => sKey_inc_en,
      DEC              => sKey_dec_en,
      PER_ADX_IN       => sEngine_note_array,
      PER_ADX_VALID_IN => sEngine_en,
      SW               => SW(8 downto 0),
--      SW               => SW(6 downto 0),      
      MODE             => sMode_cnt,
      PITCH_VAL        => sPitch_value,
      DETUNE168        => sDetune168,
      DETUNE48         => sDetune48,
      WSEL             => sWsel,
      BOUT             => sBar,
      GOUT             => sGain_db,
      DC               => sDC,
      ADSR_A           => sADSR_A, 
      ADSR_D           => sADSR_D,
      ADSR_S           => sADSR_S,
      ADSR_R           => sADSR_R,
      DOUT             => sSynth_out);

  -- synthesizer output saturation
  process (sCLK, sRSTn) is
  begin  -- process
    if sRSTn = '0' then                 -- asynchronous reset (active low)
      sSynth_out_mn <= (others => '0');
      sSynth_out_mx <= (others => '0');
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      if (signed(sSynth_out) > signed(sSynth_out_mx)) then
        sSynth_out_mx <= sSynth_out after tco;
      end if;
      if (signed(sSynth_out) < signed(sSynth_out_mn)) then
        sSynth_out_mn <= sSynth_out after tco;
      end if;      
    end if;
  end process;

  -- show saturation on LEDs (9-2)
  LEDR(9 downto 6) <= sSynth_out_mx(23 downto 20);
  LEDR(5 downto 2) <= sSynth_out_mn(23 downto 20);

  -- show detune on LEDs (1-0)
  LEDR(1) <= '0' when (sDetune168 = "00000") else '1';
  LEDR(0) <= '0' when (sDetune48 = "00000") else '1';  

  -- anti-aliasing filter
  aaf_i : aaf
    generic map (
      NBIT_DFACT => NBIT_DFACT,
      NBIT_DATA  => 24,
      NCOEF      => 5,
      NBIT_COEF  => 9)
    port map (
      CLK  => sCLK,
      RSTn => sRSTn,
      DIN  => sSynth_out,
      VIN  => '1',
      DOUT => sSynth_out_aaf);

  -- aaf bypass
  sFilter1_din <= sSynth_out_aaf when (SW(9) = '0') else sSynth_out;

  -- filters commands activation
  process (sMode_cnt) is
  begin  -- process
    sFilter1_on_off_active <= '0';
    sFilter2_on_off_active <= '0';
    sFilter1_type_active <= '0';
    sFilter2_type_active <= '0';
    sFilter_ADSR_active <= '0';
    sFilter_ADSR_A_T_active <= '0';
    sFilter_ADSR_D_T_active <= '0';    
    sFilter_ADSR_S_L_active <= '0';
    sFilter_ADSR_R_T_active <= '0';        
    case conv_integer(sMode_cnt) is
      when MODE_IS_F1_ON_OFF =>
        sFilter1_on_off_active <= '1' after tpd;
      when MODE_IS_F1_TYPE =>
        sFilter1_type_active <= '1' after tpd;
      when MODE_IS_F2_ON_OFF =>
        sFilter2_on_off_active <=  '1' after tpd;
      when MODE_IS_F2_TYPE =>
        sFilter2_type_active <= '1' after tpd;
      when MODE_IS_FADSR_AMOUNT =>
        sFilter_ADSR_active <= '1' after tpd;
      when MODE_IS_FADSR_A_T =>
        sFilter_ADSR_A_T_active <= '1' after tpd;
      when MODE_IS_FADSR_D_T =>
        sFilter_ADSR_D_T_active <= '1' after tpd;
      when MODE_IS_FADSR_S_L =>
        sFilter_ADSR_S_L_active <= '1' after tpd;
      when MODE_IS_FADSR_R_T =>
        sFilter_ADSR_R_T_active <= '1' after tpd;
      when others =>
        sFilter1_on_off_active <= '0';
        sFilter2_on_off_active <= '0';
        sFilter1_type_active <= '0';
        sFilter2_type_active <= '0';
        sFilter_ADSR_active <= '0';
        sFilter_ADSR_A_T_active <= '0';
        sFilter_ADSR_D_T_active <= '0';
        sFilter_ADSR_S_L_active <= '0';
        sFilter_ADSR_R_T_active <= '0';        
    end case;
  end process;

  -- filter commands update
  process (sCLK, sRSTn) is
  begin  -- process
    if sRSTn = '0' then                 -- asynchronous reset (active low)
      sFilter1_on <= '0';
      sFilter2_on <= '0';
      sFilter1_type <= (others => '0');
      sFilter2_type <= (others => '0');
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      -- filter1 on/off
      if (sFilter1_on_off_active = '1' and sKey_inc_en = '1' and sKey_dec_en = '0') then
        sFilter1_on <= '1' after tco;
      elsif (sFilter1_on_off_active = '1' and sKey_inc_en = '0' and sKey_dec_en = '1') then
        sFilter1_on <= '0' after tco;
      end if;
      -- filter2 on/off (only if filter1 is on)
      if (sFilter2_on_off_active = '1' and sKey_inc_en = '1' and sKey_dec_en = '0' and sFilter1_on = '1') then
        sFilter2_on <= '1' after tco;
      elsif (sFilter2_on_off_active = '1' and sKey_inc_en = '0' and sKey_dec_en = '1') then
        sFilter2_on <= '0' after tco;
      elsif (sFilter1_on = '0') then
        sFilter2_on <= '0' after tco;
      end if;
      -- filter1 type
      if (sFilter1_type_active = '1' and sKey_inc_en = '1' and sKey_dec_en = '0') then
        if (sFilter1_type = "10") then  -- if BP next is LP
          sFilter1_type <= "00" after tco;          
        else
          sFilter1_type <= sFilter1_type + '1' after tco;          
        end if;
      elsif (sFilter1_type_active = '1' and sKey_inc_en = '0' and sKey_dec_en = '1') then
        if (sFilter1_type = "00") then  -- if LP next is BP
          sFilter1_type <= "10" after tco;          
        else
          sFilter1_type <= sFilter1_type - '1' after tco;          
        end if;
      end if;
      -- filter2 type
      if (sFilter2_type_active = '1' and sKey_inc_en = '1' and sKey_dec_en = '0') then
        sFilter2_type <= sFilter2_type + '1' after tco;
      elsif (sFilter2_type_active = '1' and sKey_inc_en = '0' and sKey_dec_en = '1') then
        sFilter2_type <= sFilter2_type - '1' after tco;
      end if;            
    end if;
  end process;

  -- Filter commands mux
  process (sMode_cnt, sFilter1_on, sFilter1_type, sFilter2_on, sFilter2_type) is
  begin  -- process
    case conv_integer(sMode_cnt) is
      when MODE_IS_F1_ON_OFF =>
        sFilter_on_off <= sFilter1_on after tpd;
        sFilter_type <= (others => '0') after tpd;
      when MODE_IS_F1_TYPE =>
        sFilter_on_off <= '0' after tpd;
        sFilter_type <= sFilter1_type after tpd;
      when MODE_IS_F2_ON_OFF =>
        sFilter_on_off <= sFilter2_on after tpd;
        sFilter_type <= (others => '0') after tpd;
      when MODE_IS_F2_TYPE =>
        sFilter_on_off <= '0' after tpd;
        sFilter_type <= sFilter2_type after tpd;        
      when others =>
        sFilter_on_off <= '0' after tpd;
        sFilter_type <= (others => '0') after tpd;
    end case;
  end process;

  -- connect ADC channel 0 to filter1 cut-off frequency index
  -- connect ADC channel 1 to filter1 damping-factor index
  sFC_idx1 <= sADC_ch0_val;
  sDF_idx1 <= sADC_ch1_val;

  -- Filter ADSR shift amount
  process (sCLK, sRSTn) is
  begin  -- process
    if sRSTn = '0' then                 -- asynchronous reset (active low)
      sFilter_ADSR_sh_amount <= cFILTER_ADSR_SH_MIN;
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      if (sFilter_ADSR_active = '1' and sKey_inc_en = '1' and sKey_dec_en = '0') then
        if (sFilter_ADSR_sh_amount < cFILTER_ADSR_SH_MAX) then
          sFilter_ADSR_sh_amount <= sFilter_ADSR_sh_amount + '1';
        end if;
      elsif (sFilter_ADSR_active = '1' and sKey_inc_en = '0' and sKey_dec_en = '1') then
        if (sFilter_ADSR_sh_amount > cFILTER_ADSR_SH_MIN) then
          sFilter_ADSR_sh_amount <= sFilter_ADSR_sh_amount - '1';          
        end if;
      end if;
    end if;
  end process;

  -- Filter ADSR activation
  sFilter_ADSR_enable <= '1' when (sFilter_ADSR_sh_amount > cFILTER_ADSR_SH_MIN) else '0';

  -- Filter ADSR enable
  process (sEngine_en, sFilter_ADSR_enable) is
    variable tmp : std_logic;
  begin  -- process
    tmp := '0';
    for idx in 0 to cN_ENGINES-1 loop
      tmp := tmp or sEngine_en(idx);
    end loop;  -- idx
    sFilter_ADSR_valid_in <= tmp and sFilter_ADSR_enable;
  end process;

  -- set Filter ADSR Attack
  process (sCLK, sRSTn) is
    variable vNext_idx : std_logic_vector(NBIT_FADSR_IDX downto 0);
  begin  -- process
    if sRSTn = '0' then                  -- asynchronous reset (active low)
      sFilter_ADSR_A_T_IDX <= conv_std_logic_vector(MIN_FADSR_IDX, NBIT_FADSR_IDX);
      vNext_idx := conv_std_logic_vector(MIN_FADSR_IDX, NBIT_FADSR_IDX+1);
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      if (sFilter_ADSR_A_T_active = '1' and sKey_inc_en = '1' and sKey_dec_en = '0') then
        vNext_idx := ('0' & sFilter_ADSR_A_T_IDX) + '1';
        if (signed(vNext_idx) <= signed(conv_std_logic_vector(MAX_FADSR_IDX, NBIT_FADSR_IDX+1))) then
          sFilter_ADSR_A_T_IDX <= vNext_idx(NBIT_FADSR_IDX-1 downto 0) after tco;
        end if;
      elsif (sFilter_ADSR_A_T_active = '1' and sKey_inc_en = '0' and sKey_dec_en = '1') then
        vNext_idx := ('0' & sFilter_ADSR_A_T_IDX) - '1';
        if (signed(vNext_idx) >= signed(conv_std_logic_vector(MIN_FADSR_IDX, NBIT_FADSR_IDX+1))) then
          sFilter_ADSR_A_T_IDX <= vNext_idx(NBIT_FADSR_IDX-1 downto 0) after tco;
        end if;
      end if;
    end if;
  end process;

  -- set Filter ADSR Decay
  process (sCLK, sRSTn) is
    variable vNext_idx : std_logic_vector(NBIT_FADSR_IDX downto 0);
  begin  -- process
    if sRSTn = '0' then                  -- asynchronous reset (active low)
      sFilter_ADSR_D_T_IDX <= conv_std_logic_vector(MIN_FADSR_IDX, NBIT_FADSR_IDX);
      vNext_idx := conv_std_logic_vector(MIN_FADSR_IDX, NBIT_FADSR_IDX+1);      
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      if (sFilter_ADSR_D_T_active = '1' and sKey_inc_en = '1' and sKey_dec_en = '0') then      
        vNext_idx := ('0' & sFilter_ADSR_D_T_IDX) + '1';
        if (signed(vNext_idx) <= signed(conv_std_logic_vector(MAX_FADSR_IDX, NBIT_FADSR_IDX+1))) then
          sFilter_ADSR_D_T_IDX <= vNext_idx(NBIT_FADSR_IDX-1 downto 0) after tco;
        end if;
      elsif (sFilter_ADSR_D_T_active = '1' and sKey_inc_en = '0' and sKey_dec_en = '1') then      
        vNext_idx := ('0' & sFilter_ADSR_D_T_IDX) - '1';
        if (signed(vNext_idx) >= signed(conv_std_logic_vector(MIN_FADSR_IDX, NBIT_FADSR_IDX+1))) then
          sFilter_ADSR_D_T_IDX <= vNext_idx(NBIT_FADSR_IDX-1 downto 0) after tco;
        end if;
      end if;
    end if;
  end process;

  -- set Filter ADSR Sustain
  process (sCLK, sRSTn) is
    variable vNext_lev_idx : std_logic_vector(3+1 downto 0);
  begin  -- process
    if sRSTn = '0' then                  -- asynchronous reset (active low)
      sFilter_ADSR_S_LEVEL_IDX <= conv_std_logic_vector(MAX_FADSR_LEV_IDX, 4);
      vNext_lev_idx := conv_std_logic_vector(MAX_FADSR_LEV_IDX, 4+1);      
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      if (sFilter_ADSR_S_L_active = '1' and sKey_inc_en = '1' and sKey_dec_en = '0') then            
        vNext_lev_idx := ('0' & sFilter_ADSR_S_LEVEL_IDX) + '1';
        if (signed(vNext_lev_idx) <= signed(conv_std_logic_vector(MAX_FADSR_LEV_IDX, 4+1))) then
          sFilter_ADSR_S_LEVEL_IDX <= vNext_lev_idx(3 downto 0) after tco;
        end if;
      elsif (sFilter_ADSR_S_L_active = '1' and sKey_inc_en = '0' and sKey_dec_en = '1') then                    
        vNext_lev_idx := ('0' & sFilter_ADSR_S_LEVEL_IDX) - '1';
        if (signed(vNext_lev_idx) >= signed(conv_std_logic_vector(MIN_FADSR_LEV_IDX, 4+1))) then
          sFilter_ADSR_S_LEVEL_IDX <= vNext_lev_idx(3 downto 0) after tco;
        end if;
      end if;
    end if;
  end process;

  sFilter_ADSR_S_LEVEL <= cFADSR_SUS_LEVELS(conv_integer(sFilter_ADSR_S_LEVEL_IDX));
  
  -- set Filter ADSR Release
  process (sCLK, sRSTn) is
    variable vNext_idx : std_logic_vector(NBIT_FADSR_IDX downto 0);
  begin  -- process
    if sRSTn = '0' then                  -- asynchronous reset (active low)
      sFilter_ADSR_R_T_IDX <= conv_std_logic_vector(MIN_FADSR_IDX, NBIT_FADSR_IDX);
      vNext_idx := conv_std_logic_vector(MIN_FADSR_IDX, NBIT_FADSR_IDX+1);      
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      if (sFilter_ADSR_R_T_active = '1' and sKey_inc_en = '1' and sKey_dec_en = '0') then                    
        vNext_idx := ('0' & sFilter_ADSR_R_T_IDX) + '1';
        if (signed(vNext_idx) <= signed(conv_std_logic_vector(MAX_FADSR_IDX, NBIT_FADSR_IDX+1))) then
          sFilter_ADSR_R_T_IDX <= vNext_idx(NBIT_FADSR_IDX-1 downto 0) after tco;
        end if;
      elsif (sFilter_ADSR_R_T_active = '1' and sKey_inc_en = '0' and sKey_dec_en = '1') then                            
        vNext_idx := ('0' & sFilter_ADSR_R_T_IDX) - '1';
        if (signed(vNext_idx) >= signed(conv_std_logic_vector(MIN_FADSR_IDX, NBIT_FADSR_IDX+1))) then
          sFilter_ADSR_R_T_IDX <= vNext_idx(NBIT_FADSR_IDX-1 downto 0) after tco;
        end if;
      end if;
    end if;
  end process;

  -- Filter ADSR
  fadsr : adsr
    generic map (
      NBIT_DATA => NBIT_FADSR_LEVEL,
      NBIT_IDX  => NBIT_FADSR_IDX,
      MAX_IDX   => MAX_FADSR_IDX)
    port map (
      CLK     => sCLK,
      RSTn    => sRSTn,
      VIN     => sFilter_ADSR_valid_in,
      A_T_IDX => sFilter_ADSR_A_T_IDX,
      D_T_IDX => sFilter_ADSR_D_T_IDX,
      S_LEVEL => sFilter_ADSR_S_LEVEL,
      R_T_IDX => sFilter_ADSR_R_T_IDX,
      DOUT    => sFilter_ADSR_envelope,
      VOUT    => sFilter_ADSR_valid_out);

  -- sample Filter ADSR envelope at sampling frequency (48 kHz)
  process (sCLK, sRSTn) is
  begin  -- process
    if sRSTn = '0' then                 -- asynchronous reset (active low)
      sFilter_ADSR_idx <= (others => '0');
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      if (sAdvance = '1') then
        if (sFilter_ADSR_valid_out = '1') then
          sFilter_ADSR_idx <= sFilter_ADSR_envelope;
        else
          sFilter_ADSR_idx <= (others => '0');
        end if;
      end if;
    end if;
  end process;

  -- combine potentiometer and ADSR - filter1
  process (sFC_idx1, sFilter_ADSR_idx, sFilter_ADSR_sh_amount) is
    variable tmp : std_logic_vector(12 downto 0);
  begin  -- process
    if (sFilter_ADSR_sh_amount = cFILTER_ADSR_SH_MIN) then
      tmp := (others => '0');
    else
      case conv_integer(sFilter_ADSR_sh_amount) is
        when 1 =>
          tmp := ext(sFilter_ADSR_idx, 12) & '0';
        when 2 =>
          tmp := ext(sFilter_ADSR_idx, 11) & "00";          
        when 3 =>
          tmp := ext(sFilter_ADSR_idx, 10) & "000";          
        when 4 =>
          tmp := ext(sFilter_ADSR_idx, 9)  & "0000";                    
        when 5 =>
          tmp := ext(sFilter_ADSR_idx, 8)  & "00000";                    
        when others =>
          tmp := ext(sFilter_ADSR_idx, 7)  & "000000";                              
      end case;
    end if;      
    tmp := tmp + ext(sFC_idx1, 13);
    if (tmp > cFC_IDX_MAX) then
      sFC_idx1_total <= cFC_IDX_MAX;
    else
      sFC_idx1_total <= tmp(11 downto 0);
    end if;
  end process;

  -- First II order filter
  --
  sof1 : second_order_filter
    generic map (
      DEBUG_MODE => DEBUG_MODE,
      NBIT_DATA  => 24,
      NBIT_ADC   => 12)
    port map (
      CLK    => sCLK,
      RSTn   => sRSTn,
      FC_IDX => sFC_idx1_total,
      DF_IDX => sDF_idx1,
      DIN    => sFilter1_din,
      VIN    => sAdvance,
      DOUT_L => sFilter1_dout_l,
      DOUT_H => sFilter1_dout_h,
      DOUT_B => sFilter1_dout_b);

  -- Mux to select LP, HP, BP
  process (sFilter1_type, sFilter1_dout_l, sFilter1_dout_h, sFilter1_dout_b) is
  begin  -- process
    case sFilter1_type is
      when "01" =>                      -- HP
        sFilter1_dout <= sFilter1_dout_h after tpd;
      when "10" =>                      -- BP
        sFilter1_dout <= sFilter1_dout_b after tpd;
      when others =>                    -- LP (default)
        sFilter1_dout <= sFilter1_dout_l after tpd;
    end case;
  end process;

  -- if filter 2 works in tracking mode
  -- connect ADC channel 0 to filter2 cut-off frequency index
  -- connect ADC channel 1 to filter2 damping-factor index
  -- if filter 2 works in independent mode
  -- connect ADC channel 2 to filter2 cut-off frequency index
  -- connect ADC channel 3 to filter2 damping-factor index  
  sFC_idx2 <= sADC_ch0_val after tpd when (sFilter2_type = "11") else sADC_ch2_val after tpd;
  sDF_idx2 <= sADC_ch1_val after tpd when (sFilter2_type = "11") else sADC_ch3_val after tpd;

  -- combine potentiometer and ADSR - filter2
  process (sFC_idx2, sFilter_ADSR_idx, sFilter_ADSR_sh_amount) is
    variable tmp : std_logic_vector(12 downto 0);
  begin  -- process
    if (sFilter_ADSR_sh_amount = cFILTER_ADSR_SH_MIN) then
      tmp := (others => '0');
    else
      case conv_integer(sFilter_ADSR_sh_amount) is
        when 1 =>
          tmp := ext(sFilter_ADSR_idx, 12) & '0';
        when 2 =>
          tmp := ext(sFilter_ADSR_idx, 11) & "00";          
        when 3 =>
          tmp := ext(sFilter_ADSR_idx, 10) & "000";          
        when 4 =>
          tmp := ext(sFilter_ADSR_idx, 9)  & "0000";                    
        when 5 =>
          tmp := ext(sFilter_ADSR_idx, 8)  & "00000";                    
        when others =>
          tmp := ext(sFilter_ADSR_idx, 7)  & "000000";                              
      end case;
    end if;      
    tmp := tmp + ext(sFC_idx2, 13);
    if (tmp > cFC_IDX_MAX) then
      sFC_idx2_total <= cFC_IDX_MAX;
    else
      sFC_idx2_total <= tmp(11 downto 0);
    end if;
  end process;    

  -- Second II order filter
  --  
  sof2 : second_order_filter
    generic map (
      DEBUG_MODE => DEBUG_MODE,
      NBIT_DATA  => 24,
      NBIT_ADC   => 12)
    port map (
      CLK    => sCLK,
      RSTn   => sRSTn,
      FC_IDX => sFC_idx2_total,
      DF_IDX => sDF_idx2,
      DIN    => sFilter1_dout,
      VIN    => sAdvance,
      DOUT_L => sFilter2_dout_l,
      DOUT_H => sFilter2_dout_h,
      DOUT_B => sFilter2_dout_b);

  -- Mux to select LP, HP, BP
  process (sFilter2_type, sFilter2_dout_l, sFilter2_dout_h, sFilter2_dout_b, sFilter1_type) is
  begin  -- process
    case sFilter2_type is
      when "00" =>                      -- LP
        sFilter2_dout <= sFilter2_dout_l after tpd;
      when "01" =>                      -- HP
        sFilter2_dout <= sFilter2_dout_h after tpd;
      when "10" =>                      -- BP
        sFilter2_dout <= sFilter2_dout_b after tpd;
      when others =>                    -- tracking mode
        case sFilter1_type is
          when "01" =>                      -- HP
            sFilter2_dout <= sFilter2_dout_h after tpd;
          when "10" =>                      -- BP
            sFilter2_dout <= sFilter2_dout_b after tpd;
          when others =>                    -- LP (default)
            sFilter2_dout <= sFilter2_dout_l after tpd;          
        end case;
    end case;
  end process;  

  -- Mux to select vibrato input signal
  process (sFilter1_on, sFilter2_on, sFilter1_din, sFilter1_dout, sFilter2_dout) is
  begin  -- process
    if (sFilter1_on = '0') then         -- Filter1 off
      sVibrato_din <= sFilter1_din after tpd;
    else                                -- Filter1 on
      if (sFilter2_on = '0') then       -- Filter 2 off
        sVibrato_din <= sFilter1_dout after tpd;
      else                              -- Filter2 on
        sVibrato_din <= sFilter2_dout after tpd;
      end if;
    end if;
  end process;
  
  vib_i : vibrato
    generic map (
      DEBUG_MODE    => DEBUG_MODE,
      NBIT_WIDTH    => 6,
      NBIT_PHASE    => 16,
      NBIT_FREQ_IDX => 7,
      NBIT_DATA     => 24)
    port map (
      CLK     => sCLK,
      RSTn    => sRSTn,
      DIN     => sVibrato_din,
      ENABLE  => '1',
      ADVANCE => sAdvance,
      PER_IDX => sMidi_controller_val_regs(1),  -- modulation wheel sets the modulation frequency
      WIDTH   => sMidi_controller_val_regs(7)(6 downto 1),  -- slider sets the modulation width
      DOUT    => sVibrato_dout);

  -- connect synth out to DAC
  sDAC_left <= sVibrato_dout;
  sDAC_right <= sVibrato_dout;
  
  -- DAC registers (48 kHz sampling)
  process (sCLK, sRSTn) is
  begin  -- process
    if sRSTn = '0' then                  -- asynchronous reset (active low)
      sDAC_left_reg <= (others => '0');
      sDAC_right_reg <= (others => '0');
    elsif sCLK'event and sCLK = '1' then  -- rising clock edge
      if (sAdvance = '1') then
        sDAC_left_reg <= sDAC_left;
        sDAC_right_reg <= sDAC_right;
      end if;
    end if;
  end process;  

  -----------------------------------------------------------------------------
  -- Audio driver
  -----------------------------------------------------------------------------
  DBG0: if EXCLUDE_AUDIO_MODULE = 0 generate
    
    -- ad : audio_driver
    --   port map (
    --     CLOCK_50      => sCLK,
    --     reset         => sReset,
    --     FPGA_I2C_SCLK => FPGA_I2C_SCLK,
    --     FPGA_I2C_SDAT => FPGA_I2C_SDAT,
    --     AUD_XCK       => AUD_XCK,
    --     AUD_DACLRCK   => AUD_DACLRCK,
    --     AUD_ADCLRCK   => AUD_ADCLRCK,
    --     AUD_BCLK      => AUD_BCLK,
    --     AUD_ADCDAT    => AUD_ADCDAT,
    --     AUD_DACDAT    => AUD_DACDAT,
    --     dac_left      => sDAC_left_reg,
    --     dac_right     => sDAC_right_reg,
    --     adc_left      => sADC_left,       -- unused
    --     adc_right     => sADC_right,      -- unused
    --     advance       => sAdvance);

    ad : wm8731_driver
      port map (
        CLOCK_50      => sCLK,
        RESET_n       => sRSTn,
        FPGA_I2C_SCLK => FPGA_I2C_SCLK,
        FPGA_I2C_SDAT => FPGA_I2C_SDAT,
        AUD_XCK       => AUD_XCK,
        AUD_BCLK      => AUD_BCLK,
        AUD_DACLRCK   => AUD_DACLRCK,
        AUD_ADCLRCK   => AUD_ADCLRCK,
        AUD_ADCDAT    => AUD_ADCDAT,
        AUD_DACDAT    => AUD_DACDAT,
        DAC_LEFT      => sDAC_left_reg,
        DAC_RIGHT     => sDAC_right_reg,
        ADC_LEFT      => sADC_left,  -- unused
        ADC_RIGHT     => sADC_right, -- unused
        ADVANCE       => sAdvance);

  end generate DBG0;

  DBG1: if EXCLUDE_AUDIO_MODULE /= 0 generate  

    process (sCLK, sRSTn) is
      variable cnt : integer := 0;
    begin  -- process
      if sRSTn = '0' then               -- asynchronous reset (active low)
        cnt := 0;
        sAdvance <= '0';
      elsif sCLK'event and sCLK = '1' then  -- rising clock edge
        cnt := cnt+1;
        if (cnt = c48kHZ_50MHz) then
          cnt := 0;
          sAdvance <= '1' after tpd;
        else
          sAdvance <= '0' after tpd;
        end if;
      end if;
    end process;
    
  end generate DBG1;      

  -----------------------------------------------------------------------------
  -- output peripherals
  -----------------------------------------------------------------------------

--  LEDR <= SW;
  
  dec7seg0_gain : dec7seg_hex
    port map (
      DIN  => sGain_db(3 downto 0),
      DOUT => sHEX0_gain);

  dec7seg0_bar : dec7seg_hex
    port map (
      DIN  => sBar,
      DOUT => sHEX0_bar);

  sDC_LSB <= conv_std_logic_vector(5, 4) after tpd when (sDC(0) = '1') else conv_std_logic_vector(0, 4) after tpd;
  dec7seg0_dc : dec7seg_hex
    port map (
      DIN  => sDC_LSB,
      DOUT => sHEX0_dc);

  dec7seg0_fsh : dec7seg_hex
    port map (
      DIN  => sFilter_ADSR_sh_amount,
      DOUT => sHEX0_Filter_ADSR_shamt);  

  dec7seg1_gain : dec7seg_hex
    port map (
      DIN  => sGain_db(7 downto 4),
      DOUT => sHEX1_gain);

  process (sDC) is
  begin  -- process
    if (sDC(6 downto 3) < "0011") then
      sDC_MSB <= sDC(6 downto 3) after tpd;
    elsif (sDC(6 downto 3) < "0101") then
      sDC_MSB <= sDC(6 downto 3) - ext('0' & sDC(0), 4) after tpd;
    elsif (sDC(6 downto 3) < "1000") then
      sDC_MSB <= sDC(6 downto 3) - ext('0' & '1', 4) after tpd;
    elsif (sDC(6 downto 3) < "1010") then
      sDC_MSB <= sDC(6 downto 3) - ext('0' & sDC(0), 4) - '1' after tpd;
    else
      sDC_MSB <= sDC(6 downto 3) - ext('0' & '1', 4) - '1' after tpd;
    end if;
  end process;
  
  dec7seg1_dc : dec7seg_hex
    port map (
      DIN  => sDC_MSB,
      DOUT => sHEX1_dc);  

  dec7seg_wname : dec7seg_wav
    port map (
      DIN   => sWsel,
      DOUT0 => sHEX0_wav,
      DOUT1 => sHEX1_wav,
      DOUT2 => sHEX2_wav);

  dec7seg_adsr_t_a : dec7seg_adsr_t
    port map (
      DEL_IN => sADSR_A,
      HEX0   => sHEX0_ADSR_A,
      HEX1   => sHEX1_ADSR_A,
      HEX2   => sHEX2_ADSR_A,
      HEX3   => sHEX3_ADSR_A);

  dec7seg_adsr_t_d : dec7seg_adsr_t
    port map (
      DEL_IN => sADSR_D,
      HEX0   => sHEX0_ADSR_D,
      HEX1   => sHEX1_ADSR_D,
      HEX2   => sHEX2_ADSR_D,
      HEX3   => sHEX3_ADSR_D);

  dec7seg_adsr_l_s : dec7seg_adsr_l
    port map (
      LEV_IN => sADSR_S,
      HEX0   => sHEX0_ADSR_S,
      HEX1   => sHEX1_ADSR_S,
      HEX2   => sHEX2_ADSR_S,
      HEX3   => sHEX3_ADSR_S);
  
  dec7seg_adsr_t_r : dec7seg_adsr_t
    port map (
      DEL_IN => sADSR_R,
      HEX0   => sHEX0_ADSR_R,
      HEX1   => sHEX1_ADSR_R,
      HEX2   => sHEX2_ADSR_R,
      HEX3   => sHEX3_ADSR_R);  

  dec2seg_filter_on_off : dec7seg_on_off
    port map (
      DIN => sFilter_on_off,
      DOUT0 => sHEX0_foo,
      DOUT1 => sHEX1_foo,
      DOUT2 => sHEX2_foo);

  dec2seg_filter_type : dec7seg_filt_type
    port map (
      DIN => sFilter_type,
      DOUT0 => sHEX0_ftype,
      DOUT1 => sHEX1_ftype,
      DOUT2 => sHEX2_ftype);

  dec7seg_adsr_t_fa : dec7seg_adsr_t
    port map (
      DEL_IN => sFilter_ADSR_A_T_IDX,
      HEX0   => sHEX0_Filter_ADSR_A,
      HEX1   => sHEX1_Filter_ADSR_A,
      HEX2   => sHEX2_Filter_ADSR_A,
      HEX3   => sHEX3_Filter_ADSR_A);

  dec7seg_adsr_t_fd : dec7seg_adsr_t
    port map (
      DEL_IN => sFilter_ADSR_D_T_IDX,
      HEX0   => sHEX0_Filter_ADSR_D,
      HEX1   => sHEX1_Filter_ADSR_D,
      HEX2   => sHEX2_Filter_ADSR_D,
      HEX3   => sHEX3_Filter_ADSR_D);

  dec7seg_adsr_l_fs : dec7seg_adsr_l
    port map (
      LEV_IN => sFilter_ADSR_S_LEVEL_IDX,
      HEX0   => sHEX0_Filter_ADSR_S,
      HEX1   => sHEX1_Filter_ADSR_S,
      HEX2   => sHEX2_Filter_ADSR_S,
      HEX3   => sHEX3_Filter_ADSR_S);
  
  dec7seg_adsr_t_fr : dec7seg_adsr_t
    port map (
      DEL_IN => sFilter_ADSR_R_T_IDX,
      HEX0   => sHEX0_Filter_ADSR_R,
      HEX1   => sHEX1_Filter_ADSR_R,
      HEX2   => sHEX2_Filter_ADSR_R,
      HEX3   => sHEX3_Filter_ADSR_R);  

  -- HEX5-3 mode counter
  dec7seg5_mode : dec7seg_mode
    port map (
      DIN  => sMode_cnt,
      ALT  => SW(8 downto 7),
      DOUT0 => sHEX3_mode,
      DOUT1 => sHEX4_mode,
      DOUT2 => sHEX5_mode);        
  
  -- set the HEXs
  process (sMode_cnt, sHEX0_gain, sHEX1_gain, sHEX0_wav, sHEX1_wav, sHEX2_wav, sHEX0_bar, sHEX0_dc, sHEX1_dc, sHEX3_mode, sHEX4_mode, sHEX5_mode,
           sHEX0_ADSR_A, sHEX1_ADSR_A, sHEX2_ADSR_A, sHEX3_ADSR_A, sHEX0_ADSR_D, sHEX1_ADSR_D, sHEX2_ADSR_D, sHEX3_ADSR_D,
           sHEX0_ADSR_S, sHEX1_ADSR_S, sHEX2_ADSR_S, sHEX3_ADSR_S, sHEX0_ADSR_R, sHEX1_ADSR_R, sHEX2_ADSR_R, sHEX3_ADSR_R,
           sHEX0_foo, sHEX1_foo, sHEX2_foo, sHEX0_ftype, sHEX1_ftype, sHEX2_ftype,
           sHEX0_Filter_ADSR_shamt,
           sHEX0_Filter_ADSR_A, sHEX1_Filter_ADSR_A, sHEX2_Filter_ADSR_A, sHEX3_Filter_ADSR_A, sHEX0_Filter_ADSR_D, sHEX1_Filter_ADSR_D, sHEX2_Filter_ADSR_D, sHEX3_Filter_ADSR_D,
           sHEX0_Filter_ADSR_S, sHEX1_Filter_ADSR_S, sHEX2_Filter_ADSR_S, sHEX3_Filter_ADSR_S, sHEX0_Filter_ADSR_R, sHEX1_Filter_ADSR_R, sHEX2_Filter_ADSR_R, sHEX3_Filter_ADSR_R
           ) is
  begin  -- process
    case conv_integer(sMode_cnt) is
      when MODE_IS_GAIN =>              -- Gain
        HEX0 <= sHEX0_gain after tpd;
        HEX1 <= sHEX1_gain after tpd;
        HEX2 <= (others => '1') after tpd;
        HEX3 <= sHEX3_mode after tpd;
        HEX4 <= sHEX4_mode after tpd;
        HEX5 <= sHEX5_mode after tpd;
      when MODE_IS_WAV16 | MODE_IS_WAV513 | MODE_IS_WAV8 | MODE_IS_WAV4 | MODE_IS_WAV223 | MODE_IS_WAV2 | MODE_IS_WAV135 | MODE_IS_WAV113 | MODE_IS_WAV1 =>               -- wave
        HEX0 <= sHEX0_wav after tpd;
        HEX1 <= sHEX1_wav after tpd;
        HEX2 <= sHEX2_wav after tpd;
        HEX3 <= sHEX3_mode after tpd;
        HEX4 <= sHEX4_mode after tpd;
        HEX5 <= sHEX5_mode after tpd;        
      when MODE_IS_BAR16 | MODE_IS_BAR513 | MODE_IS_BAR8 | MODE_IS_BAR4 | MODE_IS_BAR223 | MODE_IS_BAR2 | MODE_IS_BAR135 | MODE_IS_BAR113 | MODE_IS_BAR1 =>               -- bar
        HEX0 <= sHEX0_bar after tpd;
        HEX1 <= (others => '1') after tpd;
        HEX2 <= (others => '1') after tpd;
        HEX3 <= sHEX3_mode after tpd;
        HEX4 <= sHEX4_mode after tpd;
        HEX5 <= sHEX5_mode after tpd;        
      when MODE_IS_DC16 | MODE_IS_DC513 | MODE_IS_DC8 | MODE_IS_DC4 | MODE_IS_DC223 | MODE_IS_DC2 | MODE_IS_DC135 | MODE_IS_DC113 | MODE_IS_DC1 =>                        -- duty cycle
        HEX0 <= sHEX0_dc after tpd;
        HEX1 <= sHEX1_dc after tpd;
        HEX2 <= (others => '1') after tpd;
        HEX3 <= sHEX3_mode after tpd;
        HEX4 <= sHEX4_mode after tpd;
        HEX5 <= sHEX5_mode after tpd;        
      when MODE_IS_ADSR_A_T =>          -- ADSR Attack (time)
        HEX0 <= sHEX0_ADSR_A after tpd;
        HEX1 <= sHEX1_ADSR_A after tpd;
        HEX2 <= sHEX2_ADSR_A after tpd;
        HEX3 <= sHEX3_ADSR_A after tpd;
        HEX4 <= sHEX4_mode after tpd;
        HEX5 <= sHEX5_mode after tpd;        
      when MODE_IS_ADSR_D_T =>          -- ADSR Decay (time)
        HEX0 <= sHEX0_ADSR_D after tpd;
        HEX1 <= sHEX1_ADSR_D after tpd;
        HEX2 <= sHEX2_ADSR_D after tpd;
        HEX3 <= sHEX3_ADSR_D after tpd;
        HEX4 <= sHEX4_mode after tpd;
        HEX5 <= sHEX5_mode after tpd;        
      when MODE_IS_ADSR_S_L =>          -- ADSR Sustain (level)
        HEX0 <= sHEX0_ADSR_S after tpd;
        HEX1 <= sHEX1_ADSR_S after tpd;
        HEX2 <= sHEX2_ADSR_S after tpd;
        HEX3 <= sHEX3_ADSR_S after tpd;
        HEX4 <= sHEX4_mode after tpd;
        HEX5 <= sHEX5_mode after tpd;        
      when MODE_IS_ADSR_R_T =>          -- ADSR Release (time)
        HEX0 <= sHEX0_ADSR_R after tpd;
        HEX1 <= sHEX1_ADSR_R after tpd;
        HEX2 <= sHEX2_ADSR_R after tpd;
        HEX3 <= sHEX3_ADSR_R after tpd;
        HEX4 <= sHEX4_mode after tpd;
        HEX5 <= sHEX5_mode after tpd;
      when MODE_IS_F1_ON_OFF | MODE_IS_F2_ON_OFF =>  -- filter on/off
        HEX0 <= sHEX0_foo after tpd;
        HEX1 <= sHEX1_foo after tpd;
        HEX2 <= sHEX2_foo after tpd;
        HEX3 <= sHEX3_mode after tpd;
        HEX4 <= sHEX4_mode after tpd;
        HEX5 <= sHEX5_mode after tpd;        
      when MODE_IS_F1_TYPE | MODE_IS_F2_TYPE =>  -- filter type
        HEX0 <= sHEX0_ftype after tpd;
        HEX1 <= sHEX1_ftype after tpd;
        HEX2 <= sHEX2_ftype after tpd;        
        HEX3 <= sHEX3_mode after tpd;
        HEX4 <= sHEX4_mode after tpd;
        HEX5 <= sHEX5_mode after tpd;
      when MODE_IS_FADSR_AMOUNT =>       -- Filter ADSR Amount/Envelope
        HEX0 <= sHEX0_Filter_ADSR_shamt after tpd;
        HEX1 <= (others => '1') after tpd;
        HEX2 <= (others => '1') after tpd;
        HEX3 <= sHEX3_mode after tpd;
        HEX4 <= sHEX4_mode after tpd;
        HEX5 <= sHEX5_mode after tpd;                
      when MODE_IS_FADSR_A_T =>          -- Filter ADSR Attack (time)
        HEX0 <= sHEX0_Filter_ADSR_A after tpd;
        HEX1 <= sHEX1_Filter_ADSR_A after tpd;
        HEX2 <= sHEX2_Filter_ADSR_A after tpd;
        HEX3 <= sHEX3_Filter_ADSR_A after tpd;
        HEX4 <= sHEX4_mode after tpd;
        HEX5 <= sHEX5_mode after tpd;        
      when MODE_IS_FADSR_D_T =>          -- Filter ADSR Decay (time)
        HEX0 <= sHEX0_Filter_ADSR_D after tpd;
        HEX1 <= sHEX1_Filter_ADSR_D after tpd;
        HEX2 <= sHEX2_Filter_ADSR_D after tpd;
        HEX3 <= sHEX3_Filter_ADSR_D after tpd;
        HEX4 <= sHEX4_mode after tpd;
        HEX5 <= sHEX5_mode after tpd;        
      when MODE_IS_FADSR_S_L =>          -- Filter ADSR Sustain (level)
        HEX0 <= sHEX0_Filter_ADSR_S after tpd;
        HEX1 <= sHEX1_Filter_ADSR_S after tpd;
        HEX2 <= sHEX2_Filter_ADSR_S after tpd;
        HEX3 <= sHEX3_Filter_ADSR_S after tpd;
        HEX4 <= sHEX4_mode after tpd;
        HEX5 <= sHEX5_mode after tpd;        
      when MODE_IS_FADSR_R_T =>          -- Filter ADSR Release (time)
        HEX0 <= sHEX0_Filter_ADSR_R after tpd;
        HEX1 <= sHEX1_Filter_ADSR_R after tpd;
        HEX2 <= sHEX2_Filter_ADSR_R after tpd;
        HEX3 <= sHEX3_Filter_ADSR_R after tpd;
        HEX4 <= sHEX4_mode after tpd;
        HEX5 <= sHEX5_mode after tpd;        
      when others =>
        HEX0 <= (others => '1') after tpd;
        HEX1 <= (others => '1') after tpd;
        HEX2 <= (others => '1') after tpd;
        HEX3 <= (others => '1') after tpd;
        HEX4 <= (others => '1') after tpd;
        HEX5 <= (others => '1') after tpd;        
    end case;
  end process;

end architecture beh;
