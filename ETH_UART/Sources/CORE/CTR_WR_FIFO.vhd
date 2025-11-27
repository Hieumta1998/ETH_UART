--------------------------------------------------------------------------------
-- Module     : CTR_WR_FIFO
-- Author     : TRIHIEU (Fixed: DEADLOCK + FIFO FULL CHECK)
-- Date       : 2025/11/23
-- Description: Bo dieu khien ghi FIFO (FIFO Write Controller).
--              - CHUC NANG CHINH: Cat du lieu tu Bus Ethernet 512-bit dua vao FIFO 16-bit.
--              - MODE CAT DU LIEU: "Giu Nguyen Byte" (Byte Preservation).
--                + Luon luon nhay coc 8-bit (Byte Alignment).
--                + Voi 7-bit: Lay 7 bit thap, bo bit thu 8.
--                + Voi 9-bit: Lay 8 bit thap, them 1 bit '0'.
--              - TINH NANG AN TOAN:
--                + Safety Gap: Nghi 1 nhip sau moi lan ghi de tranh tran FIFO ao.
--                + Check Full: Dung ghi khi FIFO day.
-- Update     : 24/11/2025 - STEP 1: RAW PAYLOAD ONLY
--------------------------------------------------------------------------------
LIBRARY IEEE;
USE     IEEE.STD_LOGIC_1164.ALL;
USE     IEEE.NUMERIC_STD.ALL;
USE     IEEE.STD_LOGIC_UNSIGNED.ALL;

ENTITY CTR_WR_FIFO IS
    GENERIC (
        D_WIDTH_ETH         : integer := 512              -- Do rong Bus du lieu Ethernet
    );
    PORT (
        D_WIDTH_UART        : IN  integer RANGE 7 TO 9;   -- Cau hinh do rong UART
        CLK                 : IN  std_logic;
        RESET               : IN  std_logic;
        
        -- Control Signals from Top Level
        DATA_NEW            : IN  std_logic;              -- Bao hieu co du lieu moi tu Parser
        DATA_FROM_REG       : IN  std_logic_vector(D_WIDTH_ETH - 1 DOWNTO 0);
        N_WORD              : IN  integer RANGE 0 TO 64;  -- So luong Byte thuc te
        
        -- Tin hieu bao Full tu FIFO UART
        FIFO_FULL           : IN  std_logic; 
        
        -- Status & Output
        WRITE_DONE          : OUT std_logic;              -- Bao da xu ly xong 1 Beat
        BUSY                : OUT std_logic;              -- Bao ban
        WR_EN_FIFO          : OUT std_logic;              -- Lenh ghi FIFO
        DATA_TO_FIFO        : OUT std_logic_vector(15 DOWNTO 0)
    );
END ENTITY;
--------------------------------------------------------------------------------

ARCHITECTURE Behavioral OF CTR_WR_FIFO IS
    ----------------------------------------------------------------------------
    -- DINH NGHIA TRANG THAI
    ----------------------------------------------------------------------------
    TYPE state_type IS (IDLE, WRITE_PROCESS, FINISH, RELOAD);
    SIGNAL state            : state_type := IDLE;

    ----------------------------------------------------------------------------
    -- TIN HIEU NOI BO (REGISTERS)
    ----------------------------------------------------------------------------
    SIGNAL r_data_snapshot  : std_logic_vector(D_WIDTH_ETH - 1 DOWNTO 0);
    SIGNAL r_n_word_snap    : integer RANGE 0 TO 64 := 0;
    SIGNAL r_width_uart     : integer RANGE 7 TO 9  := 8;
    
    -- Internal Counter: Bo dem byte dang xu ly
    SIGNAL r_byte_index     : integer RANGE 0 TO 64 := 0;
    
    -- [NEW] Bien Safety Gap: Tao khoang nghi de chong tran FIFO ao
    SIGNAL r_safety_gap     : std_logic := '0';

BEGIN

    -- Logic BUSY: Ha xuong '0' o trang thai RELOAD de Parser day Beat tiep theo
    BUSY <= '1' WHEN (state = WRITE_PROCESS OR state = FINISH) ELSE '0';

    ----------------------------------------------------------------------------
    -- MAIN PROCESS
    ----------------------------------------------------------------------------
    PROCESS (CLK, RESET)
        VARIABLE v_start_bit : integer;
        VARIABLE v_chunk     : std_logic_vector(15 DOWNTO 0);
    BEGIN
        IF RESET = '1' THEN
            state           <= IDLE;
            r_data_snapshot <= (others => '0');
            r_n_word_snap   <= 0;
            r_byte_index    <= 0;
            WRITE_DONE      <= '0';
            WR_EN_FIFO      <= '0';
            r_safety_gap    <= '0';
            DATA_TO_FIFO    <= (OTHERS => '0');

        ELSIF rising_edge(CLK) THEN
            -- Mac dinh reset cac tin hieu xung (Pulse)
            WRITE_DONE <= '0';
            WR_EN_FIFO <= '0'; -- Default: Khong ghi
            
            CASE state IS 
                
                -- 1. TRANG THAI CHO (IDLE)
                WHEN IDLE =>
                    r_byte_index <= 0;
                    r_safety_gap <= '0';
                    
                    IF DATA_NEW = '1' THEN 
                        -- Chup lai du lieu (Snapshot)
                        r_data_snapshot <= DATA_FROM_REG;
                        r_n_word_snap   <= N_WORD;
                        r_width_uart    <= D_WIDTH_UART;
                        
                        IF N_WORD > 0 THEN
                            state <= WRITE_PROCESS;
                        ELSE
                            state <= IDLE;
                        END IF;
                    END IF;

                -- 2. TRANG THAI GHI FIFO (WRITE_PROCESS)
                WHEN WRITE_PROCESS =>
                    
                    -- DIEU KIEN GHI AN TOAN:
                    -- 1. FIFO khong Full
                    -- 2. Safety Gap = '0' (Chua ghi o nhip truoc)
                    IF (FIFO_FULL = '0') AND (r_safety_gap = '0') THEN
                        
                        -- [QUAN TRONG] TINH TOAN CHI SO BIT
                        -- Luon nhan voi 8 de giu dung ranh gioi Byte cua Ethernet
                        -- v_start_bit := r_byte_index * r_width_uart;
                        v_start_bit := r_byte_index * 8;
                        v_chunk     := (others => '0');
                        
                        -- Kiem tra xem con trong vung du lieu hop le khong
                        IF v_start_bit <= D_WIDTH_ETH - 8 THEN

                            -- LOGIC CAT BIT (SLICING LOGIC)
                            IF r_width_uart = 7 THEN
                                -- Che do 7-bit: Lay 7 bit thap, bo bit cao (MSB)
                                v_chunk(6 DOWNTO 0) := r_data_snapshot(v_start_bit + 6 DOWNTO v_start_bit);
                                v_chunk(15 DOWNTO 7) := (OTHERS => '0'); -- Xoa cac bit cao

                            ELSIF r_width_uart = 8 THEN
                                -- Che do 8-bit: Lay du 8 bit (Copy nguyen ven)
                                v_chunk(7 DOWNTO 0) := r_data_snapshot(v_start_bit + 7 DOWNTO v_start_bit);
                                v_chunk(15 DOWNTO 8) := (OTHERS => '0');

                            ELSIF r_width_uart = 9 THEN
                                -- Che do 9-bit: Lay 8 bit tu Eth + Them 1 bit '0' (Padding)
                                -- Vi Ethernet khong co bit thu 9
                                v_chunk(7 DOWNTO 0)  := r_data_snapshot(v_start_bit + 7 DOWNTO v_start_bit);
                                v_chunk(8)           := '0'; -- Bit thu 9 mac dinh la 0
                                v_chunk(15 DOWNTO 9) := (OTHERS => '0');

                            ELSE
                                -- Mac dinh ve 8 bit de an toan
                                v_chunk(7 DOWNTO 0)  := r_data_snapshot(v_start_bit + 7 DOWNTO v_start_bit);
                                v_chunk(7 DOWNTO 0) := r_data_snapshot(v_start_bit + 7 DOWNTO v_start_bit);
                            END IF;
                        END IF;
                        
                        -- Day du lieu da cat ra cong
                        DATA_TO_FIFO <= v_chunk;
                        WR_EN_FIFO   <= '1'; -- Kich hoat ghi
                        
                        -- Tang chi so byte index
                        r_byte_index <= r_byte_index + 1;
                        
                        -- [QUAN TRONG] Bat Safety Gap len de nhip sau NGHI
                        r_safety_gap <= '1';

                        -- Kiem tra xong Beat chua
                        IF r_byte_index >= r_n_word_snap - 1 THEN
                            state <= FINISH;
                        END IF;
                        
                    ELSE
                        -- NEU FIFO DAY HOAC DANG TRONG SAFETY GAP
                        -- Nghi ngoi, khong lam gi ca.
                        -- Tat Safety Gap de nhip sau co the ghi neu FIFO con cho
                        r_safety_gap <= '0';
                        WR_EN_FIFO   <= '0';
                    END IF;

                -- 3. TRANG THAI BAO KET THUC (FINISH)
                WHEN FINISH =>
                    WRITE_DONE   <= '1';   -- Bao hieu xong cho luong khac
                    state        <= RELOAD;
                    r_safety_gap <= '0';

                -- 4. TRANG THAI TAI NAP (RELOAD)
                -- Cho tin hieu moi tu Parser ma khong can ve IDLE (Tang toc do)
                WHEN RELOAD =>
                    IF DATA_NEW = '1' THEN
                        r_data_snapshot <= DATA_FROM_REG;
                        r_n_word_snap   <= N_WORD;
                        r_byte_index    <= 0;
                        r_safety_gap    <= '0';
                        
                        IF N_WORD > 0 THEN
                            state <= WRITE_PROCESS;
                        ELSE
                            state <= RELOAD;
                        END IF;
                    ELSE
                        -- Neu khong con du lieu thi ve IDLE
                        state <= IDLE; 
                    END IF;
            END CASE;
        END IF;
    END PROCESS;

END Behavioral;