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
-- Title      : ADC interface module for LTC2308 ADC
-- Project    : 
-------------------------------------------------------------------------------
-- File       : adc_module.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-03-04
-- Last update: 2026-06-11
-- Platform   : Terasic DE1-SoC Board
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: This module implements an FSM to configure one ADC channel and
-- read the converted value from the previous channel. Note that the first conversion
-- is useless as the ADC has a serial interface (SPI-like): while reading the
-- conversion of the previous channel you configure the new one. The module
-- receives a start signal (CONV_START_IN) and the number of the channel to be configured
-- (CONV_CH_IN) and generates a done signal (CONV_DONE_OUT) when the conversion is finished and the converted
-- value is available on CONV_DOUT
-- NOTE: it works only with the LTC2308 ADC. Please check the board version (from rev. F)
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity adc_module is
  port (
    CLK  : in std_logic;
    RSTn : in std_logic;
    CONV_START_IN : in std_logic;
    CONV_CH_IN : in std_logic_vector(2 downto 0);
    CONV_DONE_OUT : out std_logic;
    CONV_DOUT : out std_logic_vector(11 downto 0);
    ADC_CONVST : out std_logic;
    ADC_DOUT : in std_logic;
    ADC_DIN : out std_logic;
    ADC_SCLK : out std_logic);
end entity adc_module;

architecture beh of adc_module is

  constant tco : time := 2 ns;
  constant tpd : time := 2 ns;

  constant NBIT_SCLK_PERIOD : integer := 11;  -- see comment below

  constant cADC_config_SD_SINGLE_ENDED : std_logic := '1';  -- single ended conversion
  constant cADC_config_UNI_UNIPOLAR : std_logic := '1';  -- unipolar values
  constant cADC_config_SLP_SLEEP_DISABLED : std_logic := '0';  -- sleep mode disabled

  type tConv_state is (CONV_IDLE_S, CONV_START_S, CONV_WAIT_S, CONV_SCLK_START_S, CONV_SCLK_WAIT_S, CONV_DONE_S);

  -- Conversion start pulse duration:
  -- from the data-sheet must be more than 20 ns and less than tconv (max 1.6 us)
  -- since the clock period is 20 ns any value (lower than tconv max) is ok
  -- to simplify the logic we choose a power of two
  constant cConv_cnt_thr1 : std_logic_vector(6 downto 0) := conv_std_logic_vector(8, 7);
  -- Conversion duration:
  -- from the data-sheet in the worst case it is 1.6 us -> 80 clock cycles @ 20ns
  -- to simplify the logic we choose a 96 (64+32)
  constant cConv_cnt_thr2 : std_logic_vector(6 downto 0) := conv_std_logic_vector(96, 7);
  
  signal sConv_cnt : std_logic_vector(6 downto 0);
  signal sConv_cnt_start : std_logic;
  signal sConv_cnt_stop : std_logic;
  signal sConv_cnt_enable : std_logic;

  signal sADC_CONVST : std_logic;
  signal sSCLK_cnt_start : std_logic;
  signal sSCLK_cnt_stop : std_logic;
  
  signal sSCLK_cnt : std_logic_vector(NBIT_SCLK_PERIOD-1 downto 0);
  signal sSCLK_cnt_enable : std_logic;
  signal sSCLK_cnt_tc : std_logic;
  signal sADC_SCLK : std_logic;
  signal sSCLK_is_rising : std_logic;
  signal sSCLK_is_falling : std_logic;

  signal sConv_state : tConv_state;
  signal sConv_start : std_logic;
  signal sConv_done : std_logic;
  signal sConv_done_reg : std_logic_vector(3 downto 0);

  signal sBit_cnt : std_logic_vector(3 downto 0);

  signal sADC_config : std_logic_vector(5 downto 0);
  signal sADC_config_SD : std_logic;
  signal sADC_config_OS : std_logic;
  signal sADC_config_S : std_logic_vector(1 downto 0);
  signal sADC_config_UNI : std_logic;
  signal sADC_config_SLP : std_logic;

  signal sADC_DIN : std_logic;

  signal sChannel_cnt : std_logic_vector(2 downto 0);

  signal sData_reg : std_logic_vector(11 downto 0);
  
begin  -- architecture beh

  -----------------------------------------------------------------------------
  -- DUMMY SECTION
  -----------------------------------------------------------------------------
  -- process (CLK, RSTn) is
  --   variable flag : integer := 0;
  -- begin  -- process
  --   if RSTn = '0' then                  -- asynchronous reset (active low)
  --     sConv_start <= '0';
  --     flag := 0;
  --   elsif CLK'event and CLK = '1' then  -- rising clock edge
  --     if (flag < 6) then
  --       flag := flag + 1;
  --     end if;
      
  --     if (flag = 5) then
  --       sConv_start <= '1' after tco;
  --     else
  --       sConv_start <= '0' after tco;        
  --     end if;
  --   end if;
  -- end process;

--  sChannel_cnt <= conv_std_logic_vector(4, 3);
  -----------------------------------------------------------------------------
  -- END DUMMY SECTION
  -----------------------------------------------------------------------------

  -- Wire inputs to internal signals
  sConv_start <= CONV_START_IN;  
  sChannel_cnt <= CONV_CH_IN;

  -----------------------------------------------------------------------------
  -- ADC configuration data:
  -- Always single ended
  -- Always unipolar
  -----------------------------------------------------------------------------
  sADC_config_SD <= cADC_config_SD_SINGLE_ENDED;
  sADC_config_UNI <= cADC_config_UNI_UNIPOLAR;
  sADC_config_SLP <= cADC_config_SLP_SLEEP_DISABLED;
  
  sADC_config_OS <= sChannel_cnt(0);
  sADC_config_S <= sChannel_cnt(2 downto 1);

  -- configuration register (shift register)
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sADC_config <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sConv_start = '1') then
        sADC_config <= sADC_config_SD & sADC_config_OS & sADC_config_S & sADC_config_UNI & sADC_config_SLP;
      else
        if (sSCLK_is_falling = '1') then
          sADC_config <= sADC_config(4 downto 0) & '0' after tco;
        end if;
      end if;
    end if;
  end process;

  sADC_DIN <= sADC_config(5);
    
  -----------------------------------------------------------------------------
  -- single conversion FSM and logic
  -----------------------------------------------------------------------------
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sConv_state <= CONV_IDLE_S;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      case sConv_state is
        when CONV_IDLE_S =>
          if (sConv_start = '1') then
            sConv_state <= CONV_START_S after tco;
          end if;
        when CONV_START_S =>
          sConv_state <= CONV_WAIT_S after tco;
        when CONV_WAIT_S =>
          if (sConv_cnt_stop = '1') then
            sConv_state <= CONV_SCLK_START_S after tco;
          end if;
        when CONV_SCLK_START_S =>
          sConv_state <= CONV_SCLK_WAIT_S after tco;
        when CONV_SCLK_WAIT_S =>
          if (sSCLK_cnt_stop = '1') then
            sConv_state <= CONV_DONE_S after tco;            
          end if;
        when CONV_DONE_S =>
          sConv_state <= CONV_IDLE_S after tco;
        when others =>
          sConv_state <= CONV_IDLE_S after tco;
      end case;
    end if;
  end process;

  process (sConv_state) is
  begin  -- process
    case sConv_state is
      when CONV_IDLE_S =>
        sConv_cnt_start <= '0' after tpd;
        sSCLK_cnt_start <= '0' after tpd;
        sConv_done <= '0' after tpd;
      when CONV_START_S =>
        sConv_cnt_start <= '1' after tpd;
        sSCLK_cnt_start <= '0' after tpd;
        sConv_done <= '0' after tpd;        
      when CONV_WAIT_S =>
        sConv_cnt_start <= '0' after tpd;
        sSCLK_cnt_start <= '0' after tpd;
        sConv_done <= '0' after tpd;        
      when CONV_SCLK_START_S =>
        sConv_cnt_start <= '0' after tpd;
        sSCLK_cnt_start <= '1' after tpd;
        sConv_done <= '0' after tpd;        
      when CONV_SCLK_WAIT_S =>
        sConv_cnt_start <= '0' after tpd;
        sSCLK_cnt_start <= '0' after tpd;
        sConv_done <= '0' after tpd;
      when CONV_DONE_S =>
        sConv_cnt_start <= '0' after tpd;
        sSCLK_cnt_start <= '0' after tpd;
        sConv_done <= '1' after tpd;        
      when others =>
        sConv_cnt_start <= '0' after tpd;
        sSCLK_cnt_start <= '0' after tpd;
        sConv_done <= '0' after tpd;                
    end case;
  end process;

  -- SR-FF to implement conversion counter enable
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sConv_cnt_enable <= '0';
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sConv_cnt_start = '1' and sConv_cnt_stop = '0') then
        sConv_cnt_enable <= '1' after tco;
      elsif (sConv_cnt_start = '0' and sConv_cnt_stop = '1') then
        sConv_cnt_enable <= '0' after tco;  
      end if;
    end if;
  end process;

  -- conversion counter
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sConv_cnt <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sConv_cnt_start = '1') then
        sConv_cnt <= (others => '0') after tco;
      else
        if (sConv_cnt_enable = '1') then
          sConv_cnt <= sConv_cnt + '1' after tco;
        end if;
      end if;
    end if;
  end process;

  sADC_CONVST <= '1' after tpd when ((sConv_cnt < cConv_cnt_thr1) and (sConv_cnt_enable = '1')) else '0' after tpd;
  sConv_cnt_stop <= '1' after tpd when ((sConv_cnt >= cConv_cnt_thr2) and (sConv_cnt_enable = '1')) else '0' after tpd;

  -----------------------------------------------------------------------------
  -- serial clock:
  -- from the datasheet to keep the ADC consumption low (about 200 uA), the sampling frequency
  -- should be between 1 and 10 ksps. Since a sample is 12 bits the shift
  -- period must provide a new sample every 100 us - 1 ms. Given that the clock
  -- period is 20 ns, if the shift period is 2^11 * 20 ns = 41 us, in about 500
  -- us a 12 bit sample is ready
  ----------------------------------------------------------------------------- 
  
  -- SR-FF to implement serial clock counter enable
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sSCLK_cnt_enable <= '0';
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sSCLK_cnt_start = '1' and sSCLK_cnt_stop = '0') then
        sSCLK_cnt_enable <= '1' after tco;
      elsif (sSCLK_cnt_start = '0' and sSCLK_cnt_stop = '1') then
        sSCLK_cnt_enable <= '0' after tco;  
      end if;
    end if;
  end process;

  -- serial clock counter
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sSCLK_cnt <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sSCLK_cnt_start = '1' or sSCLK_cnt_tc = '1') then
        sSCLK_cnt <= (others => '0') after tco;
      else
        if (sSCLK_cnt_enable = '1') then
          sSCLK_cnt <= sSCLK_cnt + '1' after tco;
        end if;
      end if;
    end if;
  end process;

  -----------------------------------------------------------------------------
  -- serial clock terminal count:
  -- only half period is required for the counter, so when the MSB becomes '1'
  -- half period is passed
  -----------------------------------------------------------------------------
  sSCLK_cnt_tc <= sSCLK_cnt(NBIT_SCLK_PERIOD-1);

  -- serial clock
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sADC_SCLK <= '0';
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sSCLK_cnt_tc = '1') then
        sADC_SCLK <= not(sADC_SCLK) after tco;
      end if;
    end if;
  end process;

  sSCLK_is_rising <= '1' after tpd when (sADC_SCLK = '0' and sSCLK_cnt_tc = '1') else '0' after tpd;
  sSCLK_is_falling <= '1' after tpd when (sADC_SCLK = '1' and sSCLK_cnt_tc = '1') else '0' after tpd;

  -- serial bit counter
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sBit_cnt <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sSCLK_cnt_stop = '1') then
        sBit_cnt <= (others => '0') after tco;
      else        
        if (sSCLK_is_rising = '1') then
          sBit_cnt <= sBit_cnt + '1' after tco;
        end if;
      end if;
    end if;
  end process;

  sSCLK_cnt_stop <= '1' after tpd when ((conv_integer(sBit_cnt) = 12) and (sSCLK_is_falling = '1')) else '0' after tpd;

  -- RX data register
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sData_reg <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sSCLK_is_rising = '1') then
        sData_reg <= sData_reg(10 downto 0) & ADC_DOUT after tco;
      end if;
    end if;
  end process;

  -- done register to delay the end of conversion from the last SCLK falling
  -- edge by at leat tHCONVST (20 ns)
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sConv_done_reg <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      sConv_done_reg <= sConv_done_reg(2 downto 0) & sConv_done after tco;
    end if;
  end process;
  
  -----------------------------------------------------------------------------
  -- outputs
  -----------------------------------------------------------------------------

  CONV_DONE_OUT <= sConv_done_reg(2);

  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      CONV_DOUT <= (others => '0');
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sConv_done_reg(2) = '1') then
        CONV_DOUT <= sData_reg after tco;
      end if;
    end if;
  end process;
  
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      ADC_CONVST <= '0';
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      ADC_CONVST <= sADC_CONVST after tco;
    end if;
  end process;

  ADC_SCLK <= sADC_SCLK;
  ADC_DIN <= sADC_DIN;

end architecture beh;
