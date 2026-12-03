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
-- Title      : Multi 7 segment decoder to display "on" or "off"
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : dec7seg_on_off.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-06-14
-- Last update: 2026-06-15
-- Platform   : Terasic DE1-SoC board
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: This module is a multi 7 segment decoder that displays "on" or
-- "off" on three consecutive 7 segment displays.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity dec7seg_on_off is
  port (
    DIN   : in  std_logic;
    DOUT0 : out std_logic_vector(0 to 6);
    DOUT1 : out std_logic_vector(0 to 6);
    DOUT2 : out std_logic_vector(0 to 6)
    );
end entity dec7seg_on_off;

architecture beh of dec7seg_on_off is

begin  -- architecture beh

  process (DIN) is
  begin  -- process
    if (DIN = '1') then                 -- ON
      DOUT2 <= (others => '1');
      DOUT1 <= "0000001";               -- O
      DOUT0 <= "0001001";               -- n
    else                                -- OFF
      DOUT2 <= "0000001";               -- O
      DOUT1 <= "0111000";               -- F
      DOUT0 <= "0111000";               -- F      
    end if;
  end process;

end architecture beh;
