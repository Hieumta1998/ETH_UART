--------------------------------------------------------------------------------
-- Module: UART_TX_CORE_DYNAMIC
-- Author: TRIHIEU
-- Purpose: Fully Dynamic UART Transmitter (Runtime Configurable Parity/Frame)
-- Fix: Stop Bit Position depends on DEPTH (Correct 7/8/9 bit Framing)
--------------------------------------------------------------------------------
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY UART_TX_CORE_DYNAMIC IS
    PORT (
        CLK             : IN  std_logic;
        RESET           : IN  std_logic;
        
        -- Configuration
        PARITY_MODE     : IN  integer range 0 to 2;  
        FRAME_BITS      : IN  integer range 9 to 12; 
        DEPTH           : IN  INTEGER RANGE 7 TO 9;
        
        -- Control
        TX_START        : IN  std_logic;
        TX_DATA         : IN  std_logic_vector(8 downto 0);
        BAUD_PULSE      : IN  std_logic;
        
        -- Status
        TX_BUSY         : OUT std_logic;
        TX_OUT          : OUT std_logic
    );
END ENTITY;

ARCHITECTURE Behavioral OF UART_TX_CORE_DYNAMIC IS
    
    -- [QUAN TRONG] Them trang thai SYNC_START
    TYPE state_type IS (IDLE, SYNC_START, TRANSMIT);
    SIGNAL state        : state_type := IDLE;
    
    SIGNAL tx_shift_reg : std_logic_vector(11 downto 0) := (others => '1'); 
    SIGNAL bit_index    : integer range 0 to 15 := 0;
    SIGNAL bit_limit    : integer range 0 to 15 := 0;
    
BEGIN

    PROCESS (CLK, RESET)
        VARIABLE v_parity : std_logic;
        VARIABLE v_idx    : INTEGER;
    BEGIN
        IF RESET = '1' THEN
            state        <= IDLE;
            TX_OUT       <= '1';
            TX_BUSY      <= '0';
            tx_shift_reg <= (others => '1');
        ELSIF rising_edge(CLK) THEN
            
            CASE state IS
                WHEN IDLE =>
                    TX_OUT  <= '1';
                    TX_BUSY <= '0'; 
                    
                    IF TX_START = '1' THEN
                        TX_BUSY <= '1'; -- Bao ban ngay lap tuc
                        
                        -- Chuyen sang trang thai cho dong bo
                        state   <= SYNC_START; 
                        
                        -- [FIX] Logic Nap Data Dong (Dynamic Loading)
                        tx_shift_reg <= (OTHERS => '1'); -- Reset dem

                        -- 1. Nap Start Bit
                        tx_shift_reg(0) <= '0';          -- Start Bit

                        -- 2. Nap Data dong theo DEPTH
                        IF DEPTH = 7 THEN
                            tx_shift_reg(7 DOWNTO 1) <= TX_DATA(6 DOWNTO 0);
                        ELSIF DEPTH = 9 THEN
                            tx_shift_reg(9 DOWNTO 1) <= TX_DATA(8 DOWNTO 0);
                        ELSE -- Default 8 bit
                            tx_shift_reg(8 DOWNTO 1) <= TX_DATA(7 DOWNTO 0);
                        END IF;
                        
                        -- 3. Tinh Parity
                        v_parity := '0';
                        -- XOR loop cho dung so bit DEPTH
                        FOR i IN 0 TO 8 LOOP
                            IF i < DEPTH THEN 
                                v_parity := v_parity XOR TX_DATA(i); 
                            END IF;
                        END LOOP;

                        IF PARITY_MODE = 1 THEN 
                            v_parity := NOT v_parity; 
                        END IF;
                        
                        -- 4. Nap Parity & Stop Bit (DONG THEO DEPTH)
                        IF PARITY_MODE = 0 THEN -- None
                            -- Stop bit ngay sau Data
                            tx_shift_reg(DEPTH + 1) <= '1'; -- Stop ngay sau Data
                            bit_limit <= DEPTH + 1;         -- Tong so bit phai gui (0 -> Depth+1)
                        ELSE 
                            tx_shift_reg(DEPTH + 1) <= v_parity; -- Parity sau Data
                            tx_shift_reg(DEPTH + 2) <= '1';      -- Stop sau Parity
                            bit_limit <= DEPTH + 2;
                        END IF;
                    END IF;
                
                -- [TRANG THAI MOI - TUONG DUONG DONG 69-75 CODE CU]
                -- Cho den khi co xung Baud thi moi thuc su bat dau keo Start Bit
                WHEN SYNC_START =>
                    TX_BUSY <= '1';
                    TX_OUT  <= '1'; -- Van giu muc cao (IDLE)
                    
                    -- Chi khi co xung Baud moi bat dau truyen
                    IF BAUD_PULSE = '1' THEN
                        state     <= TRANSMIT;
                        bit_index <= 0;
                        -- Luu y: Start bit (tx_shift_reg(0)) se duoc day ra 
                        -- o chu ky tiep theo trong state TRANSMIT.
                        -- Dieu nay dam bao no dong bo hoan toan voi luoi xung Baud.
                    END IF;

                WHEN TRANSMIT =>
                    TX_BUSY <= '1';
                    
                    -- Output bit hien tai (Bit 0 dau tien la Start Bit)
                    TX_OUT  <= tx_shift_reg(bit_index); 
                    
                    -- Dich bit theo nhip Baud
                    IF BAUD_PULSE = '1' THEN
                        IF bit_index < bit_limit THEN
                            bit_index <= bit_index + 1;
                        ELSE
                            state <= IDLE;
                            TX_BUSY <= '0';
                            TX_OUT  <= '1'; 
                        END IF;
                    END IF;
            END CASE;
        END IF;
    END PROCESS;

END Behavioral;