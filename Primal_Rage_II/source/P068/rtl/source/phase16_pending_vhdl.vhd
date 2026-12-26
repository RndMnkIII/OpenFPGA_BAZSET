library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Reset-only phase16 retention/admission. Runs on the guest clk1x.
-- A retry is allowed only after no actual mux emission or explicit rejection.
-- A committed write must drain its tagged ACK; never deliver it across abort.
entity phase16_pending_vhdl is
   port (
      clk, cold, abort_epoch : in std_logic;
      ss_write : in std_logic;
      ss_addr : in unsigned(18 downto 0);
      ss_data : in std_logic_vector(31 downto 0);
      can_offer, mux_emitted : in std_logic;
      sampled_toggle, sampled_admitted, raw_ack : in std_logic;
      ready, mux_offer, mux_attempt, fsm_ack : out std_logic;
      held_addr : out unsigned(18 downto 0) := (others => '0');
      held_data : out std_logic_vector(31 downto 0) := (others => '0')
   );
end entity;

architecture rtl of phase16_pending_vhdl is
   type tState is (IDLE, PENDING, CHECK_MUX, WAIT_RESULT, WAIT_ACK);
   signal state : tState := IDLE;
   signal seen_toggle, canceled : std_logic := '0';
   signal response_valid, checking, offer, accepted_now : std_logic;
begin
   response_valid <= sampled_toggle xor seen_toggle;
   checking <= '1' when state = CHECK_MUX or state = WAIT_RESULT else '0';
   accepted_now <= '1' when checking = '1' and response_valid = '1' and
                      sampled_admitted = '1' and (state /= CHECK_MUX or mux_emitted = '1') else '0';
   ready <= '1' when state = IDLE and abort_epoch = '0' and cold = '0' else '0';
   offer <= '1' when state = PENDING and can_offer = '1' and abort_epoch = '0' and
                    canceled = '0' and cold = '0' else '0';
   mux_offer <= offer;
   -- Survives the CPU/DMA selector and platform gate; actual selection is separate.
   mux_attempt <= '1' when state = CHECK_MUX and mux_emitted = '1' else '0';
   fsm_ack <= '1' when raw_ack = '1' and abort_epoch = '0' and canceled = '0' and
                 cold = '0' and (state = WAIT_ACK or accepted_now = '1') else '0';

   process(clk)
   begin
      if rising_edge(clk) then
         if cold = '1' then
            state <= IDLE;
            seen_toggle <= sampled_toggle;
            canceled <= '0';
         else
            if abort_epoch = '1' and state /= IDLE then
               canceled <= '1';
            end if;
            -- synthesis translate_off
            if ss_write = '1' and state /= IDLE and abort_epoch = '0' then
               assert false report "phase16 second word while pending" severity failure;
            end if;
            if response_valid = '1' and checking = '0' and state /= IDLE then
               assert false report "phase16 unexpected admission result" severity failure;
            end if;
            if raw_ack = '1' and state /= IDLE and state /= WAIT_ACK and accepted_now = '0' then
               assert false report "phase16 unmatched tagged ACK" severity failure;
            end if;
            -- synthesis translate_on

            case state is
               when IDLE =>
                  -- Also reconcile a final cold-epoch toggle before a new word
                  -- is captured; never deliver a tagged ACK in this state.
                  seen_toggle <= sampled_toggle;
                  canceled <= '0';
                  if ss_write = '1' and abort_epoch = '0' then
                     held_addr <= ss_addr;
                     held_data <= ss_data;
                     state <= PENDING;
                  end if;
               when PENDING =>
                  if abort_epoch = '1' or canceled = '1' then
                     state <= IDLE;
                  elsif offer = '1' then
                     state <= CHECK_MUX;
                  end if;
               when CHECK_MUX =>
                  if mux_emitted = '0' then
                     -- synthesis translate_off
                     assert response_valid = '0' report "phase16 result without mux emission" severity failure;
                     -- synthesis translate_on
                     if abort_epoch = '1' or canceled = '1' then
                        state <= IDLE;
                     else
                        state <= PENDING;
                     end if;
                  elsif response_valid = '0' then
                     state <= WAIT_RESULT;
                  end if;
               when WAIT_RESULT =>
                  -- No timeout retry, even after abort; wait for real decision.
                  null;
               when WAIT_ACK =>
                  if raw_ack = '1' then
                     state <= IDLE;
                  end if;
            end case;

            if checking = '1' and response_valid = '1' and
               (state /= CHECK_MUX or mux_emitted = '1') then
               seen_toggle <= sampled_toggle;
               if sampled_admitted = '1' then
                  if raw_ack = '1' then
                     state <= IDLE;
                  else
                     state <= WAIT_ACK;
                  end if;
               elsif abort_epoch = '1' or canceled = '1' then
                  state <= IDLE;
               else
                  state <= PENDING;
               end if;
            end if;
         end if;
      end if;
   end process;
end architecture;

