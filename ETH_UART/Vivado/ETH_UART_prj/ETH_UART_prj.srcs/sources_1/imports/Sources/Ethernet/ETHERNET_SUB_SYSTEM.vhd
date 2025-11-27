--------------------------------------------------------------------------------
-- Module     : ETHERNET_SUB_SYSTEM
-- Author     : BM KTVXL (Refactored & Updated by Gemini)
-- Date       : 25/11/2025
-- Description: Module quan ly giao tiep Ethernet (RGMII <-> FIFO <-> AXIS).
--              [UPGRADE]: Them duong dan DATA_LEN_IN cho tinh nang Variable Length.
--------------------------------------------------------------------------------
LIBRARY IEEE;
USE     IEEE.STD_LOGIC_1164.ALL;
USE     IEEE.STD_LOGIC_ARITH.ALL;
USE     IEEE.STD_LOGIC_UNSIGNED.ALL;
USE     IEEE.NUMERIC_STD.ALL;

ENTITY ETHERNET_SUB_SYSTEM IS
    GENERIC(                                   
        SAMP_RATE         : INTEGER := 16;
        DATA_WIDTH        : INTEGER := 512;
        SIM               : STD_LOGIC := '0'  
    );   
    PORT( 
        -- SYSTEM CONTROL
        CLK                 : IN  STD_LOGIC;
        RESET               : IN  STD_LOGIC;
        LED_CORE            : OUT STD_LOGIC;      

        -- RGMII INTERFACE
        RTL1_RGMII_RXC      : IN  STD_LOGIC;
        RTL1_RGMII_RXD      : IN  STD_LOGIC_VECTOR(3 DOWNTO 0);
        RTL1_RGMII_RXCTL    : IN  STD_LOGIC;
        RTL1_RGMII_TXC      : OUT STD_LOGIC;
        RTL1_RGMII_TXD      : OUT STD_LOGIC_VECTOR(3 DOWNTO 0);
        RTL1_RGMII_TXCTL    : OUT STD_LOGIC;
        RTL1_RGMII_RESETN   : OUT STD_LOGIC;

        -- CLOCK OUTPUTS
        CLK_50_out          : OUT STD_LOGIC;
        CLK_125B            : OUT STD_LOGIC;
        CLK_100             : OUT STD_LOGIC;
        CLK_10              : OUT STD_LOGIC;

        -- RX PATH (ETHERNET -> CORE)
        DATA_FROM_ETH_RX    : OUT STD_LOGIC_VECTOR(DATA_WIDTH - 1 DOWNTO 0);
        READ_FIFO_RX_ETH    : OUT STD_LOGIC;
        COUNT_DATA          : OUT STD_LOGIC_VECTOR(2 DOWNTO 0);
        COUNT_BYTE          : OUT INTEGER;
        UDP_DEST_PORT       : OUT STD_LOGIC_VECTOR(15 DOWNTO 0);
        UDP_PORT_VALID      : OUT STD_LOGIC;

        -- TX PATH (CORE -> ETHERNET)
        DATA_TO_ETH_TX      : IN  STD_LOGIC_VECTOR(DATA_WIDTH - 1 DOWNTO 0);
        WRITE_FIFO_TX_ETH   : IN  STD_LOGIC;
        IS_CONFIG_PKT       : IN  STD_LOGIC;
        
        -- [NEW] INPUT DO DAI PAYLOAD (Tu Top Level)
        DATA_LEN_IN         : IN  STD_LOGIC_VECTOR(15 DOWNTO 0);

        -- FLOW CONTROL
        BUSY_FROM_CORE      : IN  STD_LOGIC;          
        
        -- DEBUG / AXI BYPASS
        s_RX_IN_TKEEP       : OUT STD_LOGIC_VECTOR(63 DOWNTO 0);
        TB_AXI_TVALID       : IN  STD_LOGIC;
        TB_AXI_TDATA        : IN  STD_LOGIC_VECTOR(DATA_WIDTH - 1 DOWNTO 0);
        TB_AXI_TKEEP        : IN  STD_LOGIC_VECTOR(63 DOWNTO 0);
        TB_AXI_TLAST        : IN  STD_LOGIC;
        TB_AXI_TREADY       : OUT STD_LOGIC
    );
END ENTITY ETHERNET_SUB_SYSTEM;

ARCHITECTURE Behavioral OF ETHERNET_SUB_SYSTEM IS
    
    ----------------------------------------------------------------------------
    -- CONSTANTS & SIGNALS
    ----------------------------------------------------------------------------
    CONSTANT CLK_FREQ           : INTEGER := 30_000_000;
    CONSTANT COUNTER_LIMIT      : INTEGER := 100_000_000 * 5 - 1;
    CONSTANT RECOVER_LIMIT      : INTEGER := 100_000_000 / 1_000 - 1;
    CONSTANT COUNTER_LIMIT_RST  : INTEGER := 25_000_000;
    
    -- Internal Reset & Clocks
    SIGNAL GLBL_RST_INTN        : STD_LOGIC;
    SIGNAL VECTOR_RESETN        : STD_LOGIC;
    SIGNAL RESETN_AXI           : STD_LOGIC;
    SIGNAL RX_RESET             : STD_LOGIC;
    SIGNAL TX_RESET             : STD_LOGIC;
    SIGNAL RX_RESETN            : STD_LOGIC;
    SIGNAL TX_RESETN            : STD_LOGIC;
    SIGNAL CORE_RESET           : STD_LOGIC;
    SIGNAL CORE_RESETN          : STD_LOGIC;
    SIGNAL CLK_50               : STD_LOGIC;
    SIGNAL CLK125B              : STD_LOGIC;
    SIGNAL CLK125B_D2n          : STD_LOGIC;
    SIGNAL CLK200B              : STD_LOGIC;

    -- AXI Stream Signals
    SIGNAL RX_IN_TVALID         : STD_LOGIC;
    SIGNAL RX_IN_TREADY         : STD_LOGIC;
    SIGNAL RX_IN_TDATA          : STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
    SIGNAL RX_IN_TKEEP          : STD_LOGIC_VECTOR(DATA_WIDTH/8-1 DOWNTO 0);
    SIGNAL RX_IN_TLAST          : STD_LOGIC;
    
    SIGNAL TX_OUT_TVALID        : STD_LOGIC;
    SIGNAL TX_OUT_TREADY_s      : STD_LOGIC;
    SIGNAL TX_OUT_TDATA         : STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
    SIGNAL TX_OUT_TKEEP         : STD_LOGIC_VECTOR(DATA_WIDTH/8-1 DOWNTO 0);
    SIGNAL TX_OUT_TLAST         : STD_LOGIC;
    
    -- MAC Interface Signals
    SIGNAL TX_MAC_ACLK          : STD_LOGIC;
    SIGNAL TX_AXIS_MAC_TDATA    : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL TX_AXIS_MAC_TVALID   : STD_LOGIC;
    SIGNAL TX_AXIS_MAC_TLAST    : STD_LOGIC;
    SIGNAL TX_AXIS_MAC_TREADY_s : STD_LOGIC;
    SIGNAL TX_AXIS_MAC_TUSER    : STD_LOGIC_VECTOR(0 DOWNTO 0);
    SIGNAL TX_AXIS_MAC_TKEEP    : STD_LOGIC_VECTOR(0 DOWNTO 0);
    
    SIGNAL RX_MAC_ACLK          : STD_LOGIC;
    SIGNAL RX_AXIS_MAC_TDATA    : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL RX_AXIS_MAC_TVALID   : STD_LOGIC;
    SIGNAL RX_AXIS_MAC_TREADY   : STD_LOGIC;
    SIGNAL RX_AXIS_MAC_TLAST    : STD_LOGIC;
    SIGNAL RX_AXIS_MAC_TUSER    : STD_LOGIC_VECTOR(0 DOWNTO 0);
    SIGNAL RX_AXIS_MAC_TKEEP    : STD_LOGIC_VECTOR(0 DOWNTO 0);
    
    SIGNAL CLOCK_SPEED          : STD_LOGIC_VECTOR(1 DOWNTO 0);
    
    -- FIFO Interface Signals
    SIGNAL WR_EN                : STD_LOGIC;
    SIGNAL FULL_FIFO            : STD_LOGIC;
    SIGNAL TX_IN_DATA           : STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
    SIGNAL COUNT_TX             : STD_LOGIC_VECTOR(5 DOWNTO 0);

    -- Misc
    SIGNAL LED_CORE_local       : STD_LOGIC := '0';
    SIGNAL TEST_CNT             : INTEGER   := 0;
    SIGNAL RSTN_CNT             : INTEGER RANGE 0 TO COUNTER_LIMIT_RST := 0;
    SIGNAL RESETN_BUTTON        : STD_LOGIC;
    SIGNAL cnt_byte_data        : INTEGER RANGE 0 TO 64 := 0;

    ----------------------------------------------------------------------------
    -- COMPONENT DECLARATIONS
    ----------------------------------------------------------------------------
    COMPONENT GLOBAL_CLOCK_RESET IS
        GENERIC(
            CLOCK_SELECT       : STD_LOGIC := '0';    
            COUNTER_LIMIT      : INTEGER := 50; 
            RECOVER_LIMIT      : INTEGER := 20                          
        );
        PORT(                                                                          
            CLK_IN             : IN  STD_LOGIC;
            CLK125B            : OUT STD_LOGIC;                            
            CLK125B_D2n        : OUT STD_LOGIC;
            CLK200B            : OUT STD_LOGIC;
            CLK_10             : OUT STD_LOGIC;
            CLK_100            : OUT STD_LOGIC;
            CLK_50             : OUT STD_LOGIC;
            CORE_RESET         : OUT STD_LOGIC;
            RESETN_BUTTON      : IN  STD_LOGIC;
            RESETN_ERROR       : IN  STD_LOGIC;  
            GLBL_RST_INTN      : OUT STD_LOGIC;
            VECTOR_RESETN      : OUT STD_LOGIC;
            PHY_RESETN         : OUT STD_LOGIC;
            RESETN_AXI         : OUT STD_LOGIC;
            RESET_COM          : OUT STD_LOGIC
        );
    END COMPONENT;

    COMPONENT TEMAC_WRAPPER IS
        PORT(
            CLK125B            : IN  STD_LOGIC;
            CLK125B_D2n        : IN  STD_LOGIC;
            GLBL_RST_INTN      : IN  STD_LOGIC;               
            VECTOR_RESETN      : IN  STD_LOGIC;
            RGMII_TXD          : OUT STD_LOGIC_VECTOR(3 DOWNTO 0);
            RGMII_TX_CTL       : OUT STD_LOGIC;
            RGMII_TXC          : OUT STD_LOGIC;
            RGMII_RXD          : IN  STD_LOGIC_VECTOR(3 DOWNTO 0);
            RGMII_RX_CTL       : IN  STD_LOGIC;
            RGMII_RXC          : IN  STD_LOGIC;
            TX_MAC_ACLK        : OUT STD_LOGIC;
            TX_RESET           : OUT STD_LOGIC;
            TX_AXIS_MAC_TDATA  : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);
            TX_AXIS_MAC_TVALID : IN  STD_LOGIC;
            TX_AXIS_MAC_TLAST  : IN  STD_LOGIC;
            TX_AXIS_MAC_TREADY : OUT STD_LOGIC;
            TX_AXIS_MAC_TUSER  : IN  STD_LOGIC_VECTOR(0 DOWNTO 0);
            RX_MAC_ACLK        : OUT STD_LOGIC;
            RX_RESET           : OUT STD_LOGIC;
            RX_AXIS_MAC_TDATA  : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
            RX_AXIS_MAC_TVALID : OUT STD_LOGIC;
            RX_AXIS_MAC_TLAST  : OUT STD_LOGIC;
            RX_AXIS_MAC_TUSER  : OUT STD_LOGIC;
            LINK_STATUS        : OUT STD_LOGIC;
            CLOCK_SPEED        : OUT STD_LOGIC_VECTOR(1 DOWNTO 0);
            SIM_MAC_SPEED      : IN  STD_LOGIC_VECTOR(1 DOWNTO 0);
            SIM_UPDATE_SPEED   : IN  STD_LOGIC;                                         
            SIMULATION         : IN  STD_LOGIC
        );
    END COMPONENT;

    COMPONENT axis_interconnect_8_512
        PORT(
            ACLK               : IN  STD_LOGIC;
            ARESETN            : IN  STD_LOGIC;
            S00_AXIS_ACLK      : IN  STD_LOGIC;
            S00_AXIS_ARESETN   : IN  STD_LOGIC;
            S00_AXIS_TVALID    : IN  STD_LOGIC;
            S00_AXIS_TREADY    : OUT STD_LOGIC;
            S00_AXIS_TDATA     : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);
            S00_AXIS_TKEEP     : IN  STD_LOGIC_VECTOR(0 DOWNTO 0);
            S00_AXIS_TLAST     : IN  STD_LOGIC;
            M00_AXIS_ACLK      : IN  STD_LOGIC;
            M00_AXIS_ARESETN   : IN  STD_LOGIC;
            M00_AXIS_TVALID    : OUT STD_LOGIC;
            M00_AXIS_TREADY    : IN  STD_LOGIC;
            M00_AXIS_TDATA     : OUT STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
            M00_AXIS_TKEEP     : OUT STD_LOGIC_VECTOR(DATA_WIDTH/8-1 DOWNTO 0);
            M00_AXIS_TLAST     : OUT STD_LOGIC;
            S00_FIFO_DATA_COUNT: OUT STD_LOGIC_VECTOR(31 DOWNTO 0)
        );
    END COMPONENT;

    COMPONENT ETHERNET_RX IS
        GENERIC(DATA_WIDTH: NATURAL := 512; ADDR_WIDTH: NATURAL := 3);
        PORT (
            CORE_CLK            : IN  STD_LOGIC;
            CORE_RST            : IN  STD_LOGIC;
            DATA_IN_RX          : IN  STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
            DATA_TO_REG         : OUT STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
            DATA_VALID          : OUT STD_LOGIC;
            COUNT_DATA          : OUT STD_LOGIC_VECTOR(ADDR_WIDTH-1 DOWNTO 0);
            OUT_BYTE_COUNT      : OUT INTEGER RANGE 0 TO 64;
            RX_TVALID           : IN  STD_LOGIC;
            RX_TKEEP            : IN  STD_LOGIC_VECTOR(DATA_WIDTH/8-1 DOWNTO 0);
            RX_TREADY           : OUT STD_LOGIC;
            RX_TLAST            : IN  STD_LOGIC;
            BUSY_FROM_CORE      : IN  STD_LOGIC;
            UDP_DEST_PORT       : OUT STD_LOGIC_VECTOR(15 DOWNTO 0);
            UDP_PORT_VALID      : OUT STD_LOGIC;
            header_detect       : OUT STD_LOGIC
        );
    END COMPONENT;

    COMPONENT ETHERNET_TX IS
        GENERIC(DATA_WIDTH : INTEGER := 512; SAMPLE_RATE: INTEGER := 1000);
        PORT (
            CORE_CLK        : IN  STD_LOGIC;
            CORE_RST        : IN  STD_LOGIC;
            DATA_IN_TX      : IN  STD_LOGIC_VECTOR(DATA_WIDTH - 1 DOWNTO 0);
            
            -- [NEW] Updated Component Port
            IS_CONFIG_PKT   : IN  STD_LOGIC;
            DATA_LEN_IN     : IN  STD_LOGIC_VECTOR(15 DOWNTO 0);
            
            DATA_OUT_TX     : OUT STD_LOGIC_VECTOR(DATA_WIDTH - 1 DOWNTO 0);
            TX_TKEEP        : OUT STD_LOGIC_VECTOR(DATA_WIDTH/8-1 DOWNTO 0);
            TX_TVALID       : OUT STD_LOGIC;
            TX_TREADY       : IN  STD_LOGIC;
            TX_TLAST        : OUT STD_LOGIC;
            WR_EN_FIFO_TX   : IN  STD_LOGIC;
            FULL_FIFO_TX    : OUT STD_LOGIC;
            DATA_COUNT_TX   : OUT STD_LOGIC_VECTOR(5 DOWNTO 0);
            DOUT_CHECK      : OUT STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
            READ_CHECK      : OUT STD_LOGIC
        );
    END COMPONENT;

    COMPONENT axis_interconnect_512_8
        PORT(
            ACLK               : IN  STD_LOGIC;
            ARESETN            : IN  STD_LOGIC;
            S00_AXIS_ACLK      : IN  STD_LOGIC;
            S00_AXIS_ARESETN   : IN  STD_LOGIC;
            S00_AXIS_TVALID    : IN  STD_LOGIC;
            S00_AXIS_TREADY    : OUT STD_LOGIC;
            S00_AXIS_TDATA     : IN  STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
            S00_AXIS_TKEEP     : IN  STD_LOGIC_VECTOR(DATA_WIDTH/8-1 DOWNTO 0);
            S00_AXIS_TLAST     : IN  STD_LOGIC;
            M00_AXIS_ACLK      : IN  STD_LOGIC;
            M00_AXIS_ARESETN   : IN  STD_LOGIC;
            M00_AXIS_TVALID    : OUT STD_LOGIC;
            M00_AXIS_TREADY    : IN  STD_LOGIC;
            M00_AXIS_TDATA     : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
            M00_AXIS_TKEEP     : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
            M00_AXIS_TLAST     : OUT STD_LOGIC;
            M00_FIFO_DATA_COUNT: OUT STD_LOGIC_VECTOR(31 DOWNTO 0)
        );
    END COMPONENT;

    -- Helper Function
    FUNCTION count_ones (signal data_in : IN std_logic_vector) RETURN INTEGER IS
        VARIABLE count : INTEGER := 0;
    BEGIN
        FOR i IN data_in'RANGE LOOP
            IF data_in(i) = '1' THEN
                count := count + 1;
            END IF;
        END LOOP;
        RETURN count;
    END FUNCTION count_ones;

BEGIN

    CLK_50_out               <= CLK_50;
    CLK_125B                 <= CLK125B;
    RX_RESETN                <= NOT RX_RESET;
    TX_RESETN                <= NOT TX_RESET;
    CORE_RESETN              <= NOT CORE_RESET;
    
    s_RX_IN_TKEEP            <= RX_IN_TKEEP;
    cnt_byte_data            <= count_ones(RX_IN_TKEEP);
    
    ----------------------------------------------------------------------------
    -- 1. GLOBAL_CLOCK_RESET 
    ----------------------------------------------------------------------------
    CLOCK_RESET: GLOBAL_CLOCK_RESET 
    GENERIC MAP(  
        COUNTER_LIMIT         => COUNTER_LIMIT,
        RECOVER_LIMIT         => RECOVER_LIMIT
    )
    PORT MAP(                 
        CLK_IN                => CLK,
        CLK125B               => CLK125B,
        CLK125B_D2n           => CLK125B_D2n,                   
        CLK200B               => CLK200B,
        CLK_10                => CLK_10,
        CLK_100               => CLK_100,
        CLK_50                => CLK_50,    
        CORE_RESET            => CORE_RESET,
        RESETN_BUTTON         => RESETN_BUTTON,
        RESETN_ERROR          => '1',
        GLBL_RST_INTN         => GLBL_RST_INTN,
        VECTOR_RESETN         => VECTOR_RESETN,
        PHY_RESETN            => RTL1_RGMII_RESETN,
        RESETN_AXI            => RESETN_AXI,
        RESET_COM             => OPEN 
    );
    
    ----------------------------------------------------------------------------
    -- 2. TEMAC_WRAPPER (MAC IP)
    ----------------------------------------------------------------------------
    TEMAC: TEMAC_WRAPPER
    PORT MAP(
        CLK125B               => CLK125B,
        CLK125B_D2n           => CLK125B_D2n,
        GLBL_RST_INTN         => GLBL_RST_INTN,
        VECTOR_RESETN         => VECTOR_RESETN,
        RGMII_TXD             => RTL1_RGMII_TXD,
        RGMII_TX_CTL          => RTL1_RGMII_TXCTL,
        RGMII_TXC             => RTL1_RGMII_TXC,
        RGMII_RXD             => RTL1_RGMII_RXD,
        RGMII_RX_CTL          => RTL1_RGMII_RXCTL,
        RGMII_RXC             => RTL1_RGMII_RXC,
        TX_MAC_ACLK           => TX_MAC_ACLK,
        TX_RESET              => TX_RESET,
        TX_AXIS_MAC_TDATA     => TX_AXIS_MAC_TDATA,
        TX_AXIS_MAC_TVALID    => TX_AXIS_MAC_TVALID,
        TX_AXIS_MAC_TLAST     => TX_AXIS_MAC_TLAST,
        TX_AXIS_MAC_TREADY    => TX_AXIS_MAC_TREADY_s,
        TX_AXIS_MAC_TUSER     => TX_AXIS_MAC_TUSER,
        RX_MAC_ACLK           => RX_MAC_ACLK,
        RX_RESET              => RX_RESET,
        RX_AXIS_MAC_TDATA     => RX_AXIS_MAC_TDATA,
        RX_AXIS_MAC_TVALID    => RX_AXIS_MAC_TVALID,
        RX_AXIS_MAC_TLAST     => RX_AXIS_MAC_TLAST,
        RX_AXIS_MAC_TUSER     => RX_AXIS_MAC_TUSER(0),
        LINK_STATUS           => OPEN,
        CLOCK_SPEED           => CLOCK_SPEED,
        SIM_MAC_SPEED         => "10",
        SIM_UPDATE_SPEED      => '0',
        SIMULATION            => SIM
    );

    RX_AXIS_MAC_TREADY    <= '1';
    RX_AXIS_MAC_TKEEP     <= (OTHERS => RX_AXIS_MAC_TVALID);   
    
    ----------------------------------------------------------------------------
    -- 3. AXI STREAM INTERCONNECT (8 to 512)
    ---------------------------------------------------------------------------- 
    SIM_MODE_GEN : IF SIM = '1' GENERATE
        RX_IN_TVALID   <= TB_AXI_TVALID;
        RX_IN_TDATA    <= TB_AXI_TDATA;
        RX_IN_TKEEP    <= TB_AXI_TKEEP;
        RX_IN_TLAST    <= TB_AXI_TLAST;
        RX_IN_TREADY   <= RX_IN_TREADY;
    END GENERATE;
    
    SYNTH_MODE_GEN : IF SIM = '0' GENERATE
    axis_8_512_inst: axis_interconnect_8_512
    PORT MAP(
        ACLK                  => CLK125B,
        ARESETN               => RESETN_AXI,
        S00_AXIS_ACLK         => RX_MAC_ACLK,
        S00_AXIS_ARESETN      => RX_RESETN,
        S00_AXIS_TVALID       => RX_AXIS_MAC_TVALID,
        S00_AXIS_TREADY       => RX_AXIS_MAC_TREADY,
        S00_AXIS_TDATA        => RX_AXIS_MAC_TDATA,
        S00_AXIS_TLAST        => RX_AXIS_MAC_TLAST,
        S00_AXIS_TKEEP        => RX_AXIS_MAC_TKEEP,
        M00_AXIS_ACLK         => CLK_50,
        M00_AXIS_ARESETN      => RESETN_AXI,
        M00_AXIS_TVALID       => RX_IN_TVALID,
        M00_AXIS_TREADY       => RX_IN_TREADY,
        M00_AXIS_TDATA        => RX_IN_TDATA,
        M00_AXIS_TKEEP        => RX_IN_TKEEP,
        M00_AXIS_TLAST        => RX_IN_TLAST,
        S00_FIFO_DATA_COUNT   => OPEN
    );
    TX_AXIS_MAC_TKEEP(0)      <= '1';
    END GENERATE SYNTH_MODE_GEN;

    ----------------------------------------------------------------------------
    -- 4. ETHERNET_RX BLOCK
    ----------------------------------------------------------------------------
    ETH_RX: COMPONENT ETHERNET_RX
    GENERIC MAP (DATA_WIDTH => DATA_WIDTH)
    PORT MAP (
        CORE_CLK            => CLK_50,
        CORE_RST            => RESET,
        DATA_IN_RX          => RX_IN_TDATA,
        DATA_TO_REG         => DATA_FROM_ETH_RX,
        DATA_VALID          => READ_FIFO_RX_ETH,
        COUNT_DATA          => COUNT_DATA,
        OUT_BYTE_COUNT      => COUNT_BYTE,
        RX_TVALID           => RX_IN_TVALID,
        RX_TKEEP            => RX_IN_TKEEP,
        RX_TREADY           => RX_IN_TREADY,
        RX_TLAST            => RX_IN_TLAST,
        BUSY_FROM_CORE      => BUSY_FROM_CORE,
        UDP_DEST_PORT       => UDP_DEST_PORT,
        UDP_PORT_VALID      => UDP_PORT_VALID,
        header_detect       => OPEN
    );

    ----------------------------------------------------------------------------
    -- 5. ETHERNET_TX BLOCK (Updated)
    ----------------------------------------------------------------------------
    ETH_TX: COMPONENT ETHERNET_TX
    GENERIC MAP (DATA_WIDTH  => DATA_WIDTH, SAMPLE_RATE => SAMP_RATE )
    PORT MAP (
        CORE_CLK        => CLK_50,
        CORE_RST        => RESET,
        DATA_IN_TX      => TX_IN_DATA,

        -- [NEW] Pass-through DATA_LEN
        IS_CONFIG_PKT   => IS_CONFIG_PKT,
        DATA_LEN_IN     => DATA_LEN_IN, 

        DATA_OUT_TX     => TX_OUT_TDATA,
        TX_TKEEP        => TX_OUT_TKEEP,
        TX_TVALID       => TX_OUT_TVALID,
        TX_TREADY       => TX_OUT_TREADY_s,
        TX_TLAST        => TX_OUT_TLAST,
        WR_EN_FIFO_TX   => WR_EN,
        FULL_FIFO_TX    => FULL_FIFO,
        DATA_COUNT_TX   => COUNT_TX,
        DOUT_CHECK      => OPEN,
        READ_CHECK      => OPEN
    );
    TX_IN_DATA        <= DATA_TO_ETH_TX;
    WR_EN             <= WRITE_FIFO_TX_ETH;

    ----------------------------------------------------------------------------
    -- 6. AXI STREAM INTERCONNECT (512 to 8)
    ----------------------------------------------------------------------------
    axis_512_8_inst: component axis_interconnect_512_8
    PORT MAP(
        ACLK                  => CLK125B,
        ARESETN               => RESETN_AXI,
        S00_AXIS_ACLK         => CLK_50,
        S00_AXIS_ARESETN      => CORE_RESETN,
        S00_AXIS_TVALID       => TX_OUT_TVALID,
        S00_AXIS_TREADY       => TX_OUT_TREADY_s,
        S00_AXIS_TDATA        => TX_OUT_TDATA,
        S00_AXIS_TKEEP        => TX_OUT_TKEEP,
        S00_AXIS_TLAST        => TX_OUT_TLAST,
        M00_AXIS_ACLK         => TX_MAC_ACLK,   
        M00_AXIS_ARESETN      => TX_RESETN, 
        M00_AXIS_TVALID       => TX_AXIS_MAC_TVALID,
        M00_AXIS_TREADY       => TX_AXIS_MAC_TREADY_s,
        M00_AXIS_TDATA        => TX_AXIS_MAC_TDATA,
        M00_AXIS_TKEEP        => TX_AXIS_MAC_TKEEP,
        M00_AXIS_TLAST        => TX_AXIS_MAC_TLAST,
        M00_FIFO_DATA_COUNT   => OPEN
    );

    ----------------------------------------------------------------------------
    -- 7. RESET GENERATION LOGIC
    ----------------------------------------------------------------------------
    RSTN_CNT_pr: PROCESS(CLK125B)
    BEGIN
        IF rising_edge(CLK125B) THEN
            IF RSTN_CNT < COUNTER_LIMIT_RST - 1 THEN
                RSTN_CNT <= RSTN_CNT + 1;
            END IF;
        END IF;
    END PROCESS;

    RSTN_gen_pr: PROCESS(CLK125B)
    BEGIN
        IF rising_edge(CLK125B) THEN
            IF RSTN_CNT < COUNTER_LIMIT_RST - 1 THEN
                RESETN_BUTTON <= '0';
            ELSE
                RESETN_BUTTON <= '1';
            END IF;
        END IF;
    END PROCESS; 
    
      
END Behavioral;