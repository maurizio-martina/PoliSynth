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
-- Title      : Second Order State Variable Filter
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : second_order_filter.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-06-12
-- Last update: 2026-06-13
-- Platform   : Terasic DE1-SoC board
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: This module implements a second order state variable filter
-- with variable cut frequency and damping factor. The implementation is the
-- one explained in "Digital Filters For Music Synthesis" by Kasper Nielsen.
-- The frequency cut-off and damping factor indices are 12 bit values used as
-- indices to get F1 and Q1 from two LUTs. The filter provides three separate
-- outputs for low-pass, high-pass and band-pass, respectively.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
use ieee.math_real.all;

library work;
use work.prj_pkg.all;

entity second_order_filter is
  generic (
    DEBUG_MODE : integer := 0;
    NBIT_DATA : integer := 8;
    NBIT_ADC : integer := 12);
  port (
    CLK  : in  std_logic;
    RSTn : in  std_logic;
    FC_IDX : in std_logic_vector(NBIT_ADC-1 downto 0);
    DF_IDX : in std_logic_vector(NBIT_ADC-1 downto 0);
    DIN  : in  std_logic_vector(NBIT_DATA-1 downto 0);
    VIN  : in  std_logic;
    DOUT_L : out std_logic_vector(NBIT_DATA-1 downto 0);
    DOUT_H : out std_logic_vector(NBIT_DATA-1 downto 0);
    DOUT_B : out std_logic_vector(NBIT_DATA-1 downto 0));
--    VOUT : out std_logic);
end entity second_order_filter;

architecture beh of second_order_filter is

  constant NBIT_COEF_I : integer := 2;
  constant NBIT_COEF_F : integer := 10;
  constant NBIT_COEF : integer := NBIT_COEF_I + NBIT_COEF_F;
  
  constant NBIT_FILTER : integer := NBIT_DATA+3;

  constant NELEMS : integer := 2**NBIT_COEF;
  type table_t is array (0 to NELEMS-1) of std_logic_vector(NBIT_COEF-1 downto 0);

  function init_F1_table (
    constant N : integer)
    return table_t is
    constant FC_MAX : real := 8000.0;
    constant FC_MIN : real := 20.0;
    constant FS_VAL : real := 48000.0;
    constant MAX_VAL : integer := (2**NBIT_COEF)-1;
    variable fc_val : real;
    variable tb : table_t;
    variable tmp : real;
  begin  -- function init_F1_table
    for idx in 0 to N-1 loop
      fc_val := FC_MIN * ((FC_MAX/FC_MIN)**(real(idx)/real(N-1))); -- exponential frequency spacing
      tmp := floor(2.0*sin(MATH_PI*fc_val/FS_VAL)*real(N) + 0.5);
      if (integer(tmp) < 0) then
        tmp := 0.0;
      elsif (integer(tmp) > MAX_VAL) then
        tmp := real(MAX_VAL);
      end if;
      tb(idx) := conv_std_logic_vector(integer(tmp), NBIT_COEF);
    end loop;  -- idx    
    return tb;
  end function init_F1_table;
  
  constant F1_table : table_t := init_F1_table(NELEMS);

  function init_Q1_table (
    constant N : integer)
    return table_t is
    variable df_delta : real;
    constant DF_MAX : real := MATH_1_OVER_SQRT_2;
    constant DF_MIN : real := 0.1;

    variable df_val : real;
    variable tb : table_t;
    variable tmp : real;
  begin  -- function init_F1_table
    df_delta := (DF_MAX - DF_MIN)/real(N);
    for idx in 0 to N-1 loop
      df_val := DF_MIN + df_delta * real(idx);
      tmp := floor(2.0*df_val*real(N) + 0.5);
      tb(idx) := conv_std_logic_vector(integer(tmp), NBIT_COEF);
    end loop;  -- idx    
    return tb;
  end function init_Q1_table;
  
  constant Q1_table : table_t := init_Q1_table(NELEMS);

  signal sDIN_reg : std_logic_vector(NBIT_DATA-1 downto 0);
  signal sDIN_reg2 : std_logic_vector(NBIT_DATA-1 downto 0);
  signal s_x : std_logic_vector(NBIT_DATA-1 downto 0);

  signal s_F1 : std_logic_vector(NBIT_COEF-1 downto 0);
  signal s_Q1 : std_logic_vector(NBIT_COEF-1 downto 0);  

  signal s_yl : std_logic_vector(NBIT_FILTER-1 downto 0);
  signal s_yh : std_logic_vector(NBIT_FILTER-1 downto 0);
  signal s_yb : std_logic_vector(NBIT_FILTER-1 downto 0);

  signal s_yl_reg : std_logic_vector(NBIT_FILTER-1 downto 0);
  signal s_yh_reg : std_logic_vector(NBIT_FILTER-1 downto 0);
  signal s_yb_reg : std_logic_vector(NBIT_FILTER-1 downto 0);    
  
begin  -- architecture beh

  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sDIN_reg <= (others => '0');
      sDIN_reg2 <= (others => '0');      
      s_yl_reg <= (others => '0');
      s_yh_reg <= (others => '0');
      s_yb_reg <= (others => '0');      
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (VIN = '1') then
        sDIN_reg <= DIN after tco;
        sDIN_reg2 <= sDIN_reg after tco;
        s_yl_reg <= s_yl after tco;
        s_yh_reg <= s_yh after tco;
        s_yb_reg <= s_yb after tco;        
      end if;
    end if;
  end process;

  s_F1 <= F1_table(conv_integer(FC_IDX(NBIT_ADC-1 downto NBIT_ADC-NBIT_COEF))) after tpd;
  s_Q1 <= Q1_table(conv_integer(DF_IDX(NBIT_ADC-1 downto NBIT_ADC-NBIT_COEF))) after tpd;

  process (sDIN_reg, sDIN_reg2) is
    variable tmp : std_logic_vector(NBIT_DATA+1-1 downto 0);
  begin  -- process
    tmp := sxt(sDIN_reg, NBIT_DATA+1) + sxt(sDIN_reg2, NBIT_DATA+1);
    s_x <= tmp(NBIT_DATA downto 1) after tpd;
  end process;

  process (s_x, s_yl_reg, s_yb_reg, s_Q1) is
    variable tmp : signed(NBIT_FILTER+NBIT_COEF+1-1 downto 0);
  begin  -- process
    tmp := unsigned(s_Q1) * signed(s_yb_reg);
    s_yh <= sxt(s_x, NBIT_FILTER) - s_yl_reg - std_logic_vector(tmp(NBIT_FILTER+NBIT_COEF-1 downto NBIT_COEF)) after tpd;
  end process;

  process (s_yh, s_yb_reg, s_F1) is
    variable tmp : signed(NBIT_FILTER+NBIT_COEF+1-1 downto 0);    
  begin  -- process
    tmp := unsigned(s_F1) * signed(s_yh);
    s_yb <= std_logic_vector(tmp(NBIT_FILTER+NBIT_COEF-1 downto NBIT_COEF)) + s_yb_reg after tpd;
  end process;

  process (s_yb, s_yl_reg, s_F1) is
    variable tmp : signed(NBIT_FILTER+NBIT_COEF+1-1 downto 0);    
  begin  -- process
    tmp := unsigned(s_F1) * signed(s_yb);
    s_yl <= std_logic_vector(tmp(NBIT_FILTER+NBIT_COEF-1 downto NBIT_COEF)) + s_yl_reg after tpd;
  end process;

  DOUT_L <= s_yl_reg(NBIT_FILTER-1 downto NBIT_FILTER-NBIT_DATA);
  DOUT_H <= s_yh_reg(NBIT_FILTER-1 downto NBIT_FILTER-NBIT_DATA);
  DOUT_B <= s_yb_reg(NBIT_FILTER-1 downto NBIT_FILTER-NBIT_DATA);  

--  VOUT <= VIN after tpd;

end architecture beh;
