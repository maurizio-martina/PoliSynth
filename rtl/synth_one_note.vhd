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
-- Title      : One note synthesizer
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : synth_one_note.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-06-11
-- Last update: 2026-07-07
-- Platform   : 
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: This module implements the one note synthesizer. It is equipped
-- with an exponential ADSR envelope generator which output is multiplied with
-- the synthesized wave. The synthesized wave is obtained by choosing how to
-- combine 9 oscillators. Each oscillator has its own programmable amplitude
-- value and programmable shape (sine, triangular, square, saw-tooth). The
-- frequency of the oscillators is fixed, except for two oscillators which can
-- be reconfigured and have detune support. With typical tone wheel notation the
-- frequency of the note corresponds to oscillator 8. Oscillator 16 is one
-- octave lower and similarly oscillators 4, 2 and 1 are one, two and three
-- octaves higher. Oscillators 16 and 4 can be configured as 16 or 8 and as 4
-- or 8, respectively and the support up to about 20% detune.
-- Oscillator 513 is one fifth above the note, 223 is one fifth
-- above oscillator 4, 135 is one third major above oscillator 2, 113 is one
-- fith above oscillator 2. Since the range of the output is highly depending
-- on the amplitude of the oscillators, each oscillator gives as an output the
-- amount of margin with respect to its full range. This module calculates the
-- minimum available margin and after adding all the contributions (if possible)
-- it applies a left shift. This preserves the relative amplitude among
-- oscillators but gives to the 10 note module a slightly higher signal level
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.prj_pkg.all;
use work.preset_pkg.all;

entity synth_one_note is
  generic (
    DEBUG_MODE : natural := 0;
    NBIT_PITCH : integer := 8;
    NBIT_ADSR_IDX : integer := 4;
    MAX_ADSR_IDX : integer := 14;
    NBIT_WAV_IN  : integer := 6;
    NBIT_WAV_OUT : integer := 10);
  port (
    CLK  : in std_logic;
    RSTn : in std_logic;
    MODE : in std_logic_vector(cMODE_NBIT-1 downto 0);    
    WBD_INIT : in std_logic;
    WSEL_CNT_INIT_CFG : in std_logic_vector(1 downto 0);
    WBAR_INIT_CFG : in bar_init_t;
    WDC_INIT_CFG : in std_logic_vector(6 downto 0);
    AINC_IN : in std_logic;
    ADEC_IN : in std_logic;
    PITCH_VAL : in std_logic_vector(NBIT_PITCH-1 downto 0);
    PER_ADX_IN : in std_logic_vector(6 downto 0);
    PER_ADX_VALID_IN : in std_logic;
    CLICK_EN_IN : in std_logic;
    ADSR_A_T_IDX : in  std_logic_vector(NBIT_ADSR_IDX-1 downto 0);
    ADSR_D_T_IDX : in  std_logic_vector(NBIT_ADSR_IDX-1 downto 0);
    ADSR_S_LEVEL : in  std_logic_vector(NBIT_WAV_IN-1 downto 0);
    ADSR_R_T_IDX : in  std_logic_vector(NBIT_ADSR_IDX-1 downto 0);
    MODE8_16n : in std_logic;
    MODE4_8n : in std_logic;    
    WSEL_ACTIVE16_IN : in std_logic;
    WBAR_ACTIVE16_IN : in std_logic;
    WDC_ACTIVE16_IN : in std_logic;
    WSEL_ACTIVE513_IN : in std_logic;
    WBAR_ACTIVE513_IN : in std_logic;
    WDC_ACTIVE513_IN : in std_logic;    
    WSEL_ACTIVE8_IN : in std_logic;
    WBAR_ACTIVE8_IN : in std_logic;
    WDC_ACTIVE8_IN : in std_logic;    
    WSEL_ACTIVE4_IN : in std_logic;
    WBAR_ACTIVE4_IN : in std_logic;
    WDC_ACTIVE4_IN : in std_logic;    
    WSEL_ACTIVE223_IN : in std_logic;
    WBAR_ACTIVE223_IN : in std_logic;
    WDC_ACTIVE223_IN : in std_logic;    
    WSEL_ACTIVE2_IN : in std_logic;
    WBAR_ACTIVE2_IN : in std_logic;
    WDC_ACTIVE2_IN : in std_logic;    
    WSEL_ACTIVE135_IN : in std_logic;
    WBAR_ACTIVE135_IN : in std_logic;
    WDC_ACTIVE135_IN : in std_logic;    
    WSEL_ACTIVE113_IN : in std_logic;
    WBAR_ACTIVE113_IN : in std_logic;
    WDC_ACTIVE113_IN : in std_logic;    
    WSEL_ACTIVE1_IN : in std_logic;
    WBAR_ACTIVE1_IN : in std_logic;
    WDC_ACTIVE1_IN : in std_logic;
    DETUNE168 : in std_logic_vector(4 downto 0);
    DETUNE48  : in std_logic_vector(4 downto 0);
    WOUT : out std_logic_vector(NBIT_WAV_OUT+4-1 downto 0);
    WOUT_MARGIN : out std_logic_vector(1 downto 0);
    BOUT : out std_logic_vector(3 downto 0);
    WSEL : out std_logic_vector(1 downto 0);
    DC : out std_logic_vector(6 downto 0) 
    );

end entity synth_one_note;

architecture beh of synth_one_note is

--  constant NBIT_IDX : integer := 4;
--  constant MAX_IDX : integer := 14;
  
  constant NBIT_FREQ_ADX : integer := 7;

  constant BAR_MN : integer := 0;
  constant cBar_mn : std_logic_vector(3 downto 0) := conv_std_logic_vector(BAR_MN, 4);
  constant BAR_MX : integer := 8;
  constant cBar_mx : std_logic_vector(3 downto 0) := conv_std_logic_vector(BAR_MX, 4);

  constant DC_MN : integer := 5;
  constant cDC_mn : std_logic_vector(6 downto 0) := conv_std_logic_vector(DC_MN, 7);
  constant DC_MX : integer := 95;
  constant cDC_mx : std_logic_vector(6 downto 0) := conv_std_logic_vector(DC_MX, 7);

  constant cNO_detune : std_logic_vector(4 downto 0) := (others => '0');

  function min9 (
    signal v0 : std_logic_vector(1 downto 0);
    signal v1 : std_logic_vector(1 downto 0);
    signal v2 : std_logic_vector(1 downto 0);
    signal v3 : std_logic_vector(1 downto 0);
    signal v4 : std_logic_vector(1 downto 0);
    signal v5 : std_logic_vector(1 downto 0);
    signal v6 : std_logic_vector(1 downto 0);
    signal v7 : std_logic_vector(1 downto 0);
    signal v8 : std_logic_vector(1 downto 0))  
    return std_logic_vector is
    variable v01 : std_logic_vector(1 downto 0);
    variable v23 : std_logic_vector(1 downto 0);
    variable v45 : std_logic_vector(1 downto 0);
    variable v67 : std_logic_vector(1 downto 0);
    variable v03 : std_logic_vector(1 downto 0);
    variable v47 : std_logic_vector(1 downto 0);
    variable v07 : std_logic_vector(1 downto 0);
    variable mn : std_logic_vector(1 downto 0);    
  begin  -- function min9
      -- l0
      if (v0 > v1) then
        v01 := v1;
      else
        v01 := v0;
      end if;
      if (v2 > v3) then
        v23 := v3;
      else
        v23 := v2;
      end if;
      if (v4 > v5) then
        v45 := v5;
      else
        v45 := v4;
      end if;      
      if (v6 > v7) then
        v67 := v7;
      else
        v67 := v6;
      end if;
      -- l1
      if (v01 > v23) then
        v03 := v23;
      else
        v03 := v01;
      end if;
      if (v45 > v67) then
        v47 := v67;
      else
        v47 := v45;
      end if;
      -- l2
      if (v03 > v47) then
        v07 := v47;
      else
        v07 := v03;
      end if;
      -- l3
      if (v07 > v8) then
        mn := v8;
      else
        mn := v07;
      end if;
    return mn;
  end function min9;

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
  
  component wav_gen is
    generic (
      DEBUG_MODE    : integer;
      NBIT_FREQ_ADX : integer;
      NBIT_PITCH    : integer;
      NBIT_WAV_IN   : integer;
      NBIT_WAV_OUT  : integer;
      NBIT_BAR      : integer);
    port (
      CLK              : in  std_logic;
      RSTn             : in  std_logic;
      PER_ADX_IN       : in  std_logic_vector(NBIT_FREQ_ADX-1 downto 0);
      PER_ADX_VALID_IN : in  std_logic;
      CLICK_EN_IN      : in  std_logic;
      BAR_IN           : in  std_logic_vector(3 downto 0);
      DC_VALUE_IN      : in  std_logic_vector(6 downto 0);
      PITCH_VAL        : in  std_logic_vector(NBIT_PITCH-1 downto 0);
      DETUNE_SEL       : in  std_logic_vector(4 downto 0);      
      WSEL             : in  std_logic_vector(1 downto 0);
      WOUT             : out std_logic_vector(NBIT_WAV_OUT-1 downto 0);
      WOUT_MARGIN      : out std_logic_vector(1 downto 0));
  end component wav_gen;

  -- signal sA_T_IDX : std_logic_vector(NBIT_IDX-1 downto 0);
  -- signal sD_T_IDX : std_logic_vector(NBIT_IDX-1 downto 0);
  -- signal sS_LEVEL : std_logic_vector(NBIT_WAV_IN-1 downto 0);
  -- signal sR_T_IDX : std_logic_vector(NBIT_IDX-1 downto 0);
  signal sADSR_value : std_logic_vector(NBIT_WAV_IN-1 downto 0);
  signal sADSR_vout  : std_logic;

  signal sPer_Adx16 : std_logic_vector(NBIT_FREQ_ADX-1 downto 0);
  signal sPer_Adx513 : std_logic_vector(NBIT_FREQ_ADX-1 downto 0);
  signal sPer_Adx8 : std_logic_vector(NBIT_FREQ_ADX-1 downto 0);
  signal sPer_Adx4 : std_logic_vector(NBIT_FREQ_ADX-1 downto 0);  
  signal sPer_Adx223 : std_logic_vector(NBIT_FREQ_ADX-1 downto 0);
  signal sPer_Adx2 : std_logic_vector(NBIT_FREQ_ADX-1 downto 0);
  signal sPer_Adx135 : std_logic_vector(NBIT_FREQ_ADX-1 downto 0);
  signal sPer_Adx113 : std_logic_vector(NBIT_FREQ_ADX-1 downto 0);
  signal sPer_Adx1 : std_logic_vector(NBIT_FREQ_ADX-1 downto 0);    

  signal sWsel_cnt16 : std_logic_vector(1 downto 0);
  signal sWsel_cnt513 : std_logic_vector(1 downto 0);
  signal sWsel_cnt8 : std_logic_vector(1 downto 0);
  signal sWsel_cnt4 : std_logic_vector(1 downto 0);
  signal sWsel_cnt223 : std_logic_vector(1 downto 0);
  signal sWsel_cnt2 : std_logic_vector(1 downto 0);
  signal sWsel_cnt135 : std_logic_vector(1 downto 0);
  signal sWsel_cnt113 : std_logic_vector(1 downto 0);
  signal sWsel_cnt1 : std_logic_vector(1 downto 0);

  signal sWbar_value16 : std_logic_vector(3 downto 0);
  signal sWbar_value513 : std_logic_vector(3 downto 0);
  signal sWbar_value8 : std_logic_vector(3 downto 0);
  signal sWbar_value4 : std_logic_vector(3 downto 0);
  signal sWbar_value223 : std_logic_vector(3 downto 0);
  signal sWbar_value2 : std_logic_vector(3 downto 0);
  signal sWbar_value135 : std_logic_vector(3 downto 0);
  signal sWbar_value113 : std_logic_vector(3 downto 0);
  signal sWbar_value1 : std_logic_vector(3 downto 0);

  signal sWdc_value16 : std_logic_vector(6 downto 0);
  signal sWdc_value513 : std_logic_vector(6 downto 0);  
  signal sWdc_value8 : std_logic_vector(6 downto 0);  
  signal sWdc_value4 : std_logic_vector(6 downto 0);
  signal sWdc_value223 : std_logic_vector(6 downto 0);
  signal sWdc_value2 : std_logic_vector(6 downto 0);
  signal sWdc_value135 : std_logic_vector(6 downto 0);
  signal sWdc_value113 : std_logic_vector(6 downto 0);
  signal sWdc_value1 : std_logic_vector(6 downto 0);
  
  signal sWave16 : std_logic_vector(NBIT_WAV_OUT-1 downto 0);
  signal sWave513 : std_logic_vector(NBIT_WAV_OUT-1 downto 0);
  signal sWave8 : std_logic_vector(NBIT_WAV_OUT-1 downto 0);
  signal sWave4 : std_logic_vector(NBIT_WAV_OUT-1 downto 0);
  signal sWave223 : std_logic_vector(NBIT_WAV_OUT-1 downto 0);
  signal sWave2 : std_logic_vector(NBIT_WAV_OUT-1 downto 0);
  signal sWave135 : std_logic_vector(NBIT_WAV_OUT-1 downto 0);
  signal sWave113 : std_logic_vector(NBIT_WAV_OUT-1 downto 0);
  signal sWave1 : std_logic_vector(NBIT_WAV_OUT-1 downto 0);

  signal sWave_out : std_logic_vector(NBIT_WAV_OUT+4-1 downto 0);
  signal sWave_out_adsr : std_logic_vector(NBIT_WAV_OUT+4-1 downto 0);    
  
  signal sWave_margin16 : std_logic_vector(1 downto 0);
  signal sWave_margin513 : std_logic_vector(1 downto 0);
  signal sWave_margin8 : std_logic_vector(1 downto 0);
  signal sWave_margin4 : std_logic_vector(1 downto 0);
  signal sWave_margin223 : std_logic_vector(1 downto 0);
  signal sWave_margin2 : std_logic_vector(1 downto 0);
  signal sWave_margin135 : std_logic_vector(1 downto 0);
  signal sWave_margin113 : std_logic_vector(1 downto 0);
  signal sWave_margin1 : std_logic_vector(1 downto 0);

  signal sWave_margin_out : std_logic_vector(1 downto 0);
    
begin  -- architecture beh

  -----------------------------------------------------------------------------
  -- ADSR
  -----------------------------------------------------------------------------
  
  adsr_i : adsr
    generic map (
      NBIT_DATA => NBIT_WAV_IN,
      NBIT_IDX  => NBIT_ADSR_IDX,
      MAX_IDX   => MAX_ADSR_IDX)
    port map (
      CLK     => CLK,
      RSTn    => RSTn,
      VIN     => PER_ADX_VALID_IN,
      A_T_IDX => ADSR_A_T_IDX,
      D_T_IDX => ADSR_D_T_IDX,
      S_LEVEL => ADSR_S_LEVEL,
      R_T_IDX => ADSR_R_T_IDX,
      DOUT    => sADSR_value,
      VOUT    => sADSR_vout);

  -----------------------------------------------------------------------------
  -- WAVE GENERATOR 8
  -----------------------------------------------------------------------------

  -- wave counter
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sWsel_cnt8 <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        sWsel_cnt8 <= WSEL_CNT_INIT_CFG after tco;
      else  
        if (WSEL_ACTIVE8_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          sWsel_cnt8 <= sWsel_cnt8 + '1' after tco;
        elsif (WSEL_ACTIVE8_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          sWsel_cnt8 <= sWsel_cnt8 - '1' after tco;
        end if;
      end if;        
    end if;
  end process;

  -- bar value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(4 downto 0);
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := '0' & cBar_mn;
      sWbar_value8 <= tmp(3 downto 0);
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := '0'& WBAR_INIT_CFG(BAR8);
        sWbar_value8 <= tmp(3 downto 0) after tco;
      else  
        if (WBAR_ACTIVE8_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := ('0' & sWbar_value8) + '1';
          if (unsigned(tmp) <= unsigned(cBar_mx)) then
            sWbar_value8 <= tmp(3 downto 0) after tco;
          end if;
        elsif (WBAR_ACTIVE8_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := ('0' & sWbar_value8) - '1';
          if (signed(tmp) >= unsigned(cBar_mn)) then
            sWbar_value8 <= tmp(3 downto 0) after tco;
          end if;
        end if;
      end if;        
    end if;
  end process;

  -- DC value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(6 downto 0);
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := conv_std_logic_vector(50, 7);
      sWdc_value8 <= tmp;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := WDC_INIT_CFG;
        sWdc_value8 <= tmp after tco;
      else  
        if (WDC_ACTIVE8_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := sWdc_value8 + conv_std_logic_vector(5, 7);
          if (unsigned(tmp) <= unsigned(cDC_mx)) then
            sWdc_value8 <= tmp after tco;
          end if;
        elsif (WDC_ACTIVE8_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := sWdc_value8 - conv_std_logic_vector(5, 7);
          if (unsigned(tmp) >= unsigned(cDC_mn)) then
            sWdc_value8 <= tmp after tco;
          end if;
        end if;
      end if;        
    end if;
  end process;

  sPer_Adx8 <= PER_ADX_IN + conv_std_logic_vector(OFF8, NBIT_FREQ_ADX) after tpd;
  
  WG8 : wav_gen
    generic map (
      DEBUG_MODE    => DEBUG_MODE,
      NBIT_FREQ_ADX => NBIT_FREQ_ADX,
      NBIT_PITCH    => NBIT_PITCH,
      NBIT_WAV_IN   => NBIT_WAV_IN,
      NBIT_WAV_OUT  => NBIT_WAV_OUT,
      NBIT_BAR      => 4)
    port map (
      CLK              => CLK,
      RSTn             => RSTn,
      PER_ADX_IN       => sPer_Adx8,
--      PER_ADX_VALID_IN => PER_ADX_VALID_IN,
      PER_ADX_VALID_IN => sADSR_vout,      
      CLICK_EN_IN      => CLICK_EN_IN,
      BAR_IN           => sWbar_value8,
      DC_VALUE_IN      => sWdc_value8,
      PITCH_VAL        => PITCH_VAL,
      DETUNE_SEL       => cNO_detune,
      WSEL             => sWsel_cnt8,
      WOUT             => sWave8,
      WOUT_MARGIN      => sWave_margin8);

  -----------------------------------------------------------------------------
  -- WAVE GENERATOR 16
  -----------------------------------------------------------------------------

  -- wave counter
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sWsel_cnt16 <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        sWsel_cnt16 <= WSEL_CNT_INIT_CFG after tco;
      else  
        if (WSEL_ACTIVE16_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          sWsel_cnt16 <= sWsel_cnt16 + '1' after tco;
        elsif (WSEL_ACTIVE16_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          sWsel_cnt16 <= sWsel_cnt16 - '1' after tco;
        end if;
      end if;        
    end if;
  end process;

  -- bar value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(4 downto 0);    
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := '0' & cBar_mn;
      sWbar_value16 <= tmp(3 downto 0);
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := '0' & WBAR_INIT_CFG(BAR16);
        sWbar_value16 <= tmp(3 downto 0) after tco;
      else  
        if (WBAR_ACTIVE16_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := ('0' & sWbar_value16) + '1';
          if (unsigned(tmp) <= unsigned(cBar_mx)) then
            sWbar_value16 <= tmp(3 downto 0) after tco;
          end if;
        elsif (WBAR_ACTIVE16_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := ('0' & sWbar_value16) - '1';
          if (signed(tmp) >= unsigned(cBar_mn)) then
            sWbar_value16 <= tmp(3 downto 0) after tco;
          end if;
        end if;
      end if;        
    end if;
  end process;

  -- DC value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(6 downto 0);    
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := conv_std_logic_vector(50, 7);
      sWdc_value16 <= tmp;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := WDC_INIT_CFG;
        sWdc_value16 <= tmp after tco;
      else  
        if (WDC_ACTIVE16_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := sWdc_value16 + conv_std_logic_vector(5, 7);
          if (unsigned(tmp) <= unsigned(cDC_mx)) then
            sWdc_value16 <= tmp after tco;
          end if;
        elsif (WDC_ACTIVE16_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := sWdc_value16 - conv_std_logic_vector(5, 7);
          if (unsigned(tmp) >= unsigned(cDC_mn)) then
            sWdc_value16 <= tmp after tco;
          end if;
        end if;
      end if;        
    end if;
  end process;  

  process (MODE8_16n, PER_ADX_IN) is
  begin  -- process
    if (MODE8_16n = '0') then
      sPer_Adx16 <= PER_ADX_IN - conv_std_logic_vector(OFF16, NBIT_FREQ_ADX) after tpd;
    else
      sPer_Adx16 <= PER_ADX_IN + conv_std_logic_vector(OFF8, NBIT_FREQ_ADX) after tpd;
    end if;
  end process;

  WG16 : wav_gen
    generic map (
      DEBUG_MODE    => DEBUG_MODE,
      NBIT_FREQ_ADX => NBIT_FREQ_ADX,
      NBIT_PITCH    => NBIT_PITCH,
      NBIT_WAV_IN   => NBIT_WAV_IN,
      NBIT_WAV_OUT  => NBIT_WAV_OUT,
      NBIT_BAR      => 4)
    port map (
      CLK              => CLK,
      RSTn             => RSTn,
      PER_ADX_IN       => sPer_Adx16,
--      PER_ADX_VALID_IN => PER_ADX_VALID_IN,
      PER_ADX_VALID_IN => sADSR_vout,            
      CLICK_EN_IN      => CLICK_EN_IN,      
      BAR_IN           => sWbar_value16,
      DC_VALUE_IN      => sWdc_value16,
      PITCH_VAL        => PITCH_VAL,
      DETUNE_SEL       => DETUNE168,      
      WSEL             => sWsel_cnt16,
      WOUT             => sWave16,
      WOUT_MARGIN      => sWave_margin16);        
  
  -----------------------------------------------------------------------------
  -- WAVE GENERATOR 5-1/3
  -----------------------------------------------------------------------------

  -- wave counter
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sWsel_cnt513 <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        sWsel_cnt513 <= WSEL_CNT_INIT_CFG after tco;
      else  
        if (WSEL_ACTIVE513_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          sWsel_cnt513 <= sWsel_cnt513 + '1' after tco;
        elsif (WSEL_ACTIVE513_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          sWsel_cnt513 <= sWsel_cnt513 - '1' after tco;
        end if;
      end if;        
    end if;
  end process;

  -- bar value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(4 downto 0);        
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := '0' & cBar_mn;
      sWbar_value513 <= tmp(3 downto 0);
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := '0' & WBAR_INIT_CFG(BAR513);
        sWbar_value513 <= tmp(3 downto 0) after tco;
      else  
        if (WBAR_ACTIVE513_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := ('0' & sWbar_value513) + '1';
          if (unsigned(tmp) <= unsigned(cBar_mx)) then
            sWbar_value513 <= tmp(3 downto 0) after tco;
          end if;
        elsif (WBAR_ACTIVE513_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := ('0' & sWbar_value513) - '1';
          if (signed(tmp) >= unsigned(cBar_mn)) then
            sWbar_value513 <= tmp(3 downto 0) after tco;
          end if;
        end if;
      end if;        
    end if;
  end process;

  -- DC value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(6 downto 0);        
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := conv_std_logic_vector(50, 7);
      sWdc_value513 <= tmp;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := WDC_INIT_CFG;
        sWdc_value513 <= tmp after tco;
      else  
        if (WDC_ACTIVE513_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := sWdc_value513 + conv_std_logic_vector(5, 7);
          if (unsigned(tmp) <= unsigned(cDC_mx)) then
            sWdc_value513 <= tmp after tco;
          end if;
        elsif (WDC_ACTIVE513_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := sWdc_value513 - conv_std_logic_vector(5, 7);
          if (unsigned(tmp) >= unsigned(cDC_mn)) then
            sWdc_value513 <= tmp after tco;
          end if;
        end if;
      end if;        
    end if;
  end process;    

  sPer_Adx513 <= PER_ADX_IN + conv_std_logic_vector(OFF513, NBIT_FREQ_ADX) after tpd;  

  WG513 : wav_gen
    generic map (
      DEBUG_MODE    => DEBUG_MODE,
      NBIT_FREQ_ADX => NBIT_FREQ_ADX,
      NBIT_PITCH    => NBIT_PITCH,
      NBIT_WAV_IN   => NBIT_WAV_IN,
      NBIT_WAV_OUT  => NBIT_WAV_OUT,
      NBIT_BAR      => 4)
    port map (
      CLK              => CLK,
      RSTn             => RSTn,
      PER_ADX_IN       => sPer_Adx513,
--      PER_ADX_VALID_IN => PER_ADX_VALID_IN,
      PER_ADX_VALID_IN => sADSR_vout,            
      CLICK_EN_IN      => CLICK_EN_IN,      
      BAR_IN           => sWbar_value513,
      DC_VALUE_IN      => sWdc_value513,
      PITCH_VAL        => PITCH_VAL,
      DETUNE_SEL       => cNO_detune,      
      WSEL             => sWsel_cnt513,
      WOUT             => sWave513,
      WOUT_MARGIN      => sWave_margin513);      

  -----------------------------------------------------------------------------
  -- WAVE GENERATOR 4
  -----------------------------------------------------------------------------

  -- wave counter
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sWsel_cnt4 <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        sWsel_cnt4 <= WSEL_CNT_INIT_CFG after tco;
      else  
        if (WSEL_ACTIVE4_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          sWsel_cnt4 <= sWsel_cnt4 + '1' after tco;
        elsif (WSEL_ACTIVE4_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          sWsel_cnt4 <= sWsel_cnt4 - '1' after tco;
        end if;
      end if;        
    end if;
  end process;

  -- bar value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(4 downto 0);            
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := '0' & cBar_mn;
      sWbar_value4 <= tmp(3 downto 0);
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := '0' & WBAR_INIT_CFG(BAR4);
        sWbar_value4 <= tmp(3 downto 0);
      else  
        if (WBAR_ACTIVE4_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := ('0' & sWbar_value4) + '1';
          if (unsigned(tmp) <= unsigned(cBar_mx)) then
            sWbar_value4 <= tmp(3 downto 0) after tco;
          end if;
        elsif (WBAR_ACTIVE4_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := ('0' & sWbar_value4) - '1';
          if (signed(tmp) >= unsigned(cBar_mn)) then
            sWbar_value4 <= tmp(3 downto 0) after tco;
          end if;
        end if;
      end if;        
    end if;
  end process;

  -- DC value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(6 downto 0);            
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := conv_std_logic_vector(50, 7);
      sWdc_value4 <= tmp;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := WDC_INIT_CFG;
        sWdc_value4 <= tmp after tco;
      else  
        if (WDC_ACTIVE4_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := sWdc_value4 + conv_std_logic_vector(5, 7);
          if (unsigned(tmp) <= unsigned(cDC_mx)) then
            sWdc_value4 <= tmp after tco;
          end if;
        elsif (WDC_ACTIVE4_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := sWdc_value4 - conv_std_logic_vector(5, 7);
          if (unsigned(tmp) >= unsigned(cDC_mn)) then
            sWdc_value4 <= tmp after tco;
          end if;
        end if;
      end if;        
    end if;
  end process;    

  process (MODE4_8n, PER_ADX_IN) is
  begin  -- process
    if (MODE4_8n = '0') then
      sPer_Adx4 <= PER_ADX_IN + conv_std_logic_vector(OFF4, NBIT_FREQ_ADX) after tpd;
    else
      sPer_Adx4 <= PER_ADX_IN + conv_std_logic_vector(OFF8, NBIT_FREQ_ADX) after tpd;
    end if;
  end process;

  WG4 : wav_gen
    generic map (
      DEBUG_MODE    => DEBUG_MODE,
      NBIT_FREQ_ADX => NBIT_FREQ_ADX,
      NBIT_PITCH    => NBIT_PITCH,
      NBIT_WAV_IN   => NBIT_WAV_IN,
      NBIT_WAV_OUT  => NBIT_WAV_OUT,
      NBIT_BAR      => 4)
    port map (
      CLK              => CLK,
      RSTn             => RSTn,
      PER_ADX_IN       => sPer_Adx4,
--      PER_ADX_VALID_IN => PER_ADX_VALID_IN,
      PER_ADX_VALID_IN => sADSR_vout,            
      CLICK_EN_IN      => CLICK_EN_IN,      
      BAR_IN           => sWbar_value4,
      DC_VALUE_IN      => sWdc_value4,
      PITCH_VAL        => PITCH_VAL,
      DETUNE_SEL       => DETUNE48,      
      WSEL             => sWsel_cnt4,
      WOUT             => sWave4,
      WOUT_MARGIN      => sWave_margin4);      

  -----------------------------------------------------------------------------
  -- WAVE GENERATOR 223
  -----------------------------------------------------------------------------

  -- wave counter
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sWsel_cnt223 <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        sWsel_cnt223 <= WSEL_CNT_INIT_CFG after tco;
      else  
        if (WSEL_ACTIVE223_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          sWsel_cnt223 <= sWsel_cnt223 + '1' after tco;
        elsif (WSEL_ACTIVE223_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          sWsel_cnt223 <= sWsel_cnt223 - '1' after tco;
        end if;      
      end if;
    end if;         
  end process;

  -- bar value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(4 downto 0);                
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := '0' & cBar_mn;
      sWbar_value223 <= tmp(3 downto 0);
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := '0' & WBAR_INIT_CFG(BAR223);
        sWbar_value223 <= tmp(3 downto 0);
      else
        if (WBAR_ACTIVE223_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := ('0'& sWbar_value223) + '1';
          if (unsigned(tmp) <= unsigned(cBar_mx)) then
            sWbar_value223 <= tmp(3 downto 0) after tco;
          end if;
        elsif (WBAR_ACTIVE223_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := ('0' & sWbar_value223) - '1';
          if (signed(tmp) >= unsigned(cBar_mn)) then
            sWbar_value223 <= tmp(3 downto 0) after tco;
          end if;
        end if;
      end if;        
    end if;
  end process;

  -- DC value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(6 downto 0);                
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := conv_std_logic_vector(50, 7);
      sWdc_value223 <= tmp;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := WDC_INIT_CFG;
        sWdc_value223 <= tmp after tco;
      else  
        if (WDC_ACTIVE223_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := sWdc_value223 + conv_std_logic_vector(5, 7);
          if (unsigned(tmp) <= unsigned(cDC_mx)) then
            sWdc_value223 <= tmp after tco;
          end if;
        elsif (WDC_ACTIVE223_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := sWdc_value223 - conv_std_logic_vector(5, 7);
          if (unsigned(tmp) >= unsigned(cDC_mn)) then
            sWdc_value223 <= tmp after tco;
          end if;
        end if;
      end if;        
    end if;
  end process;    

  sPer_Adx223 <= PER_ADX_IN + conv_std_logic_vector(OFF223, NBIT_FREQ_ADX) after tpd;

  WG223 : wav_gen
    generic map (
      DEBUG_MODE    => DEBUG_MODE,
      NBIT_FREQ_ADX => NBIT_FREQ_ADX,
      NBIT_PITCH    => NBIT_PITCH,
      NBIT_WAV_IN   => NBIT_WAV_IN,
      NBIT_WAV_OUT  => NBIT_WAV_OUT,
      NBIT_BAR      => 4)
    port map (
      CLK              => CLK,
      RSTn             => RSTn,
      PER_ADX_IN       => sPer_Adx223,
--      PER_ADX_VALID_IN => PER_ADX_VALID_IN,
      PER_ADX_VALID_IN => sADSR_vout,            
      CLICK_EN_IN      => CLICK_EN_IN,      
      BAR_IN           => sWbar_value223,
      DC_VALUE_IN      => sWdc_value223,
      PITCH_VAL        => PITCH_VAL,
      DETUNE_SEL       => cNO_detune,      
      WSEL             => sWsel_cnt223,
      WOUT             => sWave223,
      WOUT_MARGIN      => sWave_margin223);      

  -----------------------------------------------------------------------------
  -- WAVE GENERATOR 2
  -----------------------------------------------------------------------------

  -- wave counter
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sWsel_cnt2 <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        sWsel_cnt2 <= WSEL_CNT_INIT_CFG after tco;
      else  
        if (WSEL_ACTIVE2_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          sWsel_cnt2 <= sWsel_cnt2 + '1' after tco;
        elsif (WSEL_ACTIVE2_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          sWsel_cnt2 <= sWsel_cnt2 - '1' after tco;
        end if;
      end if;        
    end if;
  end process;

  -- bar value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(4 downto 0);                    
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := '0'& cBar_mn;
      sWbar_value2 <= tmp(3 downto 0);
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := '0'& WBAR_INIT_CFG(BAR2);
        sWbar_value2 <= tmp(3 downto 0) after tco;
      else  
        if (WBAR_ACTIVE2_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := ('0' & sWbar_value2) + '1';
          if (unsigned(tmp) <= unsigned(cBar_mx)) then
            sWbar_value2 <= tmp(3 downto 0) after tco;
          end if;
        elsif (WBAR_ACTIVE2_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := ('0'& sWbar_value2) - '1';
          if (signed(tmp) >= unsigned(cBar_mn)) then
            sWbar_value2 <= tmp(3 downto 0) after tco;
          end if;
        end if;
      end if;        
    end if;
  end process;

  -- DC value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(6 downto 0);                    
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := conv_std_logic_vector(50, 7);
      sWdc_value2 <= tmp;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := WDC_INIT_CFG;
        sWdc_value2 <= tmp;
      else  
        if (WDC_ACTIVE2_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := sWdc_value2 + conv_std_logic_vector(5, 7);
          if (unsigned(tmp) <= unsigned(cDC_mx)) then
            sWdc_value2 <= tmp after tco;
          end if;
        elsif (WDC_ACTIVE2_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := sWdc_value2 - conv_std_logic_vector(5, 7);
          if (unsigned(tmp) >= unsigned(cDC_mn)) then
            sWdc_value2 <= tmp after tco;
          end if;
        end if;
      end if;        
    end if;
  end process;    

  sPer_Adx2 <= PER_ADX_IN + conv_std_logic_vector(OFF2, NBIT_FREQ_ADX) after tpd;

  WG2 : wav_gen
    generic map (
      DEBUG_MODE    => DEBUG_MODE,
      NBIT_FREQ_ADX => NBIT_FREQ_ADX,
      NBIT_PITCH    => NBIT_PITCH,
      NBIT_WAV_IN   => NBIT_WAV_IN,
      NBIT_WAV_OUT  => NBIT_WAV_OUT,
      NBIT_BAR      => 4)
    port map (
      CLK              => CLK,
      RSTn             => RSTn,
      PER_ADX_IN       => sPer_Adx2,
--      PER_ADX_VALID_IN => PER_ADX_VALID_IN,
      PER_ADX_VALID_IN => sADSR_vout,            
      CLICK_EN_IN      => CLICK_EN_IN,      
      BAR_IN           => sWbar_value2,
      DC_VALUE_IN      => sWdc_value2,
      PITCH_VAL        => PITCH_VAL,
      DETUNE_SEL       => cNO_detune,      
      WSEL             => sWsel_cnt2,
      WOUT             => sWave2,
      WOUT_MARGIN      => sWave_margin2);      

  -----------------------------------------------------------------------------
  -- WAVE GENERATOR 135
  -----------------------------------------------------------------------------

  -- wave counter
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sWsel_cnt135 <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        sWsel_cnt135 <= WSEL_CNT_INIT_CFG after tco;
      else  
        if (WSEL_ACTIVE135_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          sWsel_cnt135 <= sWsel_cnt135 + '1' after tco;
        elsif (WSEL_ACTIVE135_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          sWsel_cnt135 <= sWsel_cnt135 - '1' after tco;
        end if;
      end if;        
    end if;
  end process;

  -- bar value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(4 downto 0);                        
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := '0' & cBar_mn;
      sWbar_value135 <= tmp(3 downto 0);
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := '0' & WBAR_INIT_CFG(BAR135);
        sWbar_value135 <= tmp(3 downto 0) after tco;
      else  
        if (WBAR_ACTIVE135_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := '0' & sWbar_value135 + '1';
          if (unsigned(tmp) <= unsigned(cBar_mx)) then
            sWbar_value135 <= tmp(3 downto 0) after tco;
          end if;
        elsif (WBAR_ACTIVE135_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := ('0' & sWbar_value135) - '1';
          if (signed(tmp) >= unsigned(cBar_mn)) then
            sWbar_value135 <= tmp(3 downto 0) after tco;
          end if;
        end if;
      end if;        
    end if;
  end process;

  -- DC value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(6 downto 0);                        
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := conv_std_logic_vector(50, 7);
      sWdc_value135 <= tmp;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := WDC_INIT_CFG;
        sWdc_value135 <= tmp after tco;
      else  
        if (WDC_ACTIVE135_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := sWdc_value135 + conv_std_logic_vector(5, 7);
          if (unsigned(tmp) <= unsigned(cDC_mx)) then
            sWdc_value135 <= tmp after tco;
          end if;
        elsif (WDC_ACTIVE135_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := sWdc_value135 - conv_std_logic_vector(5, 7);
          if (unsigned(tmp) >= unsigned(cDC_mn)) then
            sWdc_value135 <= tmp after tco;
          end if;
        end if;
      end if;        
    end if;
  end process;    

  sPer_Adx135 <= PER_ADX_IN + conv_std_logic_vector(OFF135, NBIT_FREQ_ADX) after tpd;

  WG135 : wav_gen
    generic map (
      DEBUG_MODE    => DEBUG_MODE,
      NBIT_FREQ_ADX => NBIT_FREQ_ADX,
      NBIT_PITCH    => NBIT_PITCH,
      NBIT_WAV_IN   => NBIT_WAV_IN,
      NBIT_WAV_OUT  => NBIT_WAV_OUT,
      NBIT_BAR      => 4)
    port map (
      CLK              => CLK,
      RSTn             => RSTn,
      PER_ADX_IN       => sPer_Adx135,
--      PER_ADX_VALID_IN => PER_ADX_VALID_IN,
      PER_ADX_VALID_IN => sADSR_vout,            
      CLICK_EN_IN      => CLICK_EN_IN,      
      BAR_IN           => sWbar_value135,
      DC_VALUE_IN      => sWdc_value135,
      PITCH_VAL        => PITCH_VAL,
      DETUNE_SEL       => cNO_detune,      
      WSEL             => sWsel_cnt135,
      WOUT             => sWave135,
      WOUT_MARGIN      => sWave_margin135);      

  -----------------------------------------------------------------------------
  -- WAVE GENERATOR 113
  -----------------------------------------------------------------------------

  -- wave counter
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sWsel_cnt113 <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        sWsel_cnt113 <= WSEL_CNT_INIT_CFG after tco;
      else  
        if (WSEL_ACTIVE113_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          sWsel_cnt113 <= sWsel_cnt113 + '1' after tco;
        elsif (WSEL_ACTIVE113_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          sWsel_cnt113 <= sWsel_cnt113 - '1' after tco;
        end if;
      end if;        
    end if;
  end process;

  -- bar value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(4 downto 0);                            
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := '0' & cBar_mn;
      sWbar_value113 <= tmp(3 downto 0);
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := '0' & WBAR_INIT_CFG(BAR113);
        sWbar_value113 <= tmp(3 downto 0) after tco;
      else  
        if (WBAR_ACTIVE113_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := ('0' & sWbar_value113) + '1';
          if (unsigned(tmp) <= unsigned(cBar_mx)) then
            sWbar_value113 <= tmp(3 downto 0) after tco;
          end if;
        elsif (WBAR_ACTIVE113_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := ('0' & sWbar_value113) - '1';
          if (signed(tmp) >= unsigned(cBar_mn)) then
            sWbar_value113 <= tmp(3 downto 0) after tco;
          end if;
        end if;
      end if;        
    end if;
  end process;

  -- DC value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(6 downto 0);                            
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := conv_std_logic_vector(50, 7);
      sWdc_value113 <= tmp;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := WDC_INIT_CFG;
        sWdc_value113 <= tmp after tco;
      else  
        if (WDC_ACTIVE113_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := sWdc_value113 + conv_std_logic_vector(5, 7);
          if (unsigned(tmp) <= unsigned(cDC_mx)) then
            sWdc_value113 <= tmp after tco;
          end if;
        elsif (WDC_ACTIVE113_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := sWdc_value113 - conv_std_logic_vector(5, 7);
          if (unsigned(tmp) >= unsigned(cDC_mn)) then
            sWdc_value113 <= tmp after tco;
          end if;
        end if;
      end if;        
    end if;
  end process;    

  sPer_Adx113 <= PER_ADX_IN + conv_std_logic_vector(OFF113, NBIT_FREQ_ADX) after tpd;

  WG113 : wav_gen
    generic map (
      DEBUG_MODE    => DEBUG_MODE,
      NBIT_FREQ_ADX => NBIT_FREQ_ADX,
      NBIT_PITCH    => NBIT_PITCH,
      NBIT_WAV_IN   => NBIT_WAV_IN,
      NBIT_WAV_OUT  => NBIT_WAV_OUT,
      NBIT_BAR      => 4)
    port map (
      CLK              => CLK,
      RSTn             => RSTn,
      PER_ADX_IN       => sPer_Adx113,
--      PER_ADX_VALID_IN => PER_ADX_VALID_IN,
      PER_ADX_VALID_IN => sADSR_vout,            
      CLICK_EN_IN      => CLICK_EN_IN,      
      BAR_IN           => sWbar_value113,
      DC_VALUE_IN      => sWdc_value113,
      PITCH_VAL        => PITCH_VAL,
      DETUNE_SEL       => cNO_detune,      
      WSEL             => sWsel_cnt113,
      WOUT             => sWave113,
      WOUT_MARGIN      => sWave_margin113);      

  -----------------------------------------------------------------------------
  -- WAVE GENERATOR 1
  -----------------------------------------------------------------------------

  -- wave counter
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sWsel_cnt1 <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        sWsel_cnt1 <= WSEL_CNT_INIT_CFG after tco;
      else        
        if (WSEL_ACTIVE1_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          sWsel_cnt1 <= sWsel_cnt1 + '1' after tco;
        elsif (WSEL_ACTIVE1_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          sWsel_cnt1 <= sWsel_cnt1 - '1' after tco;
        end if;
      end if;        
    end if;
  end process;

  -- bar value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(4 downto 0);                                
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := '0' & cBar_mn;
      sWbar_value1 <= tmp(3 downto 0);
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := '0' & WBAR_INIT_CFG(BAR1);
        sWbar_value1 <= tmp(3 downto 0) after tco;
      else  
        if (WBAR_ACTIVE1_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := ('0' & sWbar_value1) + '1';
          if (unsigned(tmp) <= unsigned(cBar_mx)) then
            sWbar_value1 <= tmp(3 downto 0) after tco;
          end if;
        elsif (WBAR_ACTIVE1_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := ('0' & sWbar_value1) - '1';
          if (signed(tmp) >= unsigned(cBar_mn)) then
            sWbar_value1 <= tmp(3 downto 0) after tco;
          end if;
        end if;          
      end if;
    end if;
  end process;

  -- DC value
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(6 downto 0);                                
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := conv_std_logic_vector(50, 7);
      sWdc_value1 <= tmp;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (WBD_INIT = '1') then
        tmp := WDC_INIT_CFG;
        sWdc_value1 <= tmp after tco;
      else  
        if (WDC_ACTIVE1_IN = '1' and AINC_IN = '1' and ADEC_IN = '0') then
          tmp := sWdc_value1 + conv_std_logic_vector(5, 7);
          if (unsigned(tmp) <= unsigned(cDC_mx)) then
            sWdc_value1 <= tmp after tco;
          end if;
        elsif (WDC_ACTIVE1_IN = '1' and AINC_IN = '0' and ADEC_IN = '1') then
          tmp := sWdc_value1 - conv_std_logic_vector(5, 7);
          if (unsigned(tmp) >= unsigned(cDC_mn)) then
            sWdc_value1 <= tmp after tco;
          end if;
        end if;
      end if;        
    end if;
  end process;    

  sPer_Adx1 <= PER_ADX_IN + conv_std_logic_vector(OFF1, NBIT_FREQ_ADX) after tpd;

  WG1 : wav_gen
    generic map (
      DEBUG_MODE    => DEBUG_MODE,
      NBIT_FREQ_ADX => NBIT_FREQ_ADX,
      NBIT_PITCH    => NBIT_PITCH,
      NBIT_WAV_IN   => NBIT_WAV_IN,
      NBIT_WAV_OUT  => NBIT_WAV_OUT,
      NBIT_BAR      => 4)
    port map (
      CLK              => CLK,
      RSTn             => RSTn,
      PER_ADX_IN       => sPer_Adx1,
--      PER_ADX_VALID_IN => PER_ADX_VALID_IN,
      PER_ADX_VALID_IN => sADSR_vout,            
      CLICK_EN_IN      => CLICK_EN_IN,      
      BAR_IN           => sWbar_value1,
      DC_VALUE_IN      => sWdc_value1,
      PITCH_VAL        => PITCH_VAL,
      DETUNE_SEL       => cNO_detune,      
      WSEL             => sWsel_cnt1,
      WOUT             => sWave1,
      WOUT_MARGIN      => sWave_margin1);      

  -----------------------------------------------------------------------------
  -- combination of the 9 waves
  -----------------------------------------------------------------------------
  sWave_out <= (sxt(sWave16, NBIT_WAV_OUT+4) + sxt(sWave513, NBIT_WAV_OUT+4)) +
               sxt(sWave8, NBIT_WAV_OUT+4) +
               (sxt(sWave4, NBIT_WAV_OUT+4) + sxt(sWave223, NBIT_WAV_OUT+4)) +
               (sxt(sWave2, NBIT_WAV_OUT+4) + sxt(sWave135, NBIT_WAV_OUT+4)) +
               (sxt(sWave113, NBIT_WAV_OUT+4) + sxt(sWave1, NBIT_WAV_OUT+4)) after tpd;

  process (sWave_out, sADSR_value) is
    variable tmp : signed(NBIT_WAV_OUT+5+NBIT_WAV_IN-1 downto 0);
  begin  -- process
    tmp := signed(sWave_out)*unsigned(sADSR_value);
    sWave_out_adsr <= std_logic_vector(tmp(NBIT_WAV_OUT+4+NBIT_WAV_IN-1 downto NBIT_WAV_IN)) after tpd;
  end process;

  sWave_margin_out <= min9(sWave_margin16,
                           sWave_margin513,
                           sWave_margin8,
                           sWave_margin4,
                           sWave_margin223,
                           sWave_margin2,
                           sWave_margin135,
                           sWave_margin113,
                           sWave_margin1) after tpd;

  process (sWave_out_adsr, sWave_margin_out) is
  begin  -- process
    case sWave_margin_out is
      when "11" =>
        WOUT <= sWave_out_adsr(NBIT_WAV_OUT+4-3-1 downto 0) & "000" after tpd;
      when "10" =>
        WOUT <= sWave_out_adsr(NBIT_WAV_OUT+4-2-1 downto 0) & "00" after tpd;        
      when "01" =>
        WOUT <= sWave_out_adsr(NBIT_WAV_OUT+4-1-1 downto 0) & '0' after tpd;        
      when others =>                    -- defaults to 0
        WOUT <= sWave_out_adsr after tpd;
    end case;
  end process;

  WOUT_MARGIN <= sWave_margin_out;

  -----------------------------------------------------------------------------
  -- output selection
  -----------------------------------------------------------------------------
  
  -- wave select
  process (MODE, sWsel_cnt16, sWsel_cnt513, sWsel_cnt8, sWsel_cnt4, sWsel_cnt223, sWsel_cnt2, sWsel_cnt135, sWsel_cnt113, sWsel_cnt1) is
  begin  -- process
    case conv_integer(MODE) is
      when MODE_IS_WAV16 =>
        WSEL <= sWsel_cnt16 after tpd;
      when MODE_IS_WAV513 =>
        WSEL <= sWsel_cnt513 after tpd;
      when MODE_IS_WAV8 =>
        WSEL <= sWsel_cnt8 after tpd;
      when MODE_IS_WAV4 =>
        WSEL <= sWsel_cnt4 after tpd;
      when MODE_IS_WAV223 =>
        WSEL <= sWsel_cnt223 after tpd;
      when MODE_IS_WAV2 =>
        WSEL <= sWsel_cnt2 after tpd;
      when MODE_IS_WAV135 =>
        WSEL <= sWsel_cnt135 after tpd;
      when MODE_IS_WAV113 =>
        WSEL <= sWsel_cnt113 after tpd;
      when MODE_IS_WAV1 =>
        WSEL <= sWsel_cnt1 after tpd;
      when others =>
        WSEL <= (others => '0') after tpd;
    end case;
  end process;

  -- bar select
  process (MODE, sWbar_value16, sWbar_value513, sWbar_value8, sWbar_value4, sWbar_value223, sWbar_value2, sWbar_value135, sWbar_value113, sWbar_value1) is
  begin  -- process
    case conv_integer(MODE) is
      when MODE_IS_BAR16 =>
        BOUT <= sWbar_value16 after tpd;
      when MODE_IS_BAR513 =>
        BOUT <= sWbar_value513 after tpd;
      when MODE_IS_BAR8 =>
        BOUT <= sWbar_value8 after tpd;
      when MODE_IS_BAR4 =>
        BOUT <= sWbar_value4 after tpd;
      when MODE_IS_BAR223 =>
        BOUT <= sWbar_value223 after tpd;
      when MODE_IS_BAR2 =>
        BOUT <= sWbar_value2 after tpd;
      when MODE_IS_BAR135 =>
        BOUT <= sWbar_value135 after tpd;
      when MODE_IS_BAR113 =>
        BOUT <= sWbar_value113 after tpd;
      when MODE_IS_BAR1 =>
        BOUT <= sWbar_value1 after tpd;
      when others =>
        BOUT <= (others => '0') after tpd;
    end case;
  end process;

  -- DC select
  process (MODE, sWdc_value16, sWdc_value513, sWdc_value8, sWdc_value4, sWdc_value223, sWdc_value2, sWdc_value135, sWdc_value113, sWdc_value1) is
  begin  -- process
    case conv_integer(MODE) is
      when MODE_IS_DC16 =>
        DC <= sWdc_value16 after tpd;
      when MODE_IS_DC513 =>
        DC <= sWdc_value513 after tpd;
      when MODE_IS_DC8 =>
        DC <= sWdc_value8 after tpd;
      when MODE_IS_DC4 =>
        DC <= sWdc_value4 after tpd;
      when MODE_IS_DC223 =>
        DC <= sWdc_value223 after tpd;
      when MODE_IS_DC2 =>
        DC <= sWdc_value2 after tpd;
      when MODE_IS_DC135 =>
        DC <= sWdc_value135 after tpd;
      when MODE_IS_DC113 =>
        DC <= sWdc_value113 after tpd;
      when MODE_IS_DC1 =>
        DC <= sWdc_value1 after tpd;
      when others =>
        DC <= (others => '0') after tpd;
    end case;
  end process;        

end architecture beh;
