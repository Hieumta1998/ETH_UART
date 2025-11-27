--------------------------------------------------------------------------------
-- Module     : ETHERNET_PACKING
-- Project    : FPGA ETH-UART
-- Author     : TRIHIEU 
-- Date       : 24/11/2025
-- Description: KHOI DONG GOI FRAME ETHERNET (MAC + IP + UDP)
--
--              1. CHUC NANG:
--                 - Nhan du lieu 512-bit (64 Byte) tu FIFO.
--                 - Dong goi them Header MAC, IP, UDP.
--                 - Xuat ra chuan AXI Stream 512-bit.
--
--              2. CHE DO HOAT DONG:
--                 - Giao thuc: IPv4 / UDP.
--                 - Config Packet: Gui 1 Beat (Header + 16 Byte Data).
--                 - Data Packet: Gui 2 Beat (Header + 64 Byte Data chia lam 2).
--
--              3. CO CHE HEADER DONG:
--                 - Tu dong chon Source Port (0xCC00 / 0xDD00).
--                 - Tu dong chon IP/UDP Length va Checksum tuong ung.
--
--              4. ENDIANNESS:
--                 - Cac hang so Header duoc khai bao dao byte (Little Endian)
--                   de khi truyen ra day se dung thu tu Big Endian.

--              [UPGRADE]:
--              1. HARDWARE TRIMMING: Cat goi tin chinh xac theo do dai Payload.
--              2. DYNAMIC CHECKSUM: Tu dong tinh IP Checksum khi do dai thay doi.
--              3. SMART BEAT: Tu dong chon che do 1 Beat (Goi ngan) hoac 2 Beat (Goi dai).
--------------------------------------------------------------------------------
LIBRARY IEEE;
USE     IEEE.STD_LOGIC_1164.ALL;
USE     IEEE.NUMERIC_STD.ALL;

ENTITY ETHERNET_PACKING IS
    GENERIC (
        DATA_WIDTH      : INTEGER := 512  -- Do rong Bus du lieu (64 Byte)
    );
    PORT(
        -- TIN HIEU CLOCK VA RESET
        CLK_SYS         : IN  STD_LOGIC;
        RESET           : IN  STD_LOGIC;
        
        -- GIAO TIEP VOI FIFO (FIFO INTERFACE)
        EMPTY_FIFO      : IN  STD_LOGIC;
        DATA_IN         : IN  STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
        READ_FIFO       : OUT STD_LOGIC;
        
        -- TIN HIEU DIEU KHIEN (SIDEBAND SIGNAL)
        -- '1': Config Packet (Port 204/0xCC)
        -- '0': Data Packet   (Port 221/0xDD)
        IS_CONFIG_PKT   : IN  STD_LOGIC; 
        PAYLOAD_LEN     : IN  STD_LOGIC_VECTOR(15 DOWNTO 0); -- Do dai Payload     

        -- GIAO TIEP AXI STREAM (OUTPUT TO MAC)
        M_TREADY        : IN  STD_LOGIC; 
        M_TVALID        : OUT STD_LOGIC;
        M_TDATA         : OUT STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
        M_TKEEP         : OUT STD_LOGIC_VECTOR(DATA_WIDTH/8-1 DOWNTO 0);
        M_TLAST         : OUT STD_LOGIC
    );
END ENTITY;

--------------------------------------------------------------------------------
ARCHITECTURE Behavioral OF ETHERNET_PACKING IS

    ----------------------------------------------------------------------------
    -- 1. DINH NGHIA HEADER (HEADER CONSTANTS)
    -- Luu y: Cac gia tri Hex duoc dao Byte (Swap) de phu hop AXI Stream.
    -- VD: 0x0800 (IPv4) -> Viet la x"0008"
    ----------------------------------------------------------------------------
    
    ----------------------------------------------------------------------------
    -- A. ETHERNET HEADER (14 BYTES)
    ----------------------------------------------------------------------------
    -- Dest MAC: FF-FF-FF-FF-FF-FF (Broadcast)
    CONSTANT MAC_DES    : STD_LOGIC_VECTOR(47 DOWNTO 0) := x"FFFFFFFFFFFF";

    -- Source MAC: D0-D0-D0-D0-D0-D0 (FPGA)
    CONSTANT MAC_SRC    : STD_LOGIC_VECTOR(47 DOWNTO 0) := x"D0D0D0D0D0D0";

    -- EtherType: IPv4 (0x0800) -> Swapped x"0008"
    CONSTANT IPV4_TYPE  : STD_LOGIC_VECTOR(15 DOWNTO 0) := x"0008";
    
    CONSTANT ETH_HEADER : STD_LOGIC_VECTOR(111 DOWNTO 0) := IPV4_TYPE & MAC_SRC & MAC_DES;

    ----------------------------------------------------------------------------
    -- B. IP HEADER (20 BYTES)
    ----------------------------------------------------------------------------
    -- Version(4) + IHL(5) + TOS(00): 45 00 -> Swapped x"0045"
    CONSTANT IP_VER     : STD_LOGIC_VECTOR(15 DOWNTO 0) := x"0045";
    
    -- Total Len: 20(IP) + 8(UDP) + 64(Data) = 92 Bytes (0x005C) -> Swapped x"5C00"
    -- CONSTANT IP_LEN     : STD_LOGIC_VECTOR(15 DOWNTO 0) := x"5C00"; 
    
    CONSTANT IP_ID      : STD_LOGIC_VECTOR(31 DOWNTO 0) := x"00000000";

    -- TTL(64) + Proto(17 UDP): 40 11 -> Swapped x"1140"
    CONSTANT IP_TTL     : STD_LOGIC_VECTOR(15 DOWNTO 0) := x"1140";
    
    -- IP Source: 192.168.1.10 (C0 A8 01 0A) -> Swapped x"0A01A8C0"
    CONSTANT IP_SRC     : STD_LOGIC_VECTOR(31 DOWNTO 0) := x"0A01A8C0";

    -- IP Dest: Broadcast (FF FF FF FF)
    CONSTANT IP_DST     : STD_LOGIC_VECTOR(31 DOWNTO 0) := x"FFFFFFFF";
    
    -- IP Checksum: Tinh toan truoc cho Length=92
    -- Gia tri: 0x7E82 -> Swapped x"827E"
    -- CONSTANT IP_SUM     : STD_LOGIC_VECTOR(15 DOWNTO 0) := x"827E";

    -- CONSTANT IP_HEADER  : STD_LOGIC_VECTOR(159 DOWNTO 0) := 
    --     IP_DST & IP_SRC & IP_SUM & IP_TTL & IP_ID & IP_LEN & IP_VER;

    ----------------------------------------------------------------------------
    -- C. UDP HEADER (8 BYTES)
    ----------------------------------------------------------------------------
    -- UDP Len: 8(Header) + 64(Data) = 72 Bytes (0x0048) -> Swapped x"4800"
    -- CONSTANT UDP_LEN    : STD_LOGIC_VECTOR(15 DOWNTO 0) := x"4800";

    CONSTANT UDP_SUM    : STD_LOGIC_VECTOR(15 DOWNTO 0) := x"0000"; -- Checksum Disabled
    CONSTANT PORT_DST   : STD_LOGIC_VECTOR(15 DOWNTO 0) := x"FFFF"; -- Dst Port: 65535 (FF FF)

    ----------------------------------------------------------------------------
    -- CAC CONG UDP (SWAPPED)
    ----------------------------------------------------------------------------
    -- Port 221 (00 DD) -> x"DD00" (DATA)
    CONSTANT PORT_DATA  : STD_LOGIC_VECTOR(15 DOWNTO 0) := x"DD00";

    -- Port 204 (00 CC) -> x"CC00" (CONFIG)
    CONSTANT PORT_CFG   : STD_LOGIC_VECTOR(15 DOWNTO 0) := x"CC00";
    
    

    ----------------------------------------------------------------------------
    -- 2. CAU HINH DONG CHO TUNG LOAI GOI (SPECIFIC HEADERS)
    ----------------------------------------------------------------------------
    
    -- [DATA MODE]: Payload 64 Byte -> Tong IP = 92 Bytes
    -- CONSTANT IP_LEN_DAT  : STD_LOGIC_VECTOR(15 DOWNTO 0) := x"5C00"; -- 92 (Swapped)
    -- CONSTANT IP_SUM_DAT  : STD_LOGIC_VECTOR(15 DOWNTO 0) := x"827E"; -- Checksum cho 92
    -- CONSTANT UDP_LEN_DAT : STD_LOGIC_VECTOR(15 DOWNTO 0) := x"4800"; -- 72 (64+8)

    -- [CONFIG MODE]: Payload 16 Byte -> Tong IP = 44 Bytes
    -- CONSTANT IP_LEN_CFG  : STD_LOGIC_VECTOR(15 DOWNTO 0) := x"2C00"; -- 44 (Swapped)
    -- CONSTANT IP_SUM_CFG  : STD_LOGIC_VECTOR(15 DOWNTO 0) := x"B47A"; -- Checksum cho 44
    -- CONSTANT UDP_LEN_CFG : STD_LOGIC_VECTOR(15 DOWNTO 0) := x"1800"; -- 24 (16+8)

    ----------------------------------------------------------------------------
    -- 3. MAY TRANG THAI & TIN HIEU NOI BO
    -- IDLE       : Cho tin hieu tu FIFO
    -- WAIT_FIFO  : Cho FIFO day du lieu ra (Latency)
    -- LATCH_DATA : Chot du lieu va cau hinh Header
    -- SEND_BEAT_1: Gui Header + Phan dau Payload
    -- SEND_BEAT_2: Gui phan con lai Payload (Chi Data)
    ----------------------------------------------------------------------------
    TYPE STATE_TYPE IS (IDLE, WAIT_FIFO, LATCH_DATA, SEND_BEAT_1, SEND_BEAT_2);
    SIGNAL state            : STATE_TYPE := IDLE;
    
    -- Buffer luu tru du lieu doc tu FIFO (512-bit)
    SIGNAL r_payload_buffer : STD_LOGIC_VECTOR(511 DOWNTO 0);
    
    -- Cac thanh ghi Header Dong
    SIGNAL s_udp_src_port   : STD_LOGIC_VECTOR(15 DOWNTO 0);
    SIGNAL s_ip_len         : STD_LOGIC_VECTOR(15 DOWNTO 0);
    SIGNAL s_ip_sum         : STD_LOGIC_VECTOR(15 DOWNTO 0);
    SIGNAL s_udp_len        : STD_LOGIC_VECTOR(15 DOWNTO 0);

    -- Header IP Hoan chinh
    SIGNAL s_ip_header      : STD_LOGIC_VECTOR(159 DOWNTO 0);
    
    -- Control Signals
    SIGNAL s_is_short_pkt   : BOOLEAN; -- TRUE neu goi tin <= 22 byte (1 Beat)
    SIGNAL s_tkeep_beat1    : STD_LOGIC_VECTOR(63 DOWNTO 0);
    SIGNAL s_tkeep_beat2    : STD_LOGIC_VECTOR(63 DOWNTO 0);

    -- TKEEP MASKs
    -- Full 64 Byte: All 1s
    -- CONSTANT KEEP_FULL   : STD_LOGIC_VECTOR(63 DOWNTO 0) := (others => '1');
    
    -- Config (58 Byte): 58 bit '1' thap nhat
    -- 42 Header + 16 Data = 58 Bytes.
    -- 6 Byte cao nhat (63 downto 58) la '0'.
    -- CONSTANT KEEP_CONFIG : STD_LOGIC_VECTOR(63 DOWNTO 0) := x"03FFFFFFFFFFFFFF";
    
    -- Data Beat 2 (42 Byte): 42 bit '1' thap nhat
    -- 22 Byte cao nhat (63 downto 42) la '0'.
    -- CONSTANT KEEP_DATA_2 : STD_LOGIC_VECTOR(63 DOWNTO 0) := x"000003FFFFFFFFFF";
    
    ----------------------------------------------------------------------------
    -- 4. FUNCTION: TINH IP CHECKSUM (LOGIC TO HOP)
    ----------------------------------------------------------------------------
    -- Nguyen ly: Checksum = ~(Sum(Fixed Fields) + Total_Length)
    -- Base Sum cua cac truong co dinh: 
    -- 4500+0000+4011+C0A8+010A+FFFF+FFFF = 0x346C1
    FUNCTION func_calc_checksum(len_val : INTEGER) RETURN STD_LOGIC_VECTOR IS
        VARIABLE v_sum    : UNSIGNED(31 DOWNTO 0);
        VARIABLE v_len    : UNSIGNED(31 DOWNTO 0);
    BEGIN
        v_len := to_unsigned(len_val, 32);
        v_sum := x"000346C1"; -- Base Sum
        v_sum := v_sum + v_len; -- Cong them do dai
        
        -- Fold Carry (Cong tran 16-bit) lan 1
        v_sum := (x"0000" & v_sum(15 DOWNTO 0)) + (x"0000" & v_sum(31 DOWNTO 16));
        -- Fold Carry lan 2 (cho chac chan)
        v_sum := (x"0000" & v_sum(15 DOWNTO 0)) + (x"0000" & v_sum(31 DOWNTO 16));
        
        -- One's Complement (Dao bit)
        RETURN std_logic_vector(NOT v_sum(15 DOWNTO 0));
    END FUNCTION;

    ----------------------------------------------------------------------------
    -- 5. FUNCTION: TAO TKEEP MASK (CAT GOI TIN)
    ----------------------------------------------------------------------------
    FUNCTION func_gen_tkeep(num_bytes : INTEGER) RETURN STD_LOGIC_VECTOR IS
        VARIABLE v_keep : STD_LOGIC_VECTOR(63 DOWNTO 0) := (OTHERS => '0');
    BEGIN
        FOR i IN 0 TO 63 LOOP
            IF i < num_bytes THEN
                v_keep(i) := '1'; -- Byte hop le
            ELSE
                v_keep(i) := '0'; -- Byte rac (bi cat)
            END IF;
        END LOOP;
        RETURN v_keep;
    END FUNCTION;

--------------------------------------------------------------------------------

BEGIN
    
    -- Ghep Header IP tu cac thanh phan dong
    s_ip_header <= IP_DST & IP_SRC & s_ip_sum & IP_TTL & IP_ID & s_ip_len & IP_VER;

    ----------------------------------------------------------------------------
    -- MAIN PROCESS: MAY TRANG THAI DONG GOI
    ----------------------------------------------------------------------------
    PROCESS(CLK_SYS)
        VARIABLE v_pl_len    : INTEGER;
        VARIABLE v_total_ip  : INTEGER;
        VARIABLE v_total_udp : INTEGER;
        VARIABLE v_chk_sum   : STD_LOGIC_VECTOR(15 DOWNTO 0);

        -- Bien trung gian de tranh loi cat bit (Slicing Error)
        VARIABLE v_tmp_ip_len  : UNSIGNED(15 DOWNTO 0);
        VARIABLE v_tmp_udp_len : UNSIGNED(15 DOWNTO 0);
    BEGIN
        IF rising_edge(CLK_SYS) THEN
            IF RESET = '1' THEN
                state            <= IDLE;
                READ_FIFO        <= '0';
                M_TVALID         <= '0';
                M_TLAST          <= '0';
                M_TDATA          <= (OTHERS => '0');
                M_TKEEP          <= (OTHERS => '0');
                r_payload_buffer <= (OTHERS => '0');
                
                -- -- Mac dinh ve che do Data
                -- s_udp_src_port   <= PORT_DATA;
                -- s_ip_len         <= IP_LEN_DAT; 
                -- s_ip_sum         <= IP_SUM_DAT; 
                -- s_udp_len        <= UDP_LEN_DAT;

            ELSE
                -- Mac dinh Reset Pulse
                READ_FIFO <= '0';
                M_TVALID  <= '0';
                M_TLAST   <= '0';
                
                CASE state IS
                    
                    -- 1. TRANG THAI CHO (IDLE)
                    WHEN IDLE =>
                        -- Khi FIFO bao co du lieu (tuc la da du 64 byte hoac timeout)
                        IF EMPTY_FIFO = '0' THEN
                            READ_FIFO <= '1';   -- Kich xung doc FIFO                            
                            state <= WAIT_FIFO; -- Khong Latch ngay, ma chuyen sang cho
                        END IF;
                    
                    -- 2. CHO DO TRE FIFO (LATENCY WAIT)
                    WHEN WAIT_FIFO =>
                        -- Cho 1 nhip de du lieu va tin hieu Sideband tu FIFO on dinh
                        state <= LATCH_DATA;

                    -- 3. CHOT DU LIEU VA CAU HINH HEADER
                    WHEN LATCH_DATA =>
                        -- Tai thoi diem nay (2 clock sau Read), FIFO da day Data va Sideband ra
                        r_payload_buffer <= DATA_IN;
                        
                        -- 1. Xac dinh do dai thuc te
                        IF IS_CONFIG_PKT = '1' THEN
                            v_pl_len := 16;              -- Config mac dinh 16 byte
                            s_udp_src_port <= PORT_CFG;
                        ELSE
                            v_pl_len := to_integer(unsigned(PAYLOAD_LEN)); -- Data lay tu Sideband
                            s_udp_src_port <= PORT_DATA;
                        END IF;

                        -- 2. Tinh do dai Header
                        v_total_ip  := 20 + 8 + v_pl_len; -- IP + UDP + Data
                        v_total_udp := 8 + v_pl_len;      -- UDP + Data

                        -- 3. Gan Length (Swap Bytes cho Big Endian)
                        -- [FIX] Su dung bien trung gian UNSIGNED de tranh loi cu phap
                        v_tmp_ip_len  := to_unsigned(v_total_ip, 16);
                        v_tmp_udp_len := to_unsigned(v_total_udp, 16);

                        s_ip_len(15 DOWNTO 8) <= std_logic_vector(v_tmp_ip_len(7 DOWNTO 0));
                        s_ip_len(7 DOWNTO 0)  <= std_logic_vector(v_tmp_ip_len(15 DOWNTO 8));
                        
                        s_udp_len(15 DOWNTO 8) <= std_logic_vector(v_tmp_udp_len(7 DOWNTO 0));
                        s_udp_len(7 DOWNTO 0)  <= std_logic_vector(v_tmp_udp_len(15 DOWNTO 8));
                        
                        -- 4. Tinh Checksum (Swap Bytes ket qua)
                        v_chk_sum := func_calc_checksum(v_total_ip);
                        s_ip_sum(15 DOWNTO 8) <= v_chk_sum(7 DOWNTO 0);
                        s_ip_sum(7 DOWNTO 0)  <= v_chk_sum(15 DOWNTO 8);

                        -- 5. Xac dinh so Beat va TKEEP
                        -- Header = 42 Byte. 
                        -- Beat 1 chua duoc: 64 - 42 = 22 Byte Data.
                        
                        IF v_pl_len <= 22 THEN
                            -- Truong hop goi Ngan: Gui 1 Beat
                            s_is_short_pkt <= TRUE;
                            s_tkeep_beat1  <= func_gen_tkeep(42 + v_pl_len); -- Header + Data
                            s_tkeep_beat2  <= (OTHERS => '0');
                        ELSE
                            -- Truong hop goi Dai: Gui 2 Beat
                            s_is_short_pkt <= FALSE;
                            s_tkeep_beat1  <= (OTHERS => '1'); -- Full 64 Byte
                            s_tkeep_beat2  <= func_gen_tkeep(v_pl_len - 22); -- Phan con lai
                        END IF;

                        state <= SEND_BEAT_1;

                    -- 4. GUI BEAT 1 (HEADER + PAYLOAD PHAN 1)
                    WHEN SEND_BEAT_1 =>
                        IF M_TREADY = '1' THEN
                            M_TVALID <= '1';
                            M_TKEEP  <= s_tkeep_beat1;
                            
                           IF IS_CONFIG_PKT = '1' THEN
                                -- CONFIG: Luon la Short Packet (logic cu)
                                M_TLAST <= '1';
                                M_TDATA <= (OTHERS => '0');
                                M_TDATA(463 DOWNTO 336) <= r_payload_buffer(127 DOWNTO 0);
                                M_TDATA(335 DOWNTO 0)   <= UDP_SUM & s_udp_len & PORT_DST & s_udp_src_port & s_ip_header & ETH_HEADER;
                                state <= IDLE;
                            ELSE
                                -- DATA
                                M_TDATA <= r_payload_buffer(175 DOWNTO 0) & UDP_SUM & s_udp_len & PORT_DST & s_udp_src_port & s_ip_header & ETH_HEADER;
                                
                                IF s_is_short_pkt THEN
                                    M_TLAST <= '1'; -- Het luon
                                    state   <= IDLE;
                                ELSE
                                    M_TLAST <= '0'; -- Con nua
                                    state   <= SEND_BEAT_2;
                                END IF;
                            END IF;
                        ELSE
                            state <= SEND_BEAT_1;
                        END IF;

                    -- 5. GUI BEAT 2 (DATA PAYLOAD PHAN 2)
                    WHEN SEND_BEAT_2 =>
                        IF M_TREADY = '1' THEN
                            M_TVALID <= '1';
                            M_TLAST  <= '1';
                            
                            -- TKEEP
                            M_TKEEP  <= s_tkeep_beat2;
                            
                            -- Data: Lay 42 Byte con lai tu [511:176]
                            -- Dua xuong vi tri thap nhat [335:0]
                            M_TDATA <= (OTHERS => '0');
                            M_TDATA(335 DOWNTO 0) <= r_payload_buffer(511 DOWNTO 176);
                            
                            state <= IDLE;
                        ELSE
                            M_TVALID <= '1'; 
                            M_TLAST <= '1'; 
                            M_TKEEP <= s_tkeep_beat2;
                            M_TDATA <= (OTHERS => '0');
                            M_TDATA(335 DOWNTO 0) <= r_payload_buffer(511 DOWNTO 176);
                            state <= SEND_BEAT_2;
                        END IF;
                        
                END CASE;
            END IF;
        END IF;
    END PROCESS;

END Behavioral;