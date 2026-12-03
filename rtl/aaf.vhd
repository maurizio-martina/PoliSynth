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
-- Title      : Anti aliasing filter
-- Project    : 
-------------------------------------------------------------------------------
-- File       : aaf.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-06-12
-- Last update: 2026-06-12
-- Platform   : 
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: This module implements an anti aliasing filter. Since the audio
-- engine works at 50 MHz and the audio codec sampling frequency is 48 kHz a
-- direct anti aliasing filter implemented as an FIR filter would be
-- impossible. So one can exploit the huge distance between frequency replicas
-- at 50 MHz to make replicas closer and then filter. This implementation
-- applies a x512 downsampling factor, which reduces replicas distance to about
-- 97 kHz. This implementation uses a 10 tap linear phase FIR filter with cut
-- frequency set to 20 kHz and taps represented with 9 bits to limit the HW complexity
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity aaf is
  generic (
    NBIT_DFACT : integer := 9;
    NBIT_DATA  : integer := 24;
    NCOEF      : integer := 5;
    NBIT_COEF  : integer := 9);
  port (
    CLK  : in  std_logic;
    RSTn : in  std_logic;
    DIN  : in  std_logic_vector(NBIT_DATA-1 downto 0);
    VIN  : in  std_logic;
    DOUT : out std_logic_vector(NBIT_DATA-1 downto 0));
end entity aaf;

architecture beh of aaf is

  constant tco : time := 1 ns;
  constant tpd : time := 2 ns;

  constant cDownsampling_factor : integer := 2**NBIT_DFACT;
  constant cDownsampling_init : std_logic_vector(NBIT_DFACT-1 downto 0) := conv_std_logic_vector(cDownsampling_factor-1, NBIT_DFACT);

  constant cSample_array_size : integer := 2*NCOEF-1;
  type tSample_array is array (0 to cSample_array_size-1) of std_logic_vector(NBIT_DATA-1 downto 0);
  type tSample_comb_array is array (0 to NCOEF-1) of std_logic_vector(NBIT_DATA downto 0);
  type tCoeff_array is array (0 to NCOEF-1) of std_logic_vector(NBIT_COEF-1 downto 0);
  constant cCoef_array : tCoeff_array := (conv_std_logic_vector(104, NBIT_COEF),
                                          conv_std_logic_vector(71, NBIT_COEF),
                                          conv_std_logic_vector(15, NBIT_COEF),
                                          conv_std_logic_vector(-7, NBIT_COEF),
                                          conv_std_logic_vector(-3, NBIT_COEF));

  signal sCnt_downsampling : std_logic_vector(NBIT_DFACT-1 downto 0);
  signal sCnt_downsampling_is_zero : std_logic;
  signal sSample_valid : std_logic;

  signal sSample_array : tSample_array;
  signal sSample_comb_array : tSample_comb_array;

  signal sFilter_result : std_logic_vector(NBIT_DATA-1 downto 0);
  signal sFilter_result_valid : std_logic;
  
begin  -- architecture beh

  -----------------------------------------------------------------------------
  -- Downsampling
  -----------------------------------------------------------------------------
  
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sCnt_downsampling <= (others => '0') after tco;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (VIN = '1') then
        if (sCnt_downsampling_is_zero = '1')  then
          sCnt_downsampling <= cDownsampling_init after tco;
        else
          sCnt_downsampling <= sCnt_downsampling - '1' after tco;
        end if;
      else
        sCnt_downsampling <= (others => '0') after tco;
      end if;
    end if;
  end process;

  sCnt_downsampling_is_zero <= '1' after tpd when (conv_integer(sCnt_downsampling) = 0 ) else '0' after tpd;

  sSample_valid <= '1' after tpd when (VIN = '1' and sCnt_downsampling_is_zero = '1') else '0' after tpd;

  -----------------------------------------------------------------------------
  -- Low-pass filter
  -----------------------------------------------------------------------------

  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sSample_array <= (others => (others => '0')) after tco;
      sFilter_result_valid <= '0' after tco;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sSample_valid = '1') then
        sSample_array(0) <= DIN after tco;
        for idx in 1 to cSample_array_size-1 loop
          sSample_array(idx) <= sSample_array(idx-1) after tco;
        end loop;  -- idx
      end if;
      sFilter_result_valid <= sSample_valid after tco;
    end if;
  end process;

  process (sSample_array) is
  begin  -- process
    sSample_comb_array(0) <= sxt(sSample_array(NCOEF-1), NBIT_DATA+1) after tpd;
    for idx in 1 to NCOEF-1 loop
      sSample_comb_array(idx) <= sxt(sSample_array(NCOEF-1-idx), NBIT_DATA+1) + sxt(sSample_array(NCOEF-1+idx), NBIT_DATA+1) after tpd;
    end loop;  -- idx
  end process;

  -----------------------------------------------------------------------------
  -- Multiply 25 (variable) x 5 (constant) bits
  -----------------------------------------------------------------------------
  process (sSample_comb_array) is
    variable tmp : signed(NBIT_DATA+1+NBIT_COEF-1 downto 0);
  begin  -- process
    tmp := (others => '0');
    for idx in 0 to NCOEF-1 loop
      tmp := tmp + signed(sSample_comb_array(idx)) * signed(cCoef_array(idx));
    end loop;  -- idx
    sFilter_result <= std_logic_vector(tmp(NBIT_DATA+1+NBIT_COEF-2-1 downto NBIT_COEF-1)) after tpd;
  end process;

  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      DOUT <= (others => '0') after tco;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sFilter_result_valid = '1') then
        DOUT <= sFilter_result after tco;
      end if;
    end if;
  end process;

end architecture beh;
