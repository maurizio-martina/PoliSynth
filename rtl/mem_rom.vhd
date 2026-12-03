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
-- Title      : general synchronous ROM memory
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : mem_rom.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-06-12
-- Last update: 2026-06-12
-- Platform   : Terasic DE1-SoC board
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: This module describes a generic synchronous ROM with parametric
-- number of locations and bitwidth. By relying on the ROM_TYPE generic (which
-- mnemonic is in the prj_pkg package) the ROM content can be specified at
-- instantiation time.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.prj_pkg.all;
use work.rom_freq_tri_squ_sin_pkg.all;
use work.rom_freq_saw_pkg.all;
use work.rom_ampl_sin_pkg.all;
use work.rom_dphase_vibrato_pkg.all;
use work.rom_ampl_vibrato_pkg.all;

entity mem_rom is
  generic (
    DATA_WIDTH : natural := 8;
    ADDR_WIDTH : natural := 8;
    DEBUG      : natural := 1;
    ROM_TYPE   : natural := 0
    );
  port (
    RSTn     : in  std_logic;
    CLK      : in  std_logic;
    EN       : in  std_logic;
    ADDR     : in  std_logic_vector((ADDR_WIDTH-1) downto 0);
    DATA_OUT : out std_logic_vector((DATA_WIDTH -1) downto 0)
    );
end mem_rom;

architecture rtl of mem_rom is

begin

  -----------------------------------------------------------------------------
  -- Frequency ROMs
  -----------------------------------------------------------------------------

  FTRI: if ROM_TYPE = ROM_IS_FREQ_TRI_SQU_SIN generate        -- freq_tri, freq_squ or freq_sin 
    DB1: if DEBUG = 1 generate
      process (CLK, RSTn) is
      begin  -- process
        if (RSTn = '0') then
          DATA_OUT <= conv_std_logic_vector(PERIOD_A440_debug_TRI_SQU_SIN, DATA_WIDTH);
        elsif CLK'event and CLK = '1' then  -- rising clock edge
          if (EN = '1') then
            DATA_OUT <= ext(rom_freq_debug_tri_squ_sin(conv_integer(ADDR)), DATA_WIDTH) after tco;            
          end if;
        end if;
      end process;      
    end generate DB1;
    DB0: if DEBUG /= 1 generate
      process (CLK, RSTn) is
      begin  -- process
        if (RSTn = '0') then
          DATA_OUT <= conv_std_logic_vector(PERIOD_A440_TRI_SQU_SIN, DATA_WIDTH);
        elsif CLK'event and CLK = '1' then  -- rising clock edge
          if (EN = '1') then
            DATA_OUT <= ext(rom_freq_tri_squ_sin(conv_integer(ADDR)), DATA_WIDTH) after tco;            
          end if;
        end if;
      end process;      
    end generate DB0;
  end generate FTRI;

  FSAW: if ROM_TYPE = ROM_IS_FREQ_SAW generate        -- freq_saw
    DB1: if DEBUG = 1 generate
      process (CLK, RSTn) is
      begin  -- process
        if (RSTn = '0') then
          DATA_OUT <= conv_std_logic_vector(PERIOD_A440_debug_SAW, DATA_WIDTH);
        elsif CLK'event and CLK = '1' then  -- rising clock edge
          if (EN = '1') then
            DATA_OUT <= ext(rom_freq_debug_saw(conv_integer(ADDR)), DATA_WIDTH) after tco;            
          end if;
        end if;
      end process;      
    end generate DB1;
    DB0: if DEBUG /= 1 generate
      process (CLK, RSTn) is
      begin  -- process
        if (RSTn = '0') then
          DATA_OUT <= conv_std_logic_vector(PERIOD_A440_SAW, DATA_WIDTH);
        elsif CLK'event and CLK = '1' then  -- rising clock edge
          if (EN = '1') then
            DATA_OUT <= ext(rom_freq_saw(conv_integer(ADDR)), DATA_WIDTH) after tco;            
          end if;
        end if;
      end process;      
    end generate DB0;
  end generate FSAW;

  DPVIB: if ROM_TYPE = ROM_IS_DPH_VIB generate        -- freq_vibrato
    process (CLK, RSTn) is
    begin  -- process
      if (RSTn = '0') then
        DATA_OUT <= conv_std_logic_vector(DPHASE_MX, DATA_WIDTH);
      elsif CLK'event and CLK = '1' then  -- rising clock edge
        if (EN = '1') then
          DATA_OUT <= ext(rom_dphase_vibrato(conv_integer(ADDR)), DATA_WIDTH) after tco;            
        end if;
      end if;
    end process;      
  end generate DPVIB;
  
  -----------------------------------------------------------------------------
  -- Amplitude ROMs
  -----------------------------------------------------------------------------

  ASIN : if ROM_TYPE = ROM_IS_AMPL_SIN generate
    process (CLK, RSTn) is
    begin  -- process
      if (RSTn = '0') then
        DATA_OUT <= (others => '0');
      elsif CLK'event and CLK = '1' then  -- rising clock edge
        if (EN = '1') then
          DATA_OUT <= sxt(rom_ampl_sin(conv_integer(ADDR)),DATA_WIDTH) after tco;
        else
          DATA_OUT <= (others => '0') after tco;
        end if;
      end if;
    end process;
  end generate ASIN;

  AVIB: if ROM_TYPE = ROM_IS_AMPL_VIB generate
    process (CLK, RSTn) is
    begin  -- process
      if (RSTn = '0') then
        DATA_OUT <= (others => '0');
      elsif CLK'event and CLK = '1' then  -- rising clock edge
        if (EN = '1') then
          DATA_OUT <= sxt(rom_ampl_vibrato(conv_integer(ADDR)),DATA_WIDTH) after tco;
        else
          DATA_OUT <= (others => '0') after tco;
        end if;
      end if;
    end process;    
  end generate AVIB;
    
end rtl;

