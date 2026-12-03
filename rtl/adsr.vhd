-------------------------------------------------------------------------------
-- Title      : Exponential Attack Decay Sustain Release (ADSR) model
-- Project    : PoliSynth
-------------------------------------------------------------------------------
-- File       : adsr.vhd
-- Author     : Maurizio MARTINA
-- Company    : Politecnico di Torino
-- Created    : 2026-06-12
-- Last update: 2026-06-12
-- Platform   : Terasic DE1-SoC board
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: This module implements a low complexity exponential ADSR
-- circuit based on Piece Wise Linear (PWL) approximation of the exponential.
-- The circuit relies on a finite state machine that based on the
-- valid in (VIN) signal and some internal counters moves through 5 states:
-- IDLE, ATTACK, DECAY, SUSTAIN and RELEASE. During ATTACK, DECAY and RELEASE a
-- counter (step counter) is incremented at each clock cycle till a certain threshold. When
-- the step counter reaches a threshold it restarts and concurrently it increments
-- (ATTACK) or decrements (DECAY/RELEASE) the value of the envelope counter. When the
-- envelope counter reaches a certain threshold a PWL counter is incremented. The value
-- of the PWL counter changes the step counter threshold, so it changes the slope of the
-- envelope and it changes also the next threshold of the envelope counter.
-- Once the approximation is good enough, the envelope counter thresholds are
-- independent of the ATTACK, DECAY and RELEASE delay, which determines instead
-- the step counter threshold values. To limit the complexity of the circuit
-- the thresholds have been computed for a 1 ms delay and with simple shifts
-- one derives thresholds for higher delays, with the constraint that the new
-- delay can only be twice or half the previous one (i.e. 1 ms, 2 ms, 4 ms, 8
-- ms, ...)
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.prj_pkg.all;

entity adsr is
  generic (
    NBIT_DATA : integer := 6;
    NBIT_IDX  : integer := 4;
    MAX_IDX : integer := 14);
  port (
    CLK  : in  std_logic;
    RSTn : in  std_logic;
--    DIN  : in  std_logic_vector(NBIT_DATA-1 downto 0);
    VIN  : in  std_logic;
    A_T_IDX : in std_logic_vector(NBIT_IDX-1 downto 0);
    D_T_IDX : in std_logic_vector(NBIT_IDX-1 downto 0);
    S_LEVEL : in std_logic_vector(NBIT_DATA-1 downto 0);
    R_T_IDX : in std_logic_vector(NBIT_IDX-1 downto 0);
    DOUT : out std_logic_vector(NBIT_DATA-1 downto 0);
    VOUT : out std_logic);
end entity adsr;

architecture beh of adsr is

  constant cNBIT_CNT : integer := 28;

  constant cSTEP_THR0 : integer := 191-1;

  constant cLOG2_N_PWL : integer := 3;
  constant cN_PWL : integer := 7;  

  type tSTEP_THR0_V is array (0 to MAX_IDX) of std_logic_vector(cNBIT_CNT-1 downto 0);
  type tSTEP_THRi_V is array (0 to cN_PWL-1) of std_logic_vector(cNBIT_CNT-1 downto 0);  
  type tVAL_THR_V is array (0 to cN_PWL-1) of std_logic_vector(NBIT_DATA-1 downto 0);
  
  function init_Step_Thr0_V
    return tSTEP_THR0_V is
    variable val : tSTEP_THR0_V;
  begin  -- function init_Step_Thr_V
    val(0) := conv_std_logic_vector(cSTEP_THR0, cNBIT_CNT);    
    for idx in 1 to MAX_IDX loop
      val(idx) := val(idx-1)(cNBIT_CNT-2 downto 0) & '1';
    end loop;  -- idx
    return val;
  end function init_Step_Thr0_V;

  constant cSTEP_THR0_V : tSTEP_THR0_V := init_Step_Thr0_V;
  constant cVAL_THR_V : tVAL_THR_V := (conv_std_logic_vector(16-1, NBIT_DATA),
                                       conv_std_logic_vector(40-1, NBIT_DATA),
                                       conv_std_logic_vector(52-1, NBIT_DATA),
                                       conv_std_logic_vector(60-1, NBIT_DATA),
                                       conv_std_logic_vector(62-1, NBIT_DATA),
                                       conv_std_logic_vector(63-1, NBIT_DATA),
                                       conv_std_logic_vector(64-1, NBIT_DATA));

  constant cVAL_MAX : std_logic_vector(NBIT_DATA-1 downto 0) := conv_std_logic_vector(2**NBIT_DATA-1, NBIT_DATA);
  constant cVAL_MIN : std_logic_vector(NBIT_DATA-1 downto 0) := conv_std_logic_vector(0, NBIT_DATA);
  
  
  type tState is (IDLE_S, ATTACK_S, DECAY_S, SUSTAIN_S, RELEASE_S);
  signal sState : tState;

  signal sCnt_step : std_logic_vector(cNBIT_CNT-1 downto 0);
  signal sCnt_step_thr0 : std_logic_vector(cNBIT_CNT-1 downto 0);
  signal sCnt_step_thri : std_logic_vector(cNBIT_CNT-1 downto 0);  
  signal sCnt_step_tc : std_logic;

  signal sCnt_val : std_logic_vector(NBIT_DATA-1 downto 0);
  signal sCnt_val_tc : std_logic;

  signal sCnt_pwl : std_logic_vector(cLOG2_N_PWL-1 downto 0);
  signal sCnt_pwl_tc : std_logic;

  signal sAttack_tc : std_logic;
  signal sDecay_tc : std_logic;
  signal sRelease_tc : std_logic;

  signal sIs_idle : std_logic;
  signal sIs_attack : std_logic;
  signal sIs_decay : std_logic;
  signal sIs_sustain : std_logic;
  signal sIs_release : std_logic;

  signal sInit_cnt_from_attack : std_logic;
  signal sInit_cnt_from_decay : std_logic;
  signal sInit_cnt_from_release : std_logic;  
  
begin  -- architecture beh

  -----------------------------------------------------------------------------
  -- FSM
  -----------------------------------------------------------------------------
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sState <= IDLE_S after tco;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      case sState is
        when IDLE_S =>
          if (VIN = '1') then
            sState <= ATTACK_S after tco;
          end if;
        when ATTACK_S =>
          if (VIN = '0') then
            sState <= RELEASE_S after tco;
          else
            if (sAttack_tc = '1') then
              sState <= DECAY_S after tco;
            end if;
          end if;
        when DECAY_S =>
          if (VIN = '0') then
            sState <= RELEASE_S after tco;
          else
            if (sDecay_tc = '1') then
              sState <= SUSTAIN_S after tco;
            end if;
          end if;
        when SUSTAIN_S =>
          if (VIN = '0') then
            sState <= RELEASE_S after tco;                
          end if;
        when RELEASE_S =>
          if (VIN = '1') then
            sState <= ATTACK_S after tco;
          else        
            if (sRelease_tc = '1') then
              sState <= IDLE_S after tco;
            end if;
          end if;
        when others =>
          sState <= IDLE_S after tco;
      end case;
    end if;
  end process;

  process (sState) is
  begin  -- process
    sIs_idle <= '0';
    sIs_attack <= '0';
    sIs_decay <= '0';
    sIs_sustain <= '0';
    sIs_release <= '0';
    case sState is
      when IDLE_S =>
        sIs_idle <= '1' after tpd;
      when ATTACK_S =>
        sIs_attack <= '1' after tpd;
      when DECAY_S =>
        sIs_decay <= '1' after tpd;
      when SUSTAIN_S =>
        sIs_sustain <= '1' after tpd;
      when RELEASE_S =>
        sIs_release <= '1' after tpd;
      when others =>
        sIs_idle <= '0' after tpd;
        sIs_attack <= '0' after tpd;
        sIs_decay <= '0' after tpd;
        sIs_sustain <= '0' after tpd;
        sIs_release <= '0' after tpd;
    end case;
  end process;

  sInit_cnt_from_attack <= sIs_attack and not(VIN) after tpd;
  sInit_cnt_from_decay <= sIs_decay and not(VIN) after tpd;
  sInit_cnt_from_release <= sIs_release and VIN after tpd;
  
  -----------------------------------------------------------------------------
  -- Counters
  -----------------------------------------------------------------------------

  -- initial step threshold as a function of the Attack Period Index
  process (sIs_idle, sIs_attack, sIs_decay, sIs_release, A_T_IDX, D_T_IDX, R_T_IDX) is
  begin  -- process
    if (sIs_idle = '1') then
      sCnt_step_thr0 <= cSTEP_THR0_V(0) after tpd;
    elsif (sIs_attack = '1') then
      sCnt_step_thr0 <= cSTEP_THR0_V(conv_integer(A_T_IDX));
    elsif (sIs_decay = '1') then
      sCnt_step_thr0 <= cSTEP_THR0_V(conv_integer(D_T_IDX));
    elsif (sIs_release = '1') then
      sCnt_step_thr0 <= cSTEP_THR0_V(conv_integer(R_T_IDX));      
    else
      sCnt_step_thr0 <= cSTEP_THR0_V(0) after tpd;      
    end if;
  end process;

  -- Step threshold of the i-th threshold and multiplexing
  process (sCnt_step_thr0, sCnt_pwl) is
    variable tmp : tSTEP_THRi_V;
  begin  -- process
    tmp(0) := sCnt_step_thr0;
    for idx in 1 to cN_PWL-1 loop
      tmp(idx) := tmp(idx-1)(cNBIT_CNT-2 downto 0) & '1';
    end loop;  -- idx
    sCnt_step_thri <= tmp(conv_integer(sCnt_pwl)) after tpd;
  end process;
                    
  -- Step counter
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sCnt_step <= (others => '0') after tco;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sIs_idle = '1' or sIs_sustain = '1' or sInit_cnt_from_attack = '1' or sInit_cnt_from_decay = '1' or sInit_cnt_from_release = '1') then
        sCnt_step <= (others => '0') after tco;
      elsif (sIs_attack = '1' or sIs_decay = '1' or sIs_release = '1') then
        if (sCnt_step_tc = '1') then
          sCnt_step <= (others => '0') after tco;
        else
          sCnt_step <= sCnt_step + '1' after tco;          
        end if;
      end if;
    end if;
  end process;

  -- Step counter terminal count
  sCnt_step_tc <= '1' after tpd when (sCnt_step = sCnt_step_thri) else '0' after tpd;

  -- Value counter
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sCnt_val <= (others => '0') after tco;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sIs_idle = '1' or sInit_cnt_from_release = '1') then
        sCnt_val <= (others => '0') after tco;
      elsif (sIs_attack = '1') then        
        if (sCnt_step_tc = '1') then
          if (sCnt_val < cVAL_MAX) then
            sCnt_val <= sCnt_val + '1' after tco;            
          end if;
        end if;
      elsif (sIs_decay = '1' or sIs_release = '1') then
        if (sCnt_step_tc = '1') then
          if (sCnt_val > cVAL_MIN) then
            sCnt_val <= sCnt_val - '1' after tco;            
          end if;
        end if;          
      end if;        
    end if;
  end process;

  -- Decay phase terminal count
  sDecay_tc <= '1' after tpd when (sIs_decay = '1' and sCnt_val = S_LEVEL) else '0' after tpd;
--  sDecay_tc <= sIs_decay and sCnt_pwl_tc and sCnt_val_tc and sCnt_step_tc after tpd;

  -- Release phase terminal count
  sRelease_tc <= '1' after tpd when (sIs_release = '1' and conv_integer(sCnt_val) = 0) else '0' after tpd;

  -- Value counter terminal count
  process (sIs_decay, sIs_release, sCnt_val, sCnt_pwl, S_LEVEL) is
  begin  -- process
    if (sIs_decay = '1') then
      if (sCnt_val = cVAL_MAX-cVAL_THR_V(conv_integer(sCnt_pwl))) then
        sCnt_val_tc <= '1' after tpd;
      else
        sCnt_val_tc <= '0' after tpd;
      end if;
    elsif (sIs_release = '1') then
      if (sCnt_val = S_LEVEL-cVAL_THR_V(conv_integer(sCnt_pwl))) then
        sCnt_val_tc <= '1' after tpd;
      else
        sCnt_val_tc <= '0' after tpd;
      end if;  
    else
      if (sCnt_val = cVAL_THR_V(conv_integer(sCnt_pwl))) then      
        sCnt_val_tc <= '1' after tpd;
      else
        sCnt_val_tc <= '0' after tpd;
      end if;
    end if;
  end process;

  -- PWL counter (selector of step and value thresholds)
  process (CLK, RSTn) is
  begin  -- process
    if RSTn = '0' then                  -- asynchronous reset (active low)
      sCnt_pwl <= (others => '0') after tco;
    elsif CLK'event and CLK = '1' then  -- rising clock edge
      if (sIs_idle = '1' or sIs_sustain = '1' or sInit_cnt_from_attack = '1' or sInit_cnt_from_decay = '1' or sInit_cnt_from_release = '1') then
        sCnt_pwl <= (others => '0') after tco;
      elsif (sIs_attack = '1' or sIs_decay = '1' or sIs_release = '1') then
        if (sCnt_val_tc = '1' and sCnt_step_tc = '1') then
          if (sCnt_pwl < cN_PWL-1) then
            sCnt_pwl <= sCnt_pwl + '1' after tco;
          else
            sCnt_pwl <= (others => '0') after tco;
          end if;
        end if;
      end if;
    end if;
  end process;

  -- PWL counter terminal count
  sCnt_pwl_tc <= '1' after tpd when (sCnt_pwl = cN_PWL-1) else '0' after tpd;

  -- Attack phase terminal count
  sAttack_tc <= sIs_attack and sCnt_pwl_tc and sCnt_val_tc and sCnt_step_tc after tpd;

  DOUT <= sCnt_val;
  VOUT <= sIs_attack or sIs_decay or sIs_sustain or sIs_release after tpd;
  
end architecture beh;
