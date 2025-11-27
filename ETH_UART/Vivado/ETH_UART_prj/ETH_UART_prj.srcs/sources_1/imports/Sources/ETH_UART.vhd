--------------------------------------------------------------------------------
-- File Name  : ETH_UART.vhd
-- Entity     : ETH_UART_system
-- Author     : TRIHIEU_LE 
-- Date       : 2025/11/23
-- Purpose    : He thong chuyen doi du lieu Ethernet <-> UART (Full Flow Control).
-- [FIX]      : (Final Structural Fix & Flow Control)
--              [UPGRADE]: Ho tro Dynamic Packet Length & Hardware Trimming.
--------------------------------------------------------------------------------

LIBRARY IEEE;
USE     IEEE.STD_LOGIC_1164.ALL;
USE     IEEE.NUMERIC_STD.ALL;

ENTITY ETH_UART_system IS
    GENERIC (
        SIM                 : std_logic := '0';
        CLK_FREQ            : integer   := 50000000;
        OS_RATE             : integer   := 16;
        BAUD_RATE           : integer   := 115200;
        PARITY_MODE         : integer   := 0;
        FRAME_BITS          : integer   := 10;
        DEPTH               : integer   := 8;
        D_WIDTH_ETH         : integer   := 512;
        D_WIDTH_UART        : integer   := 9
    );

    PORT (
        -- Tin hieu Clock va Reset he thong
        CLK_50M             : IN  std_logic;
        SYS_RESET_N         : IN  std_logic;
        LED_CORE            : OUT std_logic; 
        
        -- Giao tiep Ethernet (RGMII)
        RTL1_RGMII_RXC      : IN  std_logic;
        RTL1_RGMII_RXD      : IN  std_logic_vector(3 DOWNTO 0);
        RTL1_RGMII_RXCTL    : IN  std_logic;
        RTL1_RGMII_TXC      : OUT std_logic;
        RTL1_RGMII_TXD      : OUT std_logic_vector(3 DOWNTO 0);
        RTL1_RGMII_TXCTL    : OUT std_logic;
        RTL1_RGMII_RESETN   : OUT std_logic;
        
        -- Giao tiep UART (RS422)
        TX_RS422            : OUT std_logic;
        RX_RS422            : IN  std_logic
    );
END ENTITY ETH_UART_system;
--------------------------------------------------------------------------------

ARCHITECTURE structural OF ETH_UART_system IS

    ----------------------------------------------------------------------------
    -- KHAI BAO COMPONENT 
    ----------------------------------------------------------------------------
    
    COMPONENT ETHERNET_SUB_SYSTEM IS
        GENERIC(
            SAMP_RATE       : integer   := 16;
            DATA_WIDTH      : integer   := 512;
            SIM             : std_logic := '0'
        );
        PORT( 
            CLK               : IN  std_logic;
            RESET             : IN  std_logic;
            LED_CORE          : OUT std_logic;
            RTL1_RGMII_RXC    : IN  std_logic;
            RTL1_RGMII_RXD    : IN  std_logic_vector(3 DOWNTO 0);
            RTL1_RGMII_RXCTL  : IN  std_logic;
            RTL1_RGMII_TXC    : OUT std_logic;
            RTL1_RGMII_TXD    : OUT std_logic_vector(3 DOWNTO 0);
            RTL1_RGMII_TXCTL  : OUT std_logic;
            RTL1_RGMII_RESETN : OUT std_logic;
            CLK_125B          : OUT std_logic;
            CLK_50_out        : OUT std_logic;
            CLK_100           : OUT std_logic;
            CLK_10            : OUT std_logic;
            DATA_FROM_ETH_RX  : OUT std_logic_vector(D_WIDTH_ETH - 1 DOWNTO 0);
            READ_FIFO_RX_ETH  : OUT std_logic;
            COUNT_DATA        : OUT std_logic_vector(2 DOWNTO 0);
            COUNT_BYTE        : OUT integer;
            UDP_DEST_PORT     : OUT std_logic_vector(15 DOWNTO 0);
            UDP_PORT_VALID    : OUT std_logic;
            DATA_TO_ETH_TX    : IN  std_logic_vector(D_WIDTH_ETH - 1 DOWNTO 0);
            WRITE_FIFO_TX_ETH : IN  std_logic;
            IS_CONFIG_PKT     : IN std_logic;
            DATA_LEN_IN       : IN  STD_LOGIC_VECTOR(15 DOWNTO 0);
            BUSY_FROM_CORE    : IN  std_logic;    -- [FLOW CONTROL]
            s_RX_IN_TKEEP     : OUT std_logic_vector(63 DOWNTO 0);
            TB_AXI_TVALID     : IN  std_logic;
            TB_AXI_TDATA      : IN  std_logic_vector(511 DOWNTO 0);
            TB_AXI_TKEEP      : IN  std_logic_vector(63 DOWNTO 0);
            TB_AXI_TLAST      : IN  std_logic;
            TB_AXI_TREADY     : OUT std_logic
        );
    END COMPONENT;

    COMPONENT CTR_WR_FIFO IS
        GENERIC (
            D_WIDTH_ETH     : integer
        );
        PORT (
            D_WIDTH_UART    : IN  integer RANGE 7 TO 9;
            CLK             : IN  std_logic;
            RESET           : IN  std_logic;
            DATA_NEW        : IN  std_logic;
            DATA_FROM_REG   : IN  std_logic_vector(D_WIDTH_ETH - 1 DOWNTO 0);
            N_WORD          : IN  integer RANGE 0 TO 64;
            FIFO_FULL       : IN  std_logic; 
            WRITE_DONE      : OUT std_logic;
            BUSY            : OUT std_logic;            -- [FLOW CONTROL]
            WR_EN_FIFO      : OUT std_logic;
            DATA_TO_FIFO    : OUT std_logic_vector(15 DOWNTO 0)
        );
    END COMPONENT;
    
    COMPONENT PACKET_DATA IS
        GENERIC(
            D_WIDTH_ETH     : integer
         );
        PORT (
            D_WIDTH_UART    : IN  integer RANGE 7 TO 9;
            CLK             : IN  std_logic;
            RESET           : IN  std_logic;
            DATA_OUT        : IN  std_logic_vector(15 DOWNTO 0);
            CNT_DATA_FIFO_OUT : IN std_logic_vector(7 DOWNTO 0); 
            RD_EN_OUT       : OUT std_logic;
            WR_EN_OUT       : IN  std_logic;
            WRITE_FIFO_TX_ETH : OUT std_logic;
            DATA_TO_ETH_TX  : OUT std_logic_vector(D_WIDTH_ETH - 1 DOWNTO 0);
            DATA_LEN_OUT      : OUT STD_LOGIC_VECTOR(15 DOWNTO 0)
        );
    END COMPONENT;

    COMPONENT DRIVER_UART_TX_DYNAMIC IS
        GENERIC(
            CLK_FREQ        : integer := 50000000;
            D_WIDTH         : integer := 8
        );
        PORT (
            CLK             : IN  std_logic;
            RESET           : IN  std_logic;
            BAUD_RATE       : IN  integer RANGE 1200 TO 921600;
            PARITY_MODE     : IN  integer RANGE 0 TO 2;
            FRAME_BITS      : IN  integer RANGE 9 TO 12;
            DEPTH           : IN  integer RANGE 7 TO 9;
            DATA_IN         : IN  std_logic_vector(15 DOWNTO 0);
            WR_EN_IN        : IN  std_logic;
            FIFO_FULL_OUT   : out std_logic;
            TX              : OUT std_logic
        );
    END COMPONENT;

    COMPONENT DRIVER_UART_RX_DYNAMIC IS
        GENERIC(
            CLK_FREQ          : integer := 50000000;
            D_WIDTH           : integer := 8
        );
        PORT (
            CLK               : IN  std_logic;
            RESET             : IN  std_logic;
            BAUD_RATE         : IN  integer RANGE 1200 TO 921600;
            OS_RATE           : IN  integer RANGE 8 TO 16;
            PARITY_MODE       : IN  integer RANGE 0 TO 2;
            DEPTH             : IN  integer RANGE 7 TO 9;
            DATA_OUT          : OUT std_logic_vector(15 DOWNTO 0);
            CNT_DATA_FIFO_OUT : OUT std_logic_vector(7 DOWNTO 0);
            RD_EN_OUT         : IN  std_logic;
            WR_EN_OUT         : OUT std_logic;
            RX                : IN  std_logic
        );
    END COMPONENT;

    COMPONENT UART_CONFIG_REGISTERS IS
        GENERIC (
            DEFAULT_CLK_FREQ    : integer := 50000000;
            DEFAULT_BAUD_RATE   : integer := 115200;
            DEFAULT_OS_RATE     : integer := 16;
            DEFAULT_PARITY_MODE : integer := 0;
            DEFAULT_FRAME_BITS  : integer := 10;
            DEFAULT_DEPTH       : integer := 8
        );
        PORT (
            CLK             : IN  std_logic;
            RESET           : IN  std_logic;
            WR_EN           : IN  std_logic;
            WR_BAUD_RATE    : IN  integer RANGE 1200 TO 921600;
            WR_PARITY_MODE  : IN  integer RANGE 0 TO 2;
            WR_FRAME_BITS   : IN  integer RANGE 9 TO 12;
            WR_DEPTH        : IN  integer RANGE 7 TO 9;
            RD_CLK_FREQ     : OUT integer;
            RD_BAUD_RATE    : OUT integer RANGE 1200 TO 921600;
            RD_OS_RATE      : OUT integer;
            RD_PARITY_MODE  : OUT integer RANGE 0 TO 2;
            RD_FRAME_BITS   : OUT integer RANGE 9 TO 12;
            RD_DEPTH        : OUT integer RANGE 7 TO 9;
            CONFIG_UPDATED  : OUT std_logic
        );
    END COMPONENT;

    COMPONENT UART_CONFIG_CONTROLLER IS
        GENERIC (
            D_WIDTH_ETH         : integer := 512
        );
        PORT (
            CLK                 : IN  std_logic;
            RESET               : IN  std_logic;
            CMD_DATA            : IN  std_logic_vector(D_WIDTH_ETH - 1 DOWNTO 0);
            CMD_VALID           : IN  std_logic;
            CMD_PROCESSED       : OUT std_logic;
            CFG_WR_EN           : OUT std_logic;
            CFG_BAUD_RATE       : OUT integer RANGE 1200 TO 921600;
            CFG_PARITY_MODE     : OUT integer RANGE 0 TO 2;
            CFG_FRAME_BITS      : OUT integer RANGE 9 TO 12;
            CFG_DEPTH           : OUT integer RANGE 7 TO 9;
            CURRENT_BAUD_RATE   : IN  integer RANGE 1200 TO 921600;
            CURRENT_PARITY_MODE : IN  integer RANGE 0 TO 2;
            CURRENT_FRAME_BITS  : IN  integer RANGE 9 TO 12;
            CURRENT_DEPTH       : IN  integer RANGE 7 TO 9;
            STATUS_DATA         : OUT std_logic_vector(511 DOWNTO 0);
            STATUS_VALID        : OUT std_logic
        );
    END COMPONENT;

    COMPONENT ILA_CHECK IS
        PORT(
            CLK             : IN  std_logic;
            probe0          : IN  std_logic_vector(0 DOWNTO 0);
            probe1          : IN  std_logic_vector(0 DOWNTO 0);
            probe2          : IN  std_logic_vector(0 DOWNTO 0);
            probe3          : IN  std_logic_vector(0 DOWNTO 0);
            probe4          : IN  std_logic_vector(31 DOWNTO 0);
            probe5          : IN  std_logic_vector(31 DOWNTO 0)
        );
    END COMPONENT;


    ----------------------------------------------------------------------------
    -- KHAI BAO TIN HIEU NOI BO (INTERNAL SIGNALS)
    ----------------------------------------------------------------------------
    
    -- 1. Clock & Reset
    SIGNAL s_RESET                  : std_logic := '0';
    SIGNAL s_CLK                    : std_logic := '0';
    SIGNAL s_CLK_SIM                : std_logic := '0';
    SIGNAL CLK_125B                 : std_logic;
    SIGNAL CLK_50_out               : std_logic;
    SIGNAL CLK_100                  : std_logic;
    SIGNAL CLK_10                   : std_logic;
    
    -- 2. LED & Debug
    SIGNAL LED_CORE_local           : std_logic := '0';
    SIGNAL TEST_CNT                 : integer   := 0;
    SIGNAL s_RX_IN_TKEEP            : std_logic_vector(63 DOWNTO 0) := (others => '1');
    SIGNAL s_debug_count_byte       : std_logic_vector(15 DOWNTO 0);
    SIGNAL s_debug_n_byte           : std_logic_vector(15 DOWNTO 0);

    -- 3. Flow Control & Status
    SIGNAL s_busy_from_core         : std_logic := '0'; -- [NEW] Tin hieu BUSY cho Backpressure
    SIGNAL s_write_done             : std_logic := '0';
    SIGNAL s_READ_FIFO_RX_ETH_d1    : std_logic := '0'; -- Delayed READ_FIFO

    -- Signal noi giua PACKET_DATA va ETHERNET_TX (Length)
    SIGNAL s_tx_data_len            : STD_LOGIC_VECTOR(15 DOWNTO 0);
    SIGNAL s_tx_data_len_mux        : STD_LOGIC_VECTOR(15 DOWNTO 0);

    -- 4. Duong truyen Ethernet TX (UART -> ETH)
    SIGNAL packet_data_to_eth       : std_logic_vector(D_WIDTH_ETH - 1 DOWNTO 0);
    SIGNAL packet_wr_fifo_eth       : std_logic;
    SIGNAL cfg_response_packet      : std_logic_vector(D_WIDTH_ETH - 1 DOWNTO 0);
    SIGNAL DATA_TO_ETH_TX           : std_logic_vector(D_WIDTH_ETH - 1 DOWNTO 0);
    SIGNAL WRITE_FIFO_TX_ETH        : std_logic;

    -- 5. Dynamic Configuration Signals
    SIGNAL cfg_wr_en                : std_logic;
    SIGNAL cfg_baud_rate            : integer RANGE 1200 TO 921600;
    SIGNAL cfg_parity_mode          : integer RANGE 0 TO 2;
    SIGNAL cfg_frame_bits           : integer RANGE 9 TO 12;
    SIGNAL cfg_depth                : integer RANGE 7 TO 9;
    SIGNAL cfg_cmd_processed        : std_logic;
    SIGNAL cfg_status_data          : std_logic_vector(511 DOWNTO 0);
    SIGNAL cfg_status_valid         : std_logic;
    
    -- 6. Tin hieu ra tu Thanh ghi Cau hinh
    SIGNAL cfg_reg_clk_freq         : integer;
    SIGNAL cfg_reg_baud_rate        : integer RANGE 1200 TO 921600;
    SIGNAL cfg_reg_os_rate          : integer;
    SIGNAL cfg_reg_parity_mode      : integer RANGE 0 TO 2;
    SIGNAL cfg_reg_frame_bits       : integer RANGE 9 TO 12;
    SIGNAL cfg_reg_depth            : integer RANGE 7 TO 9;
    SIGNAL cfg_updated              : std_logic;

    -- 7. Duong nhan Ethernet RX (ETH -> UART)
    SIGNAL DATA_FROM_ETH_RX         : std_logic_vector(D_WIDTH_ETH - 1 DOWNTO 0);
    SIGNAL READ_FIFO_RX_ETH         : std_logic;
    SIGNAL COUNT_DATA               : std_logic_vector(2 DOWNTO 0) := (others => '0');
    SIGNAL COUNT_BYTE               : integer;
    SIGNAL UDP_DEST_PORT            : std_logic_vector(15 DOWNTO 0);
    SIGNAL UDP_PORT_VALID           : std_logic;

    -- 8. Logic phat hien goi tin va chot cong
    -- Logic Signals for Demux
    SIGNAL is_config_packet         : std_logic := '0';
    SIGNAL is_data_packet           : std_logic := '0';
    SIGNAL s_data_fifo_enable       : std_logic := '0';
    SIGNAL s_cfg_controller_enable  : std_logic := '0';

    SIGNAL cfg_data_valid           : std_logic;
    SIGNAL data_packet_valid        : std_logic;
    SIGNAL s_latched_port_valid     : std_logic := '0';
    SIGNAL s_latched_dest_port      : std_logic_vector(15 DOWNTO 0) := (others => '0');
    
    -- 9. UART Interface Signals
    SIGNAL s_wr_fifo_tx_uart        : std_logic := '0';
    SIGNAL s_data_fifo_tx_uart      : std_logic_vector(15 DOWNTO 0) := (others => '0');
    SIGNAL s_data_fifo_rx_uart      : std_logic_vector(15 DOWNTO 0) := (others => '0');
    SIGNAL s_cnt_fifo_rx_uart       : std_logic_vector(7 DOWNTO 0) := (others => '0');
    SIGNAL s_rd_fifo_rx_uart        : std_logic := '0';
    SIGNAL s_wr_fifo_rx_uart        : std_logic := '0';

    -- 10. Vat ly (Physical)
    SIGNAL s_RX_RS422               : std_logic := '1';
    SIGNAL s_TX_RS422               : std_logic := '1';

    -- 11. FIFO trong UART TX full
    SIGNAL s_fifo_tx_full           : std_logic;

    -- 12. Tin hieu dieu khien loai goi tin TX
    SIGNAL s_tx_is_config : std_logic := '0';
    
    CONSTANT LOOPBACK_ENABLE        : std_logic := '0';

BEGIN

    -- [ILA CLEANUP]
    s_debug_count_byte <= std_logic_vector(to_unsigned(COUNT_BYTE, 16));
    s_debug_n_byte     <= std_logic_vector(to_unsigned(COUNT_BYTE, 16)); -- Monitor COUNT_BYTE


    ----------------------------------------------------------------------------
    -- PROCESS PHU TRO: DELAYS, RESET, LEDS
    ----------------------------------------------------------------------------
    
    -- Logic chon Clock/Reset/Loopback
    SELECT_SIM: IF (SIM = '1') GENERATE 
        s_CLK      <= s_CLK_SIM; 
        s_RX_RS422 <= s_TX_RS422; -- Simulation Loopback Mac Dinh
    END GENERATE;
    
    SELECT_IMP: IF (SIM = '0') GENERATE 
        s_CLK      <= CLK_50M; 
        s_RESET    <= NOT SYS_RESET_N; 
        s_RX_RS422 <= s_TX_RS422 WHEN LOOPBACK_ENABLE = '1' ELSE RX_RS422; -- Chon Loopback hoac chan vat ly
        TX_RS422   <= s_TX_RS422; -- Chan TX vat ly
    END GENERATE;

    ----------------------------------------------------------------------------
    -- [TRIHIEU] LOGIC DEMUX: TACH CONFIG VA DATA (CRITICAL FIX)
    ----------------------------------------------------------------------------
    -- Process 1: Latch UDP Port 
    LATCH_UDP_PORT_PR: PROCESS (CLK_50_out)
    BEGIN
        IF rising_edge(CLK_50_out) THEN
             IF s_RESET = '1' THEN
                s_latched_port_valid <= '0';
                s_latched_dest_port  <= (OTHERS => '0');
                s_READ_FIFO_RX_ETH_d1 <= '0';
            ELSE
                s_READ_FIFO_RX_ETH_d1 <= READ_FIFO_RX_ETH;
                
                -- Reset Latch moi khi bat dau doc packet moi
                IF (READ_FIFO_RX_ETH = '1' AND s_READ_FIFO_RX_ETH_d1 = '0') THEN
                    s_latched_port_valid <= '0';
                ELSIF (UDP_PORT_VALID = '1') THEN
                    s_latched_port_valid <= '1';
                    s_latched_dest_port  <= UDP_DEST_PORT;
                END IF;
            END IF;
        END IF;
    END PROCESS;

    -- Process 2: Xac dinh loai goi tin (Config hay Data)
    DETECT_PACKET_TYPE: PROCESS (s_latched_port_valid, s_latched_dest_port, UDP_PORT_VALID, UDP_DEST_PORT)
        VARIABLE v_port : std_logic_vector(15 downto 0);
    BEGIN
        -- Uu tien lay Port tu Parser (UDP_DEST_PORT) neu co, neu khong thi lay tu Latched
        IF UDP_PORT_VALID = '1' THEN
            v_port := UDP_DEST_PORT;
        ELSIF s_latched_port_valid = '1' THEN
            v_port := s_latched_dest_port;
        ELSE
            v_port := (others => '0');
        END IF;

        -- Reset mac dinh
        is_config_packet <= '0';
        is_data_packet   <= '0';

        -- Check Port: 0x00CC (Config) or 0x00DD (Data)
        -- Parser da duoc sua de output dung 00DD (Big Endian)
        IF v_port = x"00CC" THEN
            is_config_packet <= '1';
        ELSIF v_port = x"00DD" THEN
            is_data_packet   <= '1';
        END IF;
    END PROCESS;

    -- [QUAN TRONG] Tin hieu Enable cho tung Module
    -- Chi kich hoat khi CO DU LIEU (READ_FIFO_RX_ETH) va DUNG PORT
    s_data_fifo_enable      <= READ_FIFO_RX_ETH AND is_data_packet;
    s_cfg_controller_enable <= READ_FIFO_RX_ETH AND is_config_packet;
    
    ----------------------------------------------------------------------------
    -- [TRIHIEU]: FIX -> ETHERNET TX MUX (COMBINATORIAL LOGIC) --
    -- Chuyen sang gan truc tiep de tranh tre nhip
    ----------------------------------------------------------------------------
    -- -- Process 3: Ethernet TX Mux (Phan hoi Config hoac Data Uplink)
    -- ETH_TX_MUX_PR: PROCESS (CLK_50_out, s_RESET)
    -- BEGIN
    --     IF s_RESET = '1' THEN
    --         DATA_TO_ETH_TX    <= (others => '0');
    --         WRITE_FIFO_TX_ETH <= '0';
    --     ELSIF rising_edge(CLK_50_out) THEN
    --         -- Uu tien phan hoi Config
    --         IF cfg_status_valid = '1' THEN
    --             DATA_TO_ETH_TX    <= cfg_response_packet;
    --             WRITE_FIFO_TX_ETH <= '1';
    --         ELSIF packet_wr_fifo_eth = '1' THEN
    --             DATA_TO_ETH_TX    <= packet_data_to_eth;
    --             WRITE_FIFO_TX_ETH <= '1';
    --         ELSE
    --             WRITE_FIFO_TX_ETH <= '0';
    --         END IF;
    --     END IF;
    -- END PROCESS;

    -- 1. Chon Du Lieu (Data Select)
    DATA_TO_ETH_TX <= cfg_response_packet WHEN cfg_status_valid = '1' ELSE
                      packet_data_to_eth  WHEN packet_wr_fifo_eth = '1' ELSE
                      (others => '0');

    -- 2. Chon Lenh Ghi (Write Enable Select)
    WRITE_FIFO_TX_ETH <= '1' WHEN (cfg_status_valid = '1' OR packet_wr_fifo_eth = '1') ELSE '0';

    -- 3. Chon Loai Goi Tin (Packet Type Select) -> Sideband
    s_tx_is_config <= '1' WHEN cfg_status_valid = '1' ELSE '0';

    -- 4. Chon Do Dai (Length) - [NEW]
    -- Neu la Config: Fix cung 16 Byte.
    -- Neu la Data: Lay tu PACKET_DATA (s_tx_data_len).
    s_tx_data_len_mux <= std_logic_vector(to_unsigned(16, 16)) WHEN cfg_status_valid = '1' 
                         ELSE s_tx_data_len;

    cfg_response_packet <= cfg_status_data;

    -- Process LED/Reset
    LED_BLINK_PR: PROCESS(CLK_50_out) 
    BEGIN 
        IF rising_edge(CLK_50_out) THEN 
            IF s_RESET = '1' OR TEST_CNT = CLK_FREQ/2 - 1 THEN 
                TEST_CNT       <= 0; 
                LED_CORE_local <= NOT LED_CORE_local; 
            ELSE 
                TEST_CNT <= TEST_CNT + 1; 
            END IF; 
        END IF; 
    END PROCESS; 
    LED_CORE <= LED_CORE_local; -- Assignment dong thoi


    -- [TRIHIEU]: Timing

    -- -- Process Dong goi phan hoi Config
    -- CFG_RESPONSE_PACKET_PR: PROCESS(CLK_50_out, s_RESET) 
    -- BEGIN 
    --     IF s_RESET = '1' THEN 
    --         cfg_response_packet       <= (others => '0'); 
    --     ELSIF rising_edge(CLK_50_out) THEN 
    --         IF cfg_status_valid = '1' THEN 
    --             cfg_response_packet   <= (others => '0'); -- Clear truoc
    --             cfg_response_packet   <= cfg_status_data; 
    --         END IF; 
    --     END IF; 
    -- END PROCESS;
    
    -- Gan truc tiep Packet Phan Hoi (Bo qua Process delay cu)
    cfg_response_packet <= cfg_status_data;


    ----------------------------------------------------------------------------
    -- KHOI TAO CAC MODULE (AP DUNG FLOW CONTROL TOAN DIEN)
    ----------------------------------------------------------------------------

    -- 1. Ethernet Sub System (Nối BUSY)
    ETHERNET_INST: ETHERNET_SUB_SYSTEM 
        GENERIC MAP(
            SAMP_RATE       => 16, 
            DATA_WIDTH      => D_WIDTH_ETH,
            SIM             => SIM
        )   
        PORT MAP( 
            CLK               => s_CLK,
            RESET             => s_RESET,
            LED_CORE          => open, 
            RTL1_RGMII_RXC    => RTL1_RGMII_RXC,
            RTL1_RGMII_RXD    => RTL1_RGMII_RXD,
            RTL1_RGMII_RXCTL  => RTL1_RGMII_RXCTL,
            RTL1_RGMII_TXC    => RTL1_RGMII_TXC,
            RTL1_RGMII_TXD    => RTL1_RGMII_TXD,
            RTL1_RGMII_TXCTL  => RTL1_RGMII_TXCTL,
            RTL1_RGMII_RESETN => RTL1_RGMII_RESETN,
            CLK_125B          => CLK_125B,
            CLK_50_out        => CLK_50_out,
            CLK_100           => CLK_100, 
            CLK_10            => CLK_10,
            DATA_FROM_ETH_RX  => DATA_FROM_ETH_RX,
            READ_FIFO_RX_ETH  => READ_FIFO_RX_ETH,
            COUNT_DATA        => COUNT_DATA,  
            COUNT_BYTE        => COUNT_BYTE,
            UDP_DEST_PORT     => UDP_DEST_PORT,
            UDP_PORT_VALID    => UDP_PORT_VALID,       
            DATA_TO_ETH_TX    => DATA_TO_ETH_TX,
            WRITE_FIFO_TX_ETH => WRITE_FIFO_TX_ETH,
            IS_CONFIG_PKT     => s_tx_is_config,
            DATA_LEN_IN       => s_tx_data_len_mux,
            BUSY_FROM_CORE    => s_busy_from_core, -- Nối BUSY vào
            s_RX_IN_TKEEP     => s_RX_IN_TKEEP,
            TB_AXI_TVALID     => '0', 
            TB_AXI_TDATA      => (others => '0'), 
            TB_AXI_TKEEP      => (others => '0'), 
            TB_AXI_TLAST      => '0', 
            TB_AXI_TREADY     => open 
        );

    -- 2. Control Write FIFO (Direct Processing & BUSY Output)
    CTR_WR_FIFO_INST: CTR_WR_FIFO
        GENERIC MAP (
            D_WIDTH_ETH     => D_WIDTH_ETH
        )
        PORT MAP (
            D_WIDTH_UART    => cfg_reg_depth,
            CLK             => CLK_50_out,
            RESET           => s_RESET,
            
            -- DIRECT DATA INPUTS
            -- [FIX]: 
            -- DATA_NEW        => READ_FIFO_RX_ETH,   -- Kich hoat truc tiep khi co Beat moi
            DATA_NEW        => s_data_fifo_enable,

            DATA_FROM_REG   => DATA_FROM_ETH_RX,      -- Data Beat hien tai
            N_WORD          => COUNT_BYTE,            -- Do dai Beat hien tai

            FIFO_FULL       => s_fifo_tx_full,        -- FIFO ghi full
            
            WRITE_DONE      => s_write_done,
            BUSY            => s_busy_from_core,      -- Noi BUSY ra
            WR_EN_FIFO      => s_wr_fifo_tx_uart,
            DATA_TO_FIFO    => s_data_fifo_tx_uart
        );


    -- 3. UART CONFIG CONTROLLER (CONFIG PATH)
    UART_CONFIG_CONTROLLER_INST: COMPONENT UART_CONFIG_CONTROLLER
        GENERIC MAP(
            D_WIDTH_ETH         => D_WIDTH_ETH
        )
        PORT MAP(
            CLK                 => CLK_50_out,
            RESET               => s_RESET,
            CMD_DATA            => DATA_FROM_ETH_RX,

            
            -- [FIX] Chi kich hoat khi Port la 0x00CC
            -- CMD_VALID           => cfg_data_valid,
            CMD_VALID           => s_cfg_controller_enable,

            CMD_PROCESSED       => cfg_cmd_processed,
            CFG_WR_EN           => cfg_wr_en,
            CFG_BAUD_RATE       => cfg_baud_rate,
            CFG_PARITY_MODE     => cfg_parity_mode,
            CFG_FRAME_BITS      => cfg_frame_bits,
            CFG_DEPTH           => cfg_depth,
            CURRENT_BAUD_RATE   => cfg_reg_baud_rate,
            CURRENT_PARITY_MODE => cfg_reg_parity_mode,
            CURRENT_FRAME_BITS  => cfg_reg_frame_bits,
            CURRENT_DEPTH       => cfg_reg_depth,
            STATUS_DATA         => cfg_status_data,
            STATUS_VALID        => cfg_status_valid
        );


    -- LOGIC TAO TIN HIEU PHAN LOAI (Dua tren quyen uu tien cua Mux)
    -- Khi dang gui Config (cfg_status_valid = 1), tin hieu nay len 1.
    -- Khi gui Data, no ve 0.
    s_tx_is_config <= '1' WHEN cfg_status_valid = '1' ELSE '0';

    -- 4. Driver UART TX
    DRIVER_UART_TX_INST: DRIVER_UART_TX_DYNAMIC
        GENERIC MAP(
            CLK_FREQ        => CLK_FREQ,
            D_WIDTH         => D_WIDTH_UART
        )  
        PORT MAP (
            CLK             => CLK_50_out,
            RESET           => s_RESET,
            BAUD_RATE       => cfg_reg_baud_rate,
            PARITY_MODE     => cfg_reg_parity_mode,
            FRAME_BITS      => cfg_reg_frame_bits,
            DEPTH           => cfg_reg_depth,
            DATA_IN         => s_data_fifo_tx_uart,
            WR_EN_IN        => s_wr_fifo_tx_uart, 
            FIFO_FULL_OUT   => s_fifo_tx_full,
            TX              => s_TX_RS422
        );

    -- 5. Packet Data (Uplink)
    PACKET_DATA_INST: PACKET_DATA
        GENERIC MAP (
            D_WIDTH_ETH       => D_WIDTH_ETH
        )
        PORT MAP(
            D_WIDTH_UART      => cfg_reg_depth,
            CLK               => CLK_50_out,
            RESET             => s_RESET,
            DATA_OUT          => s_data_fifo_rx_uart,
            CNT_DATA_FIFO_OUT => s_cnt_fifo_rx_uart,
            RD_EN_OUT         => s_rd_fifo_rx_uart,
            WR_EN_OUT         => s_wr_fifo_rx_uart,
            WRITE_FIFO_TX_ETH => packet_wr_fifo_eth,
            DATA_TO_ETH_TX    => packet_data_to_eth,
            DATA_LEN_OUT      => s_tx_data_len
        );

    -- 6. Driver UART RX
    DRIVER_UART_RX_INST: DRIVER_UART_RX_DYNAMIC
        GENERIC MAP(
            CLK_FREQ          => CLK_FREQ,
            D_WIDTH           => D_WIDTH_UART
        )
        PORT MAP (
            CLK               => CLK_50_out,
            RESET             => s_RESET,
            BAUD_RATE         => cfg_reg_baud_rate,
            OS_RATE           => cfg_reg_os_rate,
            PARITY_MODE       => cfg_reg_parity_mode,
            DEPTH             => cfg_reg_depth,
            DATA_OUT          => s_data_fifo_rx_uart,
            CNT_DATA_FIFO_OUT => s_cnt_fifo_rx_uart,
            RD_EN_OUT         => s_rd_fifo_rx_uart,
            WR_EN_OUT         => s_wr_fifo_rx_uart,
            RX                => s_RX_RS422
        );

    -- 7. UART Config Registers & Controller (Giữ nguyên)
    UART_CONFIG_REGISTERS_INST: COMPONENT UART_CONFIG_REGISTERS
        GENERIC MAP(
            DEFAULT_CLK_FREQ    => CLK_FREQ,
            DEFAULT_BAUD_RATE   => BAUD_RATE,
            DEFAULT_OS_RATE     => OS_RATE,
            DEFAULT_PARITY_MODE => PARITY_MODE,
            DEFAULT_FRAME_BITS  => FRAME_BITS,
            DEFAULT_DEPTH       => DEPTH
        )
        PORT MAP(
            CLK             => CLK_50_out,
            RESET           => s_RESET,
            WR_EN           => cfg_wr_en,
            WR_BAUD_RATE    => cfg_baud_rate,
            WR_PARITY_MODE  => cfg_parity_mode,
            WR_FRAME_BITS   => cfg_frame_bits,
            WR_DEPTH        => cfg_depth,
            RD_CLK_FREQ     => cfg_reg_clk_freq,
            RD_BAUD_RATE    => cfg_reg_baud_rate,
            RD_OS_RATE      => cfg_reg_os_rate,
            RD_PARITY_MODE  => cfg_reg_parity_mode,
            RD_FRAME_BITS   => cfg_reg_frame_bits,
            RD_DEPTH        => cfg_reg_depth,
            CONFIG_UPDATED  => cfg_updated
        );
        


    -- 8. ILA DEBUG (Giữ nguyên)
    ILA_CHECK_INST : COMPONENT ILA_CHECK
        PORT MAP (
            CLK             => CLK_50_out,
            -- Probe 0: Tin hieu dieu khien Config
            probe0(0) => cfg_status_valid,
            
            -- Probe 1: Tin hieu dieu khien Data
            probe1(0) => packet_wr_fifo_eth,
            
            -- Probe 2: Tin hieu Ghi Tong Hop
            probe2(0) => WRITE_FIFO_TX_ETH,
            
            -- Probe 3: Tin hieu Chon Port
            probe3(0) => s_tx_is_config,
            
            -- Probe 4: Du lieu thuc te di vao FIFO (32 bit thap)
            probe4    => DATA_TO_ETH_TX(31 DOWNTO 0),
            
            -- Probe 5: Du lieu Config nguon (32 bit thap)
            probe5    => cfg_response_packet(31 DOWNTO 0)
        );

END ARCHITECTURE structural;