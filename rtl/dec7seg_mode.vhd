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
-- Title      : Multi 7 segment decoder to display the main menu letters
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : dec7seg_mode.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-06-14
-- Last update: 2026-12-21
-- Platform   : Terasic DE1-SoC board
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: This module is a multi 7 segment decoder that displays the main
-- menu letters depending on the value of the mode counter. Each value of the
-- counter corresponds to a mnemonic defined in the prj_pkg package.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.prj_pkg.all;

entity dec7seg_mode is
  port (
    DIN   : in  std_logic_vector(cMODE_NBIT-1 downto 0);
    ALT   : in  std_logic_vector(1 downto 0);
    DOUT0 : out std_logic_vector(0 to 6);
    DOUT1 : out std_logic_vector(0 to 6);
    DOUT2 : out std_logic_vector(0 to 6));  
end entity dec7seg_mode;

architecture beh of dec7seg_mode is

begin  -- architecture beh

  process (DIN, ALT) is
  begin  -- process
    case conv_integer(DIN) is
      when MODE_IS_GAIN =>                        -- mode gain
        DOUT2 <= "0000001";
        DOUT1 <= (others => '1');                
        DOUT0 <= "0001000";
      when MODE_IS_WAV16 | MODE_IS_BAR16 | MODE_IS_DC16 =>       -- mode 16 wav/bar/dc
        DOUT2 <= "1001111";
        DOUT1 <= "0100000";
        if (ALT(1) = '1') then          -- mode alternate 16->8
          DOUT0 <= "0000000";
        else
          DOUT0 <= (others => '1');          
        end if;
      when MODE_IS_WAV513 | MODE_IS_BAR513 | MODE_IS_DC513 =>     -- mode 5 1/3 wav/bar/dc
        DOUT2 <= "0100100";
        DOUT1 <= "1001111";
        DOUT0 <= "0000110";
      when MODE_IS_WAV8 | MODE_IS_BAR8 | MODE_IS_DC8 =>         -- mode 8 wav/bar/dc
        DOUT2 <= "0000000";
        DOUT1 <= (others => '1');
        DOUT0 <= (others => '1');
      when MODE_IS_WAV4 | MODE_IS_BAR4 | MODE_IS_DC4 =>         -- mode 4 wav/bar/dc
        DOUT2 <= "1001100";        
        DOUT1 <= (others => '1');
        if (ALT(0) = '1') then          -- mode alternate 4->8
          DOUT0 <= "0000000";
        else
          DOUT0 <= (others => '1');          
        end if;        
      when MODE_IS_WAV223 | MODE_IS_BAR223 | MODE_IS_DC223 =>     -- mode 2 2/3 wav/bar/dc
        DOUT2 <= "0010010";
        DOUT1 <= "0010010";
        DOUT0 <= "0000110";
      when MODE_IS_WAV2 | MODE_IS_BAR2 | MODE_IS_DC2 =>         -- mode 2 wav/bar/dc
        DOUT2 <= "0010010";
        DOUT1 <= (others => '1');
        DOUT0 <= (others => '1');
      when MODE_IS_WAV135 | MODE_IS_BAR135 | MODE_IS_DC135 =>     -- mode 1 3/5 wav/bar/dc
        DOUT2 <= "1001111";
        DOUT1 <= "0000110";
        DOUT0 <= "0100100";
      when MODE_IS_WAV113 | MODE_IS_BAR113 | MODE_IS_DC113 =>     -- mode 1 1/3 wav/bar/dc
        DOUT2 <= "1001111";
        DOUT1 <= "1001111";
        DOUT0 <= "0000110";
      when MODE_IS_WAV1 | MODE_IS_BAR1 | MODE_IS_DC1 =>         -- mode 1 wav/bar
        DOUT2 <= "1001111";
        DOUT1 <= (others => '1');
        DOUT0 <= (others => '1');
      when MODE_IS_ADSR_A_T =>          -- mode ADSR Attack Period
        DOUT2 <= "0001000";
        --       DOUT1 <= "0011000";
        DOUT1 <= (others => '1');
        DOUT0 <= (others => '1');
      when MODE_IS_ADSR_D_T =>          -- mode ADSR Decay Period
        DOUT2 <= "1000010";
        --        DOUT1 <= "0011000";
        DOUT1 <= (others => '1');
        DOUT0 <= (others => '1');
      when MODE_IS_ADSR_S_L =>          -- mode ADSR Sustain Level
        DOUT2 <= "0100100";
        --        DOUT1 <= "1110001";
        DOUT1 <= (others => '1');
        DOUT0 <= (others => '1');
      when MODE_IS_ADSR_R_T =>          -- mode ADSR Release Period
        DOUT2 <= "0011001";
        --        DOUT2 <= "1111010";                 
        --        DOUT1 <= "0011000";
        DOUT1 <= (others => '1');
        DOUT0 <= (others => '1');
      when MODE_IS_F1_ON_OFF | MODE_IS_F1_TYPE =>         -- Filter 1 on_off/type
        DOUT2 <= "0111000";
        DOUT1 <= "1001111";
        DOUT0 <= (others => '1');
      when MODE_IS_F2_ON_OFF | MODE_IS_F2_TYPE =>         -- Filter 1 on_off/type
        DOUT2 <= "0111000";
        DOUT1 <= "0010010";
        DOUT0 <= (others => '1');
      when MODE_IS_FADSR_AMOUNT =>      -- Filter ADSR amount (Envelope)
        DOUT2 <= "0111000";
        DOUT1 <= "0110000";
        DOUT0 <= (others => '1');
      when MODE_IS_FADSR_A_T =>         -- Filter ADSR - Attack period
        DOUT2 <= "0111000";        
        DOUT1 <= "0001000";
        DOUT0 <= (others => '1');
      when MODE_IS_FADSR_D_T =>         -- Filter ADSR - Decay period
        DOUT2 <= "0111000";
        DOUT1 <= "1000010";        
        DOUT0 <= (others => '1');
      when MODE_IS_FADSR_S_L =>         -- Filter ADSR - Sustain level
        DOUT2 <= "0111000";
        DOUT1 <= "0100100";
        DOUT0 <= (others => '1');
      when MODE_IS_FADSR_R_T =>         -- Filter ADSR - Release period
        DOUT2 <= "0111000";
        DOUT1 <= "0011001";
        DOUT0 <= (others => '1');        
      when others => 
        DOUT2 <= (others => '1');
        DOUT1 <= (others => '1');
        DOUT0 <= (others => '1');                 
    end case;
  end process;

end architecture beh;
