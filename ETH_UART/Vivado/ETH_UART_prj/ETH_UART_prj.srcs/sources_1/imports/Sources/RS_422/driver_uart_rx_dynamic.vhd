--------------------------------------------------------------------------------
-- File Name  : DRIVER_UART_RX_DYNAMIC.vhd
-- Author     : TRIHIEU (Refactored for Professional Style)
-- Date       : 24/11/2025
-- Description: Driver dieu khien viec nhan UART va ghi vao FIFO.
--              - Tich hop bo tao xung Baud Rate dong (Dynamic).
--              - Tich hop Core UART RX.
--              - Logic ghi FIFO co the cau hinh bo qua loi (Error Gating).
--------------------------------------------------------------------------------

LIBRARY IEEE;
USE     IEEE.STD_LOGIC_1164.ALL;
USE     IEEE.NUMERIC_STD.ALL;

ENTITY DRIVER_UART_RX_DYNAMIC IS
    GENERIC (
        CLK_FREQ            : INTEGER := 50000000; -- Tan so Clock he thong
        D_WIDTH             : INTEGER := 8         -- Do rong du lieu co ban
    );
    PORT (
        -- GIAO TIEP HE THONG
        CLK                 : IN  STD_LOGIC;
        RESET               : IN  STD_LOGIC;
        
        -- THAM SO CAU HINH DONG (DYNAMIC CONFIG)
        BAUD_RATE           : IN  INTEGER RANGE 1200 TO 921600;
        OS_RATE             : IN  INTEGER RANGE 8 TO 16; 
        PARITY_MODE         : IN  INTEGER RANGE 0 TO 2;
        DEPTH               : IN  INTEGER RANGE 7 TO 9;

        -- GIAO TIEP FIFO (OUTPUT)
        DATA_OUT            : OUT STD_LOGIC_VECTOR(15 DOWNTO 0); -- Du lieu ra FIFO
        CNT_DATA_FIFO_OUT   : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dem so luong trong FIFO
        RD_EN_OUT           : IN  STD_LOGIC;                     -- Tin hieu doc tu ben ngoai
        WR_EN_OUT           : OUT STD_LOGIC;                     -- Tin hieu bao dang ghi
        
        -- GIAO TIEP VAT LY (INPUT)
        RX                  : IN  STD_LOGIC
    );
END ENTITY;

ARCHITECTURE Behavioral OF DRIVER_UART_RX_DYNAMIC IS

    ----------------------------------------------------------------------------
    -- KHAI BAO TIN HIEU NOI BO (INTERNAL SIGNALS)
    ----------------------------------------------------------------------------
    SIGNAL s_os_pulse       : STD_LOGIC;                     -- Xung lay mau (Oversampling Pulse)
    SIGNAL s_rx_data        : STD_LOGIC_VECTOR(15 DOWNTO 0); -- Du lieu tu Core RX
    SIGNAL s_rx_valid       : STD_LOGIC;                     -- Co bao du lieu hop le
    SIGNAL s_rx_error       : STD_LOGIC;                     -- Co bao loi (Parity/Frame)
    SIGNAL s_fifo_wr_en     : STD_LOGIC;                     -- Lenh ghi FIFO

    ----------------------------------------------------------------------------
    -- KHAI BAO COMPONENT
    ----------------------------------------------------------------------------
    COMPONENT FIFO IS
        PORT (
            clk         : IN  STD_LOGIC;
            srst        : IN  STD_LOGIC;
            din         : IN  STD_LOGIC_VECTOR(15 DOWNTO 0);
            wr_en       : IN  STD_LOGIC;
            rd_en       : IN  STD_LOGIC;
            dout        : OUT STD_LOGIC_VECTOR(15 DOWNTO 0);
            full        : OUT STD_LOGIC;
            empty       : OUT STD_LOGIC;
            data_count  : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)
        );
    END COMPONENT;

    COMPONENT os_pulse_dynamic IS
        GENERIC ( 
            CLK_FREQ    : INTEGER;
            OS_RATE     : INTEGER
        );
        PORT (
            RESET       : IN  STD_LOGIC;
            CLK         : IN  STD_LOGIC;
            BAUD_RATE   : IN  INTEGER;
            OS_PULSE_RX : OUT STD_LOGIC
        );
    END COMPONENT;

    COMPONENT UART_RX_CORE_DYNAMIC IS
        PORT (
            CLK         : IN  STD_LOGIC;
            RESET       : IN  STD_LOGIC;
            PARITY_MODE : IN  INTEGER RANGE 0 TO 2;
            DEPTH       : IN  INTEGER RANGE 7 TO 9;
            RX          : IN  STD_LOGIC;
            OS_PULSE_RX : IN  STD_LOGIC;
            VALID       : OUT STD_LOGIC;
            RX_DATA     : OUT STD_LOGIC_VECTOR(15 DOWNTO 0);
            RX_ERROR    : OUT STD_LOGIC
        );
    END COMPONENT;

BEGIN
    
    ----------------------------------------------------------------------------
    -- 1. KHOI TAO BO TAO XUNG LAY MAU (BAUD RATE GENERATOR)
    ----------------------------------------------------------------------------
    -- Luu y: OS_RATE duoc giu co dinh 16 o Generic de dong bo voi Core.
    -- Toc do Baud thay doi dua vao tin hieu dau vao BAUD_RATE.
    os_pulse_inst: COMPONENT os_pulse_dynamic
        GENERIC MAP ( 
            CLK_FREQ    => CLK_FREQ,
            OS_RATE     => 16 
        )
        PORT MAP (
            RESET       => RESET,
            CLK         => CLK,
            BAUD_RATE   => BAUD_RATE, 
            OS_PULSE_RX => s_os_pulse
        );

    ----------------------------------------------------------------------------
    -- 2. KHOI TAO CORE UART RX
    ----------------------------------------------------------------------------
    core_rx_inst: COMPONENT UART_RX_CORE_DYNAMIC
        PORT MAP (
            CLK         => CLK,
            RESET       => RESET,
            -- Cau hinh dong
            PARITY_MODE => PARITY_MODE,
            DEPTH       => DEPTH,
            -- I/O
            RX          => RX,
            OS_PULSE_RX => s_os_pulse,
            -- Ket qua
            VALID       => s_rx_valid,
            RX_DATA     => s_rx_data,
            RX_ERROR    => s_rx_error
        );

    ----------------------------------------------------------------------------
    -- 3. LOGIC DIEU KHIEN GHI FIFO (LOGIC TO HOP)
    ----------------------------------------------------------------------------
    -- [QUAN TRONG]: De Debug Uplink, ta tam thoi vo hieu hoa viec check RX_ERROR.
    -- Nguyen ban: s_fifo_wr_en <= s_rx_valid AND (NOT s_rx_error);
    -- Hien tai:   Cho phep ghi ke ca khi co loi de quan sat tren Wireshark.
    
    s_fifo_wr_en <= s_rx_valid; -- [DEBUG MODE]
    
    -- Output ra ngoai de module Packet Data biet
    WR_EN_OUT    <= s_fifo_wr_en;

    ----------------------------------------------------------------------------
    -- 4. KHOI TAO FIFO TRUNG GIAN
    ----------------------------------------------------------------------------
    fifo_inst: COMPONENT FIFO
        PORT MAP (
            clk         => CLK,
            srst        => RESET,
            din         => s_rx_data,
            wr_en       => s_fifo_wr_en,
            rd_en       => RD_EN_OUT,
            dout        => DATA_OUT,
            full        => OPEN,
            empty       => OPEN,
            data_count  => CNT_DATA_FIFO_OUT
        );

END Behavioral;