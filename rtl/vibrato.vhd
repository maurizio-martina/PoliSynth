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
-- Title      : vibrato module
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : vibrato.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-06-13
-- Last update: 2026-06-13
-- Platform   : Terasic DE1-SoC board
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: This module implements the vibrato effect. It relies on a delay
-- line filled with samples. Then, samples are extracted from the delay line
-- according to a low frequency sine wave and a linear interpolation, as explained
-- in "DAFX: Digital Audio Effects". Modulation depth and modulation frequency
-- are set according with the value taken by some MIDI control values (slide
-- value for the depth and modulation wheel for the modulation frequency). The
-- low frequency sine wave is generated with the DDS technique.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
use ieee.math_real.all;

use ieee.std_logic_textio.all;

library std;
use std.textio.all;

library work;
use work.prj_pkg.all;

entity vibrato is
  generic (
    DEBUG_MODE : integer := 0;
    NBIT_WIDTH : integer := 6;
    NBIT_PHASE : integer := 16;
    NBIT_FREQ_IDX : integer := 7;
    NBIT_DATA : integer := 24);
  port (
    CLK     : in  std_logic;
    RSTn    : in  std_logic;
    DIN     : in  std_logic_vector(NBIT_DATA-1 downto 0);
    ENABLE  : in std_logic;
    ADVANCE : in  std_logic;
    PER_IDX : in std_logic_vector(NBIT_FREQ_IDX-1 downto 0);    
    WIDTH   : in std_logic_vector(NBIT_WIDTH-1 downto 0);
    DOUT    : out std_logic_vector(NBIT_DATA-1 downto 0));
end entity vibrato;

architecture beh of vibrato is

  constant NBIT_DELTA_PHASE : integer := 5;
  constant NBIT_RED : integer := 6;
  constant NBIT_AMPL_SIN_ADDR : integer := NBIT_PHASE - NBIT_RED - 2;
  constant NBIT_AMPL_SIN_DATA : integer := 11;
  constant NBIT_FRAC : integer := 10;

  constant MAX_WIDTH : integer := 2**NBIT_WIDTH-1;
  type tDelayLine is array (0 to 2**(NBIT_WIDTH+1)-1) of std_logic_vector(NBIT_DATA-1 downto 0);
  signal sDelayLine : tDelayLine;

  signal sDelta_phase : std_logic_vector(NBIT_DELTA_PHASE-1 downto 0);
  signal sPhase_accum : std_logic_vector(NBIT_PHASE-1 downto 0);
  
  signal sMem_rom_ampl_sin_adx : std_logic_vector(NBIT_AMPL_SIN_ADDR-1 downto 0);
  signal sMem_rom_ampl_sin_val : std_logic_vector(NBIT_AMPL_SIN_DATA-1 downto 0);  
  signal sMem_rom_ampl_sin_val_is_neg : std_logic;
  signal sMem_rom_ampl_sin_val_is_neg_reg : std_logic;  
  
  signal sSin_value : std_logic_vector(NBIT_AMPL_SIN_DATA-1 downto 0);
  signal sSin_value_p1 : std_logic_vector(NBIT_AMPL_SIN_DATA-1 downto 0);  
  
  signal sDelayLine_pos_long : std_logic_vector(NBIT_WIDTH+NBIT_AMPL_SIN_DATA-1 downto 0);  
  signal sDelayLine_pos : std_logic_vector(NBIT_WIDTH+1-1 downto 0);

  signal sFrac : std_logic_vector(NBIT_FRAC-1 downto 0);
  signal sDout : std_logic_vector(NBIT_DATA-1 downto 0);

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

  function prog_not (
    signal sPa : std_logic_vector(NBIT_PHASE-1 downto 0))
    return std_logic_vector is
    variable result : std_logic_vector(NBIT_PHASE-1 downto 0);
    variable cmd : std_logic_vector(NBIT_PHASE-1 downto 0);
  begin  -- function prog_not
    result(0) := sPa(0);
    cmd(0) := sPa(0);
    -- find trailing one and then 1's complement
    for idx in 1 to NBIT_PHASE-1 loop
      result(idx) := sPa(idx) xor cmd(idx-1);
      cmd(idx) := sPa(idx) or cmd(idx-1);
    end loop;  -- idx
    -- if sPa is 010 ... 0 or 110 ... 0 change to 101 ... 1 or 001 ... 1
    if (cmd(NBIT_PHASE-3) = '0') then
      result := not(result);
    end if;
    return result;
  end function prog_not;
  
begin  -- architecture beh

  -----------------------------------------------------------------------------
  -- Delay line
  -----------------------------------------------------------------------------
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sDelayLine <= (others => (others => '0'));
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (ADVANCE = '1') then
        sDelayLine(1 to 2**(NBIT_WIDTH+1)-1) <= sDelayLine(0 to 2**(NBIT_WIDTH+1)-2) after tco;
        sDelayLine(0) <= DIN after tco;
      end if;
    end if;
  end process;

  -----------------------------------------------------------------------------
  -- Low frequency sin oscillator [1 20] Hz
  -----------------------------------------------------------------------------

  mem_rom_dphase : mem_rom
    generic map (
      DATA_WIDTH => NBIT_DELTA_PHASE,
      ADDR_WIDTH => NBIT_FREQ_IDX,
      DEBUG      => DEBUG_MODE,
      ROM_TYPE   => ROM_IS_DPH_VIB)
    port map (
      RSTn     => RSTn,
      CLK      => CLK,
      EN       => ENABLE,
      ADDR     => PER_IDX,
      DATA_OUT => sDelta_phase);

  -- phase accumulator 
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sPhase_accum<= (others => '0') after tco;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (ENABLE = '0') then
        sPhase_accum <= (others => '0') after tco;
      else
        if (ADVANCE = '1') then
          sPhase_accum <= sPhase_accum + ext(sDelta_phase, NBIT_PHASE) after tco;
        end if;
      end if;
    end if;
  end process;

  process (sPhase_accum) is
    variable val : std_logic_vector(1 downto 0);
    variable tmp : std_logic_vector(NBIT_PHASE-1 downto 0);    
  begin  -- process
    val := sPhase_accum(NBIT_PHASE-1 downto NBIT_PHASE-2);
    case val is
      when "01" =>                      -- second period quarter
        tmp := prog_not(sPhase_accum);
        sMem_rom_ampl_sin_val_is_neg <= '0' after tpd;        
      when "10" =>                      -- third period quarter
        tmp := sPhase_accum;
        sMem_rom_ampl_sin_val_is_neg <= '1' after tpd;        
      when "11" =>                      -- fourth period quarter
        tmp := prog_not(sPhase_accum);
        sMem_rom_ampl_sin_val_is_neg <= '1' after tpd;
      when others =>                    -- default on first period quarter
        tmp := sPhase_accum;
        sMem_rom_ampl_sin_val_is_neg <= '0' after tpd;
    end case;
    sMem_rom_ampl_sin_adx <= tmp(NBIT_PHASE-3 downto NBIT_RED) after tpd;    
  end process;

  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sMem_rom_ampl_sin_val_is_neg_reg <= '0' after tco;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      sMem_rom_ampl_sin_val_is_neg_reg <= sMem_rom_ampl_sin_val_is_neg after tco;
    end if;
  end process;
  
  mem_rom_ampl_sin : mem_rom
    generic map (
      DATA_WIDTH => NBIT_AMPL_SIN_DATA,
      ADDR_WIDTH => NBIT_AMPL_SIN_ADDR,
      DEBUG      => DEBUG_MODE,
      ROM_TYPE   => ROM_IS_AMPL_VIB)
    port map (
      RSTn     => RSTn,
      CLK      => CLK,
      EN       => ENABLE,
      ADDR     => sMem_rom_ampl_sin_adx,
      DATA_OUT => sMem_rom_ampl_sin_val);

  sSin_value <= sMem_rom_ampl_sin_val after tpd when (sMem_rom_ampl_sin_val_is_neg_reg = '0') else not(sMem_rom_ampl_sin_val) + '1' after tpd;
  sSin_value_p1 <= not(sSin_value(NBIT_AMPL_SIN_DATA-1)) & sSin_value(NBIT_AMPL_SIN_DATA-2 downto 0) after tpd;

  -----------------------------------------------------------------------------
  -- Delay line position
  -----------------------------------------------------------------------------
  sDelayLine_pos_long <= sSin_value_p1*WIDTH after tpd;
  sDelayLine_pos <= ext(sDelayLine_pos_long(NBIT_WIDTH+NBIT_AMPL_SIN_DATA-1 downto NBIT_FRAC), NBIT_WIDTH+1) + '1' after tpd;
  sFrac <= sDelayLine_pos_long(NBIT_FRAC-1 downto 0);  

  -----------------------------------------------------------------------------
  -- DEBUG ONLY
  -----------------------------------------------------------------------------
--   process (CLK, RSTn) is
--     variable vAdvance_d : std_logic_vector(1 downto 0);
--     file fp_out : text open WRITE_MODE is "./debug.txt";
--     file fp_din : text open write_mode is "./samples.txt";
--     variable ptr : line;   
--   begin  -- process
--     if RSTn = '0' then                  -- asynchronous reset (active low)
--       vAdvance_d := (others => '0');
--     elsif CLK'event and CLK = '1' then  -- rising clock edge
-- --      if (ADVANCE = '1') then
--       if (vAdvance_d(1) = '1') then
-- --        write(ptr, conv_integer(sDelayLine_pos_long));
-- --        write(ptr, conv_integer(sDelayLine_pos));
-- --        write(ptr, string'(" "));
-- --        write(ptr, conv_integer(sFrac));
--         write(ptr, conv_integer(signed(sDout)));
--         writeline(fp_out, ptr);
--         write(ptr, conv_integer(signed(DIN)));
--         writeline(fp_din, ptr);
--       end if;
--       vAdvance_d(1) := vAdvance_d(0);
--       vAdvance_d(0) := ADVANCE;      
--     end if;
--   end process;
  -----------------------------------------------------------------------------
  -- END DEBUG
  -----------------------------------------------------------------------------

  process (sDelayLine, sDelayLine_pos, sFrac) is
    variable a : std_logic_vector(NBIT_DATA-1 downto 0); 
    variable b : std_logic_vector(NBIT_DATA-1 downto 0);
    variable res : std_logic_vector(NBIT_DATA-1 downto 0);
    variable tmp : signed(NBIT_DATA+NBIT_FRAC+1-1 downto 0);
  begin  -- process
    a := sDelayLine(conv_integer(sDelayLine_pos));
    b := sDelayLine(conv_integer(sDelayLine_pos - '1'));
    res := a - b;
    tmp := signed(res) * unsigned(sFrac);
    sDout <= b + std_logic_vector(tmp(NBIT_DATA+NBIT_FRAC-1 downto NBIT_FRAC))  after tpd;    
  end process;

  DOUT <= sDout;

end architecture beh;
  
