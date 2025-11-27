--------------------------------------------------------------------------------
-- Module     : DRIVER_UART_TX_DYNAMIC
-- Project    : FPGA ETH-UART
-- Author     : TRIHIEU (Clean Code & Vietnamese Comments)
-- Date       : 23/11/2025
-- Description: Bo lai (Driver) cho UART TX Dong.
--              - Tich hop FIFO Buffer.
--              - Tich hop Baud Rate Generator.
--              - Su dung Co che Bat tay (Handshake) de dong bo voi Core TX.
--              - KHAC PHUC LOI: Mat du lieu do Race Condition va FIFO Latency.
--------------------------------------------------------------------------------
LIBRARY IEEE;
USE     IEEE.STD_LOGIC_1164.ALL;
USE     IEEE.NUMERIC_STD.ALL;

ENTITY DRIVER_UART_TX_DYNAMIC IS
    GENERIC (
        CLK_FREQ            : INTEGER := 50000000; -- Tan so Clock he thong
        D_WIDTH             : INTEGER := 8         -- Do rong du lieu UART
    );
    PORT (
        CLK                 : IN  STD_LOGIC;
        RESET               : IN  STD_LOGIC;
        
        -- CAU HINH DONG (DYNAMIC CONFIGURATION)
        BAUD_RATE           : IN  INTEGER RANGE 1200 TO 921600;
        PARITY_MODE         : IN  INTEGER RANGE 0 TO 2;
        FRAME_BITS          : IN  INTEGER RANGE 9 TO 12;
        DEPTH               : IN  INTEGER RANGE 7 TO 9;

        -- GIAO TIEP FIFO (FIFO INTERFACE)
        DATA_IN             : IN  STD_LOGIC_VECTOR(15 DOWNTO 0);
        WR_EN_IN            : IN  STD_LOGIC;
        FIFO_FULL_OUT       : OUT STD_LOGIC;
        
        -- DAU RA VAT LY (PHYSICAL OUTPUT)
        TX                  : OUT STD_LOGIC
    );
END ENTITY;

ARCHITECTURE Behavioral OF DRIVER_UART_TX_DYNAMIC IS

    ----------------------------------------------------------------------------
    -- DINH NGHIA TRANG THAI (STATE MACHINE)
    ----------------------------------------------------------------------------
    -- IDLE           : Trang thai cho.
    -- FETCH_FIFO     : Kich xung doc FIFO.
    -- WAIT_DATA      : Cho du lieu tu FIFO day ra (Latency).
    -- HANDSHAKE_START: Giu lenh Start va cho Core phan hoi (BUSY=1).
    -- WAIT_FINISH    : Cho Core gui xong (BUSY=0).
    TYPE DRIVE_STATE_TYPE IS (IDLE, FETCH_FIFO, WAIT_DATA, HANDSHAKE_START, WAIT_FINISH);
    SIGNAL state            : DRIVE_STATE_TYPE := IDLE;

    ----------------------------------------------------------------------------
    -- TIN HIEU NOI BO (INTERNAL SIGNALS)
    ----------------------------------------------------------------------------
    -- Tin hieu dieu khien Core TX
    SIGNAL s_baud_pulse     : STD_LOGIC;
    SIGNAL s_tx_busy        : STD_LOGIC;
    SIGNAL s_tx_start       : STD_LOGIC;
    SIGNAL s_tx_data_16     : STD_LOGIC_VECTOR(15 DOWNTO 0);
    SIGNAL s_tx_out_core    : STD_LOGIC;
    
    -- Tin hieu FIFO
    SIGNAL s_fifo_empty     : STD_LOGIC;
    SIGNAL s_fifo_full      : STD_LOGIC;
    SIGNAL s_fifo_rd_en     : STD_LOGIC;
    SIGNAL s_fifo_dout      : STD_LOGIC_VECTOR(15 DOWNTO 0);

    -- Bo dem Khoi dong mem (Safe Start Counter) - Chong nhieu khi Reset
    CONSTANT SAFE_WAIT_CYCLES : INTEGER := CLK_FREQ / 100; -- 10ms
    SIGNAL s_safe_counter     : INTEGER RANGE 0 TO SAFE_WAIT_CYCLES := 0;
    SIGNAL s_tx_enable        : STD_LOGIC := '0';

    -- Tin hieu dem du 9 bit de noi vao Core
    SIGNAL s_tx_core_input : std_logic_vector(8 DOWNTO 0);

    -- TIN HIEU DEBUG STATE
    SIGNAL s_state_debug : STD_LOGIC_VECTOR(2 DOWNTO 0);
    ----------------------------------------------------------------------------
    -- KHAI BAO COMPONENT
    ----------------------------------------------------------------------------
    COMPONENT FIFO IS
        PORT (
            clk        : IN  STD_LOGIC;
            srst       : IN  STD_LOGIC;
            din        : IN  STD_LOGIC_VECTOR(15 DOWNTO 0);
            wr_en      : IN  STD_LOGIC;
            rd_en      : IN  STD_LOGIC;
            dout       : OUT STD_LOGIC_VECTOR(15 DOWNTO 0);
            full       : OUT STD_LOGIC;
            empty      : OUT STD_LOGIC;
            data_count : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)
        );                                      
    END COMPONENT;

    COMPONENT baud_pulse_dynamic IS
        GENERIC ( CLK_FREQ : INTEGER );
        PORT (
            CLK           : IN  STD_LOGIC;
            RESET         : IN  STD_LOGIC;
            BAUD_RATE     : IN  INTEGER;
            BAUD_PULSE_TX : OUT STD_LOGIC
        );
    END COMPONENT;

    COMPONENT UART_TX_CORE_DYNAMIC IS
        PORT (
            CLK           : IN  STD_LOGIC;
            RESET         : IN  STD_LOGIC;
            PARITY_MODE   : IN  INTEGER;
            FRAME_BITS    : IN  INTEGER;
            DEPTH         : IN  INTEGER;
            TX_START      : IN  STD_LOGIC;
            TX_DATA       : IN  STD_LOGIC_VECTOR(8 DOWNTO 0);
            BAUD_PULSE    : IN  STD_LOGIC;
            TX_BUSY       : OUT STD_LOGIC;
            TX_OUT        : OUT STD_LOGIC
        );
    END COMPONENT;

    -- KHAI BAO COMPONENT ILA
    COMPONENT ila_uart_internal IS
        PORT (
            clk : IN STD_LOGIC;
            probe0 : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
            probe1 : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
            probe2 : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
            probe3 : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
            probe4 : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
            probe5 : IN STD_LOGIC_VECTOR(2 DOWNTO 0) -- Soi trang thai FSM
        );
    END COMPONENT;

BEGIN

    -- Map trang thai ra vector de soi ILA
    -- IDLE=000, FETCH=001, WAIT_DATA=010, HANDSHAKE=011, WAIT_FINISH=100
    s_state_debug <= "000" WHEN state = IDLE ELSE
                     "001" WHEN state = FETCH_FIFO ELSE
                     "010" WHEN state = WAIT_DATA ELSE
                     "011" WHEN state = HANDSHAKE_START ELSE
                     "100" WHEN state = WAIT_FINISH ELSE "111";


    -- Gan tin hieu bao day ra ngoai
    FIFO_FULL_OUT <= s_fifo_full;

    ----------------------------------------------------------------------------
    -- KHOI DONG MEM (SAFE START LOGIC)
    -- Giu chan TX o muc cao trong 10ms dau tien de tranh nhieu (Glitch)
    ----------------------------------------------------------------------------
    PROCESS(CLK)
    BEGIN
        IF rising_edge(CLK) THEN
            IF RESET = '1' THEN
                s_safe_counter <= 0;
                s_tx_enable    <= '0';
            ELSIF s_safe_counter < SAFE_WAIT_CYCLES THEN
                s_safe_counter <= s_safe_counter + 1;
                s_tx_enable    <= '0';
            ELSE
                s_tx_enable    <= '1';
            END IF;
        END IF;
    END PROCESS;

    -- Chi cho phep tin hieu Core di ra khi da Enable
    TX <= s_tx_out_core WHEN s_tx_enable = '1' ELSE '1';

    ----------------------------------------------------------------------------
    -- MAY TRANG THAI DIEU KHIEN (DRIVER FSM)
    -- Xu ly do tre FIFO va dong bo hoa voi Core TX
    ----------------------------------------------------------------------------
    PROCESS(CLK)
    BEGIN
        IF rising_edge(CLK) THEN
            IF RESET = '1' THEN
                state        <= IDLE;
                s_fifo_rd_en <= '0';
                s_tx_start   <= '0';
            ELSE
                -- Mac dinh
                s_fifo_rd_en <= '0';
                -- s_tx_start duoc giu muc logic trong tung state

                CASE state IS
                    
                    -- 1. TRANG THAI CHO
                    WHEN IDLE =>
                        s_tx_start <= '0';
                        -- Kiem tra: Da Enable? FIFO co du lieu? Core dang ranh?
                        IF (s_tx_enable = '1') AND (s_fifo_empty = '0') AND (s_tx_busy = '0') THEN
                            s_fifo_rd_en <= '1'; -- Kich lenh doc FIFO
                            state        <= FETCH_FIFO;
                        END IF;

                    -- 2. DOI FIFO LATENCY
                    WHEN FETCH_FIFO =>
                        -- Cho 1 nhip clock de du lieu tu FIFO day ra dau ra
                        state <= WAIT_DATA;

                    -- 3. CHUAN BI GUI
                    WHEN WAIT_DATA =>
                        -- Du lieu da on dinh tai s_fifo_dout
                        s_tx_start <= '1'; -- Bat dau kich lenh START
                        state      <= HANDSHAKE_START;

                    -- 4. BAT TAY (HANDSHAKE)
                    WHEN HANDSHAKE_START =>
                        s_tx_start <= '1'; -- *** GIU CHAT LENH START ***
                        
                        -- Cho den khi Core phan hoi bang tin hieu BUSY
                        -- Dieu nay dam bao Core da thuc su nhan duoc lenh
                        IF s_tx_busy = '1' THEN
                            s_tx_start <= '0'; -- Core da nhan, buong tay
                            state      <= WAIT_FINISH;
                        END IF;

                    -- 5. DOI HOAN THANH
                    WHEN WAIT_FINISH =>
                        -- Cho Core gui xong (BUSY ve 0) thi moi quay lai IDLE
                        -- Tranh viec doc FIFO qua som khi Core chua xu ly xong byte hien tai
                        IF s_tx_busy = '0' THEN
                            state <= IDLE;
                        END IF;
                        
                END CASE;
            END IF;
        END IF;
    END PROCESS;

    -- Gan du lieu
    s_tx_data_16 <= s_fifo_dout; -- Lay het 16 bit

    ----------------------------------------------------------------------------
    -- KHOI TAO CAC MODULE CON (INSTANTIATION)
    ----------------------------------------------------------------------------
    
    -- 1. FIFO BUFFER
    fifo_inst: COMPONENT FIFO
        PORT MAP (
            clk        => CLK,
            srst       => RESET,
            din        => DATA_IN,
            wr_en      => WR_EN_IN,
            rd_en      => s_fifo_rd_en, -- Dieu khien boi FSM
            dout       => s_fifo_dout,
            full       => s_fifo_full,
            empty      => s_fifo_empty,
            data_count => open
        );

    -- 2. BAUD RATE GENERATOR
    baud_gen_inst: COMPONENT baud_pulse_dynamic
        GENERIC MAP ( CLK_FREQ => CLK_FREQ )
        PORT MAP (
            CLK           => CLK,
            RESET         => RESET,
            BAUD_RATE     => BAUD_RATE,
            BAUD_PULSE_TX => s_baud_pulse
        );



    -- 3. UART TX CORE (DYNAMIC)
    core_tx_inst: COMPONENT UART_TX_CORE_DYNAMIC
        PORT MAP (
            CLK         => CLK,
            RESET       => RESET,
            -- Test hoat dong Parity doc lap
            PARITY_MODE => PARITY_MODE,
            -- PARITY_MODE => 2,
            FRAME_BITS  => FRAME_BITS,
            DEPTH       => DEPTH,
            
            TX_START    => s_tx_start,      -- Dieu khien boi FSM Handshake
            
            -- Map thang 9 bit tu FIFO vao Core. 
            -- Neu gui 7/8 bit, Core se tu biet dung DEPTH de lo di cac bit cao.
            TX_DATA => s_tx_data_16(8 DOWNTO 0),
            BAUD_PULSE  => s_baud_pulse,
            TX_BUSY     => s_tx_busy,
            TX_OUT      => s_tx_out_core
        );

    -- INSTANTIATE ILA
    u_ila_internal : ila_uart_internal
    PORT MAP (
        clk       => CLK, -- Dung Clock 50MHz cua Driver
        probe0(0) => s_tx_start,
        probe1(0) => s_tx_busy,
        probe2(0) => s_baud_pulse,
        probe3(0) => s_tx_out_core,
        probe4    => s_tx_data_16(7 DOWNTO 0),
        probe5    => s_state_debug
    );

END Behavioral;