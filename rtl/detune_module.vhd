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
-- Title      : Detune module
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : detune_module.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-06-11
-- Last update: 2026-07-07
-- Platform   : 
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: Simple detune circuit
--
-- Basic idea: the MSB of the selector specifies if Ni should be
-- increased/decreased the other bits represent the multiplier factor
-- (implemented as add and shift). The result is divided in the three parts:
-- a) most significant part is the delta_Ni to be added/subtracted to/from Ni;
-- b) the least significant part is discarded; c) the middle part is the
-- accumulation factor to periodically increase/decrease by 1 in order to
-- implement fractional dithering
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity detune_module is
  generic (
    NBIT : integer := 16);
  port (
    CLK  : in  std_logic;
    RSTn : in  std_logic;
    SEL  : in  std_logic_vector(4 downto 0);
    VIN  : in  std_logic;
    DIN  : in  std_logic_vector(NBIT-1 downto 0);
    DOUT : out std_logic_vector(NBIT-1 downto 0);
    VOUT : out std_logic
    );
end entity detune_module;

architecture beh of detune_module is

  constant cR_SHAMT : integer := 14;
  constant cL_SHAMT : integer := 4;
  constant cNBIT_ACCUM : integer := 4;

  type tSel_array is array (0 to 3) of std_logic_vector(NBIT+4-1 downto 0);

  signal sAdd_Sub_n : std_logic;
  signal sSel : std_logic_vector(3 downto 0);
  signal sDelta : std_logic_vector(NBIT+4-1 downto 0);
  signal sP : std_logic_vector(cNBIT_ACCUM-1 downto 0);
  signal sSum : std_logic_vector(cNBIT_ACCUM downto 0);
  signal sAccum : std_logic_vector(cNBIT_ACCUM-1 downto 0);
  
begin  -- architecture beh

  sAdd_Sub_n <= SEL(4);
  sSel <= SEL(3 downto 0);

  process (DIN, sSel) is
    variable values : tSel_array;
    variable tmp : std_logic_vector(NBIT+4-1 downto 0);
  begin  -- process
    tmp := (others => '0');
    for idx in 0 to 3 loop
      if (sSel(idx) = '1') then
        values(idx) := ext(shl(DIN, conv_std_logic_vector(idx,2)), NBIT+4);
      else
        values(idx) := (others => '0');
      end if;
      tmp := tmp + values(idx);
    end loop;  -- idx
    sDelta <= tmp;
  end process;

  sP <= sDelta(cR_SHAMT-cL_SHAMT-1 downto cR_SHAMT-cL_SHAMT-cNBIT_ACCUM);
  sSum <= ext(sAccum, cNBIT_ACCUM+1) + ext(sP, cNBIT_ACCUM+1);

  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sAccum <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (VIN = '1') then
        sAccum <= sSum(cNBIT_ACCUM-1 downto 0);
      end if;
    end if;
  end process;  

  VOUT <= VIN;

  process (DIN, sDelta, sSum, sAdd_Sub_n) is
    variable vDelta_ext : std_logic_vector(NBIT-1 downto 0);
  begin  -- process
    vDelta_ext := ext(sDelta(NBIT+4-1 downto cR_SHAMT-cL_SHAMT), NBIT);    
    if (sAdd_Sub_n = '0') then
      DOUT <= DIN + vDelta_ext + sSum(cNBIT_ACCUM);
    else
      DOUT <= DIN + not(vDelta_ext) + not(sSum(cNBIT_ACCUM));
    end if;
  end process;

end architecture beh;
