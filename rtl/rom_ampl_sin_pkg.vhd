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

-- Automatically generated with period_gen
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

package rom_ampl_sin_pkg is

  constant NBIT_WAVE_SIN : integer := 6;
  constant N_VAL_SIN : integer := 32;
  type rom_ampl_sin_t is array (0 to N_VAL_SIN-1) of std_logic_vector(NBIT_WAVE_SIN-1 downto 0);

  constant rom_ampl_sin : rom_ampl_sin_t := (
	conv_std_logic_vector(0, NBIT_WAVE_SIN), --0
	conv_std_logic_vector(2, NBIT_WAVE_SIN), --1
	conv_std_logic_vector(3, NBIT_WAVE_SIN), --2
	conv_std_logic_vector(5, NBIT_WAVE_SIN), --3
	conv_std_logic_vector(6, NBIT_WAVE_SIN), --4
	conv_std_logic_vector(8, NBIT_WAVE_SIN), --5
	conv_std_logic_vector(9, NBIT_WAVE_SIN), --6
	conv_std_logic_vector(11, NBIT_WAVE_SIN), --7
	conv_std_logic_vector(12, NBIT_WAVE_SIN), --8
	conv_std_logic_vector(14, NBIT_WAVE_SIN), --9
	conv_std_logic_vector(15, NBIT_WAVE_SIN), --10
	conv_std_logic_vector(16, NBIT_WAVE_SIN), --11
	conv_std_logic_vector(18, NBIT_WAVE_SIN), --12
	conv_std_logic_vector(19, NBIT_WAVE_SIN), --13
	conv_std_logic_vector(20, NBIT_WAVE_SIN), --14
	conv_std_logic_vector(21, NBIT_WAVE_SIN), --15
	conv_std_logic_vector(22, NBIT_WAVE_SIN), --16
	conv_std_logic_vector(24, NBIT_WAVE_SIN), --17
	conv_std_logic_vector(25, NBIT_WAVE_SIN), --18
	conv_std_logic_vector(25, NBIT_WAVE_SIN), --19
	conv_std_logic_vector(26, NBIT_WAVE_SIN), --20
	conv_std_logic_vector(27, NBIT_WAVE_SIN), --21
	conv_std_logic_vector(28, NBIT_WAVE_SIN), --22
	conv_std_logic_vector(28, NBIT_WAVE_SIN), --23
	conv_std_logic_vector(29, NBIT_WAVE_SIN), --24
	conv_std_logic_vector(30, NBIT_WAVE_SIN), --25
	conv_std_logic_vector(30, NBIT_WAVE_SIN), --26
	conv_std_logic_vector(30, NBIT_WAVE_SIN), --27
	conv_std_logic_vector(31, NBIT_WAVE_SIN), --28
	conv_std_logic_vector(31, NBIT_WAVE_SIN), --29
	conv_std_logic_vector(31, NBIT_WAVE_SIN), --30
	conv_std_logic_vector(31, NBIT_WAVE_SIN)); --31

end package;
