---------------------------------------------------------------------------
-- Author: Do Hong Thang, CH35A (modified from original by Trinh Quang Kien)
-- Module: os_pulse_dynamic
-- Project: Artix-7 XC7A35T board demo
-- Begin Date: 2025/11/04
-- Purpose: Dynamic oversampling pulse generator for UART RX
--          Supports runtime baud rate configuration
---------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.all;
use IEEE.NUMERIC_STD.all;
---------------------------------------------------------------------------
entity os_pulse_dynamic is
    generic(
        CLK_FREQ   : integer := 50000000;  -- System clock frequency (Hz)
        OS_RATE    : integer := 16         -- Oversampling rate (samples per bit)
    );
    port( 
        RESET       : in  std_logic;       -- Active high reset
        CLK         : in  std_logic;       -- System clock
        BAUD_RATE   : in  integer range 1200 to 921600;  -- Dynamic baud rate input
        OS_PULSE_RX : out std_logic        -- Oversampling pulse output
    );
end os_pulse_dynamic;
---------------------------------------------------------------------------
architecture behavioral of os_pulse_dynamic is
    -- Calculate maximum counter value for lowest baud rate (1200 bps)
    constant MAX_COUNT : integer := CLK_FREQ / 1200 / OS_RATE;
    
    signal count_os       : integer range 0 to MAX_COUNT := 0;
    signal count_limit    : integer range 0 to MAX_COUNT := CLK_FREQ / 115200 / OS_RATE - 1;
    signal baud_rate_prev : integer range 1200 to 921600 := 115200;
    
begin
    -- Update counter limit when baud rate changes
    process(CLK, RESET)
    begin
        if RESET = '1' then
            count_limit    <= CLK_FREQ / 115200 / OS_RATE - 1;  -- Default to 115200
            baud_rate_prev <= 115200;
        elsif rising_edge(CLK) then
            if BAUD_RATE /= baud_rate_prev then
                -- Recalculate counter limit for new baud rate
                count_limit    <= CLK_FREQ / BAUD_RATE / OS_RATE - 1;
                baud_rate_prev <= BAUD_RATE;
            end if;
        end if;
    end process;
    
    -- Oversampling pulse generator
    process(CLK, RESET)    
    begin
        if rising_edge(CLK) then  
            if RESET = '1' then
                OS_PULSE_RX <= '0';
                count_os    <= 0;
            else
                if count_os < count_limit then
                    count_os    <= count_os + 1;
                    OS_PULSE_RX <= '0';
                else
                    count_os    <= 0;
                    OS_PULSE_RX <= '1';
                end if;
            end if;
        end if;
    end process;
    
end behavioral;
---------------------------------------------------------------------------
