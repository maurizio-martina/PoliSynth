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
-- Title      : Multi 7 segment decoder for ADSR time values
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : dec7seg_adsr_t.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-06-14
-- Last update: 2026-06-15
-- Platform   : Terasic DE1-SoC board
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: This module is a multi 7 segment decoder tailored to display ADSR
-- menu for time (attack, decay and release parts) from 1 ms to about 16 s.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity dec7seg_adsr_t is
  port (
    DEL_IN  : in  std_logic_vector(3 downto 0);
    HEX0 : out std_logic_vector(0 to 6);
    HEX1 : out std_logic_vector(0 to 6);
    HEX2 : out std_logic_vector(0 to 6);
    HEX3 : out std_logic_vector(0 to 6));
end entity dec7seg_adsr_t;

architecture beh of dec7seg_adsr_t is

begin  -- architecture beh

  process (DEL_IN) is
  begin  -- process
    case conv_integer(DEL_IN) is
      when 0 =>                         -- 1 ms
        HEX0 <= "0101010"; -- m
        HEX1 <= "1001111";
        HEX2 <= (others => '1');        
        HEX3 <= (others => '1');
      when 1 =>                         -- 2 ms
        HEX0 <= "0101010"; -- m
        HEX1 <= "0010010";
        HEX2 <= (others => '1');        
        HEX3 <= (others => '1');
      when 2 =>                         -- 4 ms
        HEX0 <= "0101010"; -- m
        HEX1 <= "1001100";
        HEX2 <= (others => '1');                
        HEX3 <= (others => '1');        
      when 3 =>                         -- 8 ms
        HEX0 <= "0101010"; -- m
        HEX1 <= "0000000";
        HEX2 <= (others => '1');                        
        HEX3 <= (others => '1');                
      when 4 =>                         -- 16 ms
        HEX0 <= "0101010"; -- m
        HEX1 <= "0100000";
        HEX2 <= "1001111";
        HEX3 <= (others => '1');
      when 5 =>                         -- 32 ms
        HEX0 <= "0101010"; -- m
        HEX1 <= "0010010";
        HEX2 <= "0000110";
        HEX3 <= (others => '1');
      when 6 =>                         -- 64 ms
        HEX0 <= "0101010"; -- m
        HEX1 <= "1001100";
        HEX2 <= "0100000";
        HEX3 <= (others => '1');
      when 7 =>                         -- 128 ms
        HEX0 <= "0101010"; -- m
        HEX1 <= "0000000";
        HEX2 <= "0010010";
        HEX3 <= "1001111";        
      when 8 =>                         -- 256 ms
        HEX0 <= "0101010"; -- m
        HEX1 <= "0100000";
        HEX2 <= "0100100";
        HEX3 <= "0010010";        
      when 9 =>                         -- 512 ms
        HEX0 <= "0101010"; -- m
        HEX1 <= "0010010";
        HEX2 <= "1001111";                
        HEX3 <= "0100100";        
      when 10 =>                        -- 1.024 (1) s
        HEX0 <= "1001111";
        HEX1 <= (others => '1');        
        HEX2 <= (others => '1');
        HEX3 <= (others => '1');                
      when 11 =>                        -- 2.048 (2) s
        HEX0 <= "0010010";
        HEX1 <= (others => '1');        
        HEX2 <= (others => '1');
        HEX3 <= (others => '1');                
      when 12 =>                        -- 4.096 (4) s
        HEX0 <= "1001100";
        HEX1 <= (others => '1');                
        HEX2 <= (others => '1');
        HEX3 <= (others => '1');
      when 13 =>                        -- 8.192 (8) s
        HEX0 <= "0000000";
        HEX1 <= (others => '1');                        
        HEX2 <= (others => '1');
        HEX3 <= (others => '1');        
      when 14 =>                        -- 16.384 (16) s
        HEX0 <= "0100000";
        HEX1 <= "1001111";
        HEX2 <= (others => '1');
        HEX3 <= (others => '1');
      when others =>
        HEX0 <= (others => '1');
        HEX1 <= (others => '1');
        HEX2 <= (others => '1');
        HEX3 <= (others => '1');
    end case;
  end process;

end architecture beh;
