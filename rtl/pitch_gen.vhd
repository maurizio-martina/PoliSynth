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
-- Title      : Pitch bending generator
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : pitch_gen.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2024-03-08
-- Last update: 2026-06-11
-- Platform   : 
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: Generates a value that multiplied with the period value
-- modifies the pitch. Values are generated from two LUTs: one for increasing
-- and one for decreasing
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
use ieee.math_real.all;

entity pitch_gen is
  generic (
    NBIT : integer := 8);
  port (
    -- CLK       : in  std_logic;
    -- RSTn      : in  std_logic;
    IDX_IN           : in std_logic_vector(NBIT-1 downto 0);
    IDX_IS_INC_N_DEC : in std_logic;
    PITCH_VAL        : out std_logic_vector(NBIT-1 downto 0));
end entity pitch_gen;

architecture beh of pitch_gen is

  constant tco : time := 1 ns;
  constant tpd : time := 2 ns;

  constant cNhalf_tones : integer := 1;
  constant cNelem : integer := 2**(NBIT-1);
  type tMat is array (0 to cNelem-1) of std_logic_vector(NBIT-1 downto 0);

  constant cAdx_mx : std_logic_vector(NBIT-1 downto 0) := conv_std_logic_vector(cNelem-1, NBIT);
  
  function init_Mat_inc (
    constant nht : integer;
    constant N : integer)
    return tMat is
    constant max_val : integer := (2**NBIT)-1;
    variable fact : real;
    variable vMat : tMat;
  begin  -- function init_Mat_inc
    for idx in 0 to N-1 loop
      fact := 2**(real(nht)/12.0*real(idx)/real(N-1));
      if ( (fact*real(N)) > real(max_val) ) then
        vMat(idx) := conv_std_logic_vector(max_val, NBIT);
      else    
        vMat(idx) := conv_std_logic_vector(integer(round(fact*real(N))), NBIT);
      end if;
    end loop;  -- idx
    return vMat;
  end function init_Mat_inc;

  function init_Mat_dec (
    constant nht : integer;
    constant N : integer)
    return tMat is
    constant min_val : integer := 1;
    variable fact : real;
    variable vMat : tMat;
  begin  -- function init_Mat_dec
    for idx in 0 to N-1 loop
      fact := 2**(-real(nht)/12.0*real(idx)/real(N-1));
      if ( (fact*real(N)) < real(min_val) ) then
        vMat(idx) := conv_std_logic_vector(min_val, NBIT);
      else  
        vMat(idx) := conv_std_logic_vector(integer(round(fact*real(N))), NBIT);
      end if;
    end loop;  -- idx
    return vMat;
  end function init_Mat_dec;  
  
  constant cMat_inc : tMat := init_Mat_inc(cNhalf_tones, cNelem);
  constant cMat_dec : tMat := init_Mat_dec(cNhalf_tones, cNelem);

  signal sMat_adx : std_logic_vector(NBIT-1 downto 0);
  
  signal sMat_inc_value : std_logic_vector(NBIT-1 downto 0);
  signal sMat_dec_value : std_logic_vector(NBIT-1 downto 0);
  
begin  -- architecture beh

  sMat_adx <= IDX_IN after tpd when (IDX_IN(NBIT-1) = '0') else cAdx_mx after tpd;
  
  sMat_inc_value <= cMat_inc(conv_integer(sMat_adx)) after tpd;
  sMat_dec_value <= cMat_dec(conv_integer(sMat_adx)) after tpd;
  
  PITCH_VAL <= sMat_inc_value after tpd when (IDX_IS_INC_N_DEC = '1') else sMat_dec_value after tpd;

end architecture beh;
