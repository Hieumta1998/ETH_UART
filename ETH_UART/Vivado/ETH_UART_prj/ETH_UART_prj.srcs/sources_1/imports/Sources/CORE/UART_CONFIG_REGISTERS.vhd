---------------------------------------------------------------------------
-- Author: Do Hong Thang, CH35A
-- Module: UART_CONFIG_REGISTERS
-- Project: Artix-7 XC7A35T board demo
-- Begin Date: 2025/11/04
-- Purpose: Thanh ghi cau hinh UART dong (Dynamic UART Configuration Registers)
---------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity UART_CONFIG_REGISTERS is
    generic (
        -- Default configuration values
        DEFAULT_CLK_FREQ    : integer := 50000000;
        DEFAULT_BAUD_RATE   : integer := 115200;
        DEFAULT_OS_RATE     : integer := 16;
        DEFAULT_PARITY_MODE : integer := 0;  -- 0: None, 1: Odd, 2: Even
        DEFAULT_FRAME_BITS  : integer := 10; -- 9, 10, 11, or 12
        DEFAULT_DEPTH       : integer := 8   -- 7, 8, or 9
    );
    port (
        CLK                 : in  std_logic;
        RESET               : in  std_logic;
        
        -- Write interface from CONFIG_CONTROLLER
        WR_EN               : in  std_logic;
        WR_BAUD_RATE        : in  integer range 1200 to 921600;
        WR_PARITY_MODE      : in  integer range 0 to 2;
        WR_FRAME_BITS       : in  integer range 9 to 12;
        WR_DEPTH            : in  integer range 7 to 9;
        
        -- Read interface to UART drivers
        RD_CLK_FREQ         : out integer;
        RD_BAUD_RATE        : out integer range 1200 to 921600;
        RD_OS_RATE          : out integer;
        RD_PARITY_MODE      : out integer range 0 to 2;
        RD_FRAME_BITS       : out integer range 9 to 12;
        RD_DEPTH            : out integer range 7 to 9;
        
        -- Configuration valid signal
        CONFIG_UPDATED      : out std_logic
    );
end entity;

architecture RTL of UART_CONFIG_REGISTERS is
    -- Internal registers
    signal reg_baud_rate    : integer range 1200 to 921600 := DEFAULT_BAUD_RATE;
    signal reg_parity_mode  : integer range 0 to 2 := DEFAULT_PARITY_MODE;
    signal reg_frame_bits   : integer range 9 to 12 := DEFAULT_FRAME_BITS;
    signal reg_depth        : integer range 7 to 9 := DEFAULT_DEPTH;
    signal config_updated_i : std_logic := '0';
    
begin
    -- Assign fixed values
    RD_CLK_FREQ <= DEFAULT_CLK_FREQ;
    RD_OS_RATE  <= DEFAULT_OS_RATE;
    
    -- Register write process
    process(CLK, RESET)
    begin
        if RESET = '1' then
            reg_baud_rate    <= DEFAULT_BAUD_RATE;
            reg_parity_mode  <= DEFAULT_PARITY_MODE;
            reg_frame_bits   <= DEFAULT_FRAME_BITS;
            reg_depth        <= DEFAULT_DEPTH;
            config_updated_i <= '0';
        elsif rising_edge(CLK) then
            config_updated_i <= '0';  -- Default: no update
            
            if WR_EN = '1' then
                reg_baud_rate    <= WR_BAUD_RATE;
                reg_parity_mode  <= WR_PARITY_MODE;
                reg_frame_bits   <= WR_FRAME_BITS;
                reg_depth        <= WR_DEPTH;
                config_updated_i <= '1';  -- Signal configuration update
            end if;
        end if;
    end process;
    
    -- Output assignments
    RD_BAUD_RATE   <= reg_baud_rate;
    RD_PARITY_MODE <= reg_parity_mode;
    RD_FRAME_BITS  <= reg_frame_bits;
    RD_DEPTH       <= reg_depth;
    CONFIG_UPDATED <= config_updated_i;
    
end architecture;
