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
-- Title      : Multi 7 segment decoder for ADSR level
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : dec7seg_adsr_l.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-06-14
-- Last update: 2026-06-15
-- Platform   : Terasic DE1-SoC board
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: This module is a multi 7 segment decoder tailored to display ADSR
-- menu for level (sustain part) from 0% to 100% of the maximum level.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity dec7seg_adsr_l is
  port (
    LEV_IN  : in  std_logic_vector(3 downto 0);
    HEX0 : out std_logic_vector(0 to 6);
    HEX1 : out std_logic_vector(0 to 6);
    HEX2 : out std_logic_vector(0 to 6);
    HEX3 : out std_logic_vector(0 to 6));
end entity dec7seg_adsr_l;

architecture beh of dec7seg_adsr_l is

begin  -- architecture beh

  process (LEV_IN) is
  begin  -- process
    case conv_integer(LEV_IN) is
      when 0 =>                         -- 0%
        HEX0 <= "0000001";        
        HEX1 <= (others => '1');
        HEX2 <= (others => '1');        
        HEX3 <= (others => '1');
      when 1 =>                         -- 10%
        HEX0 <= "0000001";                
        HEX1 <= "1001111";
        HEX2 <= (others => '1');        
        HEX3 <= (others => '1');
      when 2 =>                         -- 20%
        HEX0 <= "0000001";
        HEX1 <= "0010010";        
        HEX2 <= (others => '1');                
        HEX3 <= (others => '1');        
      when 3 =>                         -- 30%
        HEX0 <= "0000001";                
        HEX1 <= "0000110";        
        HEX2 <= (others => '1');                        
        HEX3 <= (others => '1');                
      when 4 =>                         -- 40%
        HEX0 <= "0000001";                
        HEX1 <= "1001100";        
        HEX2 <= (others => '1');
        HEX3 <= (others => '1');
      when 5 =>                         -- 50%
        HEX0 <= "0000001";                
        HEX1 <= "0100100";        
        HEX2 <= (others => '1');
        HEX3 <= (others => '1');
      when 6 =>                         -- 60%
        HEX0 <= "0000001";                
        HEX1 <= "0100000";        
        HEX2 <= (others => '1');
        HEX3 <= (others => '1');
      when 7 =>                         -- 70%
        HEX0 <= "0000001";                
        HEX1 <= "0001111";        
        HEX2 <= (others => '1');
        HEX3 <= (others => '1');  
      when 8 =>                         -- 80%
        HEX0 <= "0000001";                
        HEX1 <= "0000000";                
        HEX2 <= (others => '1');
        HEX3 <= (others => '1'); 
      when 9 =>                         -- 90%
        HEX0 <= "0000001";
        HEX1 <= "0001100";        
        HEX2 <= (others => '1');
        HEX3 <= (others => '1');        
      when 10 =>                        -- 100%
        HEX0 <= "0000001";
        HEX1 <= "0000001";                        
        HEX2 <= "1001111";        
        HEX3 <= (others => '1');                
      when others =>
        HEX0 <= (others => '1');
        HEX1 <= (others => '1');
        HEX2 <= (others => '1');
        HEX3 <= (others => '1');
    end case;
  end process;
  
end architecture beh;
