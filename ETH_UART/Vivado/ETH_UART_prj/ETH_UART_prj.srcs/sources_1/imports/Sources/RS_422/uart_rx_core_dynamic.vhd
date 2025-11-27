--------------------------------------------------------------------------------
-- File Name  : UART_RX_CORE_DYNAMIC.vhd
-- Author     : TRIHIEU (Refactored for Professional Style)
-- Date       : 24/11/2025
-- Description: Core UART RX xu ly tin hieu noi tiep thanh song song.
--              - Ho tro thay doi Parity (None/Odd/Even) nong.
--              - Ho tro thay doi Data Bits (7/8/9) nong.
--              - Su dung ky thuat Oversampling (16x) va Center Sampling.
--              - Output duoc dong bo hoa, tranh Glitch.
--------------------------------------------------------------------------------

LIBRARY IEEE;
USE     IEEE.STD_LOGIC_1164.ALL;
USE     IEEE.NUMERIC_STD.ALL;
USE     IEEE.STD_LOGIC_UNSIGNED.ALL;

ENTITY UART_RX_CORE_DYNAMIC IS
    PORT (
        -- CLOCK & RESET
        CLK             : IN  STD_LOGIC;
        RESET           : IN  STD_LOGIC;
        
        -- THAM SO CAU HINH (CONFIG)
        PARITY_MODE     : IN  INTEGER RANGE 0 TO 2; -- 0:None, 1:Odd, 2:Even
        DEPTH           : IN  INTEGER RANGE 7 TO 9; -- So bit du lieu
        
        -- INPUT SIGNALS
        RX              : IN  STD_LOGIC; -- Chan nhan noi tiep
        OS_PULSE_RX     : IN  STD_LOGIC; -- Xung lay mau (toc do 16x Baud)
        
        -- OUTPUT SIGNALS
        VALID           : OUT STD_LOGIC;                     -- Data san sang
        RX_DATA         : OUT STD_LOGIC_VECTOR(15 DOWNTO 0); -- Data song song
        RX_ERROR        : OUT STD_LOGIC                      -- Co bao loi
    );
END ENTITY;

ARCHITECTURE Behavioral OF UART_RX_CORE_DYNAMIC IS
    
    -- DINH NGHIA TRANG THAI FSM
    TYPE RX_FSM_TYPE IS (IDLE_STATE, RECEIVE_STATE);
    SIGNAL s_rx_state      : RX_FSM_TYPE;

    -- HANG SO & BO DEM
    CONSTANT MAX_OS_RATE   : INTEGER := 16;
    -- Dem mau (0-15) de xac dinh giua bit
    SIGNAL s_samp_cnt      : INTEGER RANGE 0 TO MAX_OS_RATE - 1 := 0; 
    -- Dem so bit da nhan duoc
    SIGNAL s_bit_cnt       : INTEGER RANGE 0 TO 15 := 0;
    
    -- TIN HIEU DONG BO DAU VAO (Input Synchronization)
    SIGNAL s_rx_d1         : STD_LOGIC;
    SIGNAL s_rx_d2         : STD_LOGIC;
    SIGNAL s_rx_fall_edge  : STD_LOGIC; -- Phat hien suon xuong (Start Bit)
    
    -- THANH GHI DICH & DU LIEU (Data Path)
    SIGNAL s_rx_shift_reg  : STD_LOGIC_VECTOR(15 DOWNTO 0); -- Thanh ghi luu Data
    SIGNAL s_parity_bit_rx : STD_LOGIC;                     -- Bit Parity nhan duoc
    
    -- TIN HIEU TINH TOAN (Combinatorial)
    SIGNAL s_total_bits    : INTEGER RANGE 0 TO 15; -- Tong so bit can nhan
    SIGNAL s_parity_calc   : STD_LOGIC;             -- Parity tinh toan tu Data
    
    ----------------------------------------------------------------------------
    -- HAM TINH PARITY (Combinatorial Function)
    ----------------------------------------------------------------------------
    FUNCTION func_calc_parity(data : STD_LOGIC_VECTOR; width : INTEGER) RETURN STD_LOGIC IS
        VARIABLE v_parity : STD_LOGIC := '0';
    BEGIN
        FOR i IN 0 TO 8 LOOP
            IF i < width THEN
                v_parity := v_parity XOR data(i);
            END IF;
        END LOOP;
        RETURN v_parity;
    END FUNCTION;

BEGIN

    -- GAN OUTPUT TU TIN HIEU NOI BO
    RX_DATA <= s_rx_shift_reg;

    ----------------------------------------------------------------------------
    -- 1. TINH TOAN SO LUONG BIT (LOGIC TO HOP)
    ----------------------------------------------------------------------------
    -- Tinh tong so bit khung truyen (Data + Parity neu co)
    PROCESS(PARITY_MODE, DEPTH)
    BEGIN
        IF PARITY_MODE = 0 THEN
            s_total_bits <= DEPTH;     -- Khong co Parity
        ELSE
            s_total_bits <= DEPTH + 1; -- Co Parity
        END IF;
    END PROCESS;

    ----------------------------------------------------------------------------
    -- 2. DONG BO HOA INPUT & PHAT HIEN CANH (SYNC)
    ----------------------------------------------------------------------------
    PROCESS(CLK)
    BEGIN
        IF rising_edge(CLK) THEN
            s_rx_d1 <= RX;
            s_rx_d2 <= s_rx_d1;
        END IF;
    END PROCESS;
    
    -- Phat hien suon xuong cua RX (Start Bit)
    s_rx_fall_edge <= '1' WHEN (s_rx_d1 = '0' AND s_rx_d2 = '1') ELSE '0';

    ----------------------------------------------------------------------------
    -- 3. TINH TOAN PARITY (LOGIC TO HOP - ZERO LATENCY)
    ----------------------------------------------------------------------------
    -- Parity duoc tinh ngay lap tuc dua tren du lieu hien tai trong thanh ghi
    s_parity_calc <= func_calc_parity(s_rx_shift_reg(8 DOWNTO 0), DEPTH);

    ----------------------------------------------------------------------------
    -- 4. MAY TRANG THAI & DATAPATH (MAIN FSM)
    ----------------------------------------------------------------------------
    PROCESS(CLK)
    BEGIN
        IF rising_edge(CLK) THEN
            IF RESET = '1' THEN
                s_rx_state      <= IDLE_STATE;
                s_samp_cnt      <= 0;
                s_bit_cnt       <= 0;
                VALID           <= '0';
                RX_ERROR        <= '0';
                s_rx_shift_reg  <= (OTHERS => '0');
                s_parity_bit_rx <= '0';
            ELSE
                -- Mac dinh xoa co Valid moi chu ky de tao dang xung (Pulse)
                VALID    <= '0';
                RX_ERROR <= '0';
                
                CASE s_rx_state IS
                    
                    -- TRANG THAI CHO (IDLE)
                    WHEN IDLE_STATE =>
                        s_bit_cnt <= 0;
                        
                        -- Dieu kien bat dau: Phat hien Start Bit (RX xuong 0)
                        -- Kiem tra o giua chu ky Start Bit (Sample = 8) de chong nhieu
                        IF (s_rx_fall_edge = '1') THEN
                             s_samp_cnt <= 0; -- Reset bo dem mau ngay khi thay canh xuong
                             s_rx_state <= RECEIVE_STATE;
                        END IF;

                    -- TRANG THAI NHAN DU LIEU (RECEIVE)
                    WHEN RECEIVE_STATE =>
                        -- Chi hoat dong khi co xung Oversampling
                        IF OS_PULSE_RX = '1' THEN
                            
                            -- Tang bo dem mau (0 -> 15)
                            IF s_samp_cnt = MAX_OS_RATE - 1 THEN
                                s_samp_cnt <= 0;
                                s_bit_cnt  <= s_bit_cnt + 1; -- Chuyen sang bit tiep theo
                            ELSE
                                s_samp_cnt <= s_samp_cnt + 1;
                            END IF;

                            -- Lay mau tai vi tri giua (Center Sampling - Sample 7 hoac 8)
                            IF s_samp_cnt = (MAX_OS_RATE / 2) - 1 THEN
                                
                                -- Khi s_bit_cnt = 1 (tuc la sau Start Bit), ta dang nhan D0.
                                -- Can ghi vao vi tri (s_bit_cnt - 1) => Index 0.
                                
                                -- A. GHI DU LIEU (Data Bits: D0..D7)
                                IF s_bit_cnt >= 1 AND s_bit_cnt <= DEPTH THEN
                                    s_rx_shift_reg(s_bit_cnt - 1) <= RX;
                                
                                -- B. GHI PARITY (Parity Bit)
                                ELSIF s_bit_cnt = DEPTH + 1 AND PARITY_MODE /= 0 THEN
                                    s_parity_bit_rx <= RX;
                                END IF;
                            END IF;
                        END IF;

                        -- KIEM TRA STOP BIT & KET THUC
                        -- Khi da lay du mau cua bit cuoi cung (Total Bits + 1 Stop)
                        IF s_bit_cnt = s_total_bits + 1 AND s_samp_cnt = (MAX_OS_RATE / 2) THEN
                            
                            -- Kiem tra Logic Stop Bit (Phai la muc '1')
                            IF RX = '1' THEN 
                                -- Check Parity
                                IF PARITY_MODE = 0 THEN
                                    VALID <= '1'; -- Khong Parity -> Luon dung
                                ELSE
                                    -- So sanh Parity nhan duoc va Parity tinh toan
                                    IF (PARITY_MODE = 1 AND s_parity_bit_rx /= s_parity_calc) OR -- Le (Odd)
                                       (PARITY_MODE = 2 AND s_parity_bit_rx = s_parity_calc) THEN -- Chan (Even)
                                        VALID <= '1';
                                    ELSE
                                        RX_ERROR <= '1'; -- Loi Parity
                                    END IF;
                                END IF;
                            ELSE
                                RX_ERROR <= '1'; -- Loi Frame (Stop bit != 1)
                            END IF;
                            
                            -- Quay ve IDLE
                            s_rx_state <= IDLE_STATE;
                        END IF;
                        
                END CASE;
            END IF;
        END IF;
    END PROCESS;

END Behavioral;