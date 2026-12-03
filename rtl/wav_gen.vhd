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
-- Title      : Waveform generator
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : wav_gen.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-06-11
-- Last update: 2026-07-07
-- Platform   : 
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: Simple waveform generator *not based* on the DDS approach. It
-- can generate sine, triangle, square and saw-tooth waves. For the square wave
-- default duty cycle is 50% but it can be changed in the range 5%-95%.
--
-- Basic idea: assume N is the maximum number of bits for the waveform generator. The
-- maximum number of levels is 2^N. Depending on the waveform, we can define
-- the values taken by the signal in one period, this breaks the period in
-- intervals. So the number of intervals per period (M) depends on the waveform (W)
-- and on the note period (T). 
-- Thus, we can calculate the duration of the interval Ti=T/M. Given that the
-- circuit works at fclk, each interval duration can be expressed in clock
-- periods: Ni=Ti/Tclk, where Tclk=1/fclk.
-- One can study how fine or coarse the approximation is for different waves,
-- different notes and different fclk. Given a waveform W, the corresponding M=M(W)
-- is constant for all notes, so for a given clock frequency (fclk) one can fill a ROM with the Ni values
-- for each note j, Ni(T(j),M(W),fclk). Here triangle, square and sine waves share the
-- same M and so the same Ni values, while the saw tooth wave has a different M and so
-- different Ni values. Such values are store in packages
-- (rom_freq_tri_squ_sin_pkg and rom_freq_saw_pkg) generated via
-- software by a simple C program.
-- NOTE: the detune circuit and the pitch bending generate a modified (increased/decreased) version of
-- Ni, referred to as Ni*.
--
-- Architecture: a step counter runnig at 50 MHz counts till Ni*. When the
-- counter reaches Ni* it restarts counting and it increments a wave counter that
-- directly generates triangular or saw tooth waves. The wave counter is also
-- used to address a ROM storing sine wave samples. Comparators are used to
-- obtain the square wave. A multiplierless circuit applies gain to the wave
-- depending on the bar input value: 0 -> off, 1 -> xsqrt(2), 2 -> x2, 3 ->
-- x2sqrt(2), 4 -> x4, 5 -> x4sqrt(2), 6 -> x8, 7 -> x8sqrt(2), 8 -> x16
-- Finally, depending on the gain amount, the circuit calculates a margin
-- parameter to state how many bits in the output data width are still
-- available before saturation.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.prj_pkg.all;
use work.rom_freq_tri_squ_sin_pkg.all;
use work.rom_freq_saw_pkg.all;

entity wav_gen is
  generic (
    DEBUG_MODE    : integer := 0;
    NBIT_FREQ_ADX : integer := 7;
    NBIT_PITCH    : integer := 8;    
    NBIT_WAV_IN   : integer := 6;
    NBIT_WAV_OUT  : integer := 14;
    NBIT_BAR      : integer := 4);
  port (
    CLK        : in std_logic;
    RSTn       : in std_logic;
    PER_ADX_IN : in std_logic_vector(NBIT_FREQ_ADX-1 downto 0);
    PER_ADX_VALID_IN : in std_logic;
    CLICK_EN_IN : in std_logic;
    BAR_IN      : in std_logic_vector(3 downto 0);
    DC_VALUE_IN : in std_logic_vector(6 downto 0);
    PITCH_VAL   : in std_logic_vector(NBIT_PITCH-1 downto 0);
    DETUNE_SEL  : in std_logic_vector(4 downto 0);
    WSEL        : in std_logic_vector(1 downto 0);
    WOUT        : out std_logic_vector(NBIT_WAV_OUT-1 downto 0);
    WOUT_MARGIN : out std_logic_vector(1 downto 0));    
end entity wav_gen;

architecture beh of wav_gen is

  constant MUL_STAR : integer := 0;
  constant MUL_RAGn : integer := 1;
  constant MUL_x2 : integer := 0;
  constant MUL_xSQRT2 : integer := 1;

  constant NBIT_INT_LEVEL : integer := 5;
  constant NBIT_FRAC_LEVEL : integer := 7;  
  constant NBIT_LEVEL : integer := NBIT_INT_LEVEL+NBIT_FRAC_LEVEL;
  constant SQRT2 : integer := 181; -- sqrt(2) on 3+7 bits
  constant TWO : integer := 256;        -- 2 on 3+7 bits
  constant cSqrt2 : std_logic_vector(NBIT_LEVEL-1 downto 0) := conv_std_logic_vector(SQRT2, NBIT_LEVEL);
  constant cTwo : std_logic_vector(NBIT_LEVEL-1 downto 0) := conv_std_logic_vector(TWO, NBIT_LEVEL);

  constant NBIT_FRAC_OUT : integer := NBIT_WAV_IN+NBIT_LEVEL-2-NBIT_WAV_OUT+1;  

  function my_max (
    constant N1 : integer;
    constant N2 : integer)
    return integer is
    variable R : integer;
  begin  -- function my_max
    if (N1 > N2) then
      R := N1;
    else
      R := N2;
    end if;
    return R;
  end function my_max;

  function my_min (
    constant N1 : integer;
    constant N2 : integer)
    return integer is
    variable R : integer;
  begin  -- function my_min
    if (N1 > N2) then
      R := N2;
    else
      R := N1;
    end if;
    return R;
  end function my_min;

  function local_mul (
    signal a       : std_logic_vector(NBIT_WAV_IN-1 downto 0);
    constant b       : std_logic_vector(NBIT_LEVEL-1 downto 0);
    constant MTYPE : integer;
    constant CTYPE : integer)
    return signed is
    constant zeros : std_logic_vector(NBIT_FRAC_LEVEL downto 0) := conv_std_logic_vector(0, NBIT_FRAC_LEVEL+1);
    variable res : signed(NBIT_WAV_IN+NBIT_LEVEL-1 downto 0);
    variable ax5 : std_logic_vector(NBIT_WAV_IN+3-1 downto 0);
    variable tmp : std_logic_vector(NBIT_WAV_IN+NBIT_LEVEL-1 downto 0);
  begin  -- function local_mul
    if (MTYPE = 0) then                 -- with *
      res := signed(a) * signed(b);
    else                                -- RAG-n      
      if (CTYPE = 0) then                 -- TWO
        res := signed(sxt(a,NBIT_WAV_IN+NBIT_INT_LEVEL-1)) & signed(zeros);
      else                                -- SQRT2
        ax5 := sxt(a, NBIT_WAV_IN+1) & "00" + sxt(a, NBIT_WAV_IN+3);
        tmp := (sxt(ax5, NBIT_WAV_IN+NBIT_LEVEL-5) & "00000") + sxt(ax5, NBIT_WAV_IN+NBIT_LEVEL) + (sxt(a, NBIT_WAV_IN+NBIT_LEVEL-4) & "0000");
        res := signed(tmp);
      end if;
    end if;
    return res;
  end function local_mul;
  
  constant NBIT_FREQ : integer := my_max(NBIT_INC_TRI_SQU_SIN, NBIT_INC_SAW);
  constant PER_ADX_MX : integer := my_min(FREQ_ADX_SAW_MX, FREQ_ADX_TRI_SQU_SIN_MX);
  constant PER_ADX_MN : integer := my_max(FREQ_ADX_SAW_MN, FREQ_ADX_TRI_SQU_SIN_MN);
  constant cPer_adx_mx : std_logic_vector(NBIT_FREQ_ADX-1 downto 0) := conv_std_logic_vector(PER_ADX_MX, NBIT_FREQ_ADX);
  constant cPer_adx_mn : std_logic_vector(NBIT_FREQ_ADX-1 downto 0) := conv_std_logic_vector(PER_ADX_MN, NBIT_FREQ_ADX);

  constant WAVE_MX : integer := 2**(NBIT_WAV_IN-1)-1;
  constant WAVE_MN : integer := -(2**(NBIT_WAV_IN-1)-1);
  -- maximum value of the triangular wave
  constant cWave_mx : std_logic_vector(NBIT_WAV_IN-1 downto 0) := conv_std_logic_vector(WAVE_MX, NBIT_WAV_IN);
  -- minimum value of the triangular wave
  constant cWave_mn : std_logic_vector(NBIT_WAV_IN-1 downto 0) := conv_std_logic_vector(WAVE_MN, NBIT_WAV_IN);

  constant DC_NUM : integer := 9;
  type tDC_OFF is array (1 to DC_NUM) of integer;
  constant cDC_OFF : tDC_OFF := (6*1, 6*2, 6*3, 6*4, 6*5, 6*6, 6*7, 6*8, 6*9);
  
  component mem_rom is
    generic (
      DATA_WIDTH : natural;
      ADDR_WIDTH : natural;
      DEBUG      : natural;
      ROM_TYPE   : natural);
    port (
      RSTn     : in  std_logic;
      CLK      : in  std_logic;
      EN       : in  std_logic;
      ADDR     : in  std_logic_vector((ADDR_WIDTH-1) downto 0);
      DATA_OUT : out std_logic_vector((DATA_WIDTH -1) downto 0));
  end component mem_rom;

  component detune_module is
    generic (
      NBIT : integer);
    port (
      CLK  : in  std_logic;
      RSTn : in  std_logic;
      SEL  : in  std_logic_vector(4 downto 0);
      VIN  : in  std_logic;
      DIN  : in  std_logic_vector(NBIT-1 downto 0);
      DOUT : out std_logic_vector(NBIT-1 downto 0);
      VOUT : out std_logic);
  end component detune_module;

  signal sPer_adx_in_range : std_logic;

  signal sDC_off_h : std_logic_vector(NBIT_WAV_IN downto 0); -- in [0, 61]
  signal sDC_off_l : std_logic_vector(NBIT_WAV_IN downto 0); -- in [0, 61]
  
  signal sStep_cnt_thr_tri_squ_sin : std_logic_vector(NBIT_FREQ-1 downto 0);
  signal sStep_cnt_thr_saw : std_logic_vector(NBIT_FREQ-1 downto 0);  
  
  signal sStep_cnt_thr : std_logic_vector(NBIT_FREQ-1 downto 0);
  signal sStep_cnt_thr_pitch : std_logic_vector(NBIT_FREQ-1 downto 0);    
  signal sStep_cnt_thr_detune : std_logic_vector(NBIT_FREQ-1 downto 0);  
  signal sStep_cnt : std_logic_vector(NBIT_FREQ-1 downto 0);
  signal sStep_cnt_tc : std_logic;

  signal sNote_enable : std_logic;
  signal sWave_enable : std_logic;  
  signal sClick_enable : std_logic;

  signal sWave_cnt_tri : std_logic_vector(NBIT_WAV_IN-1 downto 0);
  signal sWave_cnt_tri_is_min : std_logic;
  signal sWave_cnt_tri_is_max : std_logic;
  signal sWave_squ_thr_up : std_logic_vector(NBIT_WAV_IN downto 0);
  signal sWave_squ_thr_down : std_logic_vector(NBIT_WAV_IN downto 0);    
  signal sWave_cnt_tri_is_squ_thr_up : std_logic;
  signal sWave_cnt_tri_is_squ_thr_down : std_logic;  
  signal sWave_cnt_tri_down_up_n : std_logic;

  signal sWave_cnt_neg : std_logic;

  signal sMem_rom_ampl_sin_adx : std_logic_vector(NBIT_WAV_IN-1 downto 0);
  signal sMem_rom_ampl_sin_val : std_logic_vector(NBIT_WAV_IN-1 downto 0);  
  signal sMem_rom_ampl_sin_val_is_neg : std_logic;
  
  signal sWave_tri : std_logic_vector(NBIT_WAV_IN-1 downto 0);
  signal sWave_squ : std_logic_vector(NBIT_WAV_IN-1 downto 0);  
  signal sWave_saw : std_logic_vector(NBIT_WAV_IN-1 downto 0);
  signal sWave_sin : std_logic_vector(NBIT_WAV_IN-1 downto 0);

  signal sWave_squ_sel : std_logic;
  
  signal sWave : std_logic_vector(NBIT_WAV_IN-1 downto 0);

begin  -- architecture beh

  -----------------------------------------------------------------------------
  -- DC decoder
  -----------------------------------------------------------------------------
  -- DC decoder
  process (DC_VALUE_IN) is
  begin  -- process
    -- defaults to 50%
    sDC_off_h <= (others => '0') after tpd;
    sDC_off_l <= (others => '0') after tpd;    
    case conv_integer(DC_VALUE_IN) is
      when 5 =>
        sDC_off_l <= conv_std_logic_vector(cDC_OFF(9), NBIT_WAV_IN+1) after tpd;
      when 10 =>
        sDC_off_l <= conv_std_logic_vector(cDC_OFF(8), NBIT_WAV_IN+1) after tpd;     
      when 15 =>
        sDC_off_l <= conv_std_logic_vector(cDC_OFF(7), NBIT_WAV_IN+1) after tpd;     
      when 20 =>
        sDC_off_l <= conv_std_logic_vector(cDC_OFF(6), NBIT_WAV_IN+1) after tpd;
      when 25 =>
        sDC_off_l <= conv_std_logic_vector(cDC_OFF(5), NBIT_WAV_IN+1) after tpd;
      when 30 =>
        sDC_off_l <= conv_std_logic_vector(cDC_OFF(4), NBIT_WAV_IN+1) after tpd;     
      when 35 =>
        sDC_off_l <= conv_std_logic_vector(cDC_OFF(3), NBIT_WAV_IN+1) after tpd;
      when 40 =>
        sDC_off_l <= conv_std_logic_vector(cDC_OFF(2), NBIT_WAV_IN+1) after tpd;     
      when 45 =>
        sDC_off_l <= conv_std_logic_vector(cDC_OFF(1), NBIT_WAV_IN+1) after tpd;
      when 55 =>
        sDC_off_h <= conv_std_logic_vector(cDC_OFF(1), NBIT_WAV_IN+1) after tpd;
      when 60 =>
        sDC_off_h <= conv_std_logic_vector(cDC_OFF(2), NBIT_WAV_IN+1) after tpd;
      when 65 =>
        sDC_off_h <= conv_std_logic_vector(cDC_OFF(3), NBIT_WAV_IN+1) after tpd;
      when 70 =>
        sDC_off_h <= conv_std_logic_vector(cDC_OFF(4), NBIT_WAV_IN+1) after tpd;
      when 75 =>
        sDC_off_h <= conv_std_logic_vector(cDC_OFF(5), NBIT_WAV_IN+1) after tpd;
      when 80 =>
        sDC_off_h <= conv_std_logic_vector(cDC_OFF(6), NBIT_WAV_IN+1) after tpd;
      when 85 =>
        sDC_off_h <= conv_std_logic_vector(cDC_OFF(7), NBIT_WAV_IN+1) after tpd;
      when 90 =>
        sDC_off_h <= conv_std_logic_vector(cDC_OFF(8), NBIT_WAV_IN+1) after tpd;
      when 95 =>
        sDC_off_h <= conv_std_logic_vector(cDC_OFF(9), NBIT_WAV_IN+1) after tpd;
      when others =>
        sDC_off_h <= (others => '0') after tpd;
        sDC_off_l <= (others => '0') after tpd;            
    end case;
  end process;  

  -----------------------------------------------------------------------------
  -- Step selection from ROMs
  -----------------------------------------------------------------------------  

  mem_rom_freq_tri_squ_sin : mem_rom
    generic map (
      DATA_WIDTH => NBIT_FREQ,
      ADDR_WIDTH => NBIT_FREQ_ADX,
      DEBUG      => DEBUG_MODE,
      ROM_TYPE   => ROM_IS_FREQ_TRI_SQU_SIN)
    port map (
      RSTn     => RSTn,
      CLK      => CLK,
      EN       => PER_ADX_VALID_IN,
      ADDR     => PER_ADX_IN,
      DATA_OUT => sStep_cnt_thr_tri_squ_sin);

  mem_rom_freq_saw : mem_rom
    generic map (
      DATA_WIDTH => NBIT_FREQ,
      ADDR_WIDTH => NBIT_FREQ_ADX,
      DEBUG      => DEBUG_MODE,
      ROM_TYPE   => ROM_IS_FREQ_SAW)
    port map (
      RSTn     => RSTn, 
      CLK      => CLK,
      EN       => PER_ADX_VALID_IN,
      ADDR     => PER_ADX_IN,
      DATA_OUT => sStep_cnt_thr_saw);  

  sStep_cnt_thr <= sStep_cnt_thr_saw after tpd when (WSEL = "10") else sStep_cnt_thr_tri_squ_sin after tpd;

  -- apply pitch change to the threshold
  process (sStep_cnt_thr, PITCH_VAL) is
    variable tmp : std_logic_vector(NBIT_FREQ+NBIT_PITCH-1 downto 0);
  begin  -- process
    -- about 16 x 8 bit
    tmp := unsigned(sStep_cnt_thr)*unsigned(PITCH_VAL);
    sStep_cnt_thr_pitch <= tmp(NBIT_FREQ+NBIT_PITCH-2 downto NBIT_PITCH-1) after tpd;
  end process;

  dm : detune_module
    generic map (
      NBIT => NBIT_FREQ)
    port map (
      CLK  => CLK,
      RSTn => RSTn,
      SEL  => DETUNE_SEL,
      VIN  => sStep_cnt_tc,
      DIN  => sStep_cnt_thr_pitch,
      DOUT => sStep_cnt_thr_detune,
      VOUT => open);  

  -- verify address range
  sPer_adx_in_range <= '1' after tpd when ((PER_ADX_IN >= cPer_adx_mn) and (PER_ADX_IN <= cPer_adx_mx)) else '0' after tpd;
  
  -- input registers
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sNote_enable <= '0';
      sWave_enable <= '0';
      sClick_enable <= '0';
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      sNote_enable <= PER_ADX_VALID_IN and sPer_adx_in_range after tco;
      sWave_enable <= sNote_enable after tco;
      sClick_enable <= CLICK_EN_IN after tco;
    end if;
  end process;  
  
  -----------------------------------------------------------------------------
  -- Wave generator
  -----------------------------------------------------------------------------

  -- step counter
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sStep_cnt <= (others => '0') after tco;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sNote_enable = '0' and sClick_enable = '0') then
        sStep_cnt <= (others => '0') after tco;
      else
        if (sStep_cnt_tc = '1') then
          sStep_cnt <= (others => '0') after tco;
        else
          sStep_cnt <= sStep_cnt + '1' after tco;  
        end if;
      end if;
    end if;
  end process;

  -- step counter terminal count (one less than the threshold)
  sStep_cnt_tc <= '1' after tpd when (unsigned(sStep_cnt) >= unsigned(sStep_cnt_thr_detune - '1')) else '0' after tpd;

  -- triangular/sawtooth wave counter
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sWave_cnt_tri <= (others => '0') after tco;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sClick_enable = '0' and sNote_enable = '0') then
        sWave_cnt_tri <= (others => '0') after tco;
      else
        if (sStep_cnt_tc = '1') then
          if (sWave_cnt_tri_down_up_n = '0') then
            if (sWave_cnt_neg = '1') then
              sWave_cnt_tri <= not(sWave_cnt_tri) + '1' after tco;
            else
              sWave_cnt_tri <= sWave_cnt_tri + '1' after tco;              
            end if;
          else
            sWave_cnt_tri <= sWave_cnt_tri - '1' after tco;  
          end if;
        end if;
      end if;
    end if;
  end process;

  -- square wave threshold up (to regulate min to 50% D.C.)
  sWave_squ_thr_up <= sxt(cWave_mx, NBIT_WAV_IN+1) - sDC_off_h - '1' after tpd;
  -- square wave threshold down (to regulate 50% to max D.C.)
  sWave_squ_thr_down <= sxt(cWave_mn, NBIT_WAV_IN+1) + sDC_off_l + '1' after tpd;

  -- triangular/sawtooth wave counter reached maximum
  sWave_cnt_tri_is_max <= '1' after tpd when (sWave_cnt_tri = cWave_mx) else '0' after tpd;
  -- triangular/sawtooth wave counter reached square wave threshold up
  sWave_cnt_tri_is_squ_thr_up <= '1' after tpd when (sWave_cnt_tri = sWave_squ_thr_up(NBIT_WAV_IN-1 downto 0)) else '0' after tpd;

  -- triangular/sawtooth wave counter reached minimum
  sWave_cnt_tri_is_min <= '1' after tpd when (sWave_cnt_tri = cWave_mn) else '0' after tpd;
  -- triangular/sawtooth wave counter reached square wave threshold down  
  sWave_cnt_tri_is_squ_thr_down <= '1' after tpd when (sWave_cnt_tri = sWave_squ_thr_down(NBIT_WAV_IN-1 downto 0)) else '0' after tpd;  

  -- generate neg signal for sawtooth wave generation
  sWave_cnt_neg <= sWave_cnt_tri_is_max after tpd when (WSEL = "10") else '0' after tpd;  

  -- up/down SR-FF
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sWave_cnt_tri_down_up_n <= '0' after tco;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sWave_cnt_tri_is_max = '1' and sWave_cnt_tri_is_min = '0') then
        if (WSEL = "10") then
          sWave_cnt_tri_down_up_n <= '0' after tco;          
        else
          sWave_cnt_tri_down_up_n <= '1' after tco;          
        end if;
      elsif (sWave_cnt_tri_is_max = '0' and sWave_cnt_tri_is_min = '1') then
        sWave_cnt_tri_down_up_n <= '0' after tco;  
      end if;
    end if;
  end process;

  -- square wave selection SR-FF
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sWave_squ_sel <= '0' after tco;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sStep_cnt_tc = '1' and sWave_cnt_tri_down_up_n = '0' and sWave_cnt_tri_is_squ_thr_up = '1') then      
        sWave_squ_sel <= '1' after tco;
      elsif (sStep_cnt_tc = '1' and sWave_cnt_tri_down_up_n = '1' and sWave_cnt_tri_is_squ_thr_down = '1') then        
        sWave_squ_sel <= '0' after tco;  
      end if;
    end if;
  end process;

  -- wave register
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sWave_tri <= (others => '0') after tco;
      sWave_saw <= (others => '0') after tco;
      sWave_squ <= (others => '0') after tco;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sWave_enable = '1') then       
        sWave_tri <= sWave_cnt_tri after tco;
        sWave_saw <= sWave_cnt_tri after tco;
        if (sWave_squ_sel = '1') then
          sWave_squ <= cWave_mx after tco;
        else
          sWave_squ <= cWave_mn after tco;
        end if;
      else
        sWave_tri <= (others => '0') after tco;
        sWave_saw <= (others => '0') after tco;
        sWave_squ <= (others => '0') after tco;
      end if;      
    end if;
  end process;

  sMem_rom_ampl_sin_adx <= sWave_cnt_tri after tpd when (sWave_cnt_tri(NBIT_WAV_IN-1) = '0') else not(sWave_cnt_tri) + '1' after tpd;

  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sMem_rom_ampl_sin_val_is_neg <= '0' after tco;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      sMem_rom_ampl_sin_val_is_neg <= sWave_cnt_tri(NBIT_WAV_IN-1) after tco;
    end if;
  end process;
  
  mem_rom_ampl_sin : mem_rom
    generic map (
      DATA_WIDTH => NBIT_WAV_IN,
      ADDR_WIDTH => NBIT_WAV_IN,
      DEBUG      => DEBUG_MODE,
      ROM_TYPE   => ROM_IS_AMPL_SIN)
    port map (
      RSTn     => RSTn,
      CLK      => CLK,
      EN       => sWave_enable,
      ADDR     => sMem_rom_ampl_sin_adx,
      DATA_OUT => sMem_rom_ampl_sin_val);

  sWave_sin <= sMem_rom_ampl_sin_val after tpd when (sMem_rom_ampl_sin_val_is_neg = '0') else not(sMem_rom_ampl_sin_val) + '1' after tpd;
  
  -----------------------------------------------------------------------------
  -- wave mux
  -----------------------------------------------------------------------------
  process (WSEL, sWave_tri, sWave_squ, sWave_saw, sWave_sin) is
  begin  -- process
    case WSEL is
      when "00" =>                      -- tri
        sWave <= sWave_tri after tpd;
      when "01" =>                      -- squ
        sWave <= sWave_squ after tpd;
      when "10" =>                      -- saw
        sWave <= sWave_saw after tpd;
      when "11" =>                      -- sin
        sWave <= sWave_sin after tpd;
      when others =>                      -- default to tri
        sWave <= sWave_tri after tpd;
    end case;
  end process;

  -----------------------------------------------------------------------------
  -- Apply level in a drawbar fashion: 0 -> 0, 1 -> 3dB, 2 -> 6dB, ... 8 -> 24dB
  -- about 6 (variable) x 12 (constant) bits in the multiplication
  -----------------------------------------------------------------------------
    process (BAR_IN, sWave) is
      variable tmp   : signed(NBIT_WAV_IN+NBIT_LEVEL-1 downto 0);
      variable vWave : std_logic_vector(NBIT_WAV_IN+NBIT_LEVEL-1 downto 0);
    begin  -- process
      case conv_integer(BAR_IN) is
        when 0 =>                       -- x0
          tmp   := (others => '0');
          vWave := std_logic_vector(tmp);
          WOUT_MARGIN <= "11" after tpd;                                        
        when 1 =>                       -- xSqrt(2)
--          tmp   := signed(sWave) * signed(cSqrt2);
          tmp  := local_mul(sWave, cSqrt2, MUL_RAGn, MUL_xSQRT2);                           
          vWave := std_logic_vector(tmp);
          WOUT_MARGIN <= "11" after tpd;                              
        when 2 =>                       -- x2
--          tmp   := signed(sWave) * signed(cTwo);
          tmp  := local_mul(sWave, cTwo, MUL_RAGn, MUL_x2);       
          vWave := std_logic_vector(tmp);
          WOUT_MARGIN <= "11" after tpd;                    
        when 3 =>                       -- x2Sqrt(2)
--          tmp   := signed(sWave) * signed(cSqrt2);      
          tmp  := local_mul(sWave, cSqrt2, MUL_RAGn, MUL_xSQRT2);                                     
          vWave := std_logic_vector(tmp(NBIT_WAV_IN+NBIT_LEVEL-1-1 downto 0)) & '0';
          WOUT_MARGIN <= "10" after tpd;          
        when 4 =>                       -- x4
--          tmp   := signed(sWave) * signed(cTwo);
          tmp  := local_mul(sWave, cTwo, MUL_RAGn, MUL_x2);                 
          vWave := std_logic_vector(tmp(NBIT_WAV_IN+NBIT_LEVEL-1-1 downto 0)) & '0';
          WOUT_MARGIN <= "10" after tpd;
        when 5 =>                       -- x4Sqrt(2)
--          tmp   := signed(sWave) * signed(cSqrt2);
          tmp  := local_mul(sWave, cSqrt2, MUL_RAGn, MUL_xSQRT2);                                               
          vWave := std_logic_vector(tmp(NBIT_WAV_IN+NBIT_LEVEL-1-2 downto 0)) & "00";
          WOUT_MARGIN <= "01" after tpd;                              
        when 6 =>                       -- x8
--          tmp   := signed(sWave) * signed(cTwo);
          tmp  := local_mul(sWave, cTwo, MUL_RAGn, MUL_x2);                 
          vWave := std_logic_vector(tmp(NBIT_WAV_IN+NBIT_LEVEL-1-2 downto 0)) & "00";
          WOUT_MARGIN <= "01" after tpd;                    
        when 7 =>                       -- x8Sqrt(2)
--          tmp   := signed(sWave) * signed(cSqrt2);
          tmp  := local_mul(sWave, cSqrt2, MUL_RAGn, MUL_xSQRT2);                                               
          vWave := std_logic_vector(tmp(NBIT_WAV_IN+NBIT_LEVEL-1-3 downto 0)) & "000";
          WOUT_MARGIN <= "00" after tpd;          
        when 8 =>                       -- x16
--          tmp   := signed(sWave) * signed(cTwo);
          tmp  := local_mul(sWave, cTwo, MUL_RAGn, MUL_x2);                 
          vWave := std_logic_vector(tmp(NBIT_WAV_IN+NBIT_LEVEL-1-3 downto 0)) & "000";
          WOUT_MARGIN <= "00" after tpd;
        when others =>
          tmp   := (others => '0');
          vWave := std_logic_vector(tmp);
          WOUT_MARGIN <= "11" after tpd;
      end case;
      WOUT <= vWave(NBIT_WAV_IN+NBIT_LEVEL-2 downto NBIT_FRAC_OUT) + vWave(NBIT_FRAC_OUT-1) after tpd;
    end process;

end architecture beh;

