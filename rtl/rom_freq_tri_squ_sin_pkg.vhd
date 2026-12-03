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

-- Automatically generated with period_gen
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

package rom_freq_tri_squ_sin_pkg is

  constant NBIT_FREQ_ADX_TRI_SQU_SIN : integer := 7;
  constant N_ADX_TRI_SQU_SIN : integer := 2**NBIT_FREQ_ADX_TRI_SQU_SIN;
  constant FREQ_ADX_TRI_SQU_SIN_MX : integer := 119;
  constant FREQ_ADX_TRI_SQU_SIN_INIT : integer := 69;
  constant FREQ_ADX_TRI_SQU_SIN_MN : integer := 12;
  constant NBIT_INC_TRI_SQU_SIN : integer := 15;
  constant PERIOD_A440_TRI_SQU_SIN : integer := 916;
  constant PERIOD_A440_debug_TRI_SQU_SIN : integer := 58;
  constant NOTE_A440_TRI_SQU_SIN : integer := 4;

  type rom_freq_tri_squ_sin_t is array (0 to N_ADX_TRI_SQU_SIN-1) of std_logic_vector(NBIT_INC_TRI_SQU_SIN-1 downto 0);

  constant rom_freq_tri_squ_sin : rom_freq_tri_squ_sin_t := (
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--0	 0	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--1	 1	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--2	 2	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--3	 3	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--4	 4	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--5	 5	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--6	 6	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--7	 7	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--8	 8	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--9	 9	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--10	 a	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--11	 b	 0
	conv_std_logic_vector(24660, NBIT_INC_TRI_SQU_SIN),	--12	 c	40
	conv_std_logic_vector(23276, NBIT_INC_TRI_SQU_SIN),	--13	 d	50
	conv_std_logic_vector(21969, NBIT_INC_TRI_SQU_SIN),	--14	 e	60
	conv_std_logic_vector(20736, NBIT_INC_TRI_SQU_SIN),	--15	 f	70
	conv_std_logic_vector(19572, NBIT_INC_TRI_SQU_SIN),	--16	10	80
	conv_std_logic_vector(18474, NBIT_INC_TRI_SQU_SIN),	--17	11	a0
	conv_std_logic_vector(17437, NBIT_INC_TRI_SQU_SIN),	--18	12	b0
	conv_std_logic_vector(16458, NBIT_INC_TRI_SQU_SIN),	--19	13	c0
	conv_std_logic_vector(15535, NBIT_INC_TRI_SQU_SIN),	--20	14	d0
	conv_std_logic_vector(14663, NBIT_INC_TRI_SQU_SIN),	--21	15	 0
	conv_std_logic_vector(13840, NBIT_INC_TRI_SQU_SIN),	--22	16	10
	conv_std_logic_vector(13063, NBIT_INC_TRI_SQU_SIN),	--23	17	20
	conv_std_logic_vector(12330, NBIT_INC_TRI_SQU_SIN),	--24	18	41
	conv_std_logic_vector(11638, NBIT_INC_TRI_SQU_SIN),	--25	19	51
	conv_std_logic_vector(10985, NBIT_INC_TRI_SQU_SIN),	--26	1a	61
	conv_std_logic_vector(10368, NBIT_INC_TRI_SQU_SIN),	--27	1b	71
	conv_std_logic_vector(9786, NBIT_INC_TRI_SQU_SIN),	--28	1c	81
	conv_std_logic_vector(9237, NBIT_INC_TRI_SQU_SIN),	--29	1d	a1
	conv_std_logic_vector(8719, NBIT_INC_TRI_SQU_SIN),	--30	1e	b1
	conv_std_logic_vector(8229, NBIT_INC_TRI_SQU_SIN),	--31	1f	c1
	conv_std_logic_vector(7767, NBIT_INC_TRI_SQU_SIN),	--32	20	d1
	conv_std_logic_vector(7331, NBIT_INC_TRI_SQU_SIN),	--33	21	 1
	conv_std_logic_vector(6920, NBIT_INC_TRI_SQU_SIN),	--34	22	11
	conv_std_logic_vector(6532, NBIT_INC_TRI_SQU_SIN),	--35	23	21
	conv_std_logic_vector(6165, NBIT_INC_TRI_SQU_SIN),	--36	24	42
	conv_std_logic_vector(5819, NBIT_INC_TRI_SQU_SIN),	--37	25	52
	conv_std_logic_vector(5492, NBIT_INC_TRI_SQU_SIN),	--38	26	62
	conv_std_logic_vector(5184, NBIT_INC_TRI_SQU_SIN),	--39	27	72
	conv_std_logic_vector(4893, NBIT_INC_TRI_SQU_SIN),	--40	28	82
	conv_std_logic_vector(4618, NBIT_INC_TRI_SQU_SIN),	--41	29	a2
	conv_std_logic_vector(4359, NBIT_INC_TRI_SQU_SIN),	--42	2a	b2
	conv_std_logic_vector(4115, NBIT_INC_TRI_SQU_SIN),	--43	2b	c2
	conv_std_logic_vector(3884, NBIT_INC_TRI_SQU_SIN),	--44	2c	d2
	conv_std_logic_vector(3666, NBIT_INC_TRI_SQU_SIN),	--45	2d	 2
	conv_std_logic_vector(3460, NBIT_INC_TRI_SQU_SIN),	--46	2e	12
	conv_std_logic_vector(3266, NBIT_INC_TRI_SQU_SIN),	--47	2f	22
	conv_std_logic_vector(3082, NBIT_INC_TRI_SQU_SIN),	--48	30	43
	conv_std_logic_vector(2909, NBIT_INC_TRI_SQU_SIN),	--49	31	53
	conv_std_logic_vector(2746, NBIT_INC_TRI_SQU_SIN),	--50	32	63
	conv_std_logic_vector(2592, NBIT_INC_TRI_SQU_SIN),	--51	33	73
	conv_std_logic_vector(2447, NBIT_INC_TRI_SQU_SIN),	--52	34	83
	conv_std_logic_vector(2309, NBIT_INC_TRI_SQU_SIN),	--53	35	a3
	conv_std_logic_vector(2180, NBIT_INC_TRI_SQU_SIN),	--54	36	b3
	conv_std_logic_vector(2057, NBIT_INC_TRI_SQU_SIN),	--55	37	c3
	conv_std_logic_vector(1942, NBIT_INC_TRI_SQU_SIN),	--56	38	d3
	conv_std_logic_vector(1833, NBIT_INC_TRI_SQU_SIN),	--57	39	 3
	conv_std_logic_vector(1730, NBIT_INC_TRI_SQU_SIN),	--58	3a	13
	conv_std_logic_vector(1633, NBIT_INC_TRI_SQU_SIN),	--59	3b	23
	conv_std_logic_vector(1541, NBIT_INC_TRI_SQU_SIN),	--60	3c	44
	conv_std_logic_vector(1455, NBIT_INC_TRI_SQU_SIN),	--61	3d	54
	conv_std_logic_vector(1373, NBIT_INC_TRI_SQU_SIN),	--62	3e	64
	conv_std_logic_vector(1296, NBIT_INC_TRI_SQU_SIN),	--63	3f	74
	conv_std_logic_vector(1223, NBIT_INC_TRI_SQU_SIN),	--64	40	84
	conv_std_logic_vector(1155, NBIT_INC_TRI_SQU_SIN),	--65	41	a4
	conv_std_logic_vector(1090, NBIT_INC_TRI_SQU_SIN),	--66	42	b4
	conv_std_logic_vector(1029, NBIT_INC_TRI_SQU_SIN),	--67	43	c4
	conv_std_logic_vector(971, NBIT_INC_TRI_SQU_SIN),	--68	44	d4
	conv_std_logic_vector(916, NBIT_INC_TRI_SQU_SIN),	--69	45	 4
	conv_std_logic_vector(865, NBIT_INC_TRI_SQU_SIN),	--70	46	14
	conv_std_logic_vector(816, NBIT_INC_TRI_SQU_SIN),	--71	47	24
	conv_std_logic_vector(771, NBIT_INC_TRI_SQU_SIN),	--72	48	45
	conv_std_logic_vector(727, NBIT_INC_TRI_SQU_SIN),	--73	49	55
	conv_std_logic_vector(687, NBIT_INC_TRI_SQU_SIN),	--74	4a	65
	conv_std_logic_vector(648, NBIT_INC_TRI_SQU_SIN),	--75	4b	75
	conv_std_logic_vector(612, NBIT_INC_TRI_SQU_SIN),	--76	4c	85
	conv_std_logic_vector(577, NBIT_INC_TRI_SQU_SIN),	--77	4d	a5
	conv_std_logic_vector(545, NBIT_INC_TRI_SQU_SIN),	--78	4e	b5
	conv_std_logic_vector(514, NBIT_INC_TRI_SQU_SIN),	--79	4f	c5
	conv_std_logic_vector(485, NBIT_INC_TRI_SQU_SIN),	--80	50	d5
	conv_std_logic_vector(458, NBIT_INC_TRI_SQU_SIN),	--81	51	 5
	conv_std_logic_vector(432, NBIT_INC_TRI_SQU_SIN),	--82	52	15
	conv_std_logic_vector(408, NBIT_INC_TRI_SQU_SIN),	--83	53	25
	conv_std_logic_vector(385, NBIT_INC_TRI_SQU_SIN),	--84	54	46
	conv_std_logic_vector(364, NBIT_INC_TRI_SQU_SIN),	--85	55	56
	conv_std_logic_vector(343, NBIT_INC_TRI_SQU_SIN),	--86	56	66
	conv_std_logic_vector(324, NBIT_INC_TRI_SQU_SIN),	--87	57	76
	conv_std_logic_vector(306, NBIT_INC_TRI_SQU_SIN),	--88	58	86
	conv_std_logic_vector(289, NBIT_INC_TRI_SQU_SIN),	--89	59	a6
	conv_std_logic_vector(272, NBIT_INC_TRI_SQU_SIN),	--90	5a	b6
	conv_std_logic_vector(257, NBIT_INC_TRI_SQU_SIN),	--91	5b	c6
	conv_std_logic_vector(243, NBIT_INC_TRI_SQU_SIN),	--92	5c	d6
	conv_std_logic_vector(229, NBIT_INC_TRI_SQU_SIN),	--93	5d	 6
	conv_std_logic_vector(216, NBIT_INC_TRI_SQU_SIN),	--94	5e	16
	conv_std_logic_vector(204, NBIT_INC_TRI_SQU_SIN),	--95	5f	26
	conv_std_logic_vector(193, NBIT_INC_TRI_SQU_SIN),	--96	60	47
	conv_std_logic_vector(182, NBIT_INC_TRI_SQU_SIN),	--97	61	57
	conv_std_logic_vector(172, NBIT_INC_TRI_SQU_SIN),	--98	62	67
	conv_std_logic_vector(162, NBIT_INC_TRI_SQU_SIN),	--99	63	77
	conv_std_logic_vector(153, NBIT_INC_TRI_SQU_SIN),	--100	64	87
	conv_std_logic_vector(144, NBIT_INC_TRI_SQU_SIN),	--101	65	a7
	conv_std_logic_vector(136, NBIT_INC_TRI_SQU_SIN),	--102	66	b7
	conv_std_logic_vector(129, NBIT_INC_TRI_SQU_SIN),	--103	67	c7
	conv_std_logic_vector(121, NBIT_INC_TRI_SQU_SIN),	--104	68	d7
	conv_std_logic_vector(115, NBIT_INC_TRI_SQU_SIN),	--105	69	 7
	conv_std_logic_vector(108, NBIT_INC_TRI_SQU_SIN),	--106	6a	17
	conv_std_logic_vector(102, NBIT_INC_TRI_SQU_SIN),	--107	6b	27
	conv_std_logic_vector(96, NBIT_INC_TRI_SQU_SIN),	--108	6c	48
	conv_std_logic_vector(91, NBIT_INC_TRI_SQU_SIN),	--109	6d	58
	conv_std_logic_vector(86, NBIT_INC_TRI_SQU_SIN),	--110	6e	68
	conv_std_logic_vector(81, NBIT_INC_TRI_SQU_SIN),	--111	6f	78
	conv_std_logic_vector(76, NBIT_INC_TRI_SQU_SIN),	--112	70	88
	conv_std_logic_vector(72, NBIT_INC_TRI_SQU_SIN),	--113	71	a8
	conv_std_logic_vector(68, NBIT_INC_TRI_SQU_SIN),	--114	72	b8
	conv_std_logic_vector(64, NBIT_INC_TRI_SQU_SIN),	--115	73	c8
	conv_std_logic_vector(61, NBIT_INC_TRI_SQU_SIN),	--116	74	d8
	conv_std_logic_vector(57, NBIT_INC_TRI_SQU_SIN),	--117	75	 8
	conv_std_logic_vector(54, NBIT_INC_TRI_SQU_SIN),	--118	76	18
	conv_std_logic_vector(51, NBIT_INC_TRI_SQU_SIN),	--119	77	28
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--120	78	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--121	79	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--122	7a	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--123	7b	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--124	7c	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--125	7d	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN),	--126	7e	 0
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN));	--127	7f	 0

  constant rom_freq_debug_tri_squ_sin : rom_freq_tri_squ_sin_t := (
	conv_std_logic_vector(127, NBIT_INC_TRI_SQU_SIN),	--0	 0
	conv_std_logic_vector(126, NBIT_INC_TRI_SQU_SIN),	--1	 1
	conv_std_logic_vector(125, NBIT_INC_TRI_SQU_SIN),	--2	 2
	conv_std_logic_vector(124, NBIT_INC_TRI_SQU_SIN),	--3	 3
	conv_std_logic_vector(123, NBIT_INC_TRI_SQU_SIN),	--4	 4
	conv_std_logic_vector(122, NBIT_INC_TRI_SQU_SIN),	--5	 5
	conv_std_logic_vector(121, NBIT_INC_TRI_SQU_SIN),	--6	 6
	conv_std_logic_vector(120, NBIT_INC_TRI_SQU_SIN),	--7	 7
	conv_std_logic_vector(119, NBIT_INC_TRI_SQU_SIN),	--8	 8
	conv_std_logic_vector(118, NBIT_INC_TRI_SQU_SIN),	--9	 9
	conv_std_logic_vector(117, NBIT_INC_TRI_SQU_SIN),	--10	 a
	conv_std_logic_vector(116, NBIT_INC_TRI_SQU_SIN),	--11	 b
	conv_std_logic_vector(115, NBIT_INC_TRI_SQU_SIN),	--12	 c
	conv_std_logic_vector(114, NBIT_INC_TRI_SQU_SIN),	--13	 d
	conv_std_logic_vector(113, NBIT_INC_TRI_SQU_SIN),	--14	 e
	conv_std_logic_vector(112, NBIT_INC_TRI_SQU_SIN),	--15	 f
	conv_std_logic_vector(111, NBIT_INC_TRI_SQU_SIN),	--16	10
	conv_std_logic_vector(110, NBIT_INC_TRI_SQU_SIN),	--17	11
	conv_std_logic_vector(109, NBIT_INC_TRI_SQU_SIN),	--18	12
	conv_std_logic_vector(108, NBIT_INC_TRI_SQU_SIN),	--19	13
	conv_std_logic_vector(107, NBIT_INC_TRI_SQU_SIN),	--20	14
	conv_std_logic_vector(106, NBIT_INC_TRI_SQU_SIN),	--21	15
	conv_std_logic_vector(105, NBIT_INC_TRI_SQU_SIN),	--22	16
	conv_std_logic_vector(104, NBIT_INC_TRI_SQU_SIN),	--23	17
	conv_std_logic_vector(103, NBIT_INC_TRI_SQU_SIN),	--24	18
	conv_std_logic_vector(102, NBIT_INC_TRI_SQU_SIN),	--25	19
	conv_std_logic_vector(101, NBIT_INC_TRI_SQU_SIN),	--26	1a
	conv_std_logic_vector(100, NBIT_INC_TRI_SQU_SIN),	--27	1b
	conv_std_logic_vector(99, NBIT_INC_TRI_SQU_SIN),	--28	1c
	conv_std_logic_vector(98, NBIT_INC_TRI_SQU_SIN),	--29	1d
	conv_std_logic_vector(97, NBIT_INC_TRI_SQU_SIN),	--30	1e
	conv_std_logic_vector(96, NBIT_INC_TRI_SQU_SIN),	--31	1f
	conv_std_logic_vector(95, NBIT_INC_TRI_SQU_SIN),	--32	20
	conv_std_logic_vector(94, NBIT_INC_TRI_SQU_SIN),	--33	21
	conv_std_logic_vector(93, NBIT_INC_TRI_SQU_SIN),	--34	22
	conv_std_logic_vector(92, NBIT_INC_TRI_SQU_SIN),	--35	23
	conv_std_logic_vector(91, NBIT_INC_TRI_SQU_SIN),	--36	24
	conv_std_logic_vector(90, NBIT_INC_TRI_SQU_SIN),	--37	25
	conv_std_logic_vector(89, NBIT_INC_TRI_SQU_SIN),	--38	26
	conv_std_logic_vector(88, NBIT_INC_TRI_SQU_SIN),	--39	27
	conv_std_logic_vector(87, NBIT_INC_TRI_SQU_SIN),	--40	28
	conv_std_logic_vector(86, NBIT_INC_TRI_SQU_SIN),	--41	29
	conv_std_logic_vector(85, NBIT_INC_TRI_SQU_SIN),	--42	2a
	conv_std_logic_vector(84, NBIT_INC_TRI_SQU_SIN),	--43	2b
	conv_std_logic_vector(83, NBIT_INC_TRI_SQU_SIN),	--44	2c
	conv_std_logic_vector(82, NBIT_INC_TRI_SQU_SIN),	--45	2d
	conv_std_logic_vector(81, NBIT_INC_TRI_SQU_SIN),	--46	2e
	conv_std_logic_vector(80, NBIT_INC_TRI_SQU_SIN),	--47	2f
	conv_std_logic_vector(79, NBIT_INC_TRI_SQU_SIN),	--48	30
	conv_std_logic_vector(78, NBIT_INC_TRI_SQU_SIN),	--49	31
	conv_std_logic_vector(77, NBIT_INC_TRI_SQU_SIN),	--50	32
	conv_std_logic_vector(76, NBIT_INC_TRI_SQU_SIN),	--51	33
	conv_std_logic_vector(75, NBIT_INC_TRI_SQU_SIN),	--52	34
	conv_std_logic_vector(74, NBIT_INC_TRI_SQU_SIN),	--53	35
	conv_std_logic_vector(73, NBIT_INC_TRI_SQU_SIN),	--54	36
	conv_std_logic_vector(72, NBIT_INC_TRI_SQU_SIN),	--55	37
	conv_std_logic_vector(71, NBIT_INC_TRI_SQU_SIN),	--56	38
	conv_std_logic_vector(70, NBIT_INC_TRI_SQU_SIN),	--57	39
	conv_std_logic_vector(69, NBIT_INC_TRI_SQU_SIN),	--58	3a
	conv_std_logic_vector(68, NBIT_INC_TRI_SQU_SIN),	--59	3b
	conv_std_logic_vector(67, NBIT_INC_TRI_SQU_SIN),	--60	3c
	conv_std_logic_vector(66, NBIT_INC_TRI_SQU_SIN),	--61	3d
	conv_std_logic_vector(65, NBIT_INC_TRI_SQU_SIN),	--62	3e
	conv_std_logic_vector(64, NBIT_INC_TRI_SQU_SIN),	--63	3f
	conv_std_logic_vector(63, NBIT_INC_TRI_SQU_SIN),	--64	40
	conv_std_logic_vector(62, NBIT_INC_TRI_SQU_SIN),	--65	41
	conv_std_logic_vector(61, NBIT_INC_TRI_SQU_SIN),	--66	42
	conv_std_logic_vector(60, NBIT_INC_TRI_SQU_SIN),	--67	43
	conv_std_logic_vector(59, NBIT_INC_TRI_SQU_SIN),	--68	44
	conv_std_logic_vector(58, NBIT_INC_TRI_SQU_SIN),	--69	45
	conv_std_logic_vector(57, NBIT_INC_TRI_SQU_SIN),	--70	46
	conv_std_logic_vector(56, NBIT_INC_TRI_SQU_SIN),	--71	47
	conv_std_logic_vector(55, NBIT_INC_TRI_SQU_SIN),	--72	48
	conv_std_logic_vector(54, NBIT_INC_TRI_SQU_SIN),	--73	49
	conv_std_logic_vector(53, NBIT_INC_TRI_SQU_SIN),	--74	4a
	conv_std_logic_vector(52, NBIT_INC_TRI_SQU_SIN),	--75	4b
	conv_std_logic_vector(51, NBIT_INC_TRI_SQU_SIN),	--76	4c
	conv_std_logic_vector(50, NBIT_INC_TRI_SQU_SIN),	--77	4d
	conv_std_logic_vector(49, NBIT_INC_TRI_SQU_SIN),	--78	4e
	conv_std_logic_vector(48, NBIT_INC_TRI_SQU_SIN),	--79	4f
	conv_std_logic_vector(47, NBIT_INC_TRI_SQU_SIN),	--80	50
	conv_std_logic_vector(46, NBIT_INC_TRI_SQU_SIN),	--81	51
	conv_std_logic_vector(45, NBIT_INC_TRI_SQU_SIN),	--82	52
	conv_std_logic_vector(44, NBIT_INC_TRI_SQU_SIN),	--83	53
	conv_std_logic_vector(43, NBIT_INC_TRI_SQU_SIN),	--84	54
	conv_std_logic_vector(42, NBIT_INC_TRI_SQU_SIN),	--85	55
	conv_std_logic_vector(41, NBIT_INC_TRI_SQU_SIN),	--86	56
	conv_std_logic_vector(40, NBIT_INC_TRI_SQU_SIN),	--87	57
	conv_std_logic_vector(39, NBIT_INC_TRI_SQU_SIN),	--88	58
	conv_std_logic_vector(38, NBIT_INC_TRI_SQU_SIN),	--89	59
	conv_std_logic_vector(37, NBIT_INC_TRI_SQU_SIN),	--90	5a
	conv_std_logic_vector(36, NBIT_INC_TRI_SQU_SIN),	--91	5b
	conv_std_logic_vector(35, NBIT_INC_TRI_SQU_SIN),	--92	5c
	conv_std_logic_vector(34, NBIT_INC_TRI_SQU_SIN),	--93	5d
	conv_std_logic_vector(33, NBIT_INC_TRI_SQU_SIN),	--94	5e
	conv_std_logic_vector(32, NBIT_INC_TRI_SQU_SIN),	--95	5f
	conv_std_logic_vector(31, NBIT_INC_TRI_SQU_SIN),	--96	60
	conv_std_logic_vector(30, NBIT_INC_TRI_SQU_SIN),	--97	61
	conv_std_logic_vector(29, NBIT_INC_TRI_SQU_SIN),	--98	62
	conv_std_logic_vector(28, NBIT_INC_TRI_SQU_SIN),	--99	63
	conv_std_logic_vector(27, NBIT_INC_TRI_SQU_SIN),	--100	64
	conv_std_logic_vector(26, NBIT_INC_TRI_SQU_SIN),	--101	65
	conv_std_logic_vector(25, NBIT_INC_TRI_SQU_SIN),	--102	66
	conv_std_logic_vector(24, NBIT_INC_TRI_SQU_SIN),	--103	67
	conv_std_logic_vector(23, NBIT_INC_TRI_SQU_SIN),	--104	68
	conv_std_logic_vector(22, NBIT_INC_TRI_SQU_SIN),	--105	69
	conv_std_logic_vector(21, NBIT_INC_TRI_SQU_SIN),	--106	6a
	conv_std_logic_vector(20, NBIT_INC_TRI_SQU_SIN),	--107	6b
	conv_std_logic_vector(19, NBIT_INC_TRI_SQU_SIN),	--108	6c
	conv_std_logic_vector(18, NBIT_INC_TRI_SQU_SIN),	--109	6d
	conv_std_logic_vector(17, NBIT_INC_TRI_SQU_SIN),	--110	6e
	conv_std_logic_vector(16, NBIT_INC_TRI_SQU_SIN),	--111	6f
	conv_std_logic_vector(15, NBIT_INC_TRI_SQU_SIN),	--112	70
	conv_std_logic_vector(14, NBIT_INC_TRI_SQU_SIN),	--113	71
	conv_std_logic_vector(13, NBIT_INC_TRI_SQU_SIN),	--114	72
	conv_std_logic_vector(12, NBIT_INC_TRI_SQU_SIN),	--115	73
	conv_std_logic_vector(11, NBIT_INC_TRI_SQU_SIN),	--116	74
	conv_std_logic_vector(10, NBIT_INC_TRI_SQU_SIN),	--117	75
	conv_std_logic_vector(9, NBIT_INC_TRI_SQU_SIN),	--118	76
	conv_std_logic_vector(8, NBIT_INC_TRI_SQU_SIN),	--119	77
	conv_std_logic_vector(7, NBIT_INC_TRI_SQU_SIN),	--120	78
	conv_std_logic_vector(6, NBIT_INC_TRI_SQU_SIN),	--121	79
	conv_std_logic_vector(5, NBIT_INC_TRI_SQU_SIN),	--122	7a
	conv_std_logic_vector(4, NBIT_INC_TRI_SQU_SIN),	--123	7b
	conv_std_logic_vector(3, NBIT_INC_TRI_SQU_SIN),	--124	7c
	conv_std_logic_vector(2, NBIT_INC_TRI_SQU_SIN),	--125	7d
	conv_std_logic_vector(1, NBIT_INC_TRI_SQU_SIN),	--126	7e
	conv_std_logic_vector(0, NBIT_INC_TRI_SQU_SIN));	--127	7f

end package;
