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
-- Title      : Multi 7 segment decoder to display filter types
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : dec7seg_filt_type.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-06-14
-- Last update: 2026-06-15
-- Platform   : Terasic DE1-SoC board
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: This module is a multi 7 segment decoder that displays "LPF",
-- "HPF", "BPF" or "TRC" depending on the filter type.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity dec7seg_filt_type is
  port (
    DIN   : in  std_logic_vector(1 downto 0);
    DOUT0 : out std_logic_vector(0 to 6);
    DOUT1 : out std_logic_vector(0 to 6);
    DOUT2 : out std_logic_vector(0 to 6)
    );
end entity dec7seg_filt_type;

architecture beh of dec7seg_filt_type is

begin  -- architecture beh

  process (DIN) is
  begin  -- process
    case DIN is
      when "00" =>                      -- LP
        DOUT2 <= "1110001";             -- L
        DOUT1 <= "0011000";             -- P
        DOUT0 <= "0111000";             -- F
      when "01" =>                      -- HP
        DOUT2 <= "1001000";             -- H
        DOUT1 <= "0011000";             -- P
        DOUT0 <= "0111000";             -- F        
      when "10" =>                      -- BP
        DOUT2 <= "1100001";             -- b
        DOUT1 <= "0011000";             -- P
        DOUT0 <= "0111000";             -- F                
      when "11" =>                      -- Tracking
        DOUT2 <= "1110000";             -- t
        DOUT1 <= "0011001";             -- r
        DOUT0 <= "1110010";             -- c
      when others =>
        DOUT2 <= (others => '1');
        DOUT1 <= (others => '1');
        DOUT0 <= (others => '1');
    end case;
  end process;

end architecture beh;
