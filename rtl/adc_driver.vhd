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
-- Title      : ADC driver for LTC2308 ADC
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : adc_driver.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-03-04
-- Last update: 2026-06-11
-- Platform   : Terasic DE1-SoC Board
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: This driver implements an FSM to configure each ADC channel and
-- read the converted value in a circular mode. Note that the first conversion
-- is useless as the ADC has a serial interface (SPI-like): while reading the
-- conversion of the previous channel you configure the new one. The driver
-- starts as soon as possible to configure and read from the ADC making the
-- converted values available on the 8-channel output registers (CHx_VAL)
-- NOTE: it works only with the LTC2308 ADC. Please check the board version (from rev. F)
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity adc_driver is
  port (
    CLK : in std_logic;
    RSTn : in std_logic;    
    CH0_VAL : out std_logic_vector(11 downto 0);
    CH1_VAL : out std_logic_vector(11 downto 0);
    CH2_VAL : out std_logic_vector(11 downto 0);
    CH3_VAL : out std_logic_vector(11 downto 0);
    CH4_VAL : out std_logic_vector(11 downto 0);
    CH5_VAL : out std_logic_vector(11 downto 0);
    CH6_VAL : out std_logic_vector(11 downto 0);
    CH7_VAL : out std_logic_vector(11 downto 0);
--    CH_VOUT : out std_logic_vector(0 to 7);
    --
    ADC_CONVST : out std_logic;
    ADC_DOUT : in std_logic;
    ADC_DIN : out std_logic;
    ADC_SCLK : out std_logic);
end entity adc_driver;

architecture beh of adc_driver is

  constant tco : time := 1 ns;
  constant tpd : time := 1 ns;

  type tState is (RST_S, START_S, WAIT_S, DONE_S);
  signal sState : tState;

  component adc_module is
    port (
      CLK           : in  std_logic;
      RSTn          : in  std_logic;
      CONV_START_IN : in  std_logic;
      CONV_CH_IN    : in  std_logic_vector(2 downto 0);
      CONV_DONE_OUT : out std_logic;
      CONV_DOUT     : out std_logic_vector(11 downto 0);
      ADC_CONVST    : out std_logic;
      ADC_DOUT      : in  std_logic;
      ADC_DIN       : out std_logic;
      ADC_SCLK      : out std_logic);
  end component adc_module;

  signal sClear : std_logic;
  
  signal sConv_start : std_logic;
  signal sConv_done : std_logic;
  signal sConv_dout     : std_logic_vector(11 downto 0);

  signal sConv_ch_cnt : std_logic_vector(2 downto 0);
  signal sConv_ch_cnt_en : std_logic;
  signal sConv_ch_out    : std_logic_vector(2 downto 0);
  signal sConv_ch_out_valid : std_logic;

begin  -- architecture beh

  -----------------------------------------------------------------------------
  -- FSM
  -----------------------------------------------------------------------------
  
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sState <= RST_S;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      case sState is
        when RST_S =>
          sState <= START_S after tco;
        when START_S =>
          sState <= WAIT_S after tco;
        when WAIT_S =>
          if (sConv_done = '1') then
            sState <= DONE_S after tco;
          end if;          
        when DONE_S =>
          sState <= START_S after tco;
        when others =>
          sState <= RST_S after tco;
      end case;
    end if;
  end process;

  process (sState) is
  begin  -- process
    case sState is
      when RST_S =>
        sClear <= '1' after tpd;
        sConv_start <= '0' after tpd;
        sConv_ch_cnt_en <= '0' after tpd;                
      when START_S =>
        sClear <= '0' after tpd;        
        sConv_start <= '1' after tpd;
        sConv_ch_cnt_en <= '0' after tpd;
      when WAIT_S =>
        sClear <= '0' after tpd;        
        sConv_start <= '0' after tpd;
        sConv_ch_cnt_en <= '0' after tpd;        
      when DONE_S =>
        sClear <= '0' after tpd;                
        sConv_start <= '0' after tpd;
        sConv_ch_cnt_en <= '1' after tpd;        
      when others =>
        sClear <= '1' after tpd;                
        sConv_start <= '0' after tpd;
        sConv_ch_cnt_en <= '0' after tpd;        
    end case;
  end process;

  -----------------------------------------------------------------------------
  -- Channel counter
  -----------------------------------------------------------------------------
  
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sConv_ch_cnt <= (others => '0');
      sConv_ch_out <= (others => '0');
      sConv_ch_out_valid <= '0';
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sClear = '1') then
        sConv_ch_cnt <= (others => '0') after tco;
        sConv_ch_out <= (others => '0') after tco;
        sConv_ch_out_valid <= '0' after tco;        
      else
        if (sConv_ch_cnt_en = '1') then
          sConv_ch_cnt <= sConv_ch_cnt + '1' after tco;
          sConv_ch_out <= sConv_ch_cnt after tco;
          sConv_ch_out_valid <= '1' after tco;
        end if;
      end if;        
    end if;
  end process;

  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      CH0_VAL <= (others => '0');
      CH1_VAL <= (others => '0');
      CH2_VAL <= (others => '0');
      CH3_VAL <= (others => '0');
      CH4_VAL <= (others => '0');
      CH5_VAL <= (others => '0');
      CH6_VAL <= (others => '0');
      CH7_VAL <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sClear = '1') then
        CH0_VAL <= (others => '0') after tco;
        CH1_VAL <= (others => '0') after tco;
        CH2_VAL <= (others => '0') after tco;
        CH3_VAL <= (others => '0') after tco;
        CH4_VAL <= (others => '0') after tco;
        CH5_VAL <= (others => '0') after tco;
        CH6_VAL <= (others => '0') after tco;
        CH7_VAL <= (others => '0') after tco;      
      else
        if (sConv_ch_cnt_en = '1' and sConv_ch_out_valid = '1') then
          case conv_integer(sConv_ch_out) is
            when 0 =>
              CH0_VAL <= sConv_dout after tco;
            when 1 =>
              CH1_VAL <= sConv_dout after tco;              
            when 2 =>
              CH2_VAL <= sConv_dout after tco;              
            when 3 =>
              CH3_VAL <= sConv_dout after tco;              
            when 4 =>
              CH4_VAL <= sConv_dout after tco;              
            when 5 =>
              CH5_VAL <= sConv_dout after tco;              
            when 6 =>
              CH6_VAL <= sConv_dout after tco;              
            when others =>
              CH7_VAL <= sConv_dout after tco;              
          end case;
        end if;        
      end if;
    end if;
  end process;

  adc_mod_i : adc_module
    port map (
      CLK           => CLK,
      RSTn          => RSTn,
      CONV_START_IN => sConv_start,
      CONV_CH_IN    => sConv_ch_cnt,
      CONV_DONE_OUT => sConv_done,
      CONV_DOUT     => sConv_dout,
      ADC_CONVST    => ADC_CONVST,
      ADC_DOUT      => ADC_DOUT,
      ADC_DIN       => ADC_DIN,
      ADC_SCLK      => ADC_SCLK);

end architecture beh;
