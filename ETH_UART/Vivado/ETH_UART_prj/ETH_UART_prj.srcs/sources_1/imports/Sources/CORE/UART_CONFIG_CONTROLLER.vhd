---------------------------------------------------------------------------
-- Author: Le Tri Hieu
-- Module: UART_CONFIG_CONTROLLER
-- Project: Artix-7 XC7A35T board demo
-- Begin Date: 2025/11/20
-- Update: 2025/11/23 - [FIXED] Reset Logic, Header & Endianness
-- Purpose: Bo dieu khien cau hinh UART dong qua Ethernet
--          (Dynamic UART Configuration Controller via Ethernet)
-- 1. Fix Header Construction (Ethernet/IP/UDP wrapping)
-- 2. Fix Endianness (Reading Big Endian packets correctly)
-- 3. Fix RESET Logic (Force writing default values)
---------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity UART_CONFIG_CONTROLLER is
    generic (
        D_WIDTH_ETH : integer := 512
    );
    port (
        CLK                 : in  std_logic;
        RESET               : in  std_logic;
        
        -- Ethernet command interface (from ETHERNET_SUB_SYSTEM)
        CMD_DATA            : in  std_logic_vector(D_WIDTH_ETH - 1 downto 0);
        CMD_VALID           : in  std_logic;
        CMD_PROCESSED       : out std_logic;
        
        -- Configuration outputs (to UART_CONFIG_REGISTERS)
        CFG_WR_EN           : out std_logic;
        CFG_BAUD_RATE       : out integer range 1200 to 921600;
        CFG_PARITY_MODE     : out integer range 0 to 2;
        CFG_FRAME_BITS      : out integer range 9 to 12;
        CFG_DEPTH           : out integer range 7 to 9;
        
        -- Current configuration read-back (from UART_CONFIG_REGISTERS)
        CURRENT_BAUD_RATE   : in integer range 1200 to 921600;
        CURRENT_PARITY_MODE : in integer range 0 to 2;
        CURRENT_FRAME_BITS  : in integer range 9 to 12;
        CURRENT_DEPTH       : in integer range 7 to 9;
        
        -- Status feedback (for response packets) - Full 16-byte response
        STATUS_DATA         : out std_logic_vector(511 downto 0);  -- full packet
        STATUS_VALID        : out std_logic
    );
end entity;
--------------------------------------------------------------------------------

architecture RTL of UART_CONFIG_CONTROLLER is
    -- Command packet structure (based on UART_CONFIG_ANALYSIS.md)
    -- Byte 0-3:   Magic header (0x55415254 = "UART")
    -- Byte 4:     Command type (0x01=SET_CONFIG, 0x02=GET_CONFIG, 0x03=RESET)
    -- Byte 5:     Reserved
    -- Byte 6-9:   Baud rate (32-bit, big-endian)
    -- Byte 10:    Parity mode (0=None, 1=Odd, 2=Even)
    -- Byte 11:    Frame bits (9, 10, 11, or 12)
    -- Byte 12:    Depth (7, 8, or 9)
    -- Byte 13:    Reserved
    -- Byte 14-17: Checksum (CRC32 or simple sum)
    
    constant MAGIC_HEADER   : std_logic_vector(31 downto 0) := x"55415254"; -- "UART"
    constant CMD_SET_CONFIG : std_logic_vector(7 downto 0)  := x"01";
    constant CMD_GET_CONFIG : std_logic_vector(7 downto 0)  := x"02";
    constant CMD_RESET_CFG  : std_logic_vector(7 downto 0)  := x"03";

    -- DEFAULTS FOR RESET
    constant DEF_BAUD       : integer := 115200;
    constant DEF_PARITY     : integer := 0;  -- None
    constant DEF_FRAME      : integer := 10; -- 8N1 (1 Start + 8 Data + 1 Stop)
    constant DEF_DEPTH      : integer := 8;
    
    -- State machine
    type state_type is (IDLE, CHECK_MAGIC, VALIDATE_MAGIC, PARSE_CMD, VALIDATE, WRITE_CFG, SEND_STATUS);
    signal state : state_type := IDLE;
    
    -- Internal signals
    signal magic_header_rx  : std_logic_vector(31 downto 0);
    signal cmd_type_rx      : std_logic_vector(7 downto 0);
    signal baud_rate_rx     : integer range 0 to 16777215;  -- 24-bit for parsing
    signal parity_mode_rx   : integer range 0 to 255;
    signal frame_bits_rx    : integer range 0 to 255;
    signal depth_rx         : integer range 0 to 255;
    signal checksum_rx      : std_logic_vector(31 downto 0);
    
    signal config_valid     : std_logic;
    signal status_code      : std_logic_vector(7 downto 0);

    -- Storage for the incoming header (to swap and send back)
    -- signal latched_header   : std_logic_vector(335 downto 0); -- First 42 bytes

    -- Bien trung gian de xu ly vector Baudrate
    SIGNAL v_baud_vector    : STD_LOGIC_VECTOR(31 DOWNTO 0);
    
    -- Status codes
    constant STATUS_OK          : std_logic_vector(7 downto 0) := x"00";
    constant STATUS_BAD_MAGIC   : std_logic_vector(7 downto 0) := x"01";
    constant STATUS_BAD_CMD     : std_logic_vector(7 downto 0) := x"02";
    constant STATUS_BAD_PARAM   : std_logic_vector(7 downto 0) := x"03";
    constant STATUS_CHECKSUM_ERR: std_logic_vector(7 downto 0) := x"04";
    
begin
    -- Main state machine
    process(CLK, RESET)
        -- [FIX] Dung VARIABLE thay vi SIGNAL de cap nhat tuc thi
        VARIABLE v_baud_vec_var : STD_LOGIC_VECTOR(31 DOWNTO 0);
    begin
        if RESET = '1' then
            state          <= IDLE;
            CFG_WR_EN      <= '0';
            CMD_PROCESSED  <= '0';
            STATUS_VALID   <= '0';
            config_valid   <= '0';
            status_code    <= STATUS_OK;
            -- latched_header <= (others => '0');
            
        elsif rising_edge(CLK) then
            -- Default assignments
            CFG_WR_EN      <= '0';
            CMD_PROCESSED  <= '0';
            STATUS_VALID   <= '0';
            
            case state is
                when IDLE =>
                    if CMD_VALID = '1' then
                        -- Capture the first 42 bytes (Header) to reuse
                        -- latched_header <= CMD_DATA(335 downto 0);
                        state <= CHECK_MAGIC;
                    end if;
                
                when CHECK_MAGIC =>
                    -- [FIX] Reconstruct 32-bit Magic Word from Little Endian Stream
                    -- Ethernet Header + IP + UDP = 42 Bytes.
                    -- Payload Byte 0 starts at index 42.
                    -- AXI Stream: Byte 42 is at [343:336]

                    -- Byte 0 (0x55) -> MSB of Magic Word
                    magic_header_rx(31 downto 24) <= CMD_DATA(343 downto 336);
                    -- Byte 1 (0x41)
                    magic_header_rx(23 downto 16) <= CMD_DATA(351 downto 344);
                    -- Byte 2 (0x52)
                    magic_header_rx(15 downto 8)  <= CMD_DATA(359 downto 352);
                    -- Byte 3 (0x54) -> LSB of Magic Word
                    magic_header_rx(7 downto 0)   <= CMD_DATA(367 downto 360);
                    
                    state <= VALIDATE_MAGIC;
                
                when VALIDATE_MAGIC =>
                    -- Bug Fix #2: Now compare the stored magic_header_rx value
                    -- This avoids the timing race where we assigned and compared in same state
                    if magic_header_rx = MAGIC_HEADER then
                        state <= PARSE_CMD;
                    else
                        -- Not a config packet - ignore silently (don't send response)
                        status_code <= STATUS_BAD_MAGIC;
                        state <= IDLE;  -- Go back to IDLE instead of SEND_STATUS
                    end if;
                
                when PARSE_CMD =>
                    -- [FIX] Correct Slicing for Command Packet
                    
                    -- Byte 4: Command Type (Offset 46 -> [375:368])
                    cmd_type_rx <= CMD_DATA(375 downto 368);
                    
                    -- Bytes 6-9: Baud Rate (Big Endian in Packet)
                    -- Reconstruct Integer manually to avoid Endianness confusion
                    -- Byte 6 (MSB) -> Offset 48 -> [391:384]
                    -- Byte 9 (LSB) -> Offset 51 -> [415:408]
                    baud_rate_rx <= to_integer(unsigned(CMD_DATA(391 downto 384))) * 16777216 +
                                    to_integer(unsigned(CMD_DATA(399 downto 392))) * 65536 +
                                    to_integer(unsigned(CMD_DATA(407 downto 400))) * 256 +
                                    to_integer(unsigned(CMD_DATA(415 downto 408)));
                    
                    -- Byte 10: Parity -> Offset 52 -> [423:416]
                    parity_mode_rx <= to_integer(unsigned(CMD_DATA(423 downto 416)));
                    
                    -- Byte 11: Frame Bits -> Offset 53 -> [431:424]
                    frame_bits_rx  <= to_integer(unsigned(CMD_DATA(431 downto 424)));
                    
                    -- Byte 12: Depth -> Offset 54 -> [439:432]
                    depth_rx       <= to_integer(unsigned(CMD_DATA(439 downto 432)));
                    
                    state <= VALIDATE;
                    
                when VALIDATE =>
                    config_valid <= '0';
                    
                    -- CASE 1: RESET CONFIG (FIXED LOGIC)
                    if cmd_type_rx = CMD_RESET_CFG then
                        -- Force default values
                        baud_rate_rx   <= DEF_BAUD;
                        parity_mode_rx <= DEF_PARITY;
                        frame_bits_rx  <= DEF_FRAME;
                        depth_rx       <= DEF_DEPTH;
                        
                        -- Set flags to enable write
                        config_valid   <= '1'; 
                        status_code    <= STATUS_OK;
                        state          <= WRITE_CFG; -- GO TO WRITE!
                        
                    -- CASE 2: SET CONFIG
                    elsif cmd_type_rx = CMD_SET_CONFIG then
                        if (baud_rate_rx < 1200 or baud_rate_rx > 921600) or
                           (parity_mode_rx > 2) or
                           (frame_bits_rx < 9 or frame_bits_rx > 12) or
                           (depth_rx < 7 or depth_rx > 9) then
                            status_code <= STATUS_BAD_PARAM;
                            state       <= SEND_STATUS;
                        else
                            config_valid <= '1';
                            status_code <= STATUS_OK;
                            state <= WRITE_CFG; -- GO TO WRITE!
                        end if;
                        
                    -- CASE 3: GET CONFIG or INVALID
                    elsif cmd_type_rx = CMD_GET_CONFIG then
                        status_code <= STATUS_OK;
                        state       <= SEND_STATUS; -- Just read back
                    else 
                        status_code <= STATUS_BAD_CMD;
                        state       <= SEND_STATUS;
                    end if;
                
                when WRITE_CFG =>
                    -- This state applies values to Output Ports + Asserts WR_EN
                    if config_valid = '1' then
                        CFG_BAUD_RATE   <= baud_rate_rx;
                        CFG_PARITY_MODE <= parity_mode_rx;
                        CFG_FRAME_BITS  <= frame_bits_rx;
                        CFG_DEPTH       <= depth_rx;
                        CFG_WR_EN       <= '1'; -- Trigger Register Update
                    end if;
                    state <= SEND_STATUS;
                
                when SEND_STATUS =>
                    -- Build 16-byte response packet
                    -- Response format:
                    -- Bytes 0-3:   Magic header 0x55415254 ("UART")
                    -- Byte 4:      Original command type
                    -- Byte 5:      Status code
                    -- Bytes 6-9:   Current baud rate (big-endian)
                    -- Byte 10:     Current parity mode
                    -- Byte 11:     Current frame bits
                    -- Byte 12:     Current depth
                    -- Bytes 13-15: Reserved (0x000000)
                    
                    -- CONSTRUCT FULL RESPONSE PACKET (HEADER + PAYLOAD)
                    STATUS_DATA <= (others => '0'); -- Xoa sach Header cu
                    
--                    [TRIHEU] - FIX ->> Chuyen phan hoi chi con du lieu tho 16 byte
--                    -- 1. ETHERNET HEADER Swap
--                    STATUS_DATA(47 downto 0)   <= latched_header(95 downto 48); -- Dst = Old Src
--                    STATUS_DATA(95 downto 48)  <= latched_header(47 downto 0);  -- Src = Old Dst
--                    STATUS_DATA(111 downto 96) <= latched_header(111 downto 96); -- Type

--                    -- 2. IP HEADER Swap
--                    STATUS_DATA(207 downto 112) <= latched_header(207 downto 112); -- Common IP fields
--                    STATUS_DATA(223 downto 208) <= latched_header(223 downto 208); -- Checksum (valid for swap)
--                    STATUS_DATA(271 downto 240) <= latched_header(239 downto 208); -- Dst IP = Old Src
--                    STATUS_DATA(239 downto 208) <= latched_header(271 downto 240); -- Src IP = Old Dst

--                    -- 3. UDP HEADER Swap & Zero Checksum
--                    STATUS_DATA(287 downto 272) <= latched_header(287 downto 272); -- Dst Port
--                    STATUS_DATA(303 downto 288) <= latched_header(303 downto 288); -- Src Port
--                    STATUS_DATA(319 downto 304) <= latched_header(319 downto 304); -- Length
--                    STATUS_DATA(335 downto 320) <= x"0000"; -- Disable Checksum

--                    -- 4. PAYLOAD (Config Status)
--                    STATUS_DATA(367 downto 336) <= MAGIC_HEADER;
--                    STATUS_DATA(375 downto 368) <= cmd_type_rx;
--                    STATUS_DATA(383 downto 376) <= status_code;
                    
--                    -- Response Data: 
--                    -- If we just wrote (SET or RESET), report what we wrote (baud_rate_rx).
--                    -- If we are reading (GET), report what is current (CURRENT_BAUD_RATE).
--                    if config_valid = '1' then
--                        STATUS_DATA(415 downto 384) <= std_logic_vector(to_unsigned(baud_rate_rx, 32));
--                        STATUS_DATA(423 downto 416) <= std_logic_vector(to_unsigned(parity_mode_rx, 8));
--                        STATUS_DATA(431 downto 424) <= std_logic_vector(to_unsigned(frame_bits_rx, 8));
--                        STATUS_DATA(439 downto 432) <= std_logic_vector(to_unsigned(depth_rx, 8));
--                    else
--                        STATUS_DATA(415 downto 384) <= std_logic_vector(to_unsigned(CURRENT_BAUD_RATE, 32));
--                        STATUS_DATA(423 downto 416) <= std_logic_vector(to_unsigned(CURRENT_PARITY_MODE, 8));
--                        STATUS_DATA(431 downto 424) <= std_logic_vector(to_unsigned(CURRENT_FRAME_BITS, 8));
--                        STATUS_DATA(439 downto 432) <= std_logic_vector(to_unsigned(CURRENT_DEPTH, 8));
--                    end if;
                    
--                    STATUS_DATA(23 downto 0)    <= x"000000"; -- Padding

                    -- CHI TAO RAW DATA (16 BYTES)
                    -- Byte 0-3: Magic
                    -- STATUS_DATA(31 DOWNTO 0)   <= MAGIC_HEADER;
                    STATUS_DATA(7 DOWNTO 0)   <= x"55"; -- U
                    STATUS_DATA(15 DOWNTO 8)  <= x"41"; -- A
                    STATUS_DATA(23 DOWNTO 16) <= x"52"; -- R
                    STATUS_DATA(31 DOWNTO 24) <= x"54"; -- T
                    
                    -- Byte 4: Cmd
                    STATUS_DATA(39 DOWNTO 32)  <= cmd_type_rx;
                    -- Byte 5: Status
                    STATUS_DATA(47 DOWNTO 40)  <= status_code;

                    -- [TRIHIEU]: FIX BAUDRATE
                    -- -- Bytes 6-12: Params
                    -- IF config_valid = '1' THEN
                    --     STATUS_DATA(79 DOWNTO 48) <= std_logic_vector(to_unsigned(baud_rate_rx, 32));
                    --     STATUS_DATA(87 DOWNTO 80) <= std_logic_vector(to_unsigned(parity_mode_rx, 8));
                    --     STATUS_DATA(95 DOWNTO 88) <= std_logic_vector(to_unsigned(frame_bits_rx, 8));
                    --     STATUS_DATA(103 DOWNTO 96)<= std_logic_vector(to_unsigned(depth_rx, 8));
                    -- ELSE
                    --     STATUS_DATA(79 DOWNTO 48) <= std_logic_vector(to_unsigned(CURRENT_BAUD_RATE, 32));
                    --     STATUS_DATA(87 DOWNTO 80) <= std_logic_vector(to_unsigned(CURRENT_PARITY_MODE, 8));
                    --     STATUS_DATA(95 DOWNTO 88) <= std_logic_vector(to_unsigned(CURRENT_FRAME_BITS, 8));
                    --     STATUS_DATA(103 DOWNTO 96)<= std_logic_vector(to_unsigned(CURRENT_DEPTH, 8));
                    -- END IF;

                    -- Baud Rate (4 Bytes) - Dao byte de PC doc dung Big Endian Int
                    -- IF config_valid = '1' THEN
                    --     v_baud_vector <= std_logic_vector(to_unsigned(baud_rate_rx, 32));
                    -- ELSE
                    --     v_baud_vector <= std_logic_vector(to_unsigned(CURRENT_BAUD_RATE, 32));
                    -- END IF;
                    IF config_valid = '1' THEN
                        v_baud_vec_var := std_logic_vector(to_unsigned(baud_rate_rx, 32));
                    ELSE
                        v_baud_vec_var := std_logic_vector(to_unsigned(CURRENT_BAUD_RATE, 32));
                    END IF;
                     
                    -- Dao byte (Big Endian cho PC doc)
                    -- STATUS_DATA(55 DOWNTO 48) <= v_baud_vector(31 DOWNTO 24); -- MSB
                    -- STATUS_DATA(63 DOWNTO 56) <= v_baud_vector(23 DOWNTO 16);
                    -- STATUS_DATA(71 DOWNTO 64) <= v_baud_vector(15 DOWNTO 8);
                    -- STATUS_DATA(79 DOWNTO 72) <= v_baud_vector(7 DOWNTO 0);   -- LSB
                    STATUS_DATA(55 DOWNTO 48) <= v_baud_vec_var(31 DOWNTO 24); -- MSB
                    STATUS_DATA(63 DOWNTO 56) <= v_baud_vec_var(23 DOWNTO 16);
                    STATUS_DATA(71 DOWNTO 64) <= v_baud_vec_var(15 DOWNTO 8);
                    STATUS_DATA(79 DOWNTO 72) <= v_baud_vec_var(7 DOWNTO 0);   -- LSB
                    

                    -- Other Params
                    IF config_valid = '1' THEN
                        STATUS_DATA(87 DOWNTO 80) <= std_logic_vector(to_unsigned(parity_mode_rx, 8));
                        STATUS_DATA(95 DOWNTO 88) <= std_logic_vector(to_unsigned(frame_bits_rx, 8));
                        STATUS_DATA(103 DOWNTO 96)<= std_logic_vector(to_unsigned(depth_rx, 8));
                    ELSE
                        STATUS_DATA(87 DOWNTO 80) <= std_logic_vector(to_unsigned(CURRENT_PARITY_MODE, 8));
                        STATUS_DATA(95 DOWNTO 88) <= std_logic_vector(to_unsigned(CURRENT_FRAME_BITS, 8));
                        STATUS_DATA(103 DOWNTO 96)<= std_logic_vector(to_unsigned(CURRENT_DEPTH, 8));
                    END IF;
                    
                    -- Byte 13-15: Reserved (Da duoc gan 0 o tren)
                    
                    STATUS_VALID  <= '1';
                    CMD_PROCESSED <= '1';
                    state <= IDLE;
                
                when others =>
                    state <= IDLE;
            end case;
        end if;
    end process;
    
end architecture;
