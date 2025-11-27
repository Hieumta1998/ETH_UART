# Theory and Concepts - In-Depth Technical Guide

**Author:** TRI HIEU LE  
**Project:** ETH_UART Converter

---

# ENGLISH

## Table of Contents

1. [Introduction](#1-introduction)
2. [Ethernet Protocol Deep Dive](#2-ethernet-protocol-deep-dive)
3. [UART Protocol Deep Dive](#3-uart-protocol-deep-dive)
4. [RS-422 Standard](#4-rs-422-standard)
5. [FPGA Architecture](#5-fpga-architecture)
6. [Project Module Analysis](#6-project-module-analysis)
7. [Data Flow Analysis](#7-data-flow-analysis)
8. [Clock Domain Management](#8-clock-domain-management)
9. [Flow Control Mechanisms](#9-flow-control-mechanisms)
10. [Performance Analysis](#10-performance-analysis)

---

## 1. Introduction

### 1.1 Purpose of Protocol Converters

Protocol converters bridge different communication standards, enabling:
- Legacy device integration with modern networks
- Industrial automation connectivity
- Remote monitoring and control
- Data acquisition from diverse sources

### 1.2 Why FPGA for Protocol Conversion?

| Feature | FPGA Advantage | MCU Limitation |
|---------|----------------|----------------|
| Parallel Processing | True hardware parallelism | Sequential execution |
| Timing Precision | Nanosecond accuracy | Microsecond accuracy |
| Latency | Sub-microsecond | Milliseconds (with OS) |
| Throughput | Multiple Gbps | Limited by CPU |
| Determinism | Guaranteed timing | OS interrupts affect timing |

### 1.3 Project Scope

This project implements:
- Gigabit Ethernet MAC with RGMII interface
- Dynamic UART TX/RX with configurable parameters
- UDP/IP packet processing
- Remote configuration protocol
- Hardware flow control

---

## 2. Ethernet Protocol Deep Dive

### 2.1 OSI Model Context

```
┌─────────────────────────────────────────────────────────────┐
│ Layer 7: Application  │ User data, configuration commands  │
├─────────────────────────────────────────────────────────────┤
│ Layer 6: Presentation │ (Not used in this project)         │
├─────────────────────────────────────────────────────────────┤
│ Layer 5: Session      │ (Not used in this project)         │
├─────────────────────────────────────────────────────────────┤
│ Layer 4: Transport    │ UDP - Ports 0xCC (config), 0xDD    │
├─────────────────────────────────────────────────────────────┤
│ Layer 3: Network      │ IP - Address 192.168.1.10          │
├─────────────────────────────────────────────────────────────┤
│ Layer 2: Data Link    │ Ethernet MAC - D0:D0:D0:D0:D0:D0   │
├─────────────────────────────────────────────────────────────┤
│ Layer 1: Physical     │ RGMII - 1 Gbps, RTL8211 PHY        │
└─────────────────────────────────────────────────────────────┘
```

### 2.2 Ethernet Frame Structure

```
┌────────┬─────┬──────────┬──────────┬───────────┬─────────────┬───────┐
│Preamble│ SFD │ Dest MAC │ Src MAC  │ EtherType │   Payload   │  FCS  │
│7 bytes │1 B  │ 6 bytes  │ 6 bytes  │  2 bytes  │ 46-1500 B   │4 bytes│
└────────┴─────┴──────────┴──────────┴───────────┴─────────────┴───────┘
         │                           │
         │     802.3 Ethernet Header │
         └───────────────────────────┘

Field Details:
- Preamble: 10101010... pattern for clock synchronization
- SFD (Start Frame Delimiter): 10101011, marks frame start
- Dest MAC: Destination hardware address (6 bytes)
- Src MAC: Source hardware address (6 bytes)
- EtherType: 0x0800 for IPv4
- Payload: IP packet (contains UDP datagram)
- FCS: Frame Check Sequence (CRC-32)
```

### 2.3 IP Header Structure

```
 0                   1                   2                   3
 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1
├─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┤
│Version│  IHL  │    ToS    │          Total Length             │
├───────────────────────────┼───────────────────────────────────┤
│         Identification    │Flags│      Fragment Offset        │
├───────────────────────────┼─────┴─────────────────────────────┤
│    TTL    │   Protocol    │         Header Checksum           │
├───────────────────────────────────────────────────────────────┤
│                       Source IP Address                       │
├───────────────────────────────────────────────────────────────┤
│                    Destination IP Address                     │
└───────────────────────────────────────────────────────────────┘

Key Fields for This Project:
- Version: 4 (IPv4)
- Protocol: 17 (UDP)
- Source IP: PC address (e.g., 192.168.1.100)
- Dest IP: FPGA address (192.168.1.10)
```

### 2.4 UDP Header Structure

```
 0                   1                   2                   3
 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1
├─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┤
│          Source Port          │       Destination Port        │
├───────────────────────────────┼───────────────────────────────┤
│            Length             │           Checksum            │
└───────────────────────────────┴───────────────────────────────┘

Project Port Assignments:
- Port 0x00CC (204): Configuration commands
- Port 0x00DD (221): Data transfer
```

### 2.5 RGMII Interface

RGMII (Reduced Gigabit Media Independent Interface) connects MAC to PHY:

```
        FPGA (MAC)                              PHY (RTL8211)
    ┌──────────────┐                        ┌──────────────┐
    │              │  TXC (125 MHz) ───────►│              │
    │              │  TXD[3:0]     ─────────│              │
    │  TEMAC_      │  TX_CTL       ─────────│   RTL8211    │────► RJ45
    │  WRAPPER     │                        │              │
    │              │  RXC (125 MHz) ◄───────│              │
    │              │  RXD[3:0]     ◄─────────│              │
    │              │  RX_CTL       ◄─────────│              │
    └──────────────┘                        └──────────────┘

DDR (Double Data Rate) Operation:
- Data sampled on both rising and falling clock edges
- 4 bits × 2 edges × 125 MHz = 1 Gbps
```

**Project Implementation:** `TEMAC_WRAPPER.vhd`
- Instantiates Xilinx Tri-Mode Ethernet MAC IP
- Handles RGMII timing and signal conditioning
- Provides AXI-Stream interface to internal logic

---

## 3. UART Protocol Deep Dive

### 3.1 UART Frame Format

```
        ┌─── Bit Period = 1/Baud Rate ───┐
        │                                │
        ▼                                ▼
  ┌─────┐     ┌─────┐     ┌─────┐     ┌─────┐     ┌─────┐     ┌─────────────────────
  │     │     │     │     │     │     │     │     │     │     │
──┘     └─────┘     └─────┘     └─────┘     └─────┘     └─────┘
  Idle  Start   D0     D1     D2     D3     D4     D5     D6     D7    Stop    Idle
  (1)    (0)                    (8 Data Bits - LSB first)             (1)      (1)

  HIGH ────────────────────────────────────────────────────────────────────────────
  (1)                                                                              
        ┌─────┐                                                       ┌───────────
        │     │                                                       │
  LOW   │     └─────┬─────┬─────┬─────┬─────┬─────┬─────┬─────┬─────┬─┘
  (0) ──┘           │ D0  │ D1  │ D2  │ D3  │ D4  │ D5  │ D6  │ D7  │
                    └─────┴─────┴─────┴─────┴─────┴─────┴─────┴─────┘
        │           │                                           │     │
        │           └────────────── 8 Data Bits ────────────────┘     │
        │                                                             │
        └── Start Bit (always LOW/0)                   Stop Bit ──────┘
                                                       (always HIGH/1)

Detailed Frame Timing:
┌──────────────────────────────────────────────────────────────────────────────────┐
│                                                                                  │
│  IDLE ─────┐                                                         ┌───── IDLE│
│  (HIGH)    │                                                         │   (HIGH) │
│            │    ┌───┐   ┌───┐       ┌───┐   ┌───┐   ┌───┐   ┌───┐   │          │
│            │    │   │   │   │       │   │   │   │   │   │   │   │   │          │
│            └────┘   └───┘   └───────┘   └───┘   └───┘   └───┘   └───┘          │
│            Start  D0    D1    D2    D3    D4    D5    D6    D7   Stop          │
│            (LOW)  (1)   (0)   (1)   (0)   (1)   (0)   (1)   (0)  (HIGH)         │
│                                                                                  │
│  Example: Transmitting 0x55 = 01010101 (binary)                                 │
│                                                                                  │
└──────────────────────────────────────────────────────────────────────────────────┘

Key Points:
- Idle state: Line stays HIGH (logic 1)
- Start bit: Falling edge from HIGH to LOW (logic 0) - marks frame start
- Data bits: 8 bits transmitted LSB first, can be HIGH or LOW
- Stop bit: Returns to HIGH (logic 1) - marks frame end
- Optional parity bit can be inserted before stop bit
```

### 3.2 Baud Rate and Timing

| Baud Rate | Bit Period (µs) | Byte Time (8N1) | Bytes/Second |
|-----------|-----------------|-----------------|--------------|
| 9600 | 104.167 | 1.042 ms | ~960 |
| 19200 | 52.083 | 521 µs | ~1920 |
| 38400 | 26.042 | 260 µs | ~3840 |
| 57600 | 17.361 | 174 µs | ~5760 |
| 115200 | 8.681 | 86.8 µs | ~11520 |
| 230400 | 4.340 | 43.4 µs | ~23040 |
| 460800 | 2.170 | 21.7 µs | ~46080 |
| 921600 | 1.085 | 10.85 µs | ~92160 |

### 3.3 Baud Rate Generation

The project uses dynamic baud rate generation in `baud_pulse_dynamic.vhd`:

```
Formula: Baud Divisor = CLK_FREQ / BAUD_RATE

Example at 50 MHz clock, 115200 baud:
Divisor = 50,000,000 / 115,200 = 434 clock cycles per bit

Counter-based implementation:
- Counter increments each clock cycle
- When counter reaches divisor, generate pulse and reset
- Pulse triggers bit sampling/transmission
```

**Project Implementation:** `baud_pulse_dynamic.vhd`
```vhdl
-- Simplified logic
PROCESS(CLK)
BEGIN
    IF rising_edge(CLK) THEN
        IF counter >= divisor THEN
            counter <= 0;
            baud_pulse <= '1';
        ELSE
            counter <= counter + 1;
            baud_pulse <= '0';
        END IF;
    END IF;
END PROCESS;
```

### 3.4 Oversampling for Reception

UART receivers use 16x oversampling to accurately detect bit boundaries:

```
                    ┌─────────── 16 samples per bit ───────────┐
                    │  1  2  3  4  5  6  7  8  9 10 11 12 13 14 15 16  │
Bit Period:         ╔═══════════════════════════════════════════════════╗
                    ║                                                   ║
                    ║        Sample at middle (sample 8-9)              ║
                    ║               ↓                                   ║
                    ║           ████████                                ║
                    ╚═══════════════════════════════════════════════════╝

Benefits:
- Detect start bit edge more precisely
- Sample data at bit center (most stable point)
- Tolerate clock frequency differences (±3%)
```

**Project Implementation:** `os_pulse_dynamic.vhd`
- Generates 16 pulses per bit period
- Used by `uart_rx_core_dynamic.vhd` for sampling

### 3.5 Parity Calculation

```
Data: 0x55 = 01010101 (binary)

Even Parity: Number of 1s must be even
- Count of 1s in data: 4 (already even)
- Parity bit: 0
- Transmitted: 01010101 + 0 = 010101010

Odd Parity: Number of 1s must be odd
- Count of 1s in data: 4 (even, need odd)
- Parity bit: 1
- Transmitted: 01010101 + 1 = 010101011
```

---

## 4. RS-422 Standard

### 4.1 Differential Signaling Principle

```
Single-Ended (RS-232):           Differential (RS-422):
                                 
    TX ────────────────────       TX+ ────┐       ┌────
         Noise affects signal            │       │
                                  TX- ────┴───────┴────
                                  
    Ground ─────────────────       Receiver compares TX+ and TX-
                                   Noise affects both equally → cancelled
```

### 4.2 Electrical Specifications

| Parameter | RS-232 | RS-422 |
|-----------|--------|--------|
| Signaling | Single-ended | Differential |
| Voltage Swing | ±3V to ±15V | ±2V to ±6V |
| Max Distance | 15 m | 1200 m |
| Max Data Rate | 20 kbps | 10 Mbps |
| Max Receivers | 1 | 10 |
| Noise Immunity | Low | High (CMRR >40dB) |

### 4.3 Connection Topology

```
Point-to-Point (This Project):

  Driver ─────────TX+──────────────────RX+─────────── Receiver
  (FPGA)  ─────────TX-──────────────────RX-─────────── (Device)
          ─────────GND─────────────────GND───────────

Multi-Drop (RS-422 Capability):

  Driver ─────────TX+──────┬───────────RX+───────── Receiver 1
  (Master) ────────TX-─────┼───────────RX-─────────
                           │
                           ├───────────RX+───────── Receiver 2
                           │───────────RX-─────────
                           │
                           └───────────RX+───────── Receiver N
                            ───────────RX-─────────
```

---

## 5. FPGA Architecture

### 5.1 System Block Diagram

```
┌─────────────────────────────────────────────────────────────────────────────────────┐
│                              ETH_UART_system (Top Level)                            │
│                                    ETH_UART.vhd                                     │
│                                                                                     │
│  ┌─────────────────────────────────────────────────────────────────────────────┐   │
│  │                         ETHERNET_SUB_SYSTEM                                  │   │
│  │                      ETHERNET_SUB_SYSTEM.vhd                                 │   │
│  │  ┌───────────────┐  ┌───────────────┐  ┌─────────────┐  ┌─────────────────┐ │   │
│  │  │ GLOBAL_CLOCK  │  │ TEMAC_WRAPPER │  │ ETHERNET_RX │  │   ETHERNET_TX   │ │   │
│  │  │    _RESET     │  │  (MAC+RGMII)  │  │  (Parser)   │  │ (Packet Builder)│ │   │
│  │  │               │  │               │  │             │  │                 │ │   │
│  │  │ Generates:    │  │ Xilinx IP     │  │ Extracts:   │  │ Builds:         │ │   │
│  │  │ - CLK_50      │  │ - AXI Stream  │  │ - UDP port  │  │ - ETH header    │ │   │
│  │  │ - CLK_125     │  │ - RGMII I/O   │  │ - Payload   │  │ - IP header     │ │   │
│  │  │ - CLK_100     │  │               │  │ - Length    │  │ - UDP header    │ │   │
│  │  └───────────────┘  └───────────────┘  └─────────────┘  └─────────────────┘ │   │
│  │        │                   │                  │                  ▲          │   │
│  │        │ Clocks            │ AXI Stream       │ 512-bit Data     │          │   │
│  │        ▼                   ▼                  ▼                  │          │   │
│  └─────────────────────────────────────────────────────────────────────────────┘   │
│                                       │                             │               │
│                      ┌────────────────┴────────────────┐           │               │
│                      │      Port-Based Demultiplexer   │           │               │
│                      │         (0xCC vs 0xDD)          │           │               │
│                      └────────────────┬────────────────┘           │               │
│                     ╱                 │                 ╲          │               │
│                    ╱                  │                  ╲         │               │
│   ┌───────────────────────┐ ┌─────────────────────┐ ┌──────────────────────┐      │
│   │ UART_CONFIG_          │ │ UART_CONFIG_        │ │    CTR_WR_FIFO       │      │
│   │ CONTROLLER            │ │ REGISTERS           │ │                      │      │
│   │                       │ │                     │ │ Slices 512-bit into  │      │
│   │ Parses config packets │ │ Stores:             │ │ 8-bit UART bytes     │      │
│   │ (Header, Command,     │ │ - Baud Rate         │ │                      │      │
│   │  Baud, Parity, etc.)  │ │ - Parity Mode       │ │ Features:            │      │
│   │                       │ │ - Frame Bits        │ │ - Byte alignment     │      │
│   │ Generates status      │ │ - Data Depth        │ │ - Safety gap         │      │
│   │ response packets      │ │                     │ │ - FIFO full check    │      │
│   └───────────────────────┘ └─────────┬───────────┘ └──────────┬───────────┘      │
│            │                          │                        │                   │
│            │ Config                   │ Parameters             │ WR_EN + Data      │
│            ▼                          ▼                        ▼                   │
│   ┌─────────────────────────────────────────────────────────────────────────┐      │
│   │                        DRIVER_UART_TX_DYNAMIC                           │      │
│   │                       driver_uart_tx_dynamic.vhd                        │      │
│   │  ┌─────────────┐    ┌─────────────────────┐    ┌─────────────────────┐ │      │
│   │  │    FIFO     │───►│  baud_pulse_dynamic │───►│ uart_tx_core_dynamic│─┼──────┼──► TX_RS422
│   │  │  (Buffer)   │    │  (Baud Generator)   │    │    (Serializer)     │ │      │
│   │  └─────────────┘    └─────────────────────┘    └─────────────────────┘ │      │
│   └─────────────────────────────────────────────────────────────────────────┘      │
│                                                                                     │
│   ┌─────────────────────────────────────────────────────────────────────────┐      │
│   │                        DRIVER_UART_RX_DYNAMIC                           │      │
│   │                       driver_uart_rx_dynamic.vhd                        │      │
│   │  ┌─────────────────────┐    ┌─────────────────────┐    ┌─────────────┐ │      │
│   │  │  os_pulse_dynamic   │───►│ uart_rx_core_dynamic│───►│    FIFO     │ │◄─────┼── RX_RS422
│   │  │ (16x Oversampling)  │    │   (Deserializer)    │    │  (Buffer)   │ │      │
│   │  └─────────────────────┘    └─────────────────────┘    └─────────────┘ │      │
│   └───────────────────────────────────────────────────────────┬─────────────┘      │
│                                                               │                     │
│                                                               ▼                     │
│   ┌─────────────────────────────────────────────────────────────────────────┐      │
│   │                            PACKET_DATA                                  │      │
│   │                          PACKET_DATA.vhd                                │      │
│   │                                                                         │      │
│   │  Assembles 8-bit UART bytes into 512-bit Ethernet packets              │      │
│   │  Features:                                                              │      │
│   │  - 5ms timeout for partial packets                                      │      │
│   │  - Variable length support                                              │      │
│   │  - Byte boundary preservation                                           │      │
│   └───────────────────────────────────────────────────────────┬─────────────┘      │
│                                                               │                     │
│                                                               ▼                     │
│   ┌─────────────────────────────────────────────────────────────────────────┐      │
│   │                           ETH TX MUX                                    │      │
│   │                                                                         │      │
│   │  Selects between:                                                       │      │
│   │  - Config response packets (from UART_CONFIG_CONTROLLER)                │      │
│   │  - Data packets (from PACKET_DATA)                                      │──────┘
│   │                                                                         │
│   └─────────────────────────────────────────────────────────────────────────┘
│                                                                                     │
│   ┌─────────────────────────────────────────────────────────────────────────┐      │
│   │                            ILA_CHECK                                    │      │
│   │                         (Debug Probes)                                  │      │
│   └─────────────────────────────────────────────────────────────────────────┘      │
└─────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 6. Project Module Analysis

### 6.1 ETH_UART_system (Top Level)

**File:** `ETH_UART.vhd`

**Purpose:** Main system integration and data routing

**Key Functions:**
1. Clock and reset distribution
2. Port-based packet demultiplexing (0xCC vs 0xDD)
3. Ethernet TX multiplexing (config response vs data)
4. Module instantiation and interconnection

**Important Signals:**
```vhdl
-- Port demultiplexing
is_config_packet <= '1' WHEN UDP_DEST_PORT = x"00CC" ELSE '0';
is_data_packet   <= '1' WHEN UDP_DEST_PORT = x"00DD" ELSE '0';

-- TX multiplexing
DATA_TO_ETH_TX <= cfg_response_packet WHEN cfg_status_valid = '1' ELSE
                  packet_data_to_eth;
```

### 6.2 ETHERNET_SUB_SYSTEM

**File:** `ETHERNET_SUB_SYSTEM.vhd`

**Contains:**
- GLOBAL_CLOCK_RESET: Clock generation (50/100/125 MHz)
- TEMAC_WRAPPER: MAC core with RGMII interface
- ETHERNET_RX: UDP packet parser
- ETHERNET_TX: UDP packet builder
- AXI Stream interconnects (512-bit ↔ 8-bit conversion)

### 6.3 CTR_WR_FIFO (Data Fragmenter)

**File:** `CTR_WR_FIFO.vhd`

**Purpose:** Slice 512-bit Ethernet data into 8-bit UART bytes

**State Machine:**
```
IDLE ──► WRITE_PROCESS ──► FINISH ──► RELOAD ──► IDLE
  │           │               │          │
  │ DATA_NEW  │ Processing    │ Done     │ Ready for
  │ received  │ bytes         │          │ next beat
  └───────────┴───────────────┴──────────┴──────────
```

**Key Features:**
- Byte-aligned slicing (always 8-bit steps)
- Safety gap between writes (prevents FIFO overflow)
- BUSY signal for backpressure flow control

### 6.4 PACKET_DATA (Data Assembler)

**File:** `PACKET_DATA.vhd`

**Purpose:** Assemble 8-bit UART bytes into 512-bit Ethernet packets

**Key Features:**
- 5ms timeout: Auto-sends partial packets if no new data
- Variable length: Supports 1-64 byte payloads
- Byte boundary preservation for PC parsing

**Timeout Calculation:**
```vhdl
CONSTANT TIMEOUT_5MS : INTEGER := 250_000;  -- At 50 MHz
-- 5ms = 5,000,000 ns
-- Clock period = 20 ns
-- Count = 5,000,000 / 20 = 250,000
```

### 6.5 DRIVER_UART_TX_DYNAMIC

**File:** `driver_uart_tx_dynamic.vhd`

**Purpose:** UART transmitter with integrated FIFO

**State Machine:**
```
IDLE ──► FETCH_FIFO ──► WAIT_DATA ──► HANDSHAKE_START ──► WAIT_FINISH
  │          │             │               │                  │
  │ FIFO     │ Read        │ Latency       │ Start TX         │ TX done
  │ not      │ request     │ wait          │ handshake        │
  │ empty    │             │               │                  │
  └──────────┴─────────────┴───────────────┴──────────────────┘
```

**Safe Start Mechanism:**
```vhdl
CONSTANT SAFE_WAIT_CYCLES : INTEGER := CLK_FREQ / 100;  -- 10ms
-- Prevents noise-induced transmissions after reset
```

### 6.6 DRIVER_UART_RX_DYNAMIC

**File:** `driver_uart_rx_dynamic.vhd`

**Purpose:** UART receiver with integrated FIFO

**Components:**
1. `os_pulse_dynamic`: 16x oversampling pulse generator
2. `uart_rx_core_dynamic`: Deserializer with start bit detection
3. `FIFO`: Receive buffer

### 6.7 UART_CONFIG_CONTROLLER

**File:** `UART_CONFIG_CONTROLLER.vhd`

**Purpose:** Parse configuration commands and generate responses

**Protocol Handling:**
```vhdl
-- Command types
CONSTANT CMD_SET   : std_logic_vector := x"01";  -- Apply config
CONSTANT CMD_GET   : std_logic_vector := x"02";  -- Read config
CONSTANT CMD_RESET : std_logic_vector := x"03";  -- Reset to defaults
```

---

## 7. Data Flow Analysis

### 7.1 Downlink Path (PC → UART Device)

```
Step 1: PC sends UDP packet to port 0xDD
┌─────────────────────────────────────────────────────────────────┐
│ ETH Header │ IP Header │ UDP Header │ Payload (UART data)       │
│            │           │ Port=0xDD  │                           │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Step 2: RGMII PHY receives and sends to MAC
┌─────────────────────────────────────────────────────────────────┐
│ TEMAC_WRAPPER receives 8-bit AXI Stream                         │
│ axis_interconnect_8_512 converts to 512-bit                     │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Step 3: ETHERNET_RX parses packet
┌─────────────────────────────────────────────────────────────────┐
│ Extracts: UDP Port (0xDD), Payload length, Payload data         │
│ Outputs: DATA_FROM_ETH_RX (512-bit), COUNT_BYTE, UDP_DEST_PORT │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Step 4: Port demux routes to CTR_WR_FIFO
┌─────────────────────────────────────────────────────────────────┐
│ Port 0xDD detected → s_data_fifo_enable = '1'                   │
│ Data routed to CTR_WR_FIFO                                      │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Step 5: CTR_WR_FIFO slices data
┌─────────────────────────────────────────────────────────────────┐
│ 512-bit input → 8-bit output (one byte at a time)               │
│ Writes to UART TX FIFO                                          │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Step 6: DRIVER_UART_TX transmits
┌─────────────────────────────────────────────────────────────────┐
│ FIFO → Baud pulse → TX Core → TX_RS422 pin                      │
└─────────────────────────────────────────────────────────────────┘
```

### 7.2 Uplink Path (UART Device → PC)

```
Step 1: External device sends UART data
┌─────────────────────────────────────────────────────────────────┐
│ RX_RS422 pin receives serial data                               │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Step 2: DRIVER_UART_RX receives
┌─────────────────────────────────────────────────────────────────┐
│ Oversampling → Deserialize → FIFO                               │
│ Each byte stored in RX FIFO                                     │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Step 3: PACKET_DATA assembles
┌─────────────────────────────────────────────────────────────────┐
│ Reads bytes from FIFO                                           │
│ Assembles into 512-bit block                                    │
│ Triggers on: 64 bytes received OR 5ms timeout                   │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Step 4: ETH TX MUX selects
┌─────────────────────────────────────────────────────────────────┐
│ packet_wr_fifo_eth = '1' → Select PACKET_DATA output            │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Step 5: ETHERNET_TX builds packet
┌─────────────────────────────────────────────────────────────────┐
│ Adds: Ethernet header, IP header, UDP header (port 0xDD)        │
│ Calculates: Checksums, lengths                                  │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Step 6: TEMAC transmits
┌─────────────────────────────────────────────────────────────────┐
│ axis_interconnect_512_8 converts to 8-bit                       │
│ TEMAC_WRAPPER transmits via RGMII                               │
│ PC receives UDP packet on port 0xDD                             │
└─────────────────────────────────────────────────────────────────┘
```

---

## 8. Clock Domain Management

### 8.1 Clock Domains in Project

| Clock | Frequency | Generated By | Used By |
|-------|-----------|--------------|---------|
| CLK_50 | 50 MHz | GLOBAL_CLOCK_RESET | System logic, UART |
| CLK_125 | 125 MHz | GLOBAL_CLOCK_RESET | Ethernet MAC, RGMII |
| CLK_100 | 100 MHz | GLOBAL_CLOCK_RESET | AXI interconnects |
| RGMII_RXC | 125 MHz | External PHY | Receive path |

### 8.2 Clock Domain Crossing

The project uses Xilinx AXI interconnects for safe clock domain crossing:

```
ETH Domain (125 MHz)          System Domain (50 MHz)
        │                              │
        │   ┌─────────────────────┐    │
        └──►│  AXI Async FIFO     │────┘
            │  (Clock Crossing)   │
            └─────────────────────┘
```

---

## 9. Flow Control Mechanisms

### 9.1 Backpressure Flow Control

```
ETHERNET_RX ──DATA_NEW──► CTR_WR_FIFO ──WR_EN──► UART TX FIFO
                               │                      │
                          ◄──BUSY──               FIFO_FULL
                               │                      │
                               └──────────────────────┘
```

**Implementation in CTR_WR_FIFO:**
```vhdl
BUSY <= '1' WHEN (state = WRITE_PROCESS OR state = FINISH) ELSE '0';
```

When BUSY is high, ETHERNET_RX pauses data output.

### 9.2 FIFO Full Protection

**In CTR_WR_FIFO:**
```vhdl
-- Only write when FIFO not full
IF FIFO_FULL = '0' THEN
    WR_EN_FIFO <= '1';
    -- Write data
ELSE
    -- Wait, don't write
END IF;
```

---

## 10. Performance Analysis

### 10.1 Throughput Comparison

| Direction | Bottleneck | Max Data Rate | Bytes/Second |
|-----------|------------|---------------|--------------|
| ETH → UART | UART TX @ 921600 | 921600 bps | ~92,160 |
| UART → ETH | UART RX @ 921600 | 921600 bps | ~92,160 |
| Ethernet Only | 1 Gbps | 1,000 Mbps | ~125,000,000 |

**Speed Ratio:** Ethernet is ~1,360× faster than UART at maximum baud rate.

### 10.2 Latency Analysis

| Path Segment | Typical Latency |
|--------------|-----------------|
| PC → Ethernet PHY | ~1 µs |
| PHY → MAC | ~100 ns |
| MAC → Parser | ~200 ns |
| Parser → UART TX FIFO | ~100 ns |
| UART TX (per byte @ 115200) | ~87 µs |
| **Total (1 byte)** | ~88 µs |

### 10.3 Buffer Sizing

| Buffer | Size | Purpose |
|--------|------|---------|
| UART TX FIFO | 256 × 16-bit | Prevent overflow from fast ETH |
| UART RX FIFO | 256 × 16-bit | Buffer for packet assembly |
| ETH RX FIFO | In AXI interconnect | Buffering during processing |

---

# TIẾNG VIỆT

## Mục Lục

1. [Giới Thiệu](#1-giới-thiệu-1)
2. [Giao Thức Ethernet Chi Tiết](#2-giao-thức-ethernet-chi-tiết)
3. [Giao Thức UART Chi Tiết](#3-giao-thức-uart-chi-tiết)
4. [Chuẩn RS-422](#4-chuẩn-rs-422-1)
5. [Kiến Trúc FPGA](#5-kiến-trúc-fpga)
6. [Phân Tích Module Dự Án](#6-phân-tích-module-dự-án)
7. [Phân Tích Luồng Dữ Liệu](#7-phân-tích-luồng-dữ-liệu)
8. [Quản Lý Miền Clock](#8-quản-lý-miền-clock)
9. [Cơ Chế Điều Khiển Luồng](#9-cơ-chế-điều-khiển-luồng)
10. [Phân Tích Hiệu Suất](#10-phân-tích-hiệu-suất)

---

## 1. Giới Thiệu

### 1.1 Mục Đích Của Bộ Chuyển Đổi Giao Thức

Bộ chuyển đổi giao thức kết nối các chuẩn truyền thông khác nhau, cho phép:
- Tích hợp thiết bị cũ với mạng hiện đại
- Kết nối tự động hóa công nghiệp
- Giám sát và điều khiển từ xa
- Thu thập dữ liệu từ các nguồn đa dạng

### 1.2 Tại Sao FPGA Cho Chuyển Đổi Giao Thức?

| Tính năng | Ưu điểm FPGA | Hạn chế MCU |
|-----------|--------------|-------------|
| Xử lý song song | Song song phần cứng thực | Thực thi tuần tự |
| Độ chính xác thời gian | Độ chính xác nano giây | Độ chính xác micro giây |
| Độ trễ | Dưới micro giây | Mili giây (với HĐH) |
| Thông lượng | Nhiều Gbps | Bị giới hạn bởi CPU |
| Tính xác định | Thời gian đảm bảo | Ngắt HĐH ảnh hưởng |

---

## 2. Giao Thức Ethernet Chi Tiết

### 2.1 Ngữ Cảnh Mô Hình OSI

```
┌─────────────────────────────────────────────────────────────┐
│ Tầng 7: Ứng dụng    │ Dữ liệu người dùng, lệnh cấu hình    │
├─────────────────────────────────────────────────────────────┤
│ Tầng 4: Giao vận    │ UDP - Cổng 0xCC (cấu hình), 0xDD     │
├─────────────────────────────────────────────────────────────┤
│ Tầng 3: Mạng        │ IP - Địa chỉ 192.168.1.10            │
├─────────────────────────────────────────────────────────────┤
│ Tầng 2: Liên kết    │ Ethernet MAC - D0:D0:D0:D0:D0:D0     │
├─────────────────────────────────────────────────────────────┤
│ Tầng 1: Vật lý      │ RGMII - 1 Gbps, PHY RTL8211          │
└─────────────────────────────────────────────────────────────┘
```

### 2.2 Cấu Trúc Khung Ethernet

```
┌────────┬─────┬──────────┬──────────┬───────────┬─────────────┬───────┐
│Preamble│ SFD │ Dest MAC │ Src MAC  │ EtherType │   Payload   │  FCS  │
│7 bytes │1 B  │ 6 bytes  │ 6 bytes  │  2 bytes  │ 46-1500 B   │4 bytes│
└────────┴─────┴──────────┴──────────┴───────────┴─────────────┴───────┘

Chi tiết trường:
- Preamble: Mẫu 10101010... để đồng bộ clock
- SFD: 10101011, đánh dấu bắt đầu khung
- Dest MAC: Địa chỉ phần cứng đích (6 bytes)
- Src MAC: Địa chỉ phần cứng nguồn (6 bytes)
- EtherType: 0x0800 cho IPv4
- Payload: Gói IP (chứa datagram UDP)
- FCS: Chuỗi kiểm tra khung (CRC-32)
```

---

## 3. Giao Thức UART Chi Tiết

### 3.1 Định Dạng Khung UART

```
        ┌─── Chu kỳ bit = 1/Baud Rate ───┐
        │                                │
        ▼                                ▼
  ┌─────┐     ┌─────┐     ┌─────┐     ┌─────┐     ┌─────┐     ┌─────────────────────
  │     │     │     │     │     │     │     │     │     │     │
──┘     └─────┘     └─────┘     └─────┘     └─────┘     └─────┘
  Idle  Start   D0     D1     D2     D3     D4     D5     D6     D7    Stop    Idle
  (1)    (0)                    (8 Bit Dữ Liệu - LSB trước)           (1)      (1)

  CAO  ────────────────────────────────────────────────────────────────────────────
  (1)                                                                              
        ┌─────┐                                                       ┌───────────
        │     │                                                       │
  THẤP  │     └─────┬─────┬─────┬─────┬─────┬─────┬─────┬─────┬─────┬─┘
  (0) ──┘           │ D0  │ D1  │ D2  │ D3  │ D4  │ D5  │ D6  │ D7  │
                    └─────┴─────┴─────┴─────┴─────┴─────┴─────┴─────┘
        │           │                                           │     │
        │           └────────────── 8 Bit Dữ Liệu ──────────────┘     │
        │                                                             │
        └── Bit Start (luôn THẤP/0)                    Bit Stop ──────┘
                                                       (luôn CAO/1)

Thời Gian Khung Chi Tiết:
┌──────────────────────────────────────────────────────────────────────────────────┐
│                                                                                  │
│  IDLE ─────┐                                                         ┌───── IDLE│
│  (CAO)     │                                                         │   (CAO)  │
│            │    ┌───┐   ┌───┐       ┌───┐   ┌───┐   ┌───┐   ┌───┐   │          │
│            │    │   │   │   │       │   │   │   │   │   │   │   │   │          │
│            └────┘   └───┘   └───────┘   └───┘   └───┘   └───┘   └───┘          │
│            Start  D0    D1    D2    D3    D4    D5    D6    D7   Stop          │
│            (THẤP) (1)   (0)   (1)   (0)   (1)   (0)   (1)   (0)  (CAO)          │
│                                                                                  │
│  Ví dụ: Truyền 0x55 = 01010101 (nhị phân)                                       │
│                                                                                  │
└──────────────────────────────────────────────────────────────────────────────────┘

Điểm Chính:
- Trạng thái nghỉ: Đường dây ở mức CAO (logic 1)
- Bit start: Cạnh xuống từ CAO sang THẤP (logic 0) - đánh dấu bắt đầu khung
- Bit dữ liệu: 8 bit được truyền LSB trước, có thể CAO hoặc THẤP
- Bit stop: Trở về mức CAO (logic 1) - đánh dấu kết thúc khung
- Bit parity tùy chọn có thể được chèn trước bit stop
```

### 3.2 Tốc Độ Baud Và Thời Gian

| Baud Rate | Chu kỳ bit (µs) | Thời gian byte (8N1) | Bytes/Giây |
|-----------|-----------------|----------------------|------------|
| 9600 | 104.167 | 1.042 ms | ~960 |
| 19200 | 52.083 | 521 µs | ~1920 |
| 38400 | 26.042 | 260 µs | ~3840 |
| 57600 | 17.361 | 174 µs | ~5760 |
| 115200 | 8.681 | 86.8 µs | ~11520 |
| 230400 | 4.340 | 43.4 µs | ~23040 |
| 460800 | 2.170 | 21.7 µs | ~46080 |
| 921600 | 1.085 | 10.85 µs | ~92160 |

### 3.3 Tạo Baud Rate

Dự án sử dụng tạo baud rate động trong `baud_pulse_dynamic.vhd`:

```
Công thức: Bộ chia Baud = CLK_FREQ / BAUD_RATE

Ví dụ ở clock 50 MHz, baud 115200:
Bộ chia = 50,000,000 / 115,200 = 434 chu kỳ clock mỗi bit

Triển khai dựa trên bộ đếm:
- Bộ đếm tăng mỗi chu kỳ clock
- Khi bộ đếm đạt đến bộ chia, tạo xung và reset
- Xung kích hoạt lấy mẫu/truyền bit
```

**Triển Khai Trong Dự Án:** `baud_pulse_dynamic.vhd`
```vhdl
-- Logic đơn giản hóa
PROCESS(CLK)
BEGIN
    IF rising_edge(CLK) THEN
        IF counter >= divisor THEN
            counter <= 0;
            baud_pulse <= '1';
        ELSE
            counter <= counter + 1;
            baud_pulse <= '0';
        END IF;
    END IF;
END PROCESS;
```

### 3.4 Lấy Mẫu Oversampling Cho Nhận Dữ Liệu

Bộ nhận UART sử dụng lấy mẫu 16x để phát hiện chính xác ranh giới bit:

```
                    ┌─────────── 16 mẫu mỗi bit ───────────┐
                    │  1  2  3  4  5  6  7  8  9 10 11 12 13 14 15 16  │
Chu kỳ bit:         ╔═══════════════════════════════════════════════════╗
                    ║                                                   ║
                    ║        Lấy mẫu ở giữa (mẫu 8-9)                   ║
                    ║               ↓                                   ║
                    ║           ████████                                ║
                    ╚═══════════════════════════════════════════════════╝

Lợi ích:
- Phát hiện cạnh bit start chính xác hơn
- Lấy mẫu dữ liệu ở giữa bit (điểm ổn định nhất)
- Chịu được sự khác biệt tần số clock (±3%)
```

**Triển Khai Trong Dự Án:** `os_pulse_dynamic.vhd`
- Tạo 16 xung mỗi chu kỳ bit
- Được sử dụng bởi `uart_rx_core_dynamic.vhd` để lấy mẫu

### 3.5 Tính Toán Parity

```
Dữ liệu: 0x55 = 01010101 (nhị phân)

Parity Chẵn: Số bit 1 phải là chẵn
- Số bit 1 trong dữ liệu: 4 (đã chẵn)
- Bit parity: 0
- Truyền: 01010101 + 0 = 010101010

Parity Lẻ: Số bit 1 phải là lẻ
- Số bit 1 trong dữ liệu: 4 (chẵn, cần lẻ)
- Bit parity: 1
- Truyền: 01010101 + 1 = 010101011
```

---

## 4. Chuẩn RS-422

### 4.1 Nguyên Lý Tín Hiệu Vi Sai

```
Đơn cực (RS-232):               Vi sai (RS-422):
                                 
    TX ────────────────────       TX+ ────┐       ┌────
         Nhiễu ảnh hưởng                  │       │
                                  TX- ────┴───────┴────
                                  
                                   Bộ thu so sánh TX+ và TX-
                                   Nhiễu ảnh hưởng cả hai đều → triệt tiêu
```

### 4.2 Thông Số Điện

| Tham số | RS-232 | RS-422 |
|---------|--------|--------|
| Tín hiệu | Đơn cực | Vi sai |
| Dao động điện áp | ±3V đến ±15V | ±2V đến ±6V |
| Khoảng cách tối đa | 15 m | 1200 m |
| Tốc độ tối đa | 20 kbps | 10 Mbps |
| Số bộ thu tối đa | 1 | 10 |
| Chống nhiễu | Thấp | Cao (CMRR >40dB) |

### 4.3 Cấu Trúc Kết Nối

```
Điểm-Điểm (Dự Án Này):

  Driver ─────────TX+──────────────────RX+─────────── Receiver
  (FPGA)  ─────────TX-──────────────────RX-─────────── (Thiết bị)
          ─────────GND─────────────────GND───────────

Đa Điểm (Khả năng RS-422):

  Driver ─────────TX+──────┬───────────RX+───────── Receiver 1
  (Master) ────────TX-─────┼───────────RX-─────────
                           │
                           ├───────────RX+───────── Receiver 2
                           │───────────RX-─────────
                           │
                           └───────────RX+───────── Receiver N
                            ───────────RX-─────────
```

---

## 5. Kiến Trúc FPGA

### 5.1 Sơ Đồ Khối Hệ Thống

```
┌─────────────────────────────────────────────────────────────────────────────────────┐
│                              ETH_UART_system (Cấp Cao Nhất)                         │
│                                    ETH_UART.vhd                                     │
│                                                                                     │
│  ┌─────────────────────────────────────────────────────────────────────────────┐   │
│  │                         ETHERNET_SUB_SYSTEM                                  │   │
│  │                      ETHERNET_SUB_SYSTEM.vhd                                 │   │
│  │  ┌───────────────┐  ┌───────────────┐  ┌─────────────┐  ┌─────────────────┐ │   │
│  │  │ GLOBAL_CLOCK  │  │ TEMAC_WRAPPER │  │ ETHERNET_RX │  │   ETHERNET_TX   │ │   │
│  │  │    _RESET     │  │  (MAC+RGMII)  │  │ (Phân tích) │  │  (Đóng gói)     │ │   │
│  │  │               │  │               │  │             │  │                 │ │   │
│  │  │ Tạo ra:       │  │ Xilinx IP     │  │ Trích xuất: │  │ Xây dựng:       │ │   │
│  │  │ - CLK_50      │  │ - AXI Stream  │  │ - Cổng UDP  │  │ - Header ETH    │ │   │
│  │  │ - CLK_125     │  │ - RGMII I/O   │  │ - Payload   │  │ - Header IP     │ │   │
│  │  │ - CLK_100     │  │               │  │ - Độ dài    │  │ - Header UDP    │ │   │
│  │  └───────────────┘  └───────────────┘  └─────────────┘  └─────────────────┘ │   │
│  │        │                   │                  │                  ▲          │   │
│  │        │ Clocks            │ AXI Stream       │ Dữ liệu 512-bit  │          │   │
│  │        ▼                   ▼                  ▼                  │          │   │
│  └─────────────────────────────────────────────────────────────────────────────┘   │
│                                       │                             │               │
│                      ┌────────────────┴────────────────┐           │               │
│                      │  Bộ Phân Kênh Theo Cổng         │           │               │
│                      │         (0xCC vs 0xDD)          │           │               │
│                      └────────────────┬────────────────┘           │               │
│                     ╱                 │                 ╲          │               │
│                    ╱                  │                  ╲         │               │
│   ┌───────────────────────┐ ┌─────────────────────┐ ┌──────────────────────┐      │
│   │ UART_CONFIG_          │ │ UART_CONFIG_        │ │    CTR_WR_FIFO       │      │
│   │ CONTROLLER            │ │ REGISTERS           │ │                      │      │
│   │                       │ │                     │ │ Cắt 512-bit thành    │      │
│   │ Phân tích gói cấu hình│ │ Lưu trữ:            │ │ byte UART 8-bit      │      │
│   │ (Header, Lệnh,        │ │ - Baud Rate         │ │                      │      │
│   │  Baud, Parity, v.v.)  │ │ - Chế độ Parity     │ │ Tính năng:           │      │
│   │                       │ │ - Frame Bits        │ │ - Căn chỉnh byte     │      │
│   │ Tạo gói phản hồi      │ │ - Data Depth        │ │ - Khoảng an toàn     │      │
│   │ trạng thái            │ │                     │ │ - Kiểm tra FIFO đầy  │      │
│   └───────────────────────┘ └─────────┬───────────┘ └──────────┬───────────┘      │
│            │                          │                        │                   │
│            │ Cấu hình                 │ Tham số                │ WR_EN + Dữ liệu   │
│            ▼                          ▼                        ▼                   │
│   ┌─────────────────────────────────────────────────────────────────────────┐      │
│   │                        DRIVER_UART_TX_DYNAMIC                           │      │
│   │                       driver_uart_tx_dynamic.vhd                        │      │
│   │  ┌─────────────┐    ┌─────────────────────┐    ┌─────────────────────┐ │      │
│   │  │    FIFO     │───►│  baud_pulse_dynamic │───►│ uart_tx_core_dynamic│─┼──────┼──► TX_RS422
│   │  │  (Bộ đệm)   │    │  (Tạo Baud Rate)    │    │  (Tuần tự hóa)      │ │      │
│   │  └─────────────┘    └─────────────────────┘    └─────────────────────┘ │      │
│   └─────────────────────────────────────────────────────────────────────────┘      │
│                                                                                     │
│   ┌─────────────────────────────────────────────────────────────────────────┐      │
│   │                        DRIVER_UART_RX_DYNAMIC                           │      │
│   │                       driver_uart_rx_dynamic.vhd                        │      │
│   │  ┌─────────────────────┐    ┌─────────────────────┐    ┌─────────────┐ │      │
│   │  │  os_pulse_dynamic   │───►│ uart_rx_core_dynamic│───►│    FIFO     │ │◄─────┼── RX_RS422
│   │  │  (Lấy mẫu 16x)      │    │  (Giải tuần tự)     │    │  (Bộ đệm)   │ │      │
│   │  └─────────────────────┘    └─────────────────────┘    └─────────────┘ │      │
│   └───────────────────────────────────────────────────────────┬─────────────┘      │
│                                                               │                     │
│                                                               ▼                     │
│   ┌─────────────────────────────────────────────────────────────────────────┐      │
│   │                            PACKET_DATA                                  │      │
│   │                          PACKET_DATA.vhd                                │      │
│   │                                                                         │      │
│   │  Đóng gói byte UART 8-bit thành gói Ethernet 512-bit                   │      │
│   │  Tính năng:                                                             │      │
│   │  - Timeout 5ms cho gói không đầy đủ                                     │      │
│   │  - Hỗ trợ độ dài thay đổi                                               │      │
│   │  - Bảo toàn ranh giới byte                                              │      │
│   └───────────────────────────────────────────────────────────┬─────────────┘      │
│                                                               │                     │
│                                                               ▼                     │
│   ┌─────────────────────────────────────────────────────────────────────────┐      │
│   │                           ETH TX MUX                                    │      │
│   │                                                                         │      │
│   │  Chọn giữa:                                                             │      │
│   │  - Gói phản hồi cấu hình (từ UART_CONFIG_CONTROLLER)                    │      │
│   │  - Gói dữ liệu (từ PACKET_DATA)                                         │──────┘
│   │                                                                         │
│   └─────────────────────────────────────────────────────────────────────────┘
│                                                                                     │
│   ┌─────────────────────────────────────────────────────────────────────────┐      │
│   │                            ILA_CHECK                                    │      │
│   │                         (Probe Gỡ Lỗi)                                  │      │
│   └─────────────────────────────────────────────────────────────────────────┘      │
└─────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 6. Phân Tích Module Dự Án

### 6.1 ETH_UART_system (Cấp Cao Nhất)

**File:** `ETH_UART.vhd`

**Mục đích:** Tích hợp hệ thống chính và định tuyến dữ liệu

**Chức năng chính:**
1. Phân phối clock và reset
2. Phân kênh gói tin theo cổng (0xCC vs 0xDD)
3. Ghép kênh Ethernet TX (phản hồi cấu hình vs dữ liệu)
4. Khởi tạo và kết nối các module

**Tín hiệu quan trọng:**
```vhdl
-- Phân kênh theo cổng
is_config_packet <= '1' WHEN UDP_DEST_PORT = x"00CC" ELSE '0';
is_data_packet   <= '1' WHEN UDP_DEST_PORT = x"00DD" ELSE '0';

-- Ghép kênh TX
DATA_TO_ETH_TX <= cfg_response_packet WHEN cfg_status_valid = '1' ELSE
                  packet_data_to_eth;
```

### 6.2 ETHERNET_SUB_SYSTEM

**File:** `ETHERNET_SUB_SYSTEM.vhd`

**Bao gồm:**
- GLOBAL_CLOCK_RESET: Tạo clock (50/100/125 MHz)
- TEMAC_WRAPPER: Lõi MAC với giao diện RGMII
- ETHERNET_RX: Bộ phân tích gói UDP
- ETHERNET_TX: Bộ đóng gói UDP
- AXI Stream interconnects (chuyển đổi 512-bit ↔ 8-bit)

### 6.3 CTR_WR_FIFO (Bộ Phân Mảnh Dữ Liệu)

**File:** `CTR_WR_FIFO.vhd`

**Mục đích:** Cắt dữ liệu Ethernet 512-bit thành các byte UART 8-bit

**Máy trạng thái:**
```
IDLE ──► WRITE_PROCESS ──► FINISH ──► RELOAD ──► IDLE
  │           │               │          │
  │ DATA_NEW  │ Xử lý         │ Xong     │ Sẵn sàng
  │ nhận được │ các byte      │          │ cho beat tiếp
  └───────────┴───────────────┴──────────┴──────────
```

**Tính năng chính:**
- Cắt thẳng theo byte (luôn bước 8-bit)
- Khoảng trống an toàn giữa các lần ghi (ngăn tràn FIFO)
- Tín hiệu BUSY cho điều khiển luồng backpressure

### 6.4 PACKET_DATA (Bộ Đóng Gói Dữ Liệu)

**File:** `PACKET_DATA.vhd`

**Mục đích:** Đóng gói các byte UART 8-bit thành gói Ethernet 512-bit

**Tính năng chính:**
- Timeout 5ms: Tự động gửi gói tin không đầy đủ nếu không có dữ liệu mới
- Hỗ trợ độ dài thay đổi: 1-64 byte payload
- Bảo toàn ranh giới byte cho PC phân tích

**Tính toán Timeout:**
```vhdl
CONSTANT TIMEOUT_5MS : INTEGER := 250_000;  -- Ở 50 MHz
-- 5ms = 5,000,000 ns
-- Chu kỳ clock = 20 ns
-- Đếm = 5,000,000 / 20 = 250,000
```

### 6.5 DRIVER_UART_TX_DYNAMIC

**File:** `driver_uart_tx_dynamic.vhd`

**Mục đích:** Bộ phát UART với FIFO tích hợp

**Máy trạng thái:**
```
IDLE ──► FETCH_FIFO ──► WAIT_DATA ──► HANDSHAKE_START ──► WAIT_FINISH
  │          │             │               │                  │
  │ FIFO     │ Yêu cầu     │ Chờ           │ Bắt đầu TX       │ TX xong
  │ không    │ đọc         │ độ trễ        │ bắt tay          │
  │ rỗng     │             │               │                  │
  └──────────┴─────────────┴───────────────┴──────────────────┘
```

**Cơ chế khởi động an toàn:**
```vhdl
CONSTANT SAFE_WAIT_CYCLES : INTEGER := CLK_FREQ / 100;  -- 10ms
-- Ngăn truyền do nhiễu sau reset
```

### 6.6 DRIVER_UART_RX_DYNAMIC

**File:** `driver_uart_rx_dynamic.vhd`

**Mục đích:** Bộ nhận UART với FIFO tích hợp

**Các thành phần:**
1. `os_pulse_dynamic`: Tạo xung lấy mẫu 16x
2. `uart_rx_core_dynamic`: Bộ giải tuần tự với phát hiện bit start
3. `FIFO`: Bộ đệm nhận

### 6.7 UART_CONFIG_CONTROLLER

**File:** `UART_CONFIG_CONTROLLER.vhd`

**Mục đích:** Phân tích lệnh cấu hình và tạo phản hồi

**Xử lý giao thức:**
```vhdl
-- Các loại lệnh
CONSTANT CMD_SET   : std_logic_vector := x"01";  -- Áp dụng cấu hình
CONSTANT CMD_GET   : std_logic_vector := x"02";  -- Đọc cấu hình
CONSTANT CMD_RESET : std_logic_vector := x"03";  -- Reset về mặc định
```

---

## 7. Phân Tích Luồng Dữ Liệu

### 7.1 Đường Downlink (PC → Thiết Bị UART)

```
Bước 1: PC gửi gói UDP đến cổng 0xDD
┌─────────────────────────────────────────────────────────────────┐
│ Header ETH │ Header IP │ Header UDP │ Payload (dữ liệu UART)    │
│            │           │ Cổng=0xDD  │                           │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Bước 2: PHY RGMII nhận và gửi đến MAC
┌─────────────────────────────────────────────────────────────────┐
│ TEMAC_WRAPPER nhận AXI Stream 8-bit                              │
│ axis_interconnect_8_512 chuyển đổi sang 512-bit                  │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Bước 3: ETHERNET_RX phân tích gói
┌─────────────────────────────────────────────────────────────────┐
│ Trích xuất: Cổng UDP (0xDD), Độ dài payload, Dữ liệu payload    │
│ Đầu ra: DATA_FROM_ETH_RX (512-bit), COUNT_BYTE, UDP_DEST_PORT   │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Bước 4: Bộ phân kênh cổng định tuyến đến CTR_WR_FIFO
┌─────────────────────────────────────────────────────────────────┐
│ Phát hiện cổng 0xDD → s_data_fifo_enable = '1'                   │
│ Dữ liệu định tuyến đến CTR_WR_FIFO                               │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Bước 5: CTR_WR_FIFO cắt dữ liệu
┌─────────────────────────────────────────────────────────────────┐
│ Đầu vào 512-bit → Đầu ra 8-bit (từng byte một)                   │
│ Ghi vào UART TX FIFO                                             │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Bước 6: DRIVER_UART_TX truyền
┌─────────────────────────────────────────────────────────────────┐
│ FIFO → Xung baud → Lõi TX → Chân TX_RS422                        │
└─────────────────────────────────────────────────────────────────┘
```

### 7.2 Đường Uplink (Thiết Bị UART → PC)

```
Bước 1: Thiết bị bên ngoài gửi dữ liệu UART
┌─────────────────────────────────────────────────────────────────┐
│ Chân RX_RS422 nhận dữ liệu nối tiếp                              │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Bước 2: DRIVER_UART_RX nhận
┌─────────────────────────────────────────────────────────────────┐
│ Lấy mẫu → Giải tuần tự → FIFO                                    │
│ Mỗi byte được lưu trong RX FIFO                                  │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Bước 3: PACKET_DATA đóng gói
┌─────────────────────────────────────────────────────────────────┐
│ Đọc byte từ FIFO                                                 │
│ Đóng gói thành khối 512-bit                                      │
│ Kích hoạt khi: 64 byte nhận được HOẶC timeout 5ms                │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Bước 4: ETH TX MUX chọn
┌─────────────────────────────────────────────────────────────────┐
│ packet_wr_fifo_eth = '1' → Chọn đầu ra PACKET_DATA               │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Bước 5: ETHERNET_TX xây dựng gói
┌─────────────────────────────────────────────────────────────────┐
│ Thêm: Header Ethernet, Header IP, Header UDP (cổng 0xDD)         │
│ Tính toán: Checksums, độ dài                                     │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
Bước 6: TEMAC truyền
┌─────────────────────────────────────────────────────────────────┐
│ axis_interconnect_512_8 chuyển đổi sang 8-bit                    │
│ TEMAC_WRAPPER truyền qua RGMII                                   │
│ PC nhận gói UDP trên cổng 0xDD                                   │
└─────────────────────────────────────────────────────────────────┘
```

---

## 8. Quản Lý Miền Clock

### 8.1 Các Miền Clock Trong Dự Án

| Clock | Tần số | Tạo bởi | Sử dụng bởi |
|-------|--------|---------|-------------|
| CLK_50 | 50 MHz | GLOBAL_CLOCK_RESET | Logic hệ thống, UART |
| CLK_125 | 125 MHz | GLOBAL_CLOCK_RESET | Ethernet MAC, RGMII |
| CLK_100 | 100 MHz | GLOBAL_CLOCK_RESET | AXI interconnects |
| RGMII_RXC | 125 MHz | PHY bên ngoài | Đường nhận |

### 8.2 Vượt Qua Miền Clock

Dự án sử dụng AXI interconnects của Xilinx để vượt qua miền clock an toàn:

```
Miền ETH (125 MHz)          Miền Hệ Thống (50 MHz)
        │                              │
        │   ┌─────────────────────┐    │
        └──►│  AXI Async FIFO     │────┘
            │  (Vượt Clock)       │
            └─────────────────────┘
```

---

## 9. Cơ Chế Điều Khiển Luồng

### 9.1 Điều Khiển Luồng Backpressure

```
ETHERNET_RX ──DATA_NEW──► CTR_WR_FIFO ──WR_EN──► UART TX FIFO
                               │                      │
                          ◄──BUSY──               FIFO_FULL
                               │                      │
                               └──────────────────────┘
```

**Triển khai trong CTR_WR_FIFO:**
```vhdl
BUSY <= '1' WHEN (state = WRITE_PROCESS OR state = FINISH) ELSE '0';
```

Khi BUSY là cao, ETHERNET_RX tạm dừng đầu ra dữ liệu.

### 9.2 Bảo Vệ FIFO Đầy

**Trong CTR_WR_FIFO:**
```vhdl
-- Chỉ ghi khi FIFO chưa đầy
IF FIFO_FULL = '0' THEN
    WR_EN_FIFO <= '1';
    -- Ghi dữ liệu
ELSE
    -- Chờ, không ghi
END IF;
```

---

## 10. Phân Tích Hiệu Suất

### 10.1 So Sánh Thông Lượng

| Hướng | Nút thắt | Tốc độ tối đa | Bytes/Giây |
|-------|----------|---------------|------------|
| ETH → UART | UART TX @ 921600 | 921600 bps | ~92,160 |
| UART → ETH | UART RX @ 921600 | 921600 bps | ~92,160 |
| Chỉ Ethernet | 1 Gbps | 1,000 Mbps | ~125,000,000 |

**Tỷ lệ tốc độ:** Ethernet nhanh hơn UART ~1,360 lần ở baud rate tối đa.

### 10.2 Phân Tích Độ Trễ

| Phân đoạn đường | Độ trễ điển hình |
|-----------------|------------------|
| PC → Ethernet PHY | ~1 µs |
| PHY → MAC | ~100 ns |
| MAC → Bộ phân tích | ~200 ns |
| Bộ phân tích → UART TX FIFO | ~100 ns |
| UART TX (mỗi byte @ 115200) | ~87 µs |
| **Tổng (1 byte)** | ~88 µs |

### 10.3 Kích Thước Bộ Đệm

| Bộ đệm | Kích thước | Mục đích |
|--------|------------|----------|
| UART TX FIFO | 256 × 16-bit | Ngăn tràn từ ETH nhanh |
| UART RX FIFO | 256 × 16-bit | Đệm cho đóng gói |
| ETH RX FIFO | Trong AXI interconnect | Đệm khi xử lý |

---

*Cập nhật lần cuối: 2025/11/27*
