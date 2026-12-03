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

-- Automatically generated with vibrato_rom_maker
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

package rom_dphase_vibrato_pkg is

  constant NBIT_DPHASE_VIBRATO_ADX : integer := 7;
  constant N_ADX_VIBRATO : integer := 2**NBIT_DPHASE_VIBRATO_ADX;
  constant NBIT_DPHASE_VIBRATO_DATA : integer := 5;
  constant DPHASE_MX : integer := 27;
  type rom_dphase_vibrato_t is array (0 to N_ADX_VIBRATO-1) of std_logic_vector(NBIT_DPHASE_VIBRATO_DATA-1 downto 0);

  constant rom_dphase_vibrato : rom_dphase_vibrato_t := (
	conv_std_logic_vector(1, NBIT_DPHASE_VIBRATO_DATA),	--0 0.732422
	conv_std_logic_vector(2, NBIT_DPHASE_VIBRATO_DATA),	--1 1.464844
	conv_std_logic_vector(2, NBIT_DPHASE_VIBRATO_DATA),	--2 1.464844
	conv_std_logic_vector(2, NBIT_DPHASE_VIBRATO_DATA),	--3 1.464844
	conv_std_logic_vector(2, NBIT_DPHASE_VIBRATO_DATA),	--4 1.464844
	conv_std_logic_vector(2, NBIT_DPHASE_VIBRATO_DATA),	--5 1.464844
	conv_std_logic_vector(3, NBIT_DPHASE_VIBRATO_DATA),	--6 2.197266
	conv_std_logic_vector(3, NBIT_DPHASE_VIBRATO_DATA),	--7 2.197266
	conv_std_logic_vector(3, NBIT_DPHASE_VIBRATO_DATA),	--8 2.197266
	conv_std_logic_vector(3, NBIT_DPHASE_VIBRATO_DATA),	--9 2.197266
	conv_std_logic_vector(3, NBIT_DPHASE_VIBRATO_DATA),	--10 2.197266
	conv_std_logic_vector(4, NBIT_DPHASE_VIBRATO_DATA),	--11 2.929688
	conv_std_logic_vector(4, NBIT_DPHASE_VIBRATO_DATA),	--12 2.929688
	conv_std_logic_vector(4, NBIT_DPHASE_VIBRATO_DATA),	--13 2.929688
	conv_std_logic_vector(4, NBIT_DPHASE_VIBRATO_DATA),	--14 2.929688
	conv_std_logic_vector(4, NBIT_DPHASE_VIBRATO_DATA),	--15 2.929688
	conv_std_logic_vector(5, NBIT_DPHASE_VIBRATO_DATA),	--16 3.662109
	conv_std_logic_vector(5, NBIT_DPHASE_VIBRATO_DATA),	--17 3.662109
	conv_std_logic_vector(5, NBIT_DPHASE_VIBRATO_DATA),	--18 3.662109
	conv_std_logic_vector(5, NBIT_DPHASE_VIBRATO_DATA),	--19 3.662109
	conv_std_logic_vector(5, NBIT_DPHASE_VIBRATO_DATA),	--20 3.662109
	conv_std_logic_vector(6, NBIT_DPHASE_VIBRATO_DATA),	--21 4.394531
	conv_std_logic_vector(6, NBIT_DPHASE_VIBRATO_DATA),	--22 4.394531
	conv_std_logic_vector(6, NBIT_DPHASE_VIBRATO_DATA),	--23 4.394531
	conv_std_logic_vector(6, NBIT_DPHASE_VIBRATO_DATA),	--24 4.394531
	conv_std_logic_vector(6, NBIT_DPHASE_VIBRATO_DATA),	--25 4.394531
	conv_std_logic_vector(7, NBIT_DPHASE_VIBRATO_DATA),	--26 5.126953
	conv_std_logic_vector(7, NBIT_DPHASE_VIBRATO_DATA),	--27 5.126953
	conv_std_logic_vector(7, NBIT_DPHASE_VIBRATO_DATA),	--28 5.126953
	conv_std_logic_vector(7, NBIT_DPHASE_VIBRATO_DATA),	--29 5.126953
	conv_std_logic_vector(7, NBIT_DPHASE_VIBRATO_DATA),	--30 5.126953
	conv_std_logic_vector(8, NBIT_DPHASE_VIBRATO_DATA),	--31 5.859375
	conv_std_logic_vector(8, NBIT_DPHASE_VIBRATO_DATA),	--32 5.859375
	conv_std_logic_vector(8, NBIT_DPHASE_VIBRATO_DATA),	--33 5.859375
	conv_std_logic_vector(8, NBIT_DPHASE_VIBRATO_DATA),	--34 5.859375
	conv_std_logic_vector(9, NBIT_DPHASE_VIBRATO_DATA),	--35 6.591797
	conv_std_logic_vector(9, NBIT_DPHASE_VIBRATO_DATA),	--36 6.591797
	conv_std_logic_vector(9, NBIT_DPHASE_VIBRATO_DATA),	--37 6.591797
	conv_std_logic_vector(9, NBIT_DPHASE_VIBRATO_DATA),	--38 6.591797
	conv_std_logic_vector(9, NBIT_DPHASE_VIBRATO_DATA),	--39 6.591797
	conv_std_logic_vector(10, NBIT_DPHASE_VIBRATO_DATA),	--40 7.324219
	conv_std_logic_vector(10, NBIT_DPHASE_VIBRATO_DATA),	--41 7.324219
	conv_std_logic_vector(10, NBIT_DPHASE_VIBRATO_DATA),	--42 7.324219
	conv_std_logic_vector(10, NBIT_DPHASE_VIBRATO_DATA),	--43 7.324219
	conv_std_logic_vector(10, NBIT_DPHASE_VIBRATO_DATA),	--44 7.324219
	conv_std_logic_vector(11, NBIT_DPHASE_VIBRATO_DATA),	--45 8.056641
	conv_std_logic_vector(11, NBIT_DPHASE_VIBRATO_DATA),	--46 8.056641
	conv_std_logic_vector(11, NBIT_DPHASE_VIBRATO_DATA),	--47 8.056641
	conv_std_logic_vector(11, NBIT_DPHASE_VIBRATO_DATA),	--48 8.056641
	conv_std_logic_vector(11, NBIT_DPHASE_VIBRATO_DATA),	--49 8.056641
	conv_std_logic_vector(12, NBIT_DPHASE_VIBRATO_DATA),	--50 8.789062
	conv_std_logic_vector(12, NBIT_DPHASE_VIBRATO_DATA),	--51 8.789062
	conv_std_logic_vector(12, NBIT_DPHASE_VIBRATO_DATA),	--52 8.789062
	conv_std_logic_vector(12, NBIT_DPHASE_VIBRATO_DATA),	--53 8.789062
	conv_std_logic_vector(12, NBIT_DPHASE_VIBRATO_DATA),	--54 8.789062
	conv_std_logic_vector(13, NBIT_DPHASE_VIBRATO_DATA),	--55 9.521484
	conv_std_logic_vector(13, NBIT_DPHASE_VIBRATO_DATA),	--56 9.521484
	conv_std_logic_vector(13, NBIT_DPHASE_VIBRATO_DATA),	--57 9.521484
	conv_std_logic_vector(13, NBIT_DPHASE_VIBRATO_DATA),	--58 9.521484
	conv_std_logic_vector(13, NBIT_DPHASE_VIBRATO_DATA),	--59 9.521484
	conv_std_logic_vector(14, NBIT_DPHASE_VIBRATO_DATA),	--60 10.253906
	conv_std_logic_vector(14, NBIT_DPHASE_VIBRATO_DATA),	--61 10.253906
	conv_std_logic_vector(14, NBIT_DPHASE_VIBRATO_DATA),	--62 10.253906
	conv_std_logic_vector(14, NBIT_DPHASE_VIBRATO_DATA),	--63 10.253906
	conv_std_logic_vector(14, NBIT_DPHASE_VIBRATO_DATA),	--64 10.253906
	conv_std_logic_vector(15, NBIT_DPHASE_VIBRATO_DATA),	--65 10.986328
	conv_std_logic_vector(15, NBIT_DPHASE_VIBRATO_DATA),	--66 10.986328
	conv_std_logic_vector(15, NBIT_DPHASE_VIBRATO_DATA),	--67 10.986328
	conv_std_logic_vector(15, NBIT_DPHASE_VIBRATO_DATA),	--68 10.986328
	conv_std_logic_vector(15, NBIT_DPHASE_VIBRATO_DATA),	--69 10.986328
	conv_std_logic_vector(16, NBIT_DPHASE_VIBRATO_DATA),	--70 11.718750
	conv_std_logic_vector(16, NBIT_DPHASE_VIBRATO_DATA),	--71 11.718750
	conv_std_logic_vector(16, NBIT_DPHASE_VIBRATO_DATA),	--72 11.718750
	conv_std_logic_vector(16, NBIT_DPHASE_VIBRATO_DATA),	--73 11.718750
	conv_std_logic_vector(16, NBIT_DPHASE_VIBRATO_DATA),	--74 11.718750
	conv_std_logic_vector(17, NBIT_DPHASE_VIBRATO_DATA),	--75 12.451172
	conv_std_logic_vector(17, NBIT_DPHASE_VIBRATO_DATA),	--76 12.451172
	conv_std_logic_vector(17, NBIT_DPHASE_VIBRATO_DATA),	--77 12.451172
	conv_std_logic_vector(17, NBIT_DPHASE_VIBRATO_DATA),	--78 12.451172
	conv_std_logic_vector(18, NBIT_DPHASE_VIBRATO_DATA),	--79 13.183594
	conv_std_logic_vector(18, NBIT_DPHASE_VIBRATO_DATA),	--80 13.183594
	conv_std_logic_vector(18, NBIT_DPHASE_VIBRATO_DATA),	--81 13.183594
	conv_std_logic_vector(18, NBIT_DPHASE_VIBRATO_DATA),	--82 13.183594
	conv_std_logic_vector(18, NBIT_DPHASE_VIBRATO_DATA),	--83 13.183594
	conv_std_logic_vector(19, NBIT_DPHASE_VIBRATO_DATA),	--84 13.916016
	conv_std_logic_vector(19, NBIT_DPHASE_VIBRATO_DATA),	--85 13.916016
	conv_std_logic_vector(19, NBIT_DPHASE_VIBRATO_DATA),	--86 13.916016
	conv_std_logic_vector(19, NBIT_DPHASE_VIBRATO_DATA),	--87 13.916016
	conv_std_logic_vector(19, NBIT_DPHASE_VIBRATO_DATA),	--88 13.916016
	conv_std_logic_vector(20, NBIT_DPHASE_VIBRATO_DATA),	--89 14.648438
	conv_std_logic_vector(20, NBIT_DPHASE_VIBRATO_DATA),	--90 14.648438
	conv_std_logic_vector(20, NBIT_DPHASE_VIBRATO_DATA),	--91 14.648438
	conv_std_logic_vector(20, NBIT_DPHASE_VIBRATO_DATA),	--92 14.648438
	conv_std_logic_vector(20, NBIT_DPHASE_VIBRATO_DATA),	--93 14.648438
	conv_std_logic_vector(21, NBIT_DPHASE_VIBRATO_DATA),	--94 15.380859
	conv_std_logic_vector(21, NBIT_DPHASE_VIBRATO_DATA),	--95 15.380859
	conv_std_logic_vector(21, NBIT_DPHASE_VIBRATO_DATA),	--96 15.380859
	conv_std_logic_vector(21, NBIT_DPHASE_VIBRATO_DATA),	--97 15.380859
	conv_std_logic_vector(21, NBIT_DPHASE_VIBRATO_DATA),	--98 15.380859
	conv_std_logic_vector(22, NBIT_DPHASE_VIBRATO_DATA),	--99 16.113281
	conv_std_logic_vector(22, NBIT_DPHASE_VIBRATO_DATA),	--100 16.113281
	conv_std_logic_vector(22, NBIT_DPHASE_VIBRATO_DATA),	--101 16.113281
	conv_std_logic_vector(22, NBIT_DPHASE_VIBRATO_DATA),	--102 16.113281
	conv_std_logic_vector(22, NBIT_DPHASE_VIBRATO_DATA),	--103 16.113281
	conv_std_logic_vector(23, NBIT_DPHASE_VIBRATO_DATA),	--104 16.845703
	conv_std_logic_vector(23, NBIT_DPHASE_VIBRATO_DATA),	--105 16.845703
	conv_std_logic_vector(23, NBIT_DPHASE_VIBRATO_DATA),	--106 16.845703
	conv_std_logic_vector(23, NBIT_DPHASE_VIBRATO_DATA),	--107 16.845703
	conv_std_logic_vector(23, NBIT_DPHASE_VIBRATO_DATA),	--108 16.845703
	conv_std_logic_vector(24, NBIT_DPHASE_VIBRATO_DATA),	--109 17.578125
	conv_std_logic_vector(24, NBIT_DPHASE_VIBRATO_DATA),	--110 17.578125
	conv_std_logic_vector(24, NBIT_DPHASE_VIBRATO_DATA),	--111 17.578125
	conv_std_logic_vector(24, NBIT_DPHASE_VIBRATO_DATA),	--112 17.578125
	conv_std_logic_vector(24, NBIT_DPHASE_VIBRATO_DATA),	--113 17.578125
	conv_std_logic_vector(25, NBIT_DPHASE_VIBRATO_DATA),	--114 18.310547
	conv_std_logic_vector(25, NBIT_DPHASE_VIBRATO_DATA),	--115 18.310547
	conv_std_logic_vector(25, NBIT_DPHASE_VIBRATO_DATA),	--116 18.310547
	conv_std_logic_vector(25, NBIT_DPHASE_VIBRATO_DATA),	--117 18.310547
	conv_std_logic_vector(25, NBIT_DPHASE_VIBRATO_DATA),	--118 18.310547
	conv_std_logic_vector(26, NBIT_DPHASE_VIBRATO_DATA),	--119 19.042969
	conv_std_logic_vector(26, NBIT_DPHASE_VIBRATO_DATA),	--120 19.042969
	conv_std_logic_vector(26, NBIT_DPHASE_VIBRATO_DATA),	--121 19.042969
	conv_std_logic_vector(26, NBIT_DPHASE_VIBRATO_DATA),	--122 19.042969
	conv_std_logic_vector(26, NBIT_DPHASE_VIBRATO_DATA),	--123 19.042969
	conv_std_logic_vector(27, NBIT_DPHASE_VIBRATO_DATA),	--124 19.775391
	conv_std_logic_vector(27, NBIT_DPHASE_VIBRATO_DATA),	--125 19.775391
	conv_std_logic_vector(27, NBIT_DPHASE_VIBRATO_DATA),	--126 19.775391
	conv_std_logic_vector(27, NBIT_DPHASE_VIBRATO_DATA));	--127 19.775391

end package;
