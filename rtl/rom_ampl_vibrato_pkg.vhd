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

package rom_ampl_vibrato_pkg is

  constant NBIT_WAVE_VIBRATO : integer := 11;
  constant N_VAL_VIBRATO : integer := 256;
  type rom_ampl_vibrato_t is array (0 to N_VAL_VIBRATO-1) of std_logic_vector(NBIT_WAVE_VIBRATO-1 downto 0);

  constant rom_ampl_vibrato : rom_ampl_vibrato_t := (
	conv_std_logic_vector(0, NBIT_WAVE_VIBRATO), --0
	conv_std_logic_vector(6, NBIT_WAVE_VIBRATO), --1
	conv_std_logic_vector(13, NBIT_WAVE_VIBRATO), --2
	conv_std_logic_vector(19, NBIT_WAVE_VIBRATO), --3
	conv_std_logic_vector(25, NBIT_WAVE_VIBRATO), --4
	conv_std_logic_vector(31, NBIT_WAVE_VIBRATO), --5
	conv_std_logic_vector(38, NBIT_WAVE_VIBRATO), --6
	conv_std_logic_vector(44, NBIT_WAVE_VIBRATO), --7
	conv_std_logic_vector(50, NBIT_WAVE_VIBRATO), --8
	conv_std_logic_vector(56, NBIT_WAVE_VIBRATO), --9
	conv_std_logic_vector(63, NBIT_WAVE_VIBRATO), --10
	conv_std_logic_vector(69, NBIT_WAVE_VIBRATO), --11
	conv_std_logic_vector(75, NBIT_WAVE_VIBRATO), --12
	conv_std_logic_vector(82, NBIT_WAVE_VIBRATO), --13
	conv_std_logic_vector(88, NBIT_WAVE_VIBRATO), --14
	conv_std_logic_vector(94, NBIT_WAVE_VIBRATO), --15
	conv_std_logic_vector(100, NBIT_WAVE_VIBRATO), --16
	conv_std_logic_vector(107, NBIT_WAVE_VIBRATO), --17
	conv_std_logic_vector(113, NBIT_WAVE_VIBRATO), --18
	conv_std_logic_vector(119, NBIT_WAVE_VIBRATO), --19
	conv_std_logic_vector(125, NBIT_WAVE_VIBRATO), --20
	conv_std_logic_vector(131, NBIT_WAVE_VIBRATO), --21
	conv_std_logic_vector(138, NBIT_WAVE_VIBRATO), --22
	conv_std_logic_vector(144, NBIT_WAVE_VIBRATO), --23
	conv_std_logic_vector(150, NBIT_WAVE_VIBRATO), --24
	conv_std_logic_vector(156, NBIT_WAVE_VIBRATO), --25
	conv_std_logic_vector(163, NBIT_WAVE_VIBRATO), --26
	conv_std_logic_vector(169, NBIT_WAVE_VIBRATO), --27
	conv_std_logic_vector(175, NBIT_WAVE_VIBRATO), --28
	conv_std_logic_vector(181, NBIT_WAVE_VIBRATO), --29
	conv_std_logic_vector(187, NBIT_WAVE_VIBRATO), --30
	conv_std_logic_vector(193, NBIT_WAVE_VIBRATO), --31
	conv_std_logic_vector(200, NBIT_WAVE_VIBRATO), --32
	conv_std_logic_vector(206, NBIT_WAVE_VIBRATO), --33
	conv_std_logic_vector(212, NBIT_WAVE_VIBRATO), --34
	conv_std_logic_vector(218, NBIT_WAVE_VIBRATO), --35
	conv_std_logic_vector(224, NBIT_WAVE_VIBRATO), --36
	conv_std_logic_vector(230, NBIT_WAVE_VIBRATO), --37
	conv_std_logic_vector(236, NBIT_WAVE_VIBRATO), --38
	conv_std_logic_vector(242, NBIT_WAVE_VIBRATO), --39
	conv_std_logic_vector(249, NBIT_WAVE_VIBRATO), --40
	conv_std_logic_vector(255, NBIT_WAVE_VIBRATO), --41
	conv_std_logic_vector(261, NBIT_WAVE_VIBRATO), --42
	conv_std_logic_vector(267, NBIT_WAVE_VIBRATO), --43
	conv_std_logic_vector(273, NBIT_WAVE_VIBRATO), --44
	conv_std_logic_vector(279, NBIT_WAVE_VIBRATO), --45
	conv_std_logic_vector(285, NBIT_WAVE_VIBRATO), --46
	conv_std_logic_vector(291, NBIT_WAVE_VIBRATO), --47
	conv_std_logic_vector(297, NBIT_WAVE_VIBRATO), --48
	conv_std_logic_vector(303, NBIT_WAVE_VIBRATO), --49
	conv_std_logic_vector(309, NBIT_WAVE_VIBRATO), --50
	conv_std_logic_vector(315, NBIT_WAVE_VIBRATO), --51
	conv_std_logic_vector(321, NBIT_WAVE_VIBRATO), --52
	conv_std_logic_vector(327, NBIT_WAVE_VIBRATO), --53
	conv_std_logic_vector(333, NBIT_WAVE_VIBRATO), --54
	conv_std_logic_vector(339, NBIT_WAVE_VIBRATO), --55
	conv_std_logic_vector(345, NBIT_WAVE_VIBRATO), --56
	conv_std_logic_vector(351, NBIT_WAVE_VIBRATO), --57
	conv_std_logic_vector(356, NBIT_WAVE_VIBRATO), --58
	conv_std_logic_vector(362, NBIT_WAVE_VIBRATO), --59
	conv_std_logic_vector(368, NBIT_WAVE_VIBRATO), --60
	conv_std_logic_vector(374, NBIT_WAVE_VIBRATO), --61
	conv_std_logic_vector(380, NBIT_WAVE_VIBRATO), --62
	conv_std_logic_vector(386, NBIT_WAVE_VIBRATO), --63
	conv_std_logic_vector(391, NBIT_WAVE_VIBRATO), --64
	conv_std_logic_vector(397, NBIT_WAVE_VIBRATO), --65
	conv_std_logic_vector(403, NBIT_WAVE_VIBRATO), --66
	conv_std_logic_vector(409, NBIT_WAVE_VIBRATO), --67
	conv_std_logic_vector(415, NBIT_WAVE_VIBRATO), --68
	conv_std_logic_vector(420, NBIT_WAVE_VIBRATO), --69
	conv_std_logic_vector(426, NBIT_WAVE_VIBRATO), --70
	conv_std_logic_vector(432, NBIT_WAVE_VIBRATO), --71
	conv_std_logic_vector(437, NBIT_WAVE_VIBRATO), --72
	conv_std_logic_vector(443, NBIT_WAVE_VIBRATO), --73
	conv_std_logic_vector(449, NBIT_WAVE_VIBRATO), --74
	conv_std_logic_vector(454, NBIT_WAVE_VIBRATO), --75
	conv_std_logic_vector(460, NBIT_WAVE_VIBRATO), --76
	conv_std_logic_vector(466, NBIT_WAVE_VIBRATO), --77
	conv_std_logic_vector(471, NBIT_WAVE_VIBRATO), --78
	conv_std_logic_vector(477, NBIT_WAVE_VIBRATO), --79
	conv_std_logic_vector(482, NBIT_WAVE_VIBRATO), --80
	conv_std_logic_vector(488, NBIT_WAVE_VIBRATO), --81
	conv_std_logic_vector(493, NBIT_WAVE_VIBRATO), --82
	conv_std_logic_vector(499, NBIT_WAVE_VIBRATO), --83
	conv_std_logic_vector(504, NBIT_WAVE_VIBRATO), --84
	conv_std_logic_vector(510, NBIT_WAVE_VIBRATO), --85
	conv_std_logic_vector(515, NBIT_WAVE_VIBRATO), --86
	conv_std_logic_vector(521, NBIT_WAVE_VIBRATO), --87
	conv_std_logic_vector(526, NBIT_WAVE_VIBRATO), --88
	conv_std_logic_vector(531, NBIT_WAVE_VIBRATO), --89
	conv_std_logic_vector(537, NBIT_WAVE_VIBRATO), --90
	conv_std_logic_vector(542, NBIT_WAVE_VIBRATO), --91
	conv_std_logic_vector(547, NBIT_WAVE_VIBRATO), --92
	conv_std_logic_vector(553, NBIT_WAVE_VIBRATO), --93
	conv_std_logic_vector(558, NBIT_WAVE_VIBRATO), --94
	conv_std_logic_vector(563, NBIT_WAVE_VIBRATO), --95
	conv_std_logic_vector(568, NBIT_WAVE_VIBRATO), --96
	conv_std_logic_vector(574, NBIT_WAVE_VIBRATO), --97
	conv_std_logic_vector(579, NBIT_WAVE_VIBRATO), --98
	conv_std_logic_vector(584, NBIT_WAVE_VIBRATO), --99
	conv_std_logic_vector(589, NBIT_WAVE_VIBRATO), --100
	conv_std_logic_vector(594, NBIT_WAVE_VIBRATO), --101
	conv_std_logic_vector(599, NBIT_WAVE_VIBRATO), --102
	conv_std_logic_vector(604, NBIT_WAVE_VIBRATO), --103
	conv_std_logic_vector(609, NBIT_WAVE_VIBRATO), --104
	conv_std_logic_vector(614, NBIT_WAVE_VIBRATO), --105
	conv_std_logic_vector(619, NBIT_WAVE_VIBRATO), --106
	conv_std_logic_vector(624, NBIT_WAVE_VIBRATO), --107
	conv_std_logic_vector(629, NBIT_WAVE_VIBRATO), --108
	conv_std_logic_vector(634, NBIT_WAVE_VIBRATO), --109
	conv_std_logic_vector(639, NBIT_WAVE_VIBRATO), --110
	conv_std_logic_vector(644, NBIT_WAVE_VIBRATO), --111
	conv_std_logic_vector(649, NBIT_WAVE_VIBRATO), --112
	conv_std_logic_vector(654, NBIT_WAVE_VIBRATO), --113
	conv_std_logic_vector(659, NBIT_WAVE_VIBRATO), --114
	conv_std_logic_vector(663, NBIT_WAVE_VIBRATO), --115
	conv_std_logic_vector(668, NBIT_WAVE_VIBRATO), --116
	conv_std_logic_vector(673, NBIT_WAVE_VIBRATO), --117
	conv_std_logic_vector(678, NBIT_WAVE_VIBRATO), --118
	conv_std_logic_vector(682, NBIT_WAVE_VIBRATO), --119
	conv_std_logic_vector(687, NBIT_WAVE_VIBRATO), --120
	conv_std_logic_vector(692, NBIT_WAVE_VIBRATO), --121
	conv_std_logic_vector(696, NBIT_WAVE_VIBRATO), --122
	conv_std_logic_vector(701, NBIT_WAVE_VIBRATO), --123
	conv_std_logic_vector(705, NBIT_WAVE_VIBRATO), --124
	conv_std_logic_vector(710, NBIT_WAVE_VIBRATO), --125
	conv_std_logic_vector(714, NBIT_WAVE_VIBRATO), --126
	conv_std_logic_vector(719, NBIT_WAVE_VIBRATO), --127
	conv_std_logic_vector(723, NBIT_WAVE_VIBRATO), --128
	conv_std_logic_vector(728, NBIT_WAVE_VIBRATO), --129
	conv_std_logic_vector(732, NBIT_WAVE_VIBRATO), --130
	conv_std_logic_vector(737, NBIT_WAVE_VIBRATO), --131
	conv_std_logic_vector(741, NBIT_WAVE_VIBRATO), --132
	conv_std_logic_vector(745, NBIT_WAVE_VIBRATO), --133
	conv_std_logic_vector(750, NBIT_WAVE_VIBRATO), --134
	conv_std_logic_vector(754, NBIT_WAVE_VIBRATO), --135
	conv_std_logic_vector(758, NBIT_WAVE_VIBRATO), --136
	conv_std_logic_vector(762, NBIT_WAVE_VIBRATO), --137
	conv_std_logic_vector(766, NBIT_WAVE_VIBRATO), --138
	conv_std_logic_vector(771, NBIT_WAVE_VIBRATO), --139
	conv_std_logic_vector(775, NBIT_WAVE_VIBRATO), --140
	conv_std_logic_vector(779, NBIT_WAVE_VIBRATO), --141
	conv_std_logic_vector(783, NBIT_WAVE_VIBRATO), --142
	conv_std_logic_vector(787, NBIT_WAVE_VIBRATO), --143
	conv_std_logic_vector(791, NBIT_WAVE_VIBRATO), --144
	conv_std_logic_vector(795, NBIT_WAVE_VIBRATO), --145
	conv_std_logic_vector(799, NBIT_WAVE_VIBRATO), --146
	conv_std_logic_vector(803, NBIT_WAVE_VIBRATO), --147
	conv_std_logic_vector(806, NBIT_WAVE_VIBRATO), --148
	conv_std_logic_vector(810, NBIT_WAVE_VIBRATO), --149
	conv_std_logic_vector(814, NBIT_WAVE_VIBRATO), --150
	conv_std_logic_vector(818, NBIT_WAVE_VIBRATO), --151
	conv_std_logic_vector(822, NBIT_WAVE_VIBRATO), --152
	conv_std_logic_vector(825, NBIT_WAVE_VIBRATO), --153
	conv_std_logic_vector(829, NBIT_WAVE_VIBRATO), --154
	conv_std_logic_vector(833, NBIT_WAVE_VIBRATO), --155
	conv_std_logic_vector(836, NBIT_WAVE_VIBRATO), --156
	conv_std_logic_vector(840, NBIT_WAVE_VIBRATO), --157
	conv_std_logic_vector(844, NBIT_WAVE_VIBRATO), --158
	conv_std_logic_vector(847, NBIT_WAVE_VIBRATO), --159
	conv_std_logic_vector(851, NBIT_WAVE_VIBRATO), --160
	conv_std_logic_vector(854, NBIT_WAVE_VIBRATO), --161
	conv_std_logic_vector(858, NBIT_WAVE_VIBRATO), --162
	conv_std_logic_vector(861, NBIT_WAVE_VIBRATO), --163
	conv_std_logic_vector(864, NBIT_WAVE_VIBRATO), --164
	conv_std_logic_vector(868, NBIT_WAVE_VIBRATO), --165
	conv_std_logic_vector(871, NBIT_WAVE_VIBRATO), --166
	conv_std_logic_vector(874, NBIT_WAVE_VIBRATO), --167
	conv_std_logic_vector(877, NBIT_WAVE_VIBRATO), --168
	conv_std_logic_vector(881, NBIT_WAVE_VIBRATO), --169
	conv_std_logic_vector(884, NBIT_WAVE_VIBRATO), --170
	conv_std_logic_vector(887, NBIT_WAVE_VIBRATO), --171
	conv_std_logic_vector(890, NBIT_WAVE_VIBRATO), --172
	conv_std_logic_vector(893, NBIT_WAVE_VIBRATO), --173
	conv_std_logic_vector(896, NBIT_WAVE_VIBRATO), --174
	conv_std_logic_vector(899, NBIT_WAVE_VIBRATO), --175
	conv_std_logic_vector(902, NBIT_WAVE_VIBRATO), --176
	conv_std_logic_vector(905, NBIT_WAVE_VIBRATO), --177
	conv_std_logic_vector(908, NBIT_WAVE_VIBRATO), --178
	conv_std_logic_vector(911, NBIT_WAVE_VIBRATO), --179
	conv_std_logic_vector(914, NBIT_WAVE_VIBRATO), --180
	conv_std_logic_vector(917, NBIT_WAVE_VIBRATO), --181
	conv_std_logic_vector(919, NBIT_WAVE_VIBRATO), --182
	conv_std_logic_vector(922, NBIT_WAVE_VIBRATO), --183
	conv_std_logic_vector(925, NBIT_WAVE_VIBRATO), --184
	conv_std_logic_vector(927, NBIT_WAVE_VIBRATO), --185
	conv_std_logic_vector(930, NBIT_WAVE_VIBRATO), --186
	conv_std_logic_vector(933, NBIT_WAVE_VIBRATO), --187
	conv_std_logic_vector(935, NBIT_WAVE_VIBRATO), --188
	conv_std_logic_vector(938, NBIT_WAVE_VIBRATO), --189
	conv_std_logic_vector(940, NBIT_WAVE_VIBRATO), --190
	conv_std_logic_vector(943, NBIT_WAVE_VIBRATO), --191
	conv_std_logic_vector(945, NBIT_WAVE_VIBRATO), --192
	conv_std_logic_vector(948, NBIT_WAVE_VIBRATO), --193
	conv_std_logic_vector(950, NBIT_WAVE_VIBRATO), --194
	conv_std_logic_vector(952, NBIT_WAVE_VIBRATO), --195
	conv_std_logic_vector(954, NBIT_WAVE_VIBRATO), --196
	conv_std_logic_vector(957, NBIT_WAVE_VIBRATO), --197
	conv_std_logic_vector(959, NBIT_WAVE_VIBRATO), --198
	conv_std_logic_vector(961, NBIT_WAVE_VIBRATO), --199
	conv_std_logic_vector(963, NBIT_WAVE_VIBRATO), --200
	conv_std_logic_vector(965, NBIT_WAVE_VIBRATO), --201
	conv_std_logic_vector(967, NBIT_WAVE_VIBRATO), --202
	conv_std_logic_vector(969, NBIT_WAVE_VIBRATO), --203
	conv_std_logic_vector(971, NBIT_WAVE_VIBRATO), --204
	conv_std_logic_vector(973, NBIT_WAVE_VIBRATO), --205
	conv_std_logic_vector(975, NBIT_WAVE_VIBRATO), --206
	conv_std_logic_vector(977, NBIT_WAVE_VIBRATO), --207
	conv_std_logic_vector(979, NBIT_WAVE_VIBRATO), --208
	conv_std_logic_vector(981, NBIT_WAVE_VIBRATO), --209
	conv_std_logic_vector(983, NBIT_WAVE_VIBRATO), --210
	conv_std_logic_vector(984, NBIT_WAVE_VIBRATO), --211
	conv_std_logic_vector(986, NBIT_WAVE_VIBRATO), --212
	conv_std_logic_vector(988, NBIT_WAVE_VIBRATO), --213
	conv_std_logic_vector(989, NBIT_WAVE_VIBRATO), --214
	conv_std_logic_vector(991, NBIT_WAVE_VIBRATO), --215
	conv_std_logic_vector(992, NBIT_WAVE_VIBRATO), --216
	conv_std_logic_vector(994, NBIT_WAVE_VIBRATO), --217
	conv_std_logic_vector(995, NBIT_WAVE_VIBRATO), --218
	conv_std_logic_vector(997, NBIT_WAVE_VIBRATO), --219
	conv_std_logic_vector(998, NBIT_WAVE_VIBRATO), --220
	conv_std_logic_vector(999, NBIT_WAVE_VIBRATO), --221
	conv_std_logic_vector(1001, NBIT_WAVE_VIBRATO), --222
	conv_std_logic_vector(1002, NBIT_WAVE_VIBRATO), --223
	conv_std_logic_vector(1003, NBIT_WAVE_VIBRATO), --224
	conv_std_logic_vector(1005, NBIT_WAVE_VIBRATO), --225
	conv_std_logic_vector(1006, NBIT_WAVE_VIBRATO), --226
	conv_std_logic_vector(1007, NBIT_WAVE_VIBRATO), --227
	conv_std_logic_vector(1008, NBIT_WAVE_VIBRATO), --228
	conv_std_logic_vector(1009, NBIT_WAVE_VIBRATO), --229
	conv_std_logic_vector(1010, NBIT_WAVE_VIBRATO), --230
	conv_std_logic_vector(1011, NBIT_WAVE_VIBRATO), --231
	conv_std_logic_vector(1012, NBIT_WAVE_VIBRATO), --232
	conv_std_logic_vector(1013, NBIT_WAVE_VIBRATO), --233
	conv_std_logic_vector(1014, NBIT_WAVE_VIBRATO), --234
	conv_std_logic_vector(1015, NBIT_WAVE_VIBRATO), --235
	conv_std_logic_vector(1015, NBIT_WAVE_VIBRATO), --236
	conv_std_logic_vector(1016, NBIT_WAVE_VIBRATO), --237
	conv_std_logic_vector(1017, NBIT_WAVE_VIBRATO), --238
	conv_std_logic_vector(1017, NBIT_WAVE_VIBRATO), --239
	conv_std_logic_vector(1018, NBIT_WAVE_VIBRATO), --240
	conv_std_logic_vector(1019, NBIT_WAVE_VIBRATO), --241
	conv_std_logic_vector(1019, NBIT_WAVE_VIBRATO), --242
	conv_std_logic_vector(1020, NBIT_WAVE_VIBRATO), --243
	conv_std_logic_vector(1020, NBIT_WAVE_VIBRATO), --244
	conv_std_logic_vector(1021, NBIT_WAVE_VIBRATO), --245
	conv_std_logic_vector(1021, NBIT_WAVE_VIBRATO), --246
	conv_std_logic_vector(1021, NBIT_WAVE_VIBRATO), --247
	conv_std_logic_vector(1022, NBIT_WAVE_VIBRATO), --248
	conv_std_logic_vector(1022, NBIT_WAVE_VIBRATO), --249
	conv_std_logic_vector(1022, NBIT_WAVE_VIBRATO), --250
	conv_std_logic_vector(1023, NBIT_WAVE_VIBRATO), --251
	conv_std_logic_vector(1023, NBIT_WAVE_VIBRATO), --252
	conv_std_logic_vector(1023, NBIT_WAVE_VIBRATO), --253
	conv_std_logic_vector(1023, NBIT_WAVE_VIBRATO), --254
	conv_std_logic_vector(1023, NBIT_WAVE_VIBRATO)); --255

end package;
