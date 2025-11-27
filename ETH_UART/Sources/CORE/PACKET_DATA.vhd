---------------------------------------------------------------------------
-- Author: TRIHIEULE
-- Module: PACKET_DATA
-- Project: FPGA ETH-UART
-- Date       : 23/11/2025
-- Description: Khoi dong goi du lieu Uplink (UART -> Ethernet).
--              - Thu thap du lieu tu FIFO UART RX.
--              - Dong goi thanh cac Block 512-bit (64 Byte).
--              - Co che Timeout: Tu dong gui sau 5ms neu khong du 64 byte.
--              - Co che Byte Alignment: Giu nguyen ranh gioi Byte cho PC.
--              [UPGRADE]: Ho tro xuat do dai dong (Variable Length) qua cong DATA_LEN_OUT.
--------------------------------------------------------------------------------
LIBRARY IEEE;
USE     IEEE.STD_LOGIC_1164.ALL;
USE     IEEE.NUMERIC_STD.ALL;

ENTITY PACKET_DATA IS
    GENERIC(
        D_WIDTH_ETH          : INTEGER := 512  -- Do rong Bus Ethernet
     );
    PORT (
        D_WIDTH_UART         : IN  INTEGER RANGE 7 TO 9; -- (Khong con dung de tinh toan vi da ep ve 8-bit)
        CLK                  : IN  STD_LOGIC;
        RESET                : IN  STD_LOGIC;
        
        -- Giao tiep voi FIFO RX UART
        DATA_OUT             : IN  STD_LOGIC_VECTOR(15 DOWNTO 0); -- Du lieu dau vao (16-bit)
        CNT_DATA_FIFO_OUT    : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);  -- So luong byte dang co
        RD_EN_OUT            : OUT STD_LOGIC;                     -- Lenh doc FIFO
        WR_EN_OUT            : IN  STD_LOGIC;                     -- Tin hieu dang ghi (dung de reset timeout)
        
        -- Giao tiep voi ETHERNET TX FIFO
        WRITE_FIFO_TX_ETH    : OUT STD_LOGIC;                     -- Lenh ghi vao FIFO Ethernet
        DATA_TO_ETH_TX       : OUT STD_LOGIC_VECTOR(D_WIDTH_ETH - 1 DOWNTO 0); -- Du lieu dau ra (512-bit)

        -- PORT XUAT DO DAI THUC TE (Payload Length)
        DATA_LEN_OUT         : OUT STD_LOGIC_VECTOR(15 DOWNTO 0)
     );
END ENTITY;

ARCHITECTURE Behavioral OF PACKET_DATA IS
    
    ----------------------------------------------------------------------------
    -- TIN HIEU TIMER (TIMEOUT)
    -- Clock 50MHz -> T = 20ns.
    -- 5ms = 5,000,000ns.
    -- Count = 5,000,000 / 20 = 250,000.
    ----------------------------------------------------------------------------
    CONSTANT TIMEOUT_5MS       : INTEGER := 250_000; 
    SIGNAL cnt_clk             : INTEGER RANGE 0 TO TIMEOUT_5MS := 0;
    SIGNAL idle_timeout        : STD_LOGIC := '0';

    ----------------------------------------------------------------------------
    -- MAY TRANG THAI (STATE MACHINES)
    ----------------------------------------------------------------------------
    -- FSM 1: Quan ly viec kich hoat doc
    TYPE STATE_TYPE IS (
        IDLE,           -- Cho du lieu hoac timeout
        READ_FIFO_UART  -- Dang doc FIFO
    );
    SIGNAL state : STATE_TYPE;

    -- FSM 2: Quan ly tung nhip doc/ghi
    TYPE STATE_TYPE_2 IS (
        IDLE_2,         -- Nghi
        WRITE_BLOCK_1,  -- Doc du lieu va dong goi
        WAIT_3_CLK      -- Cho on dinh va ghi ra ngoai
    );
    SIGNAL state_2, state_2_d1 : STATE_TYPE_2;

    ----------------------------------------------------------------------------
    -- TIN HIEU NOI BO
    ----------------------------------------------------------------------------
    SIGNAL start_packet_data   : STD_LOGIC := '0';
    SIGNAL read_count          : INTEGER := 0;
    SIGNAL data_block          : INTEGER := 0;
    SIGNAL temp_data           : STD_LOGIC_VECTOR(D_WIDTH_ETH - 1 DOWNTO 0) := (OTHERS => '0');
    
    SIGNAL read_fifo           : STD_LOGIC := '0';
    SIGNAL read_fifo_d1        : STD_LOGIC := '0';
    
    SIGNAL data_cnt_fifo_int   : INTEGER RANGE 0 TO 255 := 0;
    SIGNAL delay_counter       : INTEGER RANGE 0 TO 3 := 0;

    -- Signal luu do dai
    SIGNAL s_payload_len       : STD_LOGIC_VECTOR(15 DOWNTO 0);

BEGIN                      
    
    -- Chuyen doi so luong byte trong FIFO sang Integer
    data_cnt_fifo_int <= to_integer(unsigned(CNT_DATA_FIFO_OUT));

    ----------------------------------------------------------------------------
    -- LOGIC PHAT HIEN TIMEOUT
    -- Neu co du lieu nhung khong co ghi moi (WR_EN_OUT=0) trong 5ms -> Timeout
    ----------------------------------------------------------------------------
    idle_timeout <= '1' WHEN data_cnt_fifo_int /= 0 AND WR_EN_OUT = '0' AND cnt_clk >= TIMEOUT_5MS ELSE '0';

    ----------------------------------------------------------------------------
    -- LOGIC KICH HOAT DONG GOI (TRIGGER)
    -- 1. Timeout xay ra.
    -- 2. FIFO da du day 64 Byte (Full Beat 512-bit).
    ----------------------------------------------------------------------------
    start_packet_data <= '1' WHEN (idle_timeout = '1') OR (data_cnt_fifo_int >= 64 AND state = IDLE) ELSE '0';

    -- Gan tin hieu dau ra
    DATA_TO_ETH_TX    <= temp_data;
    -- Chi ghi vao FIFO Ethernet khi da dong goi xong
    WRITE_FIFO_TX_ETH <= '1' WHEN state_2_d1 = WAIT_3_CLK AND state_2 = IDLE_2 ELSE '0';
    RD_EN_OUT         <= read_fifo;
 
    DATA_LEN_OUT      <= s_payload_len;

    ----------------------------------------------------------------------------
    -- PROCESS 1: TAO XUNG DOC FIFO (TOGGLE READ)
    ----------------------------------------------------------------------------
    READ_FIFO_PR: PROCESS (CLK, RESET)
    BEGIN
        IF rising_edge(CLK) THEN
            IF RESET = '1' OR state_2 = IDLE_2 THEN
                read_fifo <= '0';
            ELSIF state_2 = WRITE_BLOCK_1 THEN
                -- Dao trang thai doc de phu hop voi toc do FIFO
                read_fifo <= NOT read_fifo;
            END IF;
         END IF;
    END PROCESS;

    ----------------------------------------------------------------------------
    -- PROCESS 2: XAC DINH SO LUONG BYTE CAN GUI
    ----------------------------------------------------------------------------        
    CALC_BLOCK_SIZE_PR: PROCESS (CLK, RESET)
    BEGIN
        IF rising_edge(CLK) THEN
            IF RESET = '1' THEN
                data_block <= 0;
                s_payload_len <= (OTHERS => '0');
            ELSIF start_packet_data = '1' THEN
                -- Neu FIFO nhieu hon 64 byte, chi lay 64 byte (1 Beat)
                IF data_cnt_fifo_int > 63 THEN
                    -- Truong hop Full: Lay 64 byte
                    data_block    <= 64;
                    s_payload_len <= std_logic_vector(to_unsigned(64, 16));
                ELSE 
                    -- Truong hop Timeout: Lay dung so byte hien co
                    data_block    <= data_cnt_fifo_int;
                    s_payload_len <= std_logic_vector(to_unsigned(data_cnt_fifo_int, 16));
                END IF;
            END IF;
        END IF;
    END PROCESS;

    ----------------------------------------------------------------------------
    -- PROCESS 3: DONG GOI DU LIEU (PACKING LOGIC)
    -- Su dung Byte Alignment (Nhan 8) de tuong thich voi PC
    ---------------------------------------------------------------------------- 
    PACKING_PR: PROCESS (CLK, RESET)
        VARIABLE start_bit : INTEGER;
    BEGIN
        IF rising_edge(CLK) THEN
            IF RESET = '1' OR state_2_d1 = IDLE_2 THEN
                temp_data <= (OTHERS => '0');
            
            ELSIF read_fifo_d1 = '1' AND state = READ_FIFO_UART THEN
                -- Tinh vi tri bit bat dau (Luon la boi so cua 8)
                start_bit := read_count * 8; 
                
                -- Mapping byte tu FIFO vao vector 512-bit
                -- Chi lay 8 bit thap cua DATA_OUT (Bo bit thu 9 neu co)
                IF start_bit + 7 < D_WIDTH_ETH THEN
                    temp_data(start_bit + 7 DOWNTO start_bit) <= DATA_OUT(7 DOWNTO 0);
                END IF;
            END IF;
        END IF;
    END PROCESS;

    ----------------------------------------------------------------------------
    -- PROCESS 4: DEM SO BYTE DA DOC
    ---------------------------------------------------------------------------- 
    CNT_READ_PR: PROCESS (CLK, RESET)
    BEGIN
        IF rising_edge(CLK) THEN
            IF RESET = '1' OR state_2 = IDLE_2 OR state = IDLE THEN
                read_count <= 0;
            ELSIF read_fifo_d1 = '1' AND read_fifo = '0' THEN
                read_count <= read_count + 1;
            END IF;
        END IF;
    END PROCESS;

    ----------------------------------------------------------------------------
    -- PROCESS 5: MAY TRANG THAI DONG GOI (BLOCK FSM)
    ----------------------------------------------------------------------------         
    FSM_BLOCK_PR: PROCESS (CLK, RESET)
    BEGIN
        IF rising_edge(CLK) THEN
            IF RESET = '1' THEN
                state_2 <= IDLE_2;
            ELSE
                CASE state_2 IS
                    
                    WHEN IDLE_2 =>  
                        IF state = READ_FIFO_UART AND data_cnt_fifo_int > 0 THEN
                            state_2       <= WRITE_BLOCK_1;
                            delay_counter <= 0;
                        END IF;

                    WHEN WRITE_BLOCK_1 => 
                        -- Doc du so luong da tinh toan (data_block) hoac day 64 byte
                        IF read_count >= 63 OR read_count >= data_block - 1 THEN
                            state_2 <= WAIT_3_CLK;
                        END IF;

                    WHEN WAIT_3_CLK =>
                        -- Cho 3 nhip de tin hieu on dinh truoc khi chot WRITE_FIFO_TX_ETH
                        IF delay_counter = 2 THEN 
                            state_2 <= IDLE_2;
                        ELSE
                            delay_counter <= delay_counter + 1;
                        END IF;
                        
                END CASE;
            END IF;
        END IF;
    END PROCESS;

    ----------------------------------------------------------------------------
    -- PROCESS 6: BO DEM TIMEOUT (5ms @ 50MHz)
    ----------------------------------------------------------------------------
    TIMER_PR: PROCESS (CLK, RESET)
    BEGIN
        IF rising_edge(CLK) THEN
            IF RESET = '1' THEN
               cnt_clk <= 0;
            -- Reset timer khi: FIFO rong, Bat dau gui, hoac Co du lieu moi vao
            ELSIF data_cnt_fifo_int = 0 OR start_packet_data = '1' OR WR_EN_OUT = '1' THEN
               cnt_clk <= 0;
            -- Tang timer khi khong co du lieu moi
            ELSIF WR_EN_OUT = '0' AND cnt_clk < TIMEOUT_5MS THEN
               cnt_clk <= cnt_clk + 1;
            END IF;
        END IF;
    END PROCESS;

    ----------------------------------------------------------------------------
    -- PROCESS 7: DELAY SIGNALS
    ----------------------------------------------------------------------------
    DELAY_PR: PROCESS (CLK, RESET)
    BEGIN
        IF rising_edge(CLK) THEN
            IF RESET = '1' THEN
                state_2_d1   <= IDLE_2;
                read_fifo_d1 <= '0';
            ELSE
                state_2_d1   <= state_2;
                read_fifo_d1 <= read_fifo;
            END IF;
        END IF;
    END PROCESS;

    ----------------------------------------------------------------------------
    -- PROCESS 8: MAY TRANG THAI CHINH (MAIN FSM)
    ----------------------------------------------------------------------------
    MAIN_FSM_PR: PROCESS (CLK, RESET)
    BEGIN
        IF rising_edge(CLK) THEN
            IF RESET = '1' THEN
                state <= IDLE;
            ELSE
                CASE state IS
                    
                    WHEN IDLE =>
                        -- Kich hoat doc khi du 64 byte hoac Timeout
                        IF data_cnt_fifo_int >= 64 OR idle_timeout = '1' THEN
                            state <= READ_FIFO_UART;
                        ELSE
                            state <= IDLE;
                        END IF;

                    WHEN READ_FIFO_UART =>
                        -- Quay ve IDLE khi het du lieu
                        IF data_cnt_fifo_int = 0 THEN
                            state <= IDLE;
                        -- Neu van con du lieu va da gui xong 1 goi -> Quay lai doc tiep
                        ELSIF state_2 = IDLE_2 AND state_2_d1 = WAIT_3_CLK THEN
                            state <= READ_FIFO_UART;
                        END IF;
                        
                END CASE;
            END IF;
        END IF;
    END PROCESS;

END Behavioral;