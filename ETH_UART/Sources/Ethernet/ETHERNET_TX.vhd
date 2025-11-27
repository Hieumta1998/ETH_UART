--------------------------------------------------------------------------------
-- Module     : ETHERNET_TX
-- Project    : FPGA ETH-UART
-- Author     : TRIHIEU 
-- Date       : 23/11/2025
-- Description: Module truyen Ethernet (TX Wrapper).
--              - Chua FIFO chinh (Main FIFO) de dem du lieu dau vao.
--              - Chua FIFO phu (Sideband FIFO) de dong bo tin hieu dieu khien
--                IS_CONFIG_PKT (Phan loai goi tin) voi du lieu.
--              - Ket noi voi ETHERNET_PACKING de dong goi giao thuc.
--------------------------------------------------------------------------------
LIBRARY IEEE;
USE     IEEE.STD_LOGIC_1164.ALL;
USE     IEEE.STD_LOGIC_ARITH.ALL;
USE     IEEE.STD_LOGIC_UNSIGNED.ALL;

ENTITY ETHERNET_TX IS
    GENERIC(
        DATA_WIDTH  : INTEGER := 512;
        SAMPLE_RATE : INTEGER := 1000
    );
    PORT (
        CORE_CLK        : IN  STD_LOGIC;
        CORE_RST        : IN  STD_LOGIC;

        -- DU LIEU DAU VAO (DATA INPUT)
        DATA_IN_TX      : IN  STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
        
        -- TIN HIEU DIEU KHIEN PHAN LOAI GOI TIN (SIDEBAND)
        -- 1: Config Packet (Port 0xCC)
        -- 0: Data Packet (Port 0xDD)
        IS_CONFIG_PKT   : IN  STD_LOGIC;

        -- DO DAI PAYLOAD DAU VAO (Tu PACKET_DATA)
        DATA_LEN_IN     : IN  STD_LOGIC_VECTOR(15 DOWNTO 0);

        -- DU LIEU DAU RA (DATA OUTPUT TO MAC)
        DATA_OUT_TX     : OUT STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);

        -- TIN HIEU DIEU KHIEN AXI STREAM
        TX_TKEEP        : OUT STD_LOGIC_VECTOR(DATA_WIDTH/8-1 DOWNTO 0);
        TX_TVALID       : OUT STD_LOGIC;
        TX_TREADY       : IN  STD_LOGIC;
        TX_TLAST        : OUT STD_LOGIC;
        
        -- TRANG THAI FIFO (FIFO STATUS)
        WR_EN_FIFO_TX   : IN  STD_LOGIC;
        FULL_FIFO_TX    : OUT STD_LOGIC;
        DATA_COUNT_TX   : OUT STD_LOGIC_VECTOR(5 DOWNTO 0);
        
        -- DEBUG PORTS
        DOUT_CHECK      : OUT STD_LOGIC_VECTOR(511 DOWNTO 0);
        READ_CHECK      : OUT STD_LOGIC
    );
END ETHERNET_TX;

ARCHITECTURE Behavioral OF ETHERNET_TX IS

    ----------------------------------------------------------------------------
    -- KHAI BAO COMPONENT (COMPONENT DECLARATIONS)
    ----------------------------------------------------------------------------
    
    -- 1. FIFO DU LIEU CHINH (IP CORE)
    COMPONENT FIFO_TX IS
        PORT (
            clk        : IN  STD_LOGIC;
            srst       : IN  STD_LOGIC;
            din        : IN  STD_LOGIC_VECTOR(511 DOWNTO 0);
            wr_en      : IN  STD_LOGIC;
            rd_en      : IN  STD_LOGIC;
            dout       : OUT STD_LOGIC_VECTOR(511 DOWNTO 0);
            full       : OUT STD_LOGIC;
            empty      : OUT STD_LOGIC;
            data_count : OUT STD_LOGIC_VECTOR(5 DOWNTO 0)
        );
    END COMPONENT;

    -- 2. MODULE DONG GOI (PACKING)
    COMPONENT ETHERNET_PACKING IS
        GENERIC ( DATA_WIDTH : INTEGER := 512 );
        PORT(
            CLK_SYS       : IN  STD_LOGIC;
            RESET         : IN  STD_LOGIC;
            
            -- Giao tiep FIFO
            EMPTY_FIFO    : IN  STD_LOGIC;
            DATA_IN       : IN  STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
            READ_FIFO     : OUT STD_LOGIC;
            
            -- Tin hieu dieu khien (Da duoc dong bo)
            IS_CONFIG_PKT : IN  STD_LOGIC; 

            -- INPUT DO DAI PAYLOAD
            PAYLOAD_LEN   : IN  STD_LOGIC_VECTOR(15 DOWNTO 0);
            
            -- Giao tiep AXI Stream
            M_TREADY      : IN  STD_LOGIC;  
            M_TVALID      : OUT STD_LOGIC;
            M_TDATA       : OUT STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
            M_TKEEP       : OUT STD_LOGIC_VECTOR(DATA_WIDTH/8-1 DOWNTO 0);
            M_TLAST       : OUT STD_LOGIC
        );
    END COMPONENT;

    ----------------------------------------------------------------------------
    -- TIN HIEU NOI BO (INTERNAL SIGNALS)
    ----------------------------------------------------------------------------
    SIGNAL s_rd_en : STD_LOGIC;
    SIGNAL s_empty : STD_LOGIC;
    SIGNAL s_dout  : STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
    
    -- SIDEBAND FIFO 1: IS_CONFIG_PKT
    -- Dung de luu tru tin hieu IS_CONFIG_PKT song song voi du lieu chinh.
    -- Dam bao khi du lieu Config chui ra khoi FIFO chinh, tin hieu nay cung ra theo.
    -- Do sau (Depth) nen tuong duong voi FIFO chinh (vd: 64).
    TYPE SIDE_FIFO_TYPE IS ARRAY (0 TO 63) OF STD_LOGIC;
    SIGNAL r_side_mem       : SIDE_FIFO_TYPE;

    -- SIDEBAND FIFO 2: DATA_LEN (Do dai Payload)
    TYPE LEN_FIFO_TYPE IS ARRAY (0 TO 63) OF STD_LOGIC_VECTOR(15 DOWNTO 0);
    SIGNAL r_len_mem        : LEN_FIFO_TYPE;

    SIGNAL r_side_wr_ptr    : INTEGER RANGE 0 TO 63 := 0;
    SIGNAL r_side_rd_ptr    : INTEGER RANGE 0 TO 63 := 0;

    SIGNAL s_is_config_sync : STD_LOGIC; -- Tin hieu dau ra dong bo
    SIGNAL s_len_sync       : STD_LOGIC_VECTOR(15 DOWNTO 0); -- Do dai dong bo

BEGIN

    ----------------------------------------------------------------------------
    -- 1. KHOI TAO FIFO CHINH (MAIN DATA FIFO)
    ----------------------------------------------------------------------------
    COM_FIFO_TX: COMPONENT FIFO_TX
        PORT MAP(
            clk        => CORE_CLK,
            srst       => CORE_RST,
            din        => DATA_IN_TX,
            wr_en      => WR_EN_FIFO_TX,
            rd_en      => s_rd_en,
            dout       => s_dout,
            full       => FULL_FIFO_TX,
            empty      => s_empty,
            data_count => DATA_COUNT_TX
        );

    -- Gan tin hieu Debug
    DOUT_CHECK <= s_dout;
    READ_CHECK <= s_rd_en;

    ----------------------------------------------------------------------------
    -- 2. LOGIC FIFO PHU (SIDEBAND FIFO)
    -- Dong bo tin hieu IS_CONFIG_PKT
    ----------------------------------------------------------------------------
    SIDEBAND_FIFO_PR: PROCESS(CORE_CLK)
    BEGIN
        IF rising_edge(CORE_CLK) THEN
            IF CORE_RST = '1' THEN
                r_side_wr_ptr    <= 0;
                r_side_rd_ptr    <= 0;
                s_is_config_sync <= '0';
                s_len_sync       <= (OTHERS => '0');

            ELSE
                -- WRITE SIDEBAND: Ghi dong thoi Config Flag va Length
                IF WR_EN_FIFO_TX = '1' THEN
                    r_side_mem(r_side_wr_ptr) <= IS_CONFIG_PKT;
                    r_len_mem(r_side_wr_ptr)  <= DATA_LEN_IN; 
                    
                    -- Tang con tro ghi (Vong tron 0-63)
                    IF r_side_wr_ptr = 63 THEN
                        r_side_wr_ptr <= 0;
                    ELSE
                        r_side_wr_ptr <= r_side_wr_ptr + 1;
                    END IF;
                END IF;
                
                -- DOC: Khi FIFO chinh doc, FIFO phu cung day trang thai tuong ung ra
                IF s_rd_en = '1' THEN
                    s_is_config_sync <= r_side_mem(r_side_rd_ptr);
                    s_len_sync       <= r_len_mem(r_side_rd_ptr); 
                    
                    -- Tang con tro doc (Vong tron 0-63)
                    IF r_side_rd_ptr = 63 THEN
                        r_side_rd_ptr <= 0;
                    ELSE
                        r_side_rd_ptr <= r_side_rd_ptr + 1;
                    END IF;
                END IF;
            END IF;
        END IF;
    END PROCESS;
    
    ----------------------------------------------------------------------------
    -- 3. KHOI TAO MODULE DONG GOI (PACKING INSTANTIATION)
    ----------------------------------------------------------------------------
    ETHERNET_PACKING_INST: COMPONENT ETHERNET_PACKING
        GENERIC MAP ( DATA_WIDTH => 512 )
        PORT MAP(
            CLK_SYS       => CORE_CLK,
            RESET         => CORE_RST,
            
            -- Ket noi FIFO
            EMPTY_FIFO    => s_empty,
            DATA_IN       => s_dout,
            READ_FIFO     => s_rd_en,
            
            -- Ket noi tin hieu dieu khien da dong bo
            IS_CONFIG_PKT => s_is_config_sync, 
            PAYLOAD_LEN   => s_len_sync,
            
            -- Ket noi AXI Stream Output
            M_TREADY      => TX_TREADY,
            M_TVALID      => TX_TVALID,
            M_TDATA       => DATA_OUT_TX,
            M_TKEEP       => TX_TKEEP,
            M_TLAST       => TX_TLAST
        );

END Behavioral;