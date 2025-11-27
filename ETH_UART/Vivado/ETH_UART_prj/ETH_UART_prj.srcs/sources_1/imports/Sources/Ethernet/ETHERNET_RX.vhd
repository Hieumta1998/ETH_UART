------------------------------------------------------------------------------------------------
-- Project : Ethernet interface
-- Module  : ETHERNET_RX
-- [TRIHIEU] FIXED: 2025/11/23
    -- [MOI] THEM DAU RA DEM SO LUONG BYTE (OUT_BYTE_COUNT)
    -- Lay truc tiep tu Parser de dong bo hoa giua DU LIEU va DO DAI
------------------------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL; 

entity ETHERNET_RX is
    GENERIC(
        DATA_WIDTH: NATURAL := 512; -- DO RONG DU LIEU
        ADDR_WIDTH: NATURAL := 3    -- DO RONG DIA CHI
    );
    Port (
        CORE_CLK            : IN STD_LOGIC;
        CORE_RST            : IN STD_LOGIC;
        
        ------------- CONG DU LIEU VAO (DATA PORT-IN) -------------
        DATA_IN_RX          : IN STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
        
        ------------- CONG DU LIEU RA (DATA PORT-OUT) -------------
        DATA_TO_REG         : OUT STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0):= (others => '0'); -- DU LIEU RA
        DATA_VALID          : out STD_LOGIC;                                                 -- TIN HIEU DU LIEU HOP LE
        COUNT_DATA          : OUT STD_LOGIC_VECTOR(ADDR_WIDTH-1 DOWNTO 0);                   -- BO DEM GOI TIN
        
        OUT_BYTE_COUNT      : OUT INTEGER RANGE 0 TO 64; 

        ------------- TIN HIEU DONG HO VA DIEU KHIEN (CLOCK & CONTROL) --
        RX_TVALID           : IN STD_LOGIC;                                  -- TIN HIEU VALID TU AXI STREAM
        RX_TKEEP            : IN STD_LOGIC_VECTOR(DATA_WIDTH/8-1 DOWNTO 0);  -- TIN HIEU KEEP BYTE
        RX_TREADY           : OUT STD_LOGIC := '0';                          -- TIN HIEU SAN SANG NHAN
        RX_TLAST            : IN STD_LOGIC;                                  -- TIN HIEU KET THUC GOI (LAST BEAT)

        BUSY_FROM_CORE      : IN STD_LOGIC;     -- TIN HIEU BAN TU CORE DE DIEU KHIEN LUONG (FLOW CONTROL)
        
        -- TRICH XUAT CONG UDP (UDP PORT EXTRACTION)
        UDP_DEST_PORT       : OUT STD_LOGIC_VECTOR(15 downto 0); -- CONG DICH UDP
        UDP_PORT_VALID      : OUT STD_LOGIC;                     -- TIN HIEU CONG HOP LE

        -- DEBUG
        header_detect       : out std_logic -- PHOI HIEN HEADER
    );
end ETHERNET_RX;

architecture Behavioral of ETHERNET_RX is
    
    -- DA XOA BO CAC TIN HIEU DIEU KHIEN RAM NOI BO KHONG CAN THIET (CLEAN UP)
    
    ------------- KHAI BAO COMPONENT (COMPONENT DECLARATION) -------------------
    COMPONENT PARSER_512BIT IS
        generic(
            DATA_WIDTH      : integer:=512; 
            DES_MAC         : std_logic_vector(47 downto 0):=x"d0d0d0d0d0d0");
        Port (  
            CLK             : IN STD_LOGIC;
            RESET           : IN STD_LOGIC;
            --------- GIAO TIEP SLAVE (SLAVE INTERFACE)
            S_TVALID        : in std_logic;
            S_TDATA         : in std_logic_vector(DATA_WIDTH-1 downto 0);
            S_TKEEP         : in std_logic_vector(DATA_WIDTH/8-1 downto 0);
            S_TLAST         : in std_logic;
            S_TREADY        : out std_logic;

            BUSY_FROM_CORE  : in std_logic; -- TIN HIEU BUSY
            --------------------------------------------
            DATA_VALID      : out std_logic;                                 
            DATA_WRITE      : out std_logic_vector(DATA_WIDTH-1 downto 0);  
            COUNT_DATA      : out std_logic_vector (2 downto 0);
            
            -- (PIPELINE BYTE COUNT)
            P_BYTE_COUNT    : out integer range 0 to 64; 

            -- TRICH XUAT CONG UDP
            UDP_DEST_PORT   : out std_logic_vector(15 downto 0);
            UDP_PORT_VALID  : out std_logic;
            -- DEBUG
            s_header_detect : out std_logic
        );
    END COMPONENT;

begin
    
    ----------- KHOI TAO PARSER (PARSER INSTANTIATION) ---------------------------
    COM_PARSER: COMPONENT PARSER_512BIT 
        GENERIC MAP(
            DATA_WIDTH  => DATA_WIDTH,  
            DES_MAC     => x"D0D0D0D0D0D0" -- [LUU Y] DAM BAO DIA CHI MAC NAY DUNG VOI THIET KE
        ) 
        PORT MAP (
            CLK             => CORE_CLK,
            RESET           => CORE_RST,
            
            -- GIAO TIEP SLAVE
            S_TVALID        => RX_TVALID,
            S_TDATA         => DATA_IN_RX,
            S_TKEEP         => RX_TKEEP,
            S_TLAST         => RX_TLAST,
            S_TREADY        => RX_TREADY,

            BUSY_FROM_CORE  => BUSY_FROM_CORE,  
            ----------------------------------
            DATA_VALID      => DATA_VALID,       -- KICH HOAT GHI
            DATA_WRITE      => DATA_TO_REG,      -- DU LIEU GHI VAO REG
            COUNT_DATA      => COUNT_DATA,
            
            -- [QUAN TRONG] NOI DAY DEM BYTE RA NGOAI
            P_BYTE_COUNT    => OUT_BYTE_COUNT,
            
            -- CONG UDP
            UDP_DEST_PORT   => UDP_DEST_PORT,
            UDP_PORT_VALID  => UDP_PORT_VALID,
            
            s_header_detect => header_detect
        );
        
end architecture;