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
-- Title      : 10 note synthesizer module
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : synth_module_new10.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-06-11
-- Last update: 2026-06-28
-- Platform   : Terasic DE1-SoC board
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: This module implements the 10 note synthesizer by instantiating
-- 10 note generators. It supports some preset configuration described in preset_pkg
-- and locks the corresponding parameters to ease tone wheel organ setup.
-- The outputs of the note generators are added together and then volume
-- regulation is applied.
-- Volume regulation is implemented with two separate mechanisms:
-- 1) gain (A in the user interface) allows to increase/decrease by
-- approximately 3dB the volume up to about 21 dB 
-- 2) depending on the synth configuration 21 dB might be a rather high or a
-- very low gain. To boost the gain, a second coarse mechanism is implemented via
-- switches; namely the final signal is left shifted by the shift amount imposed
-- with the switches: 0 -> (x1) no shift, 3 -> (x8) 3 shift.
-- While 1) does not introduce any distortion, 2) might increase too much the
-- amplitude, thus hard saturation is implemented. Such saturation can be
-- exploited as a distortion effect.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.prj_pkg.all;
use work.preset_pkg.all;

entity synth_module_new10 is
  generic (
    DEBUG_MODE : integer := 0;
    NBIT_PITCH : integer := 8);
  port (
    CLK  : in  std_logic;
    RSTn : in  std_logic;
    INC : in std_logic;
    DEC : in std_logic;
    PER_ADX_IN : in tEngine_note_array;
    PER_ADX_VALID_IN : in std_logic_vector(0 to cN_ENGINES-1);
    SW   : in std_logic_vector(8 downto 0);
--    SW   : in std_logic_vector(6 downto 0);    
    MODE : in std_logic_vector(cMODE_NBIT-1 downto 0);
    PITCH_VAL : in std_logic_vector(NBIT_PITCH-1 downto 0);
    DETUNE168 : in std_logic_vector(4 downto 0);
    DETUNE48  : in std_logic_vector(4 downto 0);          
    WSEL : out std_logic_vector(1 downto 0);
    BOUT : out std_logic_vector(3 downto 0);
    GOUT : out std_logic_vector(7 downto 0);
    DC   : out std_logic_vector(6 downto 0);
    ADSR_A : out std_logic_vector(3 downto 0);
    ADSR_D : out std_logic_vector(3 downto 0);
    ADSR_S : out std_logic_vector(3 downto 0);
    ADSR_R : out std_logic_vector(3 downto 0);                    
    DOUT : out std_logic_vector(23 downto 0));
end entity synth_module_new10;

architecture beh of synth_module_new10 is

  constant NBIT_FREQ_ADX : integer := 7;

  constant NBIT_ADSR_IDX : integer := 4;
  constant MIN_ADSR_IDX : integer := 0;
  constant MAX_ADSR_IDX : integer := 14;
  constant MIN_ADSR_LEV_IDX : integer := 0;
  constant MAX_ADSR_LEV_IDX : integer := 10;
  type tADSR_SUS_LEVELS is array (MIN_ADSR_LEV_IDX to MAX_ADSR_LEV_IDX) of std_logic_vector(NBIT_WAV_IN-1 downto 0);
  constant cADSR_SUS_LEVELS : tADSR_SUS_LEVELS := (conv_std_logic_vector(0, NBIT_WAV_IN), --0%                                                   
                                                   conv_std_logic_vector(6, NBIT_WAV_IN), --10%                                                   
                                                   conv_std_logic_vector(13, NBIT_WAV_IN),--20%
                                                   conv_std_logic_vector(19, NBIT_WAV_IN),--30%
                                                   conv_std_logic_vector(25, NBIT_WAV_IN),--40%
                                                   conv_std_logic_vector(32, NBIT_WAV_IN),--50%
                                                   conv_std_logic_vector(38, NBIT_WAV_IN),--60%
                                                   conv_std_logic_vector(44, NBIT_WAV_IN),--70%
                                                   conv_std_logic_vector(50, NBIT_WAV_IN),--80%
                                                   conv_std_logic_vector(57, NBIT_WAV_IN),--90%
                                                   conv_std_logic_vector(63, NBIT_WAV_IN));--100%

  constant cZERO : std_logic_vector(20 downto 0) := (others => '0');

  -----------------------------------------------------------------------------
  -- AMPLITUDE GAIN (Linear)
  -----------------------------------------------------------------------------
  -- number of bits to represent the amplitude gain: from 1 to 2^NBIT_GAIN-1
  constant NBIT_GAIN : integer := 6;
  -- maximum amplitude gain
  constant GAIN_MX : integer := 2**NBIT_GAIN-1;
  -- minimum amplitude gain
  constant GAIN_MN : integer := 1;
  -- derived constants for amplitude gain
  constant cGain_mx : std_logic_vector(NBIT_GAIN-1 downto 0) := conv_std_logic_vector(GAIN_MX, NBIT_GAIN);
  constant cGain_mn : std_logic_vector(NBIT_GAIN-1 downto 0) := conv_std_logic_vector(GAIN_MN, NBIT_GAIN);

  constant cWout_mx : std_logic_vector(23 downto 0) := (23 => '0', others => '1');
  constant cWout_mn : std_logic_vector(23 downto 0) := (23 => '1', 0 => '1', others => '0');

  component synth_one_note is
    generic (
      DEBUG_MODE   : natural;
      NBIT_PITCH   : integer;
      NBIT_ADSR_IDX : integer;
      MAX_ADSR_IDX : integer;
      NBIT_WAV_IN  : integer;
      NBIT_WAV_OUT : integer);
    port (
      CLK               : in  std_logic;
      RSTn              : in  std_logic;
      MODE              : in  std_logic_vector(cMODE_NBIT-1 downto 0);
      WBD_INIT          : in  std_logic;
      WSEL_CNT_INIT_CFG : in  std_logic_vector(1 downto 0);
      WBAR_INIT_CFG     : in  bar_init_t;
      WDC_INIT_CFG      : in  std_logic_vector(6 downto 0);
      AINC_IN           : in  std_logic;
      ADEC_IN           : in  std_logic;
      PITCH_VAL         : in  std_logic_vector(NBIT_PITCH-1 downto 0);
      PER_ADX_IN        : in  std_logic_vector(6 downto 0);
      PER_ADX_VALID_IN  : in  std_logic;
      CLICK_EN_IN       : in  std_logic;
      ADSR_A_T_IDX : in  std_logic_vector(NBIT_ADSR_IDX-1 downto 0);
      ADSR_D_T_IDX : in  std_logic_vector(NBIT_ADSR_IDX-1 downto 0);
      ADSR_S_LEVEL : in  std_logic_vector(NBIT_WAV_IN-1 downto 0);
      ADSR_R_T_IDX : in  std_logic_vector(NBIT_ADSR_IDX-1 downto 0);
      MODE8_16n : in std_logic;
      MODE4_8n : in std_logic;
      WSEL_ACTIVE16_IN  : in  std_logic;
      WBAR_ACTIVE16_IN  : in  std_logic;
      WDC_ACTIVE16_IN   : in  std_logic;
      WSEL_ACTIVE513_IN : in  std_logic;
      WBAR_ACTIVE513_IN : in  std_logic;
      WDC_ACTIVE513_IN  : in  std_logic;
      WSEL_ACTIVE8_IN   : in  std_logic;
      WBAR_ACTIVE8_IN   : in  std_logic;
      WDC_ACTIVE8_IN    : in  std_logic;
      WSEL_ACTIVE4_IN   : in  std_logic;
      WBAR_ACTIVE4_IN   : in  std_logic;
      WDC_ACTIVE4_IN    : in  std_logic;
      WSEL_ACTIVE223_IN : in  std_logic;
      WBAR_ACTIVE223_IN : in  std_logic;
      WDC_ACTIVE223_IN  : in  std_logic;
      WSEL_ACTIVE2_IN   : in  std_logic;
      WBAR_ACTIVE2_IN   : in  std_logic;
      WDC_ACTIVE2_IN    : in  std_logic;
      WSEL_ACTIVE135_IN : in  std_logic;
      WBAR_ACTIVE135_IN : in  std_logic;
      WDC_ACTIVE135_IN  : in  std_logic;
      WSEL_ACTIVE113_IN : in  std_logic;
      WBAR_ACTIVE113_IN : in  std_logic;
      WDC_ACTIVE113_IN  : in  std_logic;
      WSEL_ACTIVE1_IN   : in  std_logic;
      WBAR_ACTIVE1_IN   : in  std_logic;
      WDC_ACTIVE1_IN    : in  std_logic;
      DETUNE168         : in std_logic_vector(4 downto 0);
      DETUNE48          : in std_logic_vector(4 downto 0);      
      WOUT              : out std_logic_vector(NBIT_WAV_OUT+4-1 downto 0);
      WOUT_MARGIN       : out std_logic_vector(1 downto 0);
      BOUT              : out std_logic_vector(3 downto 0);
      WSEL              : out std_logic_vector(1 downto 0);
      DC                : out std_logic_vector(6 downto 0));
  end component synth_one_note;

  type tWsel_tot is array (0 to cN_ENGINES-1) of std_logic_vector(1 downto 0);
  type tBout_tot is array (0 to cN_ENGINES-1) of std_logic_vector(3 downto 0);
  type tDC_tot is array (0 to cN_ENGINES-1) of std_logic_vector(6 downto 0);
  signal sWsel_tot : tWsel_tot;
  signal sBout_tot : tBout_tot;
  signal sDC_tot : tDC_tot;

  signal sADSR_A_T_IDX : std_logic_vector(NBIT_ADSR_IDX-1 downto 0);
  signal sADSR_D_T_IDX : std_logic_vector(NBIT_ADSR_IDX-1 downto 0);
  signal sADSR_S_LEVEL : std_logic_vector(NBIT_WAV_IN-1 downto 0);
  signal sADSR_S_LEVEL_IDX : std_logic_vector(3 downto 0);
  signal sADSR_R_T_IDX : std_logic_vector(NBIT_ADSR_IDX-1 downto 0);                

  signal sADSR_A_active : std_logic;
  signal sADSR_D_active : std_logic;
  signal sADSR_S_active : std_logic;  
  signal sADSR_R_active : std_logic;

  signal sMode8_16n : std_logic;
  signal sMode4_8n : std_logic;
  signal sClick_enable : std_logic;  
  signal sPresets : std_logic_vector(2 downto 0);

  signal sWBD_init : std_logic;
  signal sWBD_init_set : std_logic;
  signal sWBD_init_wait : std_logic_vector(20 downto 0);
  signal sWBD_init_clear : std_logic;

  signal sWsel_cnt_init_cfg : std_logic_vector(1 downto 0);
  signal sWsel_cnt_init_cfg_reg : std_logic_vector(1 downto 0);

  signal sWbar_init_cfg : bar_init_t;
  signal sWbar_init_cfg_reg : bar_init_t;    

  signal sWdc_init_cfg : std_logic_vector(6 downto 0);
  signal sWdc_init_cfg_reg : std_logic_vector(6 downto 0);  
  
  signal sGain_active : std_logic;
  
  signal sGain : std_logic_vector(NBIT_GAIN-1 downto 0);
  signal sGain_new_up : std_logic_vector(NBIT_GAIN+1-1 downto 0);
  signal sGain_new_down : std_logic_vector(NBIT_GAIN-1 downto 0);

  signal sWsel_active16 : std_logic;
  signal sWsel_active513 : std_logic;
  signal sWsel_active8 : std_logic;
  signal sWsel_active4 : std_logic;
  signal sWsel_active223 : std_logic;
  signal sWsel_active2 : std_logic;
  signal sWsel_active135 : std_logic;
  signal sWsel_active113 : std_logic;
  signal sWsel_active1 : std_logic;    
  
  signal sWbar_active16 : std_logic;
  signal sWbar_active513 : std_logic;
  signal sWbar_active8 : std_logic;
  signal sWbar_active4 : std_logic;
  signal sWbar_active223 : std_logic;
  signal sWbar_active2 : std_logic;
  signal sWbar_active135 : std_logic;
  signal sWbar_active113 : std_logic;
  signal sWbar_active1 : std_logic;

  signal sWdc_active16 : std_logic;
  signal sWdc_active513 : std_logic;
  signal sWdc_active8 : std_logic;
  signal sWdc_active4 : std_logic;
  signal sWdc_active223 : std_logic;
  signal sWdc_active2 : std_logic;
  signal sWdc_active135 : std_logic;
  signal sWdc_active113 : std_logic;
  signal sWdc_active1 : std_logic;    

  signal sWave : tWave;
  signal sWave_margin : tMargin;
  signal sWave_tot : std_logic_vector(NBIT_WAV_OUT+4+4-1 downto 0);
  signal sWave_tot_reg : std_logic_vector(NBIT_WAV_OUT+4+4-1 downto 0);  
  
  signal sGWave_tot : signed(NBIT_WAV_OUT+4+4+NBIT_GAIN+1-1 downto 0);
  signal sShamt : std_logic_vector(2 downto 0);
  
begin  -- architecture beh

  -----------------------------------------------------------------------------
  -- SW mapping
  -----------------------------------------------------------------------------
  -- mode 16/8
  sMode8_16n <= SW(8);
  -- mode 4/8
  sMode4_8n <= sW(7);
  
  -- CLICK ENABLE
--  sClick_enable <= SW(8);
  sClick_enable <= SW(6);  

  -- SHIFT AMOUNT
  sShamt <= SW(5 downto 3);    

  -- PRESETS
  sPresets <= SW(2 downto 0);  
  
  -----------------------------------------------------------------------------
  -- PRESETS management
  -----------------------------------------------------------------------------
  -- any configuration different from all zeros is a preset: set the bar init
  sWBD_init_set <= '1' after tpd when (sPresets /= "000") else '0' after tpd;

  -- wait about 21 ms before trying to clear the WB init
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sWBD_init_wait <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sWBD_init_clear = '1') then
        sWBD_init_wait <= (others => '0') after tco;
      else  
        if ( (sWBD_init_wait = cZERO) and (sWBD_init = '1') ) then
          sWBD_init_wait <= sWBD_init_wait + '1' after tco;
        elsif (sWBD_init_wait /= cZERO) then
          sWBD_init_wait <= sWBD_init_wait + '1' after tco;  
        end if;
      end if;        
    end if;
  end process;

  sWBD_init_clear <= sWBD_init_wait(20);
  
  -- SR-FF for bar init generation
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sWBD_init <= '0';
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sWBD_init_set = '1') then
        sWBD_init <= '1' after tco;
      elsif (sWBD_init_set = '0' and sWBD_init_clear = '1') then
        sWBD_init <= '0' after tco;
      end if;
    end if;
  end process;

  -- preset configurations
  process (sPresets, sWsel_cnt_init_cfg_reg, sWbar_init_cfg_reg, sWdc_init_cfg_reg) is 
  begin  -- process
    case conv_integer(sPresets) is
      when 1 =>
        sWsel_cnt_init_cfg <= "11" after tpd;
        sWbar_init_cfg <= cBar_child_in_time_lower after tpd;
        sWdc_init_cfg <= conv_std_logic_vector(50, 7) after tpd;
      when 2 =>
        sWsel_cnt_init_cfg <= "11" after tpd;      
        sWbar_init_cfg <= cBar_child_in_time_upper after tpd;
        sWdc_init_cfg <= conv_std_logic_vector(50, 7) after tpd;        
      when 3 =>
        sWsel_cnt_init_cfg <= "11" after tpd;      
        sWbar_init_cfg <= cBar_us_and_them after tpd;
        sWdc_init_cfg <= conv_std_logic_vector(50, 7) after tpd;        
      when 4 =>
        sWsel_cnt_init_cfg <= "11" after tpd;      
        sWbar_init_cfg <= cBar_a_whiter_shade_of_pale after tpd;
        sWdc_init_cfg <= conv_std_logic_vector(50, 7) after tpd;        
      when 5 =>
        sWsel_cnt_init_cfg <= "11" after tpd;      
        sWbar_init_cfg <= cBar_reggae after tpd;
        sWdc_init_cfg <= conv_std_logic_vector(50, 7) after tpd;        
      when 6 =>
        sWsel_cnt_init_cfg <= "11" after tpd;      
        sWbar_init_cfg <= cBar_shine_on_lower after tpd;
        sWdc_init_cfg <= conv_std_logic_vector(50, 7) after tpd;        
      when 7 =>
        sWsel_cnt_init_cfg <= "11" after tpd;      
        sWbar_init_cfg <= cBar_shine_on_upper after tpd;
        sWdc_init_cfg <= conv_std_logic_vector(50, 7) after tpd;        
      when others =>
        sWsel_cnt_init_cfg <= sWsel_cnt_init_cfg_reg after tpd;     
        sWbar_init_cfg <= sWbar_init_cfg_reg after tpd;
        sWdc_init_cfg <= sWdc_init_cfg_reg after tpd;
    end case;    
  end process;

  -- register current configuration
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sWsel_cnt_init_cfg_reg <= "00";
      sWbar_init_cfg_reg <= (others => (others => '0')); 
      sWdc_init_cfg_reg <= conv_std_logic_vector(50, 7); 
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      sWsel_cnt_init_cfg_reg <= sWsel_cnt_init_cfg after tco;
      sWbar_init_cfg_reg <= sWbar_init_cfg after tco;
      sWdc_init_cfg_reg <= sWdc_init_cfg after tco;
    end if;
  end process;

  -----------------------------------------------------------------------------
  -- MODE decoding
  -----------------------------------------------------------------------------
  process (MODE) is
  begin  -- process
      sGain_active <= '0'; 
      sWsel_active16 <= '0'; 
      sWbar_active16 <= '0';
      sWdc_active16 <= '0';
      sWsel_active513 <= '0';
      sWbar_active513 <= '0';
      sWdc_active513 <= '0';      
      sWsel_active8 <= '0';
      sWbar_active8 <= '0';
      sWdc_active8 <= '0';      
      sWsel_active4 <= '0';
      sWbar_active4 <= '0';
      sWdc_active4 <= '0';      
      sWsel_active223 <= '0';
      sWbar_active223 <= '0';
      sWdc_active223 <= '0';      
      sWsel_active2 <= '0';
      sWbar_active2 <= '0';
      sWdc_active2 <= '0';      
      sWsel_active135 <= '0';
      sWbar_active135 <= '0';
      sWdc_active135 <= '0';      
      sWsel_active113 <= '0';
      sWbar_active113 <= '0';
      sWdc_active113 <= '0';      
      sWsel_active1 <= '0';
      sWbar_active1 <= '0';
      sWdc_active1 <= '0';
      sADSR_A_active <= '0';
      sADSR_D_active <= '0';
      sADSR_S_active <= '0';
      sADSR_R_active <= '0';
    case conv_integer(MODE) is
      when MODE_IS_GAIN =>                         -- gain
        sGain_active <= '1' after tpd;
      when MODE_IS_WAV16 =>                        -- wave selection
        sWsel_active16 <= '1' after tpd;
      when MODE_IS_BAR16 =>                        -- wave bar value
        sWbar_active16 <= '1' after tpd;           
      when MODE_IS_DC16 =>                         -- wave DC
        sWdc_active16 <= '1' after tpd;
      when MODE_IS_WAV513 =>                       -- wave selection
        sWsel_active513 <= '1' after tpd;
      when MODE_IS_BAR513 =>                       -- wave bar value
        sWbar_active513 <= '1' after tpd;
      when MODE_IS_DC513 =>                         -- wave DC
        sWdc_active513 <= '1' after tpd;        
      when MODE_IS_WAV8 =>                         -- wave selection
        sWsel_active8 <= '1' after tpd;
      when MODE_IS_BAR8 =>                         -- wave bar value
        sWbar_active8 <= '1' after tpd;
      when MODE_IS_DC8 =>                         -- wave DC
        sWdc_active8 <= '1' after tpd;        
      when MODE_IS_WAV4 =>                         -- wave selection
        sWsel_active4 <= '1' after tpd;
      when MODE_IS_BAR4 =>                         -- wave bar value
        sWbar_active4 <= '1' after tpd;
      when MODE_IS_DC4 =>                         -- wave DC
        sWdc_active4 <= '1' after tpd;        
      when MODE_IS_WAV223 =>                         -- wave selection
        sWsel_active223 <= '1' after tpd;
      when MODE_IS_BAR223 =>                         -- wave bar value
        sWbar_active223 <= '1' after tpd;
      when MODE_IS_DC223 =>                         -- wave DC
        sWdc_active223 <= '1' after tpd;        
      when MODE_IS_WAV2 =>                         -- wave selection
        sWsel_active2 <= '1' after tpd;
      when MODE_IS_BAR2 =>                         -- wave bar value
        sWbar_active2 <= '1' after tpd;
      when MODE_IS_DC2 =>                         -- wave DC
        sWdc_active2 <= '1' after tpd;        
      when MODE_IS_WAV135 =>                         -- wave selection
        sWsel_active135 <= '1' after tpd;
      when MODE_IS_BAR135 =>                         -- wave bar value
        sWbar_active135 <= '1' after tpd;
      when MODE_IS_DC135 =>                         -- wave DC
        sWdc_active135 <= '1' after tpd;        
      when MODE_IS_WAV113 =>                         -- wave selection
        sWsel_active113 <= '1' after tpd;
      when MODE_IS_BAR113 =>                         -- wave bar value
        sWbar_active113 <= '1' after tpd;
      when MODE_IS_DC113 =>                         -- wave DC
        sWdc_active113 <= '1' after tpd;        
      when MODE_IS_WAV1 =>                         -- wave selection
        sWsel_active1 <= '1' after tpd;
      when MODE_IS_BAR1 =>                         -- wave bar value
        sWbar_active1 <= '1' after tpd;
      when MODE_IS_DC1 =>                         -- wave DC
        sWdc_active1 <= '1' after tpd;
      when MODE_IS_ADSR_A_T =>                    -- ADSR Attack 
        sADSR_A_active <= '1' after tpd;
      when MODE_IS_ADSR_D_T =>                    -- ADSR Deacay
        sADSR_D_active <= '1' after tpd;
      when MODE_IS_ADSR_S_L =>                    -- ADSR Sustain
        sADSR_S_active <= '1' after tpd;
      when MODE_IS_ADSR_R_T =>                    -- ADSR Release
        sADSR_R_active <= '1' after tpd;
      when others =>
        sGain_active    <= '0';
        sWsel_active16  <= '0';
        sWbar_active16  <= '0';
        sWdc_active16   <= '0';
        sWsel_active513 <= '0';
        sWbar_active513 <= '0';
        sWdc_active513  <= '0';
        sWsel_active8   <= '0';
        sWbar_active8   <= '0';
        sWdc_active8    <= '0';
        sWsel_active4   <= '0';
        sWbar_active4   <= '0';
        sWdc_active4    <= '0';
        sWsel_active223 <= '0';
        sWbar_active223 <= '0';
        sWdc_active223  <= '0';
        sWsel_active2   <= '0';
        sWbar_active2   <= '0';
        sWdc_active2    <= '0';
        sWsel_active135 <= '0';
        sWbar_active135 <= '0';
        sWdc_active135  <= '0';
        sWsel_active113 <= '0';
        sWbar_active113 <= '0';
        sWdc_active113  <= '0';
        sWsel_active1   <= '0';
        sWbar_active1   <= '0';
        sWdc_active1    <= '0';
        sADSR_A_active <= '0';
        sADSR_D_active <= '0';
        sADSR_S_active <= '0';
        sADSR_R_active <= '0';        
    end case;
  end process;

  -----------------------------------------------------------------------------
  -- gain increment/decrement
  -----------------------------------------------------------------------------
  
  -- set the gain
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sGain <= cGain_mn;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sGain_active = '1' and INC = '1' and DEC = '0') then
        if (unsigned(sGain_new_up) <= unsigned(cGain_mx)) then
          sGain <= sGain_new_up(NBIT_GAIN-1 downto 0) after tco;
        end if;
      elsif (sGain_active = '1' and INC = '0' and DEC = '1') then
        if (unsigned(sGain_new_down) >= unsigned(cGain_mn)) then
          sGain <= sGain_new_down after tco;
        end if;
      end if;
    end if;
  end process;

  -- calculate the new gain (if up) as the previous gain x 3/2
  process (sGain) is
    variable tmp : std_logic_vector(NBIT_GAIN+2-1 downto 0);
  begin  -- process
    tmp := ('0' & sGain & '0') + ("00" & sGain) + sGain(0);
    sGain_new_up <= tmp(NBIT_GAIN+2-1 downto 1) after tpd;
  end process;

  -- calculate the new gain (if down) as the previous gain x 5/8
  process (sGain) is
    variable tmp : std_logic_vector(NBIT_GAIN+3-1 downto 0);
  begin  -- process
    tmp := ('0' & sGain & "00") + ("000" & sGain);
    sGain_new_down <= tmp(NBIT_GAIN+3-1 downto 3) after tpd;
  end process;

  -----------------------------------------------------------------------------
  -- Gain conversion in dB: 20*log10(gain) = 20*log10(2)*log2(gain) = 6*log2(gain)
  -- log2(gain) can be approximated with a leading one detector
  -- where the position of the leading '1' is the integer part of log2(gain)
  -- if we take into account also the following bit one obtains round(log2(gain)*2)
  -- thus we approximate 20*log10(gain) as 3*round(log2(gain)*2)
  -----------------------------------------------------------------------------

  process (sGain) is
    variable msk : std_logic_vector(NBIT_GAIN-1 downto 0);
    variable res : std_logic_vector(NBIT_GAIN-1 downto 0);
    variable val : std_logic_vector(7 downto 0);
  begin  -- process
    msk := (0 => '1', others => '0');
    val := (others => '0');
    for idx in 0 to NBIT_GAIN-1 loop
      res := sGain and msk;
      if (res /= 0) then
        val :=  conv_std_logic_vector(2*idx, 8);
        if (idx /= 0) then
          val := val + sGain(idx-1);
        end if;
      end if;
      msk := msk(NBIT_GAIN-2 downto 0) & '0';
    end loop;  -- idx
    GOUT <= val(6 downto 0) & '0' + val after tpd; 
  end process;

  -----------------------------------------------------------------------------
  -- ADSR increment/decrement
  -----------------------------------------------------------------------------
  -- set the Attack
  process (CLK, RSTn) is
    variable vNext_idx : std_logic_vector(NBIT_ADSR_IDX downto 0);
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sADSR_A_T_IDX <= conv_std_logic_vector(MIN_ADSR_IDX, NBIT_ADSR_IDX);
      vNext_idx := conv_std_logic_vector(MIN_ADSR_IDX, NBIT_ADSR_IDX+1);
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sADSR_A_active = '1' and INC = '1' and DEC = '0') then
        vNext_idx := ('0' & sADSR_A_T_IDX) + '1';
        if (signed(vNext_idx) <= signed(conv_std_logic_vector(MAX_ADSR_IDX, NBIT_ADSR_IDX+1))) then
          sADSR_A_T_IDX <= vNext_idx(NBIT_ADSR_IDX-1 downto 0) after tco;
        end if;
      elsif (sADSR_A_active = '1' and INC = '0' and DEC = '1') then
        vNext_idx := ('0' & sADSR_A_T_IDX) - '1';
        if (signed(vNext_idx) >= signed(conv_std_logic_vector(MIN_ADSR_IDX, NBIT_ADSR_IDX+1))) then
          sADSR_A_T_IDX <= vNext_idx(NBIT_ADSR_IDX-1 downto 0) after tco;
        end if;
      end if;
    end if;
  end process;

  ADSR_A <= sADSR_A_T_IDX;

  -- set the Decay
  process (CLK, RSTn) is
    variable vNext_idx : std_logic_vector(NBIT_ADSR_IDX downto 0);
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sADSR_D_T_IDX <= conv_std_logic_vector(MIN_ADSR_IDX, NBIT_ADSR_IDX);
      vNext_idx := conv_std_logic_vector(MIN_ADSR_IDX, NBIT_ADSR_IDX+1);      
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sADSR_D_active = '1' and INC = '1' and DEC = '0') then
        vNext_idx := ('0' & sADSR_D_T_IDX) + '1';
        if (signed(vNext_idx) <= signed(conv_std_logic_vector(MAX_ADSR_IDX, NBIT_ADSR_IDX+1))) then
          sADSR_D_T_IDX <= vNext_idx(NBIT_ADSR_IDX-1 downto 0) after tco;
        end if;
      elsif (sADSR_D_active = '1' and INC = '0' and DEC = '1') then
        vNext_idx := ('0' & sADSR_D_T_IDX) - '1';
        if (signed(vNext_idx) >= signed(conv_std_logic_vector(MIN_ADSR_IDX, NBIT_ADSR_IDX+1))) then
          sADSR_D_T_IDX <= vNext_idx(NBIT_ADSR_IDX-1 downto 0) after tco;
        end if;
      end if;
    end if;
  end process;

  ADSR_D <= sADSR_D_T_IDX;

  -- set the Sustain
  process (CLK, RSTn) is
    variable vNext_lev_idx : std_logic_vector(3+1 downto 0);
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sADSR_S_LEVEL_IDX <= conv_std_logic_vector(MAX_ADSR_LEV_IDX, 4);
      vNext_lev_idx := conv_std_logic_vector(MAX_ADSR_LEV_IDX, 4+1);      
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sADSR_S_active = '1' and INC = '1' and DEC = '0') then
        vNext_lev_idx := ('0' & sADSR_S_LEVEL_IDX) + '1';
        if (signed(vNext_lev_idx) <= signed(conv_std_logic_vector(MAX_ADSR_LEV_IDX, 4+1))) then
          sADSR_S_LEVEL_IDX <= vNext_lev_idx(3 downto 0) after tco;
        end if;
      elsif (sADSR_S_active = '1' and INC = '0' and DEC = '1') then
        vNext_lev_idx := ('0' & sADSR_S_LEVEL_IDX) - '1';
        if (signed(vNext_lev_idx) >= signed(conv_std_logic_vector(MIN_ADSR_LEV_IDX, 4+1))) then
          sADSR_S_LEVEL_IDX <= vNext_lev_idx(3 downto 0) after tco;
        end if;
      end if;
    end if;
  end process;

  sADSR_S_LEVEL <= cADSR_SUS_LEVELS(conv_integer(sADSR_S_LEVEL_IDX));
  ADSR_S <= sADSR_S_LEVEL_IDX;
  
  -- set the Release
  process (CLK, RSTn) is
    variable vNext_idx : std_logic_vector(NBIT_ADSR_IDX downto 0);
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sADSR_R_T_IDX <= conv_std_logic_vector(MIN_ADSR_IDX, NBIT_ADSR_IDX);
      vNext_idx := conv_std_logic_vector(MIN_ADSR_IDX, NBIT_ADSR_IDX+1);      
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sADSR_R_active = '1' and INC = '1' and DEC = '0') then
        vNext_idx := ('0' & sADSR_R_T_IDX) + '1';
        if (signed(vNext_idx) <= signed(conv_std_logic_vector(MAX_ADSR_IDX, NBIT_ADSR_IDX+1))) then
          sADSR_R_T_IDX <= vNext_idx(NBIT_ADSR_IDX-1 downto 0) after tco;
        end if;
      elsif (sADSR_R_active = '1' and INC = '0' and DEC = '1') then
        vNext_idx := ('0' & sADSR_R_T_IDX) - '1';
        if (signed(vNext_idx) >= signed(conv_std_logic_vector(MIN_ADSR_IDX, NBIT_ADSR_IDX+1))) then
          sADSR_R_T_IDX <= vNext_idx(NBIT_ADSR_IDX-1 downto 0) after tco;
        end if;
      end if;
    end if;
  end process;

  ADSR_R <= sADSR_R_T_IDX;  
  
  -----------------------------------------------------------------------------
  -- Note modules
  -----------------------------------------------------------------------------
  -- single notes
  N10: for idx in 0 to cN_ENGINES-1 generate
    SON_i : synth_one_note
      generic map (
        DEBUG_MODE   => DEBUG_MODE,
        NBIT_PITCH   => NBIT_PITCH,
        NBIT_ADSR_IDX => NBIT_ADSR_IDX,
        MAX_ADSR_IDX => MAX_ADSR_IDX,
        NBIT_WAV_IN  => NBIT_WAV_IN,
        NBIT_WAV_OUT => NBIT_WAV_OUT)
      port map (
        CLK               => CLK,
        RSTn              => RSTn,
        MODE              => MODE,
        WBD_INIT          => sWBD_init,
        WSEL_CNT_INIT_CFG => sWsel_cnt_init_cfg,
        WBAR_INIT_CFG     => sWbar_init_cfg,
        WDC_INIT_CFG      => sWdc_init_cfg,
        AINC_IN           => INC,
        ADEC_IN           => DEC,
        PITCH_VAL         => PITCH_VAL,
        PER_ADX_IN        => PER_ADX_IN(idx),
        PER_ADX_VALID_IN  => PER_ADX_VALID_IN(idx),
        CLICK_EN_IN       => sClick_enable,
        ADSR_A_T_IDX      => sADSR_A_T_IDX,
        ADSR_D_T_IDX      => sADSR_D_T_IDX,
        ADSR_S_LEVEL      => sADSR_S_LEVEL,
        ADSR_R_T_IDX      => sADSR_R_T_IDX,
        MODE8_16n         => sMode8_16n, 
        MODE4_8n          => sMode4_8n,
        WSEL_ACTIVE16_IN  => sWsel_active16,
        WBAR_ACTIVE16_IN  => sWbar_active16,
        WDC_ACTIVE16_IN   => sWdc_active16,
        WSEL_ACTIVE513_IN => sWsel_active513,
        WBAR_ACTIVE513_IN => sWbar_active513,
        WDC_ACTIVE513_IN  => sWdc_active513,
        WSEL_ACTIVE8_IN   => sWsel_active8,
        WBAR_ACTIVE8_IN   => sWbar_active8,
        WDC_ACTIVE8_IN    => sWdc_active8,
        WSEL_ACTIVE4_IN   => sWsel_active4,
        WBAR_ACTIVE4_IN   => sWbar_active4,
        WDC_ACTIVE4_IN    => sWdc_active4,
        WSEL_ACTIVE223_IN => sWsel_active223,
        WBAR_ACTIVE223_IN => sWbar_active223,
        WDC_ACTIVE223_IN  => sWdc_active223,
        WSEL_ACTIVE2_IN   => sWsel_active2,
        WBAR_ACTIVE2_IN   => sWbar_active2,
        WDC_ACTIVE2_IN    => sWdc_active2,
        WSEL_ACTIVE135_IN => sWsel_active135,
        WBAR_ACTIVE135_IN => sWbar_active135,
        WDC_ACTIVE135_IN  => sWdc_active135,
        WSEL_ACTIVE113_IN => sWsel_active113,
        WBAR_ACTIVE113_IN => sWbar_active113,
        WDC_ACTIVE113_IN  => sWdc_active113,
        WSEL_ACTIVE1_IN   => sWsel_active1,
        WBAR_ACTIVE1_IN   => sWbar_active1,
        WDC_ACTIVE1_IN    => sWdc_active1,
        DETUNE168         => DETUNE168,
        DETUNE48          => DETUNE48,
        WOUT              => sWave(idx),
        WOUT_MARGIN       => sWave_margin(idx),
        BOUT              => sBout_tot(idx),
        WSEL              => sWsel_tot(idx),
        DC                => sDC_tot(idx));
  end generate N10;

  BOUT <= sBout_tot(0);
  WSEL <= sWsel_tot(0);
  DC <= sDC_tot(0);

  process (sWave) is
    variable tmp : std_logic_vector(NBIT_WAV_OUT+4+4-1 downto 0);
  begin  -- process
    tmp := (others => '0');
    for idx in 0 to cN_ENGINES-1 loop
      tmp := tmp + sxt(sWave(idx), NBIT_WAV_OUT+4+4);
    end loop;  -- idx
    sWave_tot <= tmp after tpd;
  end process;

  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sWave_tot_reg <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      sWave_tot_reg <= sWave_tot after tco;
    end if;
  end process;

  -----------------------------------------------------------------------------
  -- wave with gain (linear)
  -- 18 x 6 bits
  -----------------------------------------------------------------------------
  sGWave_tot <= signed(sWave_tot_reg) * unsigned(sGain) after tpd;

  -----------------------------------------------------------------------------
  -- extend to 24 bits with shift amount (up to saturation)
  -----------------------------------------------------------------------------
  -- SHIFT AMOUNT
  process (CLK, RSTn) is
    variable tmp : std_logic_vector(23 downto 0);
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      tmp := (others => '0');
      DOUT <= tmp;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      case conv_integer(sShamt) is
        when 1 =>
          tmp := sxt(std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-1-1 downto 0)), 23) & '0';
          if (std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-1 downto NBIT_WAV_OUT+4+4+NBIT_GAIN-1-1)) = "01") then
            DOUT <= cWout_mx after tco;
          elsif (std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-1 downto NBIT_WAV_OUT+4+4+NBIT_GAIN-1-1)) = "10") then
            DOUT <= cWout_mn after tco;
          else
            DOUT <= tmp after tco;
          end if;
        when 2 =>
          tmp := sxt(std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-2-1 downto 0)), 22) & "00";
          if (std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-1 downto NBIT_WAV_OUT+4+4+NBIT_GAIN-2-1)) = "001") then
            DOUT <= cWout_mx after tco;
          elsif (std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-1 downto NBIT_WAV_OUT+4+4+NBIT_GAIN-2-1)) = "110") then
            DOUT <= cWout_mn after tco;
          else
            DOUT <= tmp after tco;
          end if;          
        when 3 =>
          tmp := sxt(std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-3-1 downto 0)), 21) & "000";
          if (std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-1 downto NBIT_WAV_OUT+4+4+NBIT_GAIN-3-1)) = "0001") then
            DOUT <= cWout_mx after tco;
          elsif (std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-1 downto NBIT_WAV_OUT+4+4+NBIT_GAIN-3-1)) = "1110") then
            DOUT <= cWout_mn after tco;
          else
            DOUT <= tmp after tco;
          end if;                    
        when 4 =>
          tmp := sxt(std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-4-1 downto 0)), 20) & "0000";
          if (std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-1 downto NBIT_WAV_OUT+4+4+NBIT_GAIN-4-1)) = "00001") then
            DOUT <= cWout_mx after tco;
          elsif (std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-1 downto NBIT_WAV_OUT+4+4+NBIT_GAIN-4-1)) = "11110") then
            DOUT <= cWout_mn after tco;
          else
            DOUT <= tmp after tco;
          end if;                    
        when 5 =>
          tmp := sxt(std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-5-1 downto 0)), 19) & "00000";
          if (std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-1 downto NBIT_WAV_OUT+4+4+NBIT_GAIN-5-1)) = "000001") then
            DOUT <= cWout_mx after tco;
          elsif (std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-1 downto NBIT_WAV_OUT+4+4+NBIT_GAIN-5-1)) = "111110") then
            DOUT <= cWout_mn after tco;
          else
            DOUT <= tmp after tco;
          end if;                    
        when 6 =>
          tmp := sxt(std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-6-1 downto 0)), 18) & "000000";
          if (std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-1 downto NBIT_WAV_OUT+4+4+NBIT_GAIN-6-1)) = "0000001") then
            DOUT <= cWout_mx after tco;
          elsif (std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-1 downto NBIT_WAV_OUT+4+4+NBIT_GAIN-6-1)) = "1111110") then
            DOUT <= cWout_mn after tco;
          else
            DOUT <= tmp after tco;
          end if;                    
        when 7 =>
          tmp := sxt(std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-7-1 downto 0)), 17) & "0000000";
          if (std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-1 downto NBIT_WAV_OUT+4+4+NBIT_GAIN-7-1)) = "00000001") then
            DOUT <= cWout_mx after tco;
          elsif (std_logic_vector(sGWave_tot(NBIT_WAV_OUT+4+4+NBIT_GAIN-1 downto NBIT_WAV_OUT+4+4+NBIT_GAIN-7-1)) = "11111110") then
            DOUT <= cWout_mn after tco;
          else
            DOUT <= tmp after tco;
          end if;                    
        when others =>                  -- defaults to 0
          tmp := sxt(std_logic_vector(sGWave_tot), 24);
          DOUT <= tmp after tco;
      end case;
    end if;
  end process;

end architecture beh;
 
