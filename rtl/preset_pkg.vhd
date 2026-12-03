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
-- Title      : Preset package 
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : preset_pkg.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-06-11
-- Last update: 2026-06-22
-- Platform   : Terasic DE1-SoC board
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: This package contains some preset for tone wheel organ,
-- inspired by famous configurations proposed on the web
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

package preset_pkg is

  type bar_init_t is array (0 to 8) of std_logic_vector(3 downto 0);

  constant BAR16 : integer := 0;
  constant BAR513 : integer := 1;
  constant BAR8 : integer := 2;
  constant BAR4 : integer := 3;
  constant BAR223 : integer := 4;
  constant BAR2 : integer := 5;
  constant BAR135 : integer := 6;
  constant BAR113 : integer := 7;
  constant BAR1 : integer := 8;
  
  constant cBar_child_in_time_lower : bar_init_t := (conv_std_logic_vector(7, 4), -- 16                                                     
                                                     conv_std_logic_vector(4, 4), -- 5-1/3
                                                     conv_std_logic_vector(5, 4), -- 8
                                                     conv_std_logic_vector(2, 4), -- 4
                                                     conv_std_logic_vector(0, 4), -- 2-2/3
                                                     conv_std_logic_vector(1, 4), -- 2
                                                     conv_std_logic_vector(0, 4), -- 1-3/5
                                                     conv_std_logic_vector(0, 4), -- 1-1/3
                                                     conv_std_logic_vector(0, 4)  -- 1                                                     
                                                     );

  constant cBar_child_in_time_upper : bar_init_t := (conv_std_logic_vector(2, 4), -- 16                                                     
                                                     conv_std_logic_vector(2, 4), -- 5-1/3
                                                     conv_std_logic_vector(0, 4), -- 8
                                                     conv_std_logic_vector(2, 4), -- 4
                                                     conv_std_logic_vector(0, 4), -- 2-2/3
                                                     conv_std_logic_vector(0, 4), -- 2
                                                     conv_std_logic_vector(0, 4), -- 1-3/5
                                                     conv_std_logic_vector(0, 4), -- 1-1/3
                                                     conv_std_logic_vector(0, 4)  -- 1                                                     
                                                     );

  constant cBar_us_and_them : bar_init_t := (conv_std_logic_vector(2, 4), -- 16                                                     
                                             conv_std_logic_vector(2, 4), -- 5-1/3
                                             conv_std_logic_vector(0, 4), -- 8
                                             conv_std_logic_vector(2, 4), -- 4
                                             conv_std_logic_vector(0, 4), -- 2-2/3
                                             conv_std_logic_vector(0, 4), -- 2
                                             conv_std_logic_vector(0, 4), -- 1-3/5
                                             conv_std_logic_vector(0, 4), -- 1-1/3
                                             conv_std_logic_vector(0, 4)  -- 1                                                     
                                             );

  constant cBar_a_whiter_shade_of_pale : bar_init_t := (conv_std_logic_vector(6, 4), -- 16                                                     
                                                        conv_std_logic_vector(8, 4), -- 5-1/3
                                                        conv_std_logic_vector(8, 4), -- 8
                                                        conv_std_logic_vector(6, 4), -- 4
                                                        conv_std_logic_vector(0, 4), -- 2-2/3
                                                        conv_std_logic_vector(0, 4), -- 2
                                                        conv_std_logic_vector(0, 4), -- 1-3/5
                                                        conv_std_logic_vector(0, 4), -- 1-1/3
                                                        conv_std_logic_vector(0, 4)  -- 1                                                     
                                                        );  

  constant cBar_reggae : bar_init_t := (conv_std_logic_vector(8, 4), -- 16                                                     
                                        conv_std_logic_vector(0, 4), -- 5-1/3
                                        conv_std_logic_vector(8, 4), -- 8
                                        conv_std_logic_vector(0, 4), -- 4
                                        conv_std_logic_vector(0, 4), -- 2-2/3
                                        conv_std_logic_vector(0, 4), -- 2
                                        conv_std_logic_vector(0, 4), -- 1-3/5
                                        conv_std_logic_vector(0, 4), -- 1-1/3
                                        conv_std_logic_vector(8, 4)  -- 1                                                     
                                        );

  constant cBar_shine_on_lower : bar_init_t := (conv_std_logic_vector(4, 4), -- 16                                                     
                                                conv_std_logic_vector(6, 4), -- 5-1/3
                                                conv_std_logic_vector(8, 4), -- 8
                                                conv_std_logic_vector(8, 4), -- 4
                                                conv_std_logic_vector(4, 4), -- 2-2/3
                                                conv_std_logic_vector(4, 4), -- 2
                                                conv_std_logic_vector(0, 4), -- 1-3/5
                                                conv_std_logic_vector(5, 4), -- 1-1/3
                                                conv_std_logic_vector(4, 4)  -- 1                                                     
                                                );

  constant cBar_shine_on_upper : bar_init_t := (conv_std_logic_vector(4, 4), -- 16                                                     
                                                conv_std_logic_vector(4, 4), -- 5-1/3
                                                conv_std_logic_vector(6, 4), -- 8
                                                conv_std_logic_vector(8, 4), -- 4
                                                conv_std_logic_vector(0, 4), -- 2-2/3
                                                conv_std_logic_vector(5, 4), -- 2
                                                conv_std_logic_vector(0, 4), -- 1-3/5
                                                conv_std_logic_vector(2, 4), -- 1-1/3
                                                conv_std_logic_vector(2, 4)  -- 1                                                     
                                                );  
  
end package preset_pkg;
