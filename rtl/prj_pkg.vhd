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
-- Title      : PoliSynth project - package
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : prj_pkg.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-06-11
-- Last update: 2026-06-11
-- Platform   : Terasic DE1-SoC board
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: This package contains most of the constants used through the
-- project; in particular, the number of bits used to represent one wave at
-- minimum amplitude (NBIT_WAV_IN) and the number of bits used to represent one
-- wave at maximum amplitude (NBIT_WAV_OUT). Then, the package defines labels
-- for the possible values taken by the mode counter. Such values are used as
-- a mnemonic reference to the counter value. The package also contains the
-- offset required to derive the frequency of each tone wheel from the
-- frequency of the note. Finally, the package defines labels for the different
-- types of ROM content. Such values are used as a mnemonic reference to the
-- main ROM component to specify the ROM content
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

package prj_pkg is

  constant tco : time := 1 ns;
  constant tpd : time := 2 ns;

  -----------------------------------------------------------------------------
  -- number of bits to represent the waves 
  -----------------------------------------------------------------------------
  constant NBIT_WAV_IN : integer := 6;
  constant NBIT_WAV_OUT : integer := 10;          

  constant cN_ENGINES : integer := 10;
  type tEngine_note_array is array (0 to cN_ENGINES-1) of std_logic_vector(6 downto 0);
  type tEngine_note_cnt_array is array (0 to cN_ENGINES-1) of std_logic_vector(3 downto 0);
  type tWave is array (0 to cN_ENGINES-1) of std_logic_vector(NBIT_WAV_OUT+4-1 downto 0);
  type tMargin is array (0 to cN_ENGINES-1) of std_logic_vector(1 downto 0);

  -----------------------------------------------------------------------------
  -- MODE commands
  -----------------------------------------------------------------------------
  constant cMODE_NBIT : integer := 6;
  
  constant MODE_IS_GAIN : integer := 0;
  constant MODE_IS_WAV16 : integer := 1;
  constant MODE_IS_BAR16 : integer := 2;
  constant MODE_IS_DC16 : integer := 3;
  constant MODE_IS_WAV513 : integer := 4;
  constant MODE_IS_BAR513 : integer := 5;
  constant MODE_IS_DC513 : integer := 6;  
  constant MODE_IS_WAV8 : integer := 7;
  constant MODE_IS_BAR8 : integer := 8;
  constant MODE_IS_DC8 : integer := 9;    
  constant MODE_IS_WAV4 : integer := 10;
  constant MODE_IS_BAR4 : integer := 11;
  constant MODE_IS_DC4 : integer := 12;
  constant MODE_IS_WAV223 : integer := 13;
  constant MODE_IS_BAR223 : integer := 14;
  constant MODE_IS_DC223 : integer := 15;
  constant MODE_IS_WAV2 : integer := 16;
  constant MODE_IS_BAR2 : integer := 17;
  constant MODE_IS_DC2 : integer := 18;
  constant MODE_IS_WAV135 : integer := 19;
  constant MODE_IS_BAR135 : integer := 20;
  constant MODE_IS_DC135 : integer := 21;
  constant MODE_IS_WAV113 : integer := 22;
  constant MODE_IS_BAR113 : integer := 23;
  constant MODE_IS_DC113 : integer := 24;
  constant MODE_IS_WAV1 : integer := 25;
  constant MODE_IS_BAR1 : integer := 26;
  constant MODE_IS_DC1 : integer := 27;
  constant MODE_IS_ADSR_A_T : integer := 28;
  constant MODE_IS_ADSR_D_T : integer := 29;
  constant MODE_IS_ADSR_S_L : integer := 30;
  constant MODE_IS_ADSR_R_T : integer := 31;
  constant MODE_IS_F1_ON_OFF : integer := 32;
  constant MODE_IS_F1_TYPE : integer := 33;
  constant MODE_IS_F2_ON_OFF : integer := 34;
  constant MODE_IS_F2_TYPE : integer := 35;
  constant MODE_IS_FADSR_AMOUNT : integer := 36;
  constant MODE_IS_FADSR_A_T : integer := 37;
  constant MODE_IS_FADSR_D_T : integer := 38;
  constant MODE_IS_FADSR_S_L : integer := 39;
  constant MODE_IS_FADSR_R_T : integer := 40;  

  constant cMODE_MIN : std_logic_vector(cMODE_NBIT-1 downto 0) := conv_std_logic_vector(0, cMODE_NBIT);
--  constant cMODE_MAX : std_logic_vector(cMODE_NBIT-1 downto 0) := conv_std_logic_vector(35, cMODE_NBIT);
  constant cMODE_MAX : std_logic_vector(cMODE_NBIT-1 downto 0) := conv_std_logic_vector(40, cMODE_NBIT);  

  constant OFF16 : integer := 12;
  constant OFF513 : integer := 7;  
  constant OFF8 : integer := 0;
  constant OFF4 : integer := 12;
  constant OFF223 : integer := 19;
  constant OFF2 : integer := 24;
  constant OFF135 : integer := 28;
  constant OFF113 : integer := 31;
  constant OFF1 : integer := 36;

  -----------------------------------------------------------------------------
  -- ROM content coding
  -----------------------------------------------------------------------------
  constant ROM_IS_FREQ_TRI_SQU_SIN : natural := 0;
  constant ROM_IS_FREQ_SAW : natural := 1;
  constant ROM_IS_DPH_VIB : natural := 2;
  constant ROM_IS_AMPL_SIN : natural := 3;
  constant ROM_IS_AMPL_VIB : natural := 4;

end package prj_pkg;
