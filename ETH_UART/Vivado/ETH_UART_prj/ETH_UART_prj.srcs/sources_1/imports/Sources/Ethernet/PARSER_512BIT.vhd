------------------------------------------------------------------------------------------------
-- Project : Ethernet interface
-- Module  : PARSER_512BIT
-- [TRIHIEU] FIXED: 2025/11/21
-- [TRIHIEU] ACTION 1: Transparent Mode (Pass Block 1).
-- [TRIHIEU] ACTION 2: SWAP BYTE ORDER to fix Endianness (Target: 00DD).
-- [FIXED] : 2025/11/22 - Added BUSY-based Flow Control
-- [FIX]   : 2025/11/23 - Pipeline TKEEP/ByteCount to fix Hard Clip bug
-- [FIX]   : 2025/11/23 - Added STALL LOGIC (Back-pressure) & Pipeline Byte Count
------------------------------------------------------------------------------------------------
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE IEEE.STD_LOGIC_UNSIGNED.ALL;

entity PARSER_512BIT is
    generic(
        DATA_WIDTH      : integer:=512;
        DES_MAC         : std_logic_vector(47 downto 0):=x"d0d0d0d0d0d0");
    Port (  
        CLK             : IN STD_LOGIC;
        RESET           : IN STD_LOGIC;
        ---------slave interface
        S_TVALID        : in std_logic;
        S_TDATA         : in std_logic_vector(DATA_WIDTH-1 downto 0);
        S_TKEEP         : in std_logic_vector(DATA_WIDTH/8-1 downto 0);
        S_TLAST         : in std_logic;
        S_TREADY        : out std_logic;

        BUSY_FROM_CORE  : in std_logic;     
        --------------------------------------------
        DATA_VALID      : out std_logic;
        DATA_WRITE      : out std_logic_vector(DATA_WIDTH-1 downto 0);
        COUNT_DATA      : out std_logic_vector (2 downto 0);
        
        -- Pipeline Byte Count
        P_BYTE_COUNT    : out integer range 0 to 64; 

        -- UDP Port extraction
        UDP_DEST_PORT   : out std_logic_vector(15 downto 0);
        UDP_PORT_VALID  : out std_logic;
        -- debug
        s_header_detect : out std_logic
    );
end entity PARSER_512BIT;

architecture behavioural of PARSER_512BIT is 

    function count_ones(data_in : std_logic_vector) return integer is
        variable count : integer := 0;
    begin
        for i in data_in'range loop
            if data_in(i) = '1' then
                count := count + 1;
            end if;
        end loop;
        return count;
    end function count_ones;

    signal s_tdata_reg      : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal s_tkeep_reg      : std_logic_vector(DATA_WIDTH/8-1 downto 0);
    signal s_tvalid_reg     : std_logic := '0';
    signal s_tlast_reg      : std_logic := '0';
    signal pass             : std_logic;
    signal pass_r           : std_logic:='0';
    signal header_detect    : std_logic;
    
    signal valid_l1         : std_logic;
    signal valid_l1_d       : std_logic:='0';

    signal first_block      : std_logic;
    signal first_block_d    : std_logic;
    
    signal last_block       : std_logic;
    signal last_block_d     : std_logic:='0';
    signal last_block_d2    : std_logic:='0';
    signal valid_l2         : std_logic;
    signal valid_l2_d       : std_logic:='0';
    
    signal data_l1          : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal data_l2          : std_logic_vector(DATA_WIDTH-1 downto 0);
    
    signal keep_l1          : integer range 0 to 64 := 0;
    signal keep_l2          : integer range 0 to 64 := 0;

    signal counter          : std_logic_vector(2 downto 0) := (others => '0');
    signal udp_port_reg     : std_logic_vector(15 downto 0) := (others => '0');
    signal udp_port_valid_reg : std_logic := '0';
    
    -- [NEW] Internal Stall Signal
    signal core_busy        : std_logic;

begin
    
    -- Capture BUSY signal
    core_busy <= BUSY_FROM_CORE;
    
    -- TREADY logic: Only ready if Core is NOT busy
    -- This stops AXI Interconnect from sending more data
    S_TREADY <= NOT core_busy;

    -- INPUT REGISTER STAGE
    -- [STALL ADDED]: Only update if NOT BUSY
    INPUT_REG_PR: process(CLK)
    begin
        if rising_edge(CLK) then
            if RESET = '1' then
                s_tvalid_reg <= '0';
                s_tlast_reg  <= '0';
                s_tdata_reg  <= (others => '0');
                s_tkeep_reg  <= (others => '0');
            elsif core_busy = '0' then -- STALL CONDITION
                s_tvalid_reg <= S_TVALID;
                if (S_TVALID = '1') then
                    s_tdata_reg <= S_TDATA;
                    s_tkeep_reg <= S_TKEEP;
                    s_tlast_reg <= S_TLAST;
                else
                    s_tlast_reg <= '0';
                end if;
            end if;
        end if;
    end process;

    s_header_detect <= header_detect;
    UDP_DEST_PORT   <= udp_port_reg;
    UDP_PORT_VALID  <= udp_port_valid_reg;
    
    header_detect   <= '1' when s_tdata_reg(47 downto 0)=DES_MAC else '0';
    pass            <= (s_tvalid_reg and header_detect ) or (not (last_block_d) and pass_r);
    valid_l1        <= pass and s_tvalid_reg;
    last_block      <= s_tvalid_reg and s_tlast_reg;
    first_block     <= header_detect when (pass and pass_r) ='0' else '0';
    COUNT_DATA      <= counter;
    
    counter_data_pr: process(CLK)
    begin
        if rising_edge(CLK) then
            if RESET='1' or last_block_d2 = '1' then
                counter <= (others => '0');
            elsif valid_l2_d = '1' and core_busy = '0' then -- Count only when moving
                counter <= counter + 1;
            end if;
        end if;
    end process;
    
    -- Control Signals Pipeline
    condition_signal_reg_pr: process(CLK)
    begin
        if rising_edge(CLK) then
            if RESET='1' then
                pass_r          <= '0';
                last_block_d    <= '0';
                last_block_d2   <= '0';
                valid_l1_d      <= '0';
                first_block_d   <= '0';
                valid_l2_d      <= '0';
            elsif core_busy = '0' then -- STALL CONDITION
                pass_r          <= pass;
                last_block_d    <= last_block;
                last_block_d2   <= last_block_d;
                valid_l1_d      <= valid_l1;
                first_block_d   <= first_block;
                valid_l2_d      <= valid_l2;
            end if;
        end if;
    end process;

    -- LAYER 1 PIPELINE (DATA + LENGTH)
    register_layer1_pr: process(CLK)
    begin
        if rising_edge(CLK) then
            if RESET = '1' then
                data_l1 <= (others =>'0');
                keep_l1 <= 0;
            elsif (valid_l1 = '1' and core_busy = '0') then -- STALL CONDITION
                data_l1 <= s_tdata_reg;
                keep_l1 <= count_ones(s_tkeep_reg);
            end if;
        end if;
    end process;

    valid_l2 <= valid_l1_d;

    -- LAYER 2 PIPELINE (DATA + LENGTH)
    register_layer2_pr: process(CLK)
    begin
        if rising_edge(CLK) then
            if RESET = '1' then
                data_l2 <= (others =>'0');
                keep_l2 <= 0;
            elsif (valid_l2 = '1' and core_busy = '0') then -- STALL CONDITION
                data_l2 <= data_l1;
                keep_l2 <= keep_l1;
            end if;
        end if;
    end process;

    UDP_PORT_EXTRACT_PR: process(CLK)
    begin
        if rising_edge(CLK) then
            if RESET = '1' then
                udp_port_reg <= (others => '0');
                udp_port_valid_reg <= '0';
            elsif first_block = '1' and valid_l1 = '1' and core_busy = '0' then
                udp_port_reg       <= s_tdata_reg(295 downto 288) & s_tdata_reg(303 downto 296);
                udp_port_valid_reg <= '1';
            end if;
        end if;
    end process;
    
    DATA_VALID   <= valid_l2_d;
    DATA_WRITE   <= data_l2;
    P_BYTE_COUNT <= keep_l2; 
    
end behavioural;