-- Do Hong Thang
-- 22/04/2025
-- ROM_TEST
-- Tao khoi du lieu day vao Ethernet_RX
--
-- [TRIHIEU] MODIFIED: 2025/11/17 (Final-v4)
-- [TRIHIEU] REASON: Fix VHDL syntax error [VRFC 10-664] (528 vs 1536 bit mismatch).
-- [TRIHIEU] CHANGE 1: Replaced ambiguous (x"0" & x"0") with (others => '0')
-- [TRIHIEU]           to correctly define 512-bit zero vectors for Beat 2 and 3.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use IEEE.STD_LOGIC_TEXTIO.ALL;
use STD.TEXTIO.ALL;

entity BLOCK_ROM is
    generic(
        DATA_WIDTH       : integer := 512    
    );
    port(
        CLK              : in  std_logic;                                       
        RESET            : in  std_logic;
        
        TB_AXI_TVALID    : out std_logic;
        TB_AXI_TDATA     : out std_logic_vector(DATA_WIDTH-1 downto 0);
        TB_AXI_TKEEP     : out std_logic_vector(DATA_WIDTH/8-1 downto 0);
        TB_AXI_TLAST     : out std_logic;
        TB_AXI_TREADY    : in  std_logic
    );
end entity;

architecture behavioral of BLOCK_ROM is
    -- Ethernet frame constants
    constant GAP_FRAMES   : integer := 300; -- Khoang gap giua cac frames
    
    constant DEST_MAC     : std_logic_vector(47 downto 0) := x"d0d0d0d0d0d0"; -- Dest MAC (must match PARSER)
    constant SRC_MAC      : std_logic_vector(47 downto 0) := x"F0F0F0F0F0F0"; -- Source MAC
    constant ETH_TYPE     : std_logic_vector(15 downto 0) := x"0800"; -- IPv4

    -- [TRIHIEU] Rebuilt constants for clarity and correctness.

    -- --- MAC Header (14 bytes / 112 bits) ---
    constant MAC_HEADER : std_logic_vector(111 downto 0) :=
        ETH_TYPE & SRC_MAC & DEST_MAC;

    -- --- IP Header (20 bytes / 160 bits) ---
    constant IP_HEADER_CONST : std_logic_vector(159 downto 0) :=
        x"4500" &      -- Ver, IHL, TOS
        x"003A" &      -- Total Length (dummy)
        x"0001" &      -- ID
        x"0000" &      -- Flags
        x"4011" &      -- TTL=64, Proto=UDP
        x"BADE" &      -- Checksum (dummy)
        x"C0A801F0" &  -- Src IP 192.168.1.240
        x"C0A801F1";   -- Dest IP 192.168.1.241

    -- --- UDP Header (8 bytes / 64 bits) ---
    constant UDP_HEADER_COMMON : std_logic_vector(63 downto 0) :=
        x"FFFE" &      -- Source Port (dummy) [63:48]
        x"0000" &      -- DEST PORT (placeholder) [47:32]
        x"0024" &      -- UDP Length (dummy) [31:16]
        x"0000";       -- UDP Checksum (disabled) [15:0]

    -- --- Config Payload (Bytes 42-63) (22 bytes / 176 bits) ---
    constant CONFIG_PAYLOAD_BEAT1 : std_logic_vector(175 downto 0) :=
        x"55415254" &  -- Magic "UART" (Bytes 42-45)
        x"01" &        -- Command 0x01 (SET) (Byte 46)
        x"00" &        -- Reserved (Byte 47)
        x"0001C200" &  -- Baud 115200 (Bytes 48-51)
        x"00" &        -- Parity 0 (None) (Byte 52)
        x"0A" &        -- Frame 10 (Byte 53)
        x"08" &        -- Depth 8 (Byte 54)
        x"00" &        -- Reserved (Byte 55)
        x"000001B2" &  -- Checksum (dummy) (Bytes 56-59)
        x"00000000";   -- Padding (Bytes 60-63)

    -- --- Data Payload (Bytes 42-63) (22 bytes / 176 bits) ---
    constant DATA_PAYLOAD_BEAT1 : std_logic_vector(175 downto 0) :=
        x"DEAFBEEFDEAFBEEFDEAFBEEFDEAFBEEFDEAFBEEFDEAF"; -- 22 bytes

    -- [TRIHIEU] Packet 1: Config Packet (Port 0xCC)
    -- Assembled LSB-first (MAC, IP, UDP, Payload)
    constant TEM_DATA_CONFIG_BEAT1 : std_logic_vector(511 downto 0) :=
        CONFIG_PAYLOAD_BEAT1 &                -- Payload (176 bits) [511:336]
        UDP_HEADER_COMMON(15 downto 0) &      -- UDP Checksum (16 bits) [335:320]
        UDP_HEADER_COMMON(31 downto 16) &     -- UDP Length (16 bits) [319:304]
        x"00CC" &                             -- UDP Dest Port (16 bits) [303:288]
        UDP_HEADER_COMMON(63 downto 48) &     -- UDP Src Port (16 bits) [287:272]
        IP_HEADER_CONST &                     -- IP Header (160 bits) [271:112]
        MAC_HEADER;                           -- MAC Header (112 bits) [111:0]

    -- [TRIHIEU] Packet 2: Data Packet (Port 0xDD)
    -- Assembled LSB-first (MAC, IP, UDP, Payload)
    constant TEM_DATA_DATA_BEAT1 : std_logic_vector(511 downto 0) :=
        DATA_PAYLOAD_BEAT1 &                  -- Payload (176 bits) [511:336]
        UDP_HEADER_COMMON(15 downto 0) &      -- UDP Checksum (16 bits) [335:320]
        UDP_HEADER_COMMON(31 downto 16) &     -- UDP Length (16 bits) [319:304]
        x"00DD" &                             -- UDP Dest Port (16 bits) [303:288]
        UDP_HEADER_COMMON(63 downto 48) &     -- UDP Src Port (16 bits) [287:272]
        IP_HEADER_CONST &                     -- IP Header (160 bits) [271:112]
        MAC_HEADER;                           -- MAC Header (112 bits) [111:0]

    -- [TRIHIEU] FIX: Create properly sized zero vectors for concatenation
    constant ZERO_BEAT : std_logic_vector(511 downto 0) := (others => '0');
    
    -- Full Packet Constants (1536 bits)
    constant TEM_DATA_CONFIG : std_logic_vector(1535 downto 0) :=
        ZERO_BEAT & -- Beat 3 (512 bits of zeros)
        ZERO_BEAT & -- Beat 2 (512 bits of zeros)
        TEM_DATA_CONFIG_BEAT1;

    constant TEM_DATA_DATA : std_logic_vector(1535 downto 0) :=
        ZERO_BEAT & -- Beat 3 (512 bits of zeros)
        (x"CAFEF00DCAFEF00DCAFEF00DCAFEF00DCAFEF00DCAFEF00DCAFEF00DCAFEF00D" & -- Beat 2
         x"CAFEF00DCAFEF00DCAFEF00DCAFEF00DCAFEF00DCAFEF00DCAFEF00DCAFEF00D") &
        TEM_DATA_DATA_BEAT1;
        
    -- Internal versions of output ports
    signal s_tvalid, s_tvalid_d1          : std_logic := '0';
    signal s_tdata                            : std_logic_vector(DATA_WIDTH-1 downto 0) := (others => '0');
    signal s_tkeep                            : std_logic_vector(DATA_WIDTH/8-1 downto 0) := (others => '1');
    signal s_tlast, s_tlast_d1                : std_logic := '0';
    signal count, count_d1                    : integer range 0 to 2 := 0;
    signal cnt_CLK                            : integer := 0;
    signal creat_data, creat_data_d1          : std_logic := '0';
    signal s_gap_data, s_gap_data_d1          : std_logic := '0';
    signal start_write                        : std_logic := '0';
    
    -- [TRIHIEU] Packet selector
    signal s_packet_selector                : std_logic := '0'; 
    
    type state_type is (IDLE, WRITE_DATA);
    signal state, state_d1                    : state_type:= IDLE;
    signal s_RESET_d1, s_RESET_d2, s_RESET_d3 : std_logic := '1';
    
begin
    -- Connect internal signals to outputs
    TB_AXI_TVALID <= s_tvalid_d1;
    TB_AXI_TDATA  <= s_tdata;
    TB_AXI_TKEEP  <= s_tkeep;
    TB_AXI_TLAST  <= s_tlast;
    
    s_tlast         <= '1' when count_d1 = 2 and s_tvalid_d1 = '1' else '0';
    start_write     <= '1' when state_d1 = IDLE and state = WRITE_DATA else '0';
    s_tvalid        <= '1' when state = WRITE_DATA else '0';
    
    ------------------------------------------------------------------------------
    DELAY_PR: process(CLK)
    begin
        if rising_edge(CLK) then
            s_gap_data_d1  <=     s_gap_data;
            s_tvalid_d1    <=     s_tvalid;
            s_tlast_d1     <=     s_tlast;
            count_d1       <=     count;
            state_d1       <=     state;
            s_RESET_d1     <=     RESET;
            s_RESET_d2     <=     s_RESET_d1;
            s_RESET_d3     <=     s_RESET_d2;
            creat_data_d1  <=     creat_data;
        end if;
    end process; 
    
    ------------------------------------------------------------------------------
    COUNTER_PR: Process (CLK)
    begin
        if rising_edge(CLK) then
            if RESET = '1' then
                count <= 0;
                s_packet_selector <= '0'; -- [TRIHIEU] Reset selector
            elsif state = WRITE_DATA and s_tvalid = '1' then
                if count = 2 then
                    count <= 0;
                    s_packet_selector <= not s_packet_selector; -- [TRIHIEU] Toggle packet
                else
                    count <= count + 1;
                end if;
            end if;
        end if;
    end process;
    
    ------------------------------------------------------------------------------
    TDATA_UPDATE_PR: process(CLK)
    begin
        if rising_edge(CLK) then
            if RESET = '1' then
                s_tdata <= (others => '0');
            elsif state = WRITE_DATA and s_tvalid = '1' then
                if s_packet_selector = '0' then
                    -- Send Config Packet
                    s_tdata <= TEM_DATA_CONFIG((count+1)*512 - 1 downto count*512);
                else
                    -- Send Data Packet
                    s_tdata <= TEM_DATA_DATA((count+1)*512 - 1 downto count*512);
                end if;
            end if;
        end if;
    end process;

    ------------------------------------------------------------------------------
    FSM_DATA_TO_ETH: process(CLK, RESET)
    begin
        if rising_edge(CLK) then
            if RESET = '1' then
                state <= IDLE;
            else
                case state is
                    when IDLE =>
                        if (s_gap_data_d1 = '0' and s_gap_data = '1') or (creat_data_d1 = '0' and creat_data = '1') then
                            state <= WRITE_DATA;
                        end if;
                    when WRITE_DATA =>
                        if count = 2 and s_tvalid = '1' then -- [TRIHIEU] Wait for last beat
                            state <= IDLE;
                        end if;
                    when others =>
                        state <= IDLE;
                end case;
            end if;
        end if;
    end process;

    ------------------------------------------------------------------------------
    GAP_FRAMES_PR: process(CLK)
    begin
        if rising_edge(CLK) then
            if RESET = '1' or cnt_CLK = GAP_FRAMES-1 then -- [TRIHIEU] Fixed count
                cnt_CLK <= 0;
            else
                cnt_CLK <= cnt_CLK + 1;
            end if;        
        end if;
    end process;
    
    s_gap_data <= '1' when (cnt_CLK = GAP_FRAMES-1) or (s_RESET_d3 = '1' and s_RESET_d2 = '0') else '0' ;
    
end behavioral;