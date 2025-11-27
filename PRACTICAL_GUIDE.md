# Practical Guide - Detailed Implementation Guide

**Author:** TRI HIEU LE  
**Project:** ETH_UART Converter

---

# ENGLISH

## Table of Contents

1. [Introduction](#1-introduction)
2. [Understanding the System](#2-understanding-the-system)
3. [Prerequisites - What You Need](#3-prerequisites---what-you-need)
4. [Hardware Setup - Step by Step](#4-hardware-setup---step-by-step)
5. [FPGA Programming - Detailed Guide](#5-fpga-programming---detailed-guide)
6. [Software Installation - Complete Guide](#6-software-installation---complete-guide)
7. [Network Configuration - In Detail](#7-network-configuration---in-detail)
8. [Loopback Testing - Self-Test Mode](#8-loopback-testing---self-test-mode)
9. [External UART Communication](#9-external-uart-communication)
10. [UART Configuration Protocol](#10-uart-configuration-protocol)
11. [Troubleshooting - Common Problems](#11-troubleshooting---common-problems)
12. [Advanced Usage](#12-advanced-usage)

---

## 1. Introduction

### 1.1 What is this System?

This ETH_UART Converter is a hardware device that translates data between two different communication protocols:

- **Ethernet (ETH)**: Fast network communication (1 Gbps) used by computers
- **UART (RS-422)**: Serial communication (up to 921600 baud) used by industrial devices

### 1.2 Why Do We Need This?

Many industrial devices (sensors, controllers, PLCs) use UART/RS-422 communication. This converter allows you to:

1. **Control UART devices from your computer** via Ethernet
2. **Monitor data from UART devices** on your computer screen
3. **Configure UART parameters** (baud rate, parity) remotely

### 1.3 System Overview

```
┌──────────────────┐                    ┌─────────────────────────┐                    ┌──────────────────┐
│                  │   Ethernet Cable   │                         │   RS-422 Cable     │                  │
│   Your Computer  │◄──────────────────►│   FPGA Converter Board  │◄──────────────────►│   UART Device    │
│   (PC/Laptop)    │   (Fast, 1 Gbps)   │   (The magic happens    │   (Slower, Serial) │   (Sensor, PLC)  │
│                  │                    │    here!)               │                    │                  │
└──────────────────┘                    └─────────────────────────┘                    └──────────────────┘
```

### 1.4 Data Flow Explanation

**Sending data to UART device (Downlink):**
```
PC → Ethernet → FPGA → UART → Device
```

**Receiving data from UART device (Uplink):**
```
Device → UART → FPGA → Ethernet → PC
```

---

## 2. Understanding the System

### 2.1 What is FPGA?

FPGA (Field Programmable Gate Array) is a special type of chip that can be programmed to perform specific hardware functions. Unlike a regular processor, FPGA can:

- Process data in parallel (very fast)
- Have precise timing control
- Be reconfigured for different tasks

### 2.2 What is UART?

UART (Universal Asynchronous Receiver/Transmitter) is a serial communication protocol. Key characteristics:

- **Asynchronous**: No clock signal shared between devices
- **Serial**: Data sent one bit at a time
- **Parameters**: Baud rate, data bits, parity, stop bits

Example UART transmission at 115200 baud:
```
  IDLE ─────┐                                                         ┌───── IDLE
  (HIGH)    │                                                         │   (HIGH)
            │    ┌───┐   ┌───┐       ┌───┐   ┌───┐   ┌───┐   ┌───┐   │
            │    │   │   │   │       │   │   │   │   │   │   │   │   │
            └────┘   └───┘   └───────┘   └───┘   └───┘   └───┘   └───┘
            Start  D0    D1    D2    D3    D4    D5    D6    D7   Stop
            (LOW)  (1)   (0)   (1)   (0)   (1)   (0)   (1)   (0)  (HIGH)

Key Points:
- Idle state: Line stays HIGH (logic 1)
- Start bit: Falling edge from HIGH to LOW (logic 0) - marks frame start
- Data bits: 8 bits transmitted LSB first
- Stop bit: Returns to HIGH (logic 1) - marks frame end
```

### 2.3 What is RS-422?

RS-422 is an electrical standard for UART that uses differential signaling:

- **Two wires per signal**: TX+ and TX- (or RX+ and RX-)
- **Better noise immunity**: Works in industrial environments
- **Longer distances**: Up to 1200 meters (vs 15m for RS-232)

```
RS-422 Signal (Differential):

TX+ ────┐       ┌────────┐       ┌────
        │       │        │       │
TX- ────┴───────┴────────┴───────┴────

When TX+ > TX- → Logic '1'
When TX+ < TX- → Logic '0'
```

### 2.4 What is Ethernet?

Ethernet is a high-speed network technology. This project uses:

- **RGMII Interface**: Connection between FPGA and Ethernet PHY chip
- **UDP Protocol**: For simple, fast data transfer
- **Raw Packets**: For maximum control over data

---

## 3. Prerequisites - What You Need

### 3.1 Hardware Components

| Component | Description | Where to Get |
|-----------|-------------|--------------|
| **FPGA Board** | Xilinx Artix-7 based (A7-LITE recommended) | Taobao, AliExpress |
| **Ethernet PHY** | RTL8211 (usually included on board) | On FPGA board |
| **JTAG Programmer** | Xilinx Platform Cable USB or compatible | Xilinx, Digilent |
| **Ethernet Cable** | Cat5e or Cat6, RJ45 connectors | Any electronics store |
| **RS-422 Cable** | 4-wire: TX+, TX-, RX+, RX- | Custom or purchase |
| **Power Supply** | 5V DC, 2A minimum | Included with board |
| **Computer** | Windows 10/11, with Ethernet port | Your PC |

### 3.2 Software Requirements

| Software | Version | Purpose | Download Link |
|----------|---------|---------|---------------|
| Vivado Design Suite | 2020.1 or later | FPGA programming | [Xilinx](https://www.xilinx.com/support/download.html) |
| Qt Framework | 6.0 or later | Desktop application | [Qt](https://www.qt.io/download) |
| Npcap | Latest | Raw packet capture | [Npcap](https://npcap.com/#download) |
| Npcap SDK | Latest | Development library | [Npcap SDK](https://npcap.com/#download) |
| Qt Creator | Latest (with Qt) | IDE for Qt | [Qt](https://www.qt.io/download) |

### 3.3 Knowledge Prerequisites

You should understand:
- Basic computer networking (IP address, MAC address)
- How to use Windows Command Prompt
- Basic file management (copy, extract files)

---

## 4. Hardware Setup - Step by Step

### 4.1 Unboxing and Inspection

Before connecting anything:

1. Check all components are present
2. Inspect for physical damage
3. Identify all ports and connectors

```
FPGA Board Layout (A7-LITE Example):
┌────────────────────────────────────────────────────────────────┐
│                                                                │
│  ┌──────┐                                        ┌──────────┐  │
│  │ JTAG │  ○ LED1    ○ LED2                      │ Ethernet │  │
│  │ Port │                                        │   RJ45   │  │
│  └──────┘                                        └──────────┘  │
│                                                                │
│  ┌────────────────────────────────────────────┐                │
│  │                                            │                │
│  │            FPGA Chip (Artix-7)             │    ○ LED3     │
│  │                                            │                │
│  └────────────────────────────────────────────┘                │
│                                                                │
│  ┌──────┐   ┌───────────────────────────────────┐   ┌──────┐  │
│  │ PWR  │   │         GPIO Headers              │   │ USB  │  │
│  │ Jack │   │   (RS-422 pins: V2=TX, U2=RX)     │   │ Port │  │
│  └──────┘   └───────────────────────────────────┘   └──────┘  │
│                                                                │
└────────────────────────────────────────────────────────────────┘
```

### 4.2 Power Connection

**Step 1**: Connect power supply
```
Power Supply (5V 2A) ────────► Power Jack on FPGA Board
```

**Step 2**: Verify power LED
- The power LED (usually red or green) should turn ON
- If not, check:
  - Power supply is plugged into wall outlet
  - Correct voltage (5V, not 12V!)
  - Power jack is fully inserted

### 4.3 JTAG Programmer Connection

**Step 1**: Connect programmer to computer
```
JTAG Programmer ──── USB Cable ────► Computer USB Port
```

**Step 2**: Connect programmer to FPGA board
```
JTAG Programmer ──── JTAG Cable ────► FPGA Board JTAG Port
```

**Important**: Make sure the cable orientation is correct. The cable has a notch/key that matches the port.

### 4.4 Ethernet Connection

**Direct Connection (Recommended for testing):**
```
Computer Ethernet Port ──── Ethernet Cable ────► FPGA Board RJ45 Port
```

**Through Switch (For network integration):**
```
Computer ────► Switch ◄──── FPGA Board
                 ▲
                 │
           Other Devices
```

### 4.5 RS-422 Connection

**Pin Mapping Table:**

| FPGA Pin | Signal Name | Wire Color (Example) | Connect to Device |
|----------|-------------|---------------------|-------------------|
| V2 | TX_RS422 (Output) | Red | RX+ of UART device |
| GND | TX- (Ground Reference) | Black | RX- of UART device |
| U2 | RX_RS422 (Input) | Green | TX+ of UART device |
| GND | RX- (Ground Reference) | Black | TX- of UART device |
| GND | Common Ground | Black | GND of UART device |

**Connection Diagram:**
```
   FPGA Board                           UART Device
   ┌──────────┐                         ┌──────────┐
   │          │                         │          │
   │  V2 (TX+)│─────────────────────────│RX+ (In)  │
   │          │         Red Wire        │          │
   │  GND     │─────────────────────────│RX- (In)  │
   │          │        Black Wire       │          │
   │          │                         │          │
   │  U2 (RX+)│◄────────────────────────│TX+ (Out) │
   │          │        Green Wire       │          │
   │  GND     │─────────────────────────│TX- (Out) │
   │          │        Black Wire       │          │
   │          │                         │          │
   │  GND     │─────────────────────────│GND       │
   │          │    Common Ground        │          │
   └──────────┘                         └──────────┘
```

---

## 5. FPGA Programming - Detailed Guide

### 5.1 Installing Vivado

**Step 1**: Download Vivado
- Go to: https://www.xilinx.com/support/download.html
- Download "Vivado ML Edition" (free version)
- File size: ~50GB, download time varies

**Step 2**: Run installer
- Right-click installer → "Run as Administrator"
- Select "Vivado" (not Vitis)
- Select "Vivado ML Standard" edition
- Select device: "Artix-7"
- Installation takes 1-2 hours

**Step 3**: Install cable drivers
- After Vivado installation, run:
  ```
  C:\Xilinx\Vivado\2020.1\data\xicom\cable_drivers\nt64\install_drivers.exe
  ```

### 5.2 Opening the Project

**Step 1**: Launch Vivado
- Start Menu → Xilinx → Vivado 2020.1 → Vivado 2020.1
- Wait for Vivado to fully load (1-2 minutes)

**Step 2**: Open Project
1. Click **File** → **Project** → **Open...**
2. Navigate to: `ETH_UART\ETH_UART\Vivado\ETH_UART_prj\`
3. Select file: `ETH_UART_prj.xpr`
4. Click **Open**

**Step 3**: Wait for project to load
- Vivado will read all source files
- This may take 1-5 minutes

### 5.3 Understanding the Project Structure

In Vivado, you will see:
```
Sources Panel:
├── Design Sources
│   └── ETH_UART_system (ETH_UART.vhd)      ← Top Level Module
│       ├── ETHERNET_SUB_SYSTEM             ← Ethernet Interface
│       │   ├── GLOBAL_CLOCK_RESET          ← Clock Generator
│       │   ├── TEMAC_WRAPPER               ← MAC Core
│       │   ├── ETHERNET_RX                 ← Packet Parser
│       │   └── ETHERNET_TX                 ← Packet Builder
│       ├── CTR_WR_FIFO                     ← Data Fragmenter (ETH→UART)
│       ├── UART_CONFIG_CONTROLLER          ← Config Parser
│       ├── UART_CONFIG_REGISTERS           ← Config Storage
│       ├── DRIVER_UART_TX_DYNAMIC          ← UART Transmitter
│       ├── DRIVER_UART_RX_DYNAMIC          ← UART Receiver
│       ├── PACKET_DATA                     ← Data Assembler (UART→ETH)
│       └── ILA_CHECK                       ← Debug (Optional)
└── Constraints
    └── ETH_UART.xdc                        ← Pin Assignments
```

### 5.4 Generating Bitstream

**Step 1**: Run Synthesis
1. In left panel, click **Run Synthesis**
2. Click **OK** on dialog
3. Wait 5-10 minutes

**Step 2**: Run Implementation
1. When synthesis completes, choose **Run Implementation**
2. Click **OK**
3. Wait 5-15 minutes

**Step 3**: Generate Bitstream
1. When implementation completes, choose **Generate Bitstream**
2. Click **OK**
3. Wait 5-10 minutes

**Total time**: 15-35 minutes depending on computer speed

### 5.5 Programming the FPGA

**Step 1**: Open Hardware Manager
1. Click **Open Hardware Manager** (at bottom of left panel)
2. Click **Open Target** → **Auto Connect**

**Step 2**: Wait for device detection
- Vivado will detect the JTAG programmer
- Then detect the FPGA chip (e.g., xc7a35t)

**Step 3**: Program the device
1. Right-click on the device (e.g., xc7a35t_0)
2. Select **Program Device...**
3. The bitstream file should be automatically selected
4. Click **Program**

**Step 4**: Verify programming
- Programming takes 5-30 seconds
- Success message: "Program completed successfully"
- **LED should start blinking at 1Hz** (once per second)

---

## 6. Software Installation - Complete Guide

### 6.1 Installing Npcap (Critical!)

Npcap is required for capturing raw network packets.

**Step 1**: Download
- Go to: https://npcap.com/#download
- Download latest installer (.exe)

**Step 2**: Run installer as Administrator
- Right-click → "Run as administrator"

**Step 3**: Important options
During installation, **CHECK these options**:
- [x] Install Npcap in WinPcap API-compatible Mode
- [x] Install Npcap service (checkbox is usually default)

**Step 4**: Complete installation
- Click Next through remaining steps
- Restart computer if prompted

### 6.2 Installing Npcap SDK

**Step 1**: Download
- Go to: https://npcap.com/#download
- Download "Npcap SDK" (zip file)

**Step 2**: Extract
- Extract the zip file
- Copy the extracted folder to: `C:\Tools\npcapsdk`

**Step 3**: Verify folder structure
```
C:\Tools\npcapsdk\
├── Include\
│   ├── pcap.h
│   ├── pcap-bpf.h
│   └── (other header files)
└── Lib\
    ├── x64\
    │   ├── wpcap.lib
    │   └── Packet.lib
    └── (other library files)
```

### 6.3 Installing Qt Framework

**Step 1**: Download Qt Online Installer
- Go to: https://www.qt.io/download-qt-installer
- Download for Windows

**Step 2**: Run installer
- Create or login to Qt account (free)
- Select installation folder (default is fine)

**Step 3**: Select components
When choosing components, select:
- Qt 6.x.x (latest version)
  - [x] Desktop (MinGW 64-bit) OR (MSVC 2019 64-bit)
  - [x] Qt Quick
  - [x] Qt Network
- Developer and Designer Tools
  - [x] Qt Creator (usually pre-selected)

**Step 4**: Complete installation
- This may take 30-60 minutes
- Large download (~10-20 GB)

### 6.4 Building the Application

**Step 1**: Open Qt Creator
- Start Menu → Qt → Qt Creator

**Step 2**: Open project
1. Click **File** → **Open File or Project...**
2. Navigate to: `ETH_UART\EthUartBridge\`
3. Select: `EthUartBridge.pro`
4. Click **Open**

**Step 3**: Configure project
1. Select a Kit (e.g., "Desktop Qt 6.5.0 MinGW 64-bit")
2. Click **Configure Project**

**Step 4**: Build
1. Press **Ctrl+B** or click **Build** → **Build Project**
2. Wait for build to complete (1-3 minutes)

**Step 5**: Run
1. Press **Ctrl+R** or click **Build** → **Run**
2. Application window should appear

---

## 7. Network Configuration - In Detail

### 7.1 Understanding the Network Setup

The FPGA and your computer communicate directly via Ethernet. They need to be on the same network subnet.

**Default FPGA Settings (hardcoded in VHDL):**
- IP Address: `192.168.1.10`
- MAC Address: `D0-D0-D0-D0-D0-D0`
- UDP Port (Config): `204 (0x00CC)`
- UDP Port (Data): `221 (0x00DD)`

### 7.2 Configuring Your Computer's IP

**Step 1**: Open Network Settings
- Press **Win+I** → **Network & Internet**
- Click **Ethernet** (or your connection name)

**Step 2**: Edit IP settings
1. Click on your Ethernet connection
2. Click **Edit** under "IP assignment"
3. Select **Manual**
4. Turn ON **IPv4**

**Step 3**: Enter IP settings
```
IP address:     192.168.1.100
Subnet mask:    255.255.255.0
Gateway:        (leave empty)
DNS:            (leave empty)
```

**Step 4**: Save and verify
- Click **Save**
- Open Command Prompt: `ipconfig`
- Verify your Ethernet shows: `192.168.1.100`

### 7.3 Configuring the Application

**Step 1**: Select Network Adapter
1. In the application, find "Network Interface" dropdown
2. Select your Ethernet adapter
3. Your PC's MAC address will be displayed

**Step 2**: Set Target (FPGA) Settings
```
Target IP:   192.168.1.10
Target MAC:  D0-D0-D0-D0-D0-D0
```

### 7.4 Fixing ARP (If Connection Fails)

If you can't communicate with the FPGA:

**Method 1**: Use Application Button
- Click **FIX ARP ERROR (ADMIN)**
- The application will add a static ARP entry

**Method 2**: Manual (Command Prompt as Admin)
```cmd
arp -s 192.168.1.10 D0-D0-D0-D0-D0-D0
```

**Method 3**: Check with ping
```cmd
ping 192.168.1.10
```
Note: The FPGA doesn't respond to ping, but no "Destination unreachable" is good.

---

## 8. Loopback Testing - Self-Test Mode

Loopback testing connects TX back to RX internally, allowing you to test the system without external devices.

### 8.1 What is Loopback?

```
Normal Mode:
PC → FPGA TX ────────────────────────────► External Device
PC ← FPGA RX ◄────────────────────────────

Loopback Mode:
PC → FPGA TX ──┐
               │  (Internal Connection)
PC ← FPGA RX ◄─┘
```

### 8.2 Enabling Loopback in VHDL (Source Code Method)

**Step 1**: Open the source file
- In Vivado, open: `ETH_UART/Sources/ETH_UART.vhd`

**Step 2**: Find the loopback constant (around line 330)
```vhdl
CONSTANT LOOPBACK_ENABLE : std_logic := '0';  -- Original: OFF
```

**Step 3**: Change to enable loopback
```vhdl
CONSTANT LOOPBACK_ENABLE : std_logic := '1';  -- Changed: ON
```

**Step 4**: Regenerate bitstream and reprogram
- Run Synthesis → Implementation → Generate Bitstream
- Program FPGA

### 8.3 Hardware Loopback (Alternative Method)

If you don't want to modify source code, connect TX to RX externally:

```
On FPGA Board GPIO:

Pin V2 (TX_RS422) ───┐
                     │ (Wire)
Pin U2 (RX_RS422) ◄──┘
```

**Important**: This bypasses RS-422 transceivers. For proper testing, you may need to:
1. Use actual RS-422 transceivers in loopback
2. Or use the VHDL loopback method

### 8.4 Testing Loopback

**Step 1**: Configure UART parameters
1. In application, set:
   - Baudrate: 115200
   - Data bits: 8
   - Parity: None
2. Click **SET CONFIG**

**Step 2**: Start receiver
1. Set Filter Source MAC: `D0-D0-D0-D0-D0-D0`
2. Click **START LISTENING**

**Step 3**: Send test data
1. In "Traffic Generator" section
2. Create a simple test file (e.g., `test.txt` containing "Hello World")
3. Select the file
4. Set packet size: 100 bytes
5. Set delay: 100 ms
6. Click **START**

**Step 4**: Verify
- The Monitor panel should show the same data you sent
- If using HEX mode, you can compare byte-by-byte

**Expected Result:**
```
Sent:     "Hello World" (ASCII) = 48 65 6C 6C 6F 20 57 6F 72 6C 64 (HEX)
Received: "Hello World" (ASCII) = 48 65 6C 6C 6F 20 57 6F 72 6C 64 (HEX)
         ↑ Must match exactly!
```

---

## 9. External UART Communication

### 9.1 Connecting to a Real UART Device

**Common UART Devices:**
- GPS modules
- Industrial sensors
- PLCs (Programmable Logic Controllers)
- Microcontroller development boards

### 9.2 Wiring for External Device

**RS-422 4-Wire Connection:**
```
        FPGA                          External Device
   ┌────────────┐                   ┌────────────────────┐
   │            │                   │                    │
   │ V2 (TX+) ──┼──── Red ─────────►│ RX+ (Data Input)   │
   │ GND (TX-) ─┼──── Black ───────►│ RX- (Data Input)   │
   │            │                   │                    │
   │ U2 (RX+) ◄─┼──── Green ────────│ TX+ (Data Output)  │
   │ GND (RX-) ─┼──── Black ────────│ TX- (Data Output)  │
   │            │                   │                    │
   │ GND ───────┼──── Black ────────│ GND (Common)       │
   └────────────┘                   └────────────────────┘
```

**RS-232 to RS-422 Converter (If device is RS-232):**
```
FPGA (RS-422) ←→ RS-422/RS-232 Converter ←→ Device (RS-232)
```

### 9.3 Matching UART Parameters

**Critical**: FPGA and device MUST have matching parameters!

| Parameter | Common Values | Must Match? |
|-----------|---------------|-------------|
| Baud Rate | 9600, 115200, etc. | YES - Exactly |
| Data Bits | 7, 8, 9 | YES - Exactly |
| Parity | None, Odd, Even | YES - Exactly |
| Stop Bits | 1, 2 | YES - Exactly |

**Example**: Device configured for 9600-8-N-1
- Baud Rate: 9600
- Data Bits: 8
- Parity: None (0)
- Stop Bits: 1

Set the same in the application and click **SET CONFIG**.

### 9.4 Sending Data to External Device

**Step 1**: Prepare data file
- Create a file with data to send
- Can be binary or text

**Step 2**: Configure sender
1. Click **...** to select file
2. Set Packet Size (usually 64-512 bytes)
3. Set Delay (depends on device processing speed)

**Step 3**: Send
- Click **START** to begin sending
- Monitor progress bar

### 9.5 Receiving Data from External Device

**Step 1**: Configure receiver
1. Filter by FPGA MAC: `D0-D0-D0-D0-D0-D0`
2. Check "Any Port" or set specific port

**Step 2**: Start listening
- Click **START LISTENING**
- Button turns red (active)

**Step 3**: View data
- Data appears in Monitor panel
- Select view mode:
  - **ASCII**: For text data
  - **HEX**: For binary data (recommended for debugging)
  - **BIN**: For bit-level analysis

### 9.6 Auto-Save Received Data

To automatically save received data to file:

1. Check **Auto Save to File**
2. Click **...** to select save folder
3. Start listening
4. Files saved as: `Log_YYYYMMDD_HHMMSS.bin`

---

## 10. UART Configuration Protocol

### 10.1 Protocol Overview

The FPGA accepts configuration commands via UDP port 204 (0x00CC).

### 10.2 Configuration Packet Structure

```
┌────────────┬────────────┬────────────┬────────────┬────────────┬────────────┐
│   Bytes    │   0-3      │    4       │    5       │   6-9      │    10      │
├────────────┼────────────┼────────────┼────────────┼────────────┼────────────┤
│   Field    │  Header    │  Command   │  Reserved  │ Baud Rate  │  Parity    │
│   Value    │ "UART"     │ 01/02/03   │   0x00     │ Big Endian │  0/1/2     │
└────────────┴────────────┴────────────┴────────────┴────────────┴────────────┘

┌────────────┬────────────┬────────────┬────────────┐
│   Bytes    │    11      │    12      │   13       │   14-17    │
├────────────┼────────────┼────────────┼────────────┼────────────┤
│   Field    │ Frame Bits │ Data Depth │  Reserved  │  Checksum  │
│   Value    │   9-12     │   7-9      │   0x00     │ Sum(0-13)  │
└────────────┴────────────┴────────────┴────────────┴────────────┘
```

### 10.3 Field Details

**Header (Bytes 0-3):**
- Fixed value: `0x55 0x41 0x52 0x54` = "UART" in ASCII
- Used to identify valid configuration packets

**Command (Byte 4):**
| Value | Meaning |
|-------|---------|
| 0x01 | SET - Apply new configuration |
| 0x02 | GET - Read current configuration |
| 0x03 | RESET - Reset to defaults |

**Baud Rate (Bytes 6-9):**
- 32-bit unsigned integer, Big Endian
- Example: 115200 = 0x0001C200

**Parity Mode (Byte 10):**
| Value | Meaning |
|-------|---------|
| 0 | No parity |
| 1 | Odd parity |
| 2 | Even parity |

**Frame Bits (Byte 11):**
- Total bits per frame (9-12)
- Includes start, data, parity, stop bits

**Data Depth (Byte 12):**
- Number of data bits (7, 8, or 9)

**Checksum (Bytes 14-17):**
- 32-bit sum of bytes 0-13
- Used for error detection

### 10.4 Example: Setting 115200 Baud, 8N1

```
Byte 0:  0x55 (U)
Byte 1:  0x41 (A)
Byte 2:  0x52 (R)
Byte 3:  0x54 (T)
Byte 4:  0x01 (SET command)
Byte 5:  0x00 (Reserved)
Byte 6:  0x00 ┐
Byte 7:  0x01 │ Baud Rate = 115200 = 0x0001C200
Byte 8:  0xC2 │
Byte 9:  0x00 ┘
Byte 10: 0x00 (No parity)
Byte 11: 0x0A (10 frame bits: 1 start + 8 data + 1 stop)
Byte 12: 0x08 (8 data bits)
Byte 13: 0x00 (Reserved)
Bytes 14-17: Checksum (calculated)
```

---

## 11. Troubleshooting - Common Problems

### 11.1 FPGA Issues

| Problem | Possible Cause | Solution |
|---------|---------------|----------|
| LED not blinking | Not programmed | Reprogram FPGA |
| LED not blinking | Wrong bitstream | Regenerate bitstream |
| LED not blinking | Power issue | Check 5V power supply |
| JTAG not detected | Driver not installed | Install cable drivers |
| JTAG not detected | Cable connection | Check JTAG cable |
| Programming fails | Wrong device | Select correct FPGA |

### 11.2 Network Issues

| Problem | Possible Cause | Solution |
|---------|---------------|----------|
| No connection | Wrong IP | Set PC to 192.168.1.x |
| No connection | Wrong subnet | Use 255.255.255.0 |
| No connection | ARP issue | Click FIX ARP button |
| No connection | Firewall | Temporarily disable firewall |
| No connection | Wrong adapter | Select correct adapter |
| Intermittent | Bad cable | Replace Ethernet cable |

### 11.3 UART Issues

| Problem | Possible Cause | Solution |
|---------|---------------|----------|
| No data received | Wrong wiring | Swap TX/RX |
| Garbled data | Wrong baud rate | Match baud rates |
| Garbled data | Wrong parity | Match parity settings |
| Partial data | Wrong data bits | Match data bit settings |
| No TX output | FIFO full | Check flow control |

### 11.4 Application Issues

| Problem | Possible Cause | Solution |
|---------|---------------|----------|
| App crashes | Npcap not installed | Install Npcap |
| App crashes | Wrong Npcap mode | Reinstall with WinPcap mode |
| No adapters shown | No Npcap | Install Npcap |
| Build fails | SDK path wrong | Check npcapsdk path |
| Build fails | Missing Qt modules | Install Qt Quick, Network |

### 11.5 Debug Checklist

When something doesn't work:

- [ ] Is FPGA powered on? (Check power LED)
- [ ] Is FPGA programmed? (Check 1Hz LED blink)
- [ ] Is Ethernet cable connected? (Check link LED on RJ45)
- [ ] Is IP configured correctly? (Run `ipconfig`)
- [ ] Is ARP entry set? (Run `arp -a`)
- [ ] Is correct adapter selected in app?
- [ ] Is firewall disabled or allowing app?
- [ ] For UART: Are TX/RX wires correct?
- [ ] For UART: Do baud rates match?

---

## 12. Advanced Usage

### 12.1 Monitoring with ILA (In-System Debug)

The FPGA design includes ILA (Integrated Logic Analyzer) for debugging:

1. In Vivado, after programming, click **Hardware Manager**
2. Find **ILA Core** in hardware tree
3. Set trigger conditions
4. Click **Run Trigger**
5. Analyze captured signals

### 12.2 Modifying Baud Rates in VHDL

To add new baud rates:

1. Open `driver_uart_tx_dynamic.vhd`
2. Find baud rate parameter range
3. Modify as needed
4. Regenerate bitstream

### 12.3 Changing Default Settings

In `ETH_UART.vhd`, find GENERIC section:
```vhdl
GENERIC (
    CLK_FREQ      : integer := 50000000;  -- System clock
    BAUD_RATE     : integer := 115200;    -- Default baud
    PARITY_MODE   : integer := 0;         -- 0=None
    FRAME_BITS    : integer := 10;        -- 1+8+1
    DEPTH         : integer := 8;         -- 8 data bits
);
```

### 12.4 Performance Optimization

**For maximum throughput:**
- Use highest baud rate device supports
- Use larger packet sizes (512 bytes)
- Minimize packet delay

**For reliability:**
- Enable parity checking
- Use smaller packets with verification
- Add application-level checksums

---

# TIẾNG VIỆT

## Mục Lục

1. [Giới Thiệu](#1-giới-thiệu)
2. [Hiểu Về Hệ Thống](#2-hiểu-về-hệ-thống)
3. [Yêu Cầu Tiên Quyết - Những Gì Bạn Cần](#3-yêu-cầu-tiên-quyết---những-gì-bạn-cần)
4. [Cài Đặt Phần Cứng - Từng Bước](#4-cài-đặt-phần-cứng---từng-bước)
5. [Nạp Chương Trình FPGA - Hướng Dẫn Chi Tiết](#5-nạp-chương-trình-fpga---hướng-dẫn-chi-tiết)
6. [Cài Đặt Phần Mềm - Hướng Dẫn Đầy Đủ](#6-cài-đặt-phần-mềm---hướng-dẫn-đầy-đủ)
7. [Cấu Hình Mạng - Chi Tiết](#7-cấu-hình-mạng---chi-tiết)
8. [Kiểm Tra Loopback - Chế Độ Tự Kiểm](#8-kiểm-tra-loopback---chế-độ-tự-kiểm)
9. [Truyền Thông UART Bên Ngoài](#9-truyền-thông-uart-bên-ngoài)
10. [Giao Thức Cấu Hình UART](#10-giao-thức-cấu-hình-uart)
11. [Khắc Phục Sự Cố - Các Vấn Đề Thường Gặp](#11-khắc-phục-sự-cố---các-vấn-đề-thường-gặp)
12. [Sử Dụng Nâng Cao](#12-sử-dụng-nâng-cao)

---

## 1. Giới Thiệu

### 1.1 Hệ Thống Này Là Gì?

Bộ Chuyển Đổi ETH_UART này là một thiết bị phần cứng dịch dữ liệu giữa hai giao thức truyền thông khác nhau:

- **Ethernet (ETH)**: Truyền thông mạng nhanh (1 Gbps) được máy tính sử dụng
- **UART (RS-422)**: Truyền thông nối tiếp (tới 921600 baud) được thiết bị công nghiệp sử dụng

### 1.2 Tại Sao Chúng Ta Cần Điều Này?

Nhiều thiết bị công nghiệp (cảm biến, bộ điều khiển, PLC) sử dụng truyền thông UART/RS-422. Bộ chuyển đổi này cho phép bạn:

1. **Điều khiển thiết bị UART từ máy tính** qua Ethernet
2. **Giám sát dữ liệu từ thiết bị UART** trên màn hình máy tính
3. **Cấu hình tham số UART** (baud rate, parity) từ xa

### 1.3 Tổng Quan Hệ Thống

```
┌──────────────────┐                    ┌─────────────────────────┐                    ┌──────────────────┐
│                  │   Cáp Ethernet     │                         │   Cáp RS-422       │                  │
│   Máy Tính       │◄──────────────────►│   Bo Chuyển Đổi FPGA    │◄──────────────────►│   Thiết Bị UART  │
│   (PC/Laptop)    │   (Nhanh, 1 Gbps)  │   (Phép màu xảy ra      │   (Chậm hơn, Nối   │   (Cảm biến,     │
│                  │                    │    ở đây!)              │   tiếp)            │   PLC)           │
└──────────────────┘                    └─────────────────────────┘                    └──────────────────┘
```

---

## 2. Hiểu Về Hệ Thống

### 2.1 FPGA Là Gì?

FPGA (Field Programmable Gate Array - Mảng Cổng Có Thể Lập Trình Tại Hiện Trường) là một loại chip đặc biệt có thể được lập trình để thực hiện các chức năng phần cứng cụ thể. Không giống như bộ xử lý thông thường, FPGA có thể:

- Xử lý dữ liệu song song (rất nhanh)
- Có điều khiển thời gian chính xác
- Được cấu hình lại cho các nhiệm vụ khác nhau

### 2.2 UART Là Gì?

UART (Bộ Thu Phát Không Đồng Bộ Đa Năng) là một giao thức truyền thông nối tiếp. Đặc điểm chính:

- **Không đồng bộ**: Không có tín hiệu clock chia sẻ giữa các thiết bị
- **Nối tiếp**: Dữ liệu được gửi từng bit một
- **Tham số**: Baud rate, data bits, parity, stop bits

Ví dụ truyền UART ở 115200 baud:
```
  IDLE ─────┐                                                         ┌───── IDLE
  (CAO)     │                                                         │   (CAO)
            │    ┌───┐   ┌───┐       ┌───┐   ┌───┐   ┌───┐   ┌───┐   │
            │    │   │   │   │       │   │   │   │   │   │   │   │   │
            └────┘   └───┘   └───────┘   └───┘   └───┘   └───┘   └───┘
            Start  D0    D1    D2    D3    D4    D5    D6    D7   Stop
            (THẤP) (1)   (0)   (1)   (0)   (1)   (0)   (1)   (0)  (CAO)

Điểm chính:
- Trạng thái nghỉ: Đường dây ở mức CAO (logic 1)
- Bit start: Cạnh xuống từ CAO sang THẤP (logic 0) - đánh dấu bắt đầu khung
- Bit dữ liệu: 8 bit được truyền LSB trước
- Bit stop: Trở về mức CAO (logic 1) - đánh dấu kết thúc khung
```

### 2.3 RS-422 Là Gì?

RS-422 là một chuẩn điện cho UART sử dụng tín hiệu vi sai:

- **Hai dây mỗi tín hiệu**: TX+ và TX- (hoặc RX+ và RX-)
- **Khả năng chống nhiễu tốt hơn**: Hoạt động trong môi trường công nghiệp
- **Khoảng cách dài hơn**: Tới 1200 mét (so với 15m của RS-232)

---

## 3. Yêu Cầu Tiên Quyết - Những Gì Bạn Cần

### 3.1 Các Thành Phần Phần Cứng

| Thành phần | Mô tả | Nơi mua |
|------------|-------|---------|
| **Bo FPGA** | Dựa trên Xilinx Artix-7 (khuyến nghị A7-LITE) | Taobao, AliExpress |
| **Ethernet PHY** | RTL8211 (thường có sẵn trên bo) | Trên bo FPGA |
| **Lập trình JTAG** | Xilinx Platform Cable USB hoặc tương thích | Xilinx, Digilent |
| **Cáp Ethernet** | Cat5e hoặc Cat6, đầu nối RJ45 | Cửa hàng điện tử |
| **Cáp RS-422** | 4 dây: TX+, TX-, RX+, RX- | Tự làm hoặc mua |
| **Nguồn điện** | 5V DC, tối thiểu 2A | Có kèm theo bo |
| **Máy tính** | Windows 10/11, có cổng Ethernet | PC của bạn |

### 3.2 Yêu Cầu Phần Mềm

| Phần mềm | Phiên bản | Mục đích | Liên kết tải |
|----------|-----------|----------|--------------|
| Vivado Design Suite | 2020.1 trở lên | Lập trình FPGA | [Xilinx](https://www.xilinx.com/support/download.html) |
| Qt Framework | 6.0 trở lên | Ứng dụng desktop | [Qt](https://www.qt.io/download) |
| Npcap | Mới nhất | Bắt gói tin thô | [Npcap](https://npcap.com/#download) |
| Npcap SDK | Mới nhất | Thư viện phát triển | [Npcap SDK](https://npcap.com/#download) |

---

## 4. Cài Đặt Phần Cứng - Từng Bước

### 4.1 Kết Nối Nguồn

**Bước 1**: Kết nối nguồn điện
```
Nguồn (5V 2A) ────────► Cổng nguồn trên Bo FPGA
```

**Bước 2**: Xác nhận LED nguồn
- LED nguồn (thường màu đỏ hoặc xanh) phải BẬT
- Nếu không, kiểm tra:
  - Nguồn điện đã cắm vào ổ điện
  - Đúng điện áp (5V, không phải 12V!)
  - Jack nguồn đã cắm hoàn toàn

### 4.2 Kết Nối RS-422

**Bảng Ánh Xạ Chân:**

| Chân FPGA | Tên Tín Hiệu | Màu Dây (Ví dụ) | Kết Nối Đến Thiết Bị |
|-----------|--------------|-----------------|----------------------|
| V2 | TX_RS422 (Đầu ra) | Đỏ | RX+ của thiết bị UART |
| GND | TX- (Tham chiếu đất) | Đen | RX- của thiết bị UART |
| U2 | RX_RS422 (Đầu vào) | Xanh | TX+ của thiết bị UART |
| GND | RX- (Tham chiếu đất) | Đen | TX- của thiết bị UART |
| GND | Đất chung | Đen | GND của thiết bị UART |

---

## 5. Nạp Chương Trình FPGA - Hướng Dẫn Chi Tiết

### 5.1 Mở Dự Án

**Bước 1**: Khởi động Vivado
- Start Menu → Xilinx → Vivado 2020.1 → Vivado 2020.1
- Đợi Vivado tải hoàn toàn (1-2 phút)

**Bước 2**: Mở Dự Án
1. Nhấn **File** → **Project** → **Open...**
2. Điều hướng đến: `ETH_UART\ETH_UART\Vivado\ETH_UART_prj\`
3. Chọn file: `ETH_UART_prj.xpr`
4. Nhấn **Open**

### 5.2 Tạo Bitstream

**Bước 1**: Chạy Synthesis
1. Trong bảng bên trái, nhấn **Run Synthesis**
2. Nhấn **OK** trên hộp thoại
3. Đợi 5-10 phút

**Bước 2**: Chạy Implementation
1. Khi synthesis hoàn thành, chọn **Run Implementation**
2. Đợi 5-15 phút

**Bước 3**: Tạo Bitstream
1. Khi implementation hoàn thành, chọn **Generate Bitstream**
2. Đợi 5-10 phút

### 5.3 Nạp FPGA

1. Nhấn **Open Hardware Manager**
2. Nhấn **Open Target** → **Auto Connect**
3. Chuột phải vào thiết bị → **Program Device...**
4. Nhấn **Program**

**Thành công**: LED sẽ nhấp nháy ở tần số 1Hz sau khi nạp.

---

## 6. Cài Đặt Phần Mềm - Hướng Dẫn Đầy Đủ

### 6.1 Cài Đặt Npcap (Quan Trọng!)

**Bước 1**: Tải về từ https://npcap.com/#download

**Bước 2**: Chạy trình cài đặt với quyền Administrator

**Bước 3**: Các tùy chọn quan trọng
Trong quá trình cài đặt, **ĐÁNH DẤU các tùy chọn này**:
- [x] Install Npcap in WinPcap API-compatible Mode

### 6.2 Cài Đặt Npcap SDK

1. Tải SDK từ https://npcap.com/#download
2. Giải nén vào: `C:\Tools\npcapsdk`

### 6.3 Cài Đặt Qt Framework

1. Tải Qt Online Installer từ https://www.qt.io/download-qt-installer
2. Chạy trình cài đặt và tạo/đăng nhập tài khoản Qt
3. Chọn Qt 6.x với Qt Quick và Qt Network
4. Hoàn thành cài đặt

### 6.4 Build Ứng Dụng

1. Mở Qt Creator
2. Mở `EthUartBridge/EthUartBridge.pro`
3. Chọn Kit và nhấn **Configure Project**
4. Nhấn **Ctrl+B** để build
5. Nhấn **Ctrl+R** để chạy

---

## 7. Cấu Hình Mạng - Chi Tiết

### 7.1 Cài Đặt Mặc Định FPGA

- Địa chỉ IP: `192.168.1.10`
- Địa chỉ MAC: `D0-D0-D0-D0-D0-D0`
- Cổng UDP (Cấu hình): `204 (0x00CC)`
- Cổng UDP (Dữ liệu): `221 (0x00DD)`

### 7.2 Cấu Hình IP Máy Tính

1. Mở **Settings** → **Network & Internet** → **Ethernet**
2. Chỉnh sửa cài đặt IP:
   - IP: `192.168.1.100`
   - Subnet mask: `255.255.255.0`
   - Gateway: (để trống)

---

## 8. Kiểm Tra Loopback - Chế Độ Tự Kiểm

### 8.1 Loopback Là Gì?

Loopback kết nối TX ngược lại RX bên trong, cho phép bạn kiểm tra hệ thống mà không cần thiết bị bên ngoài.

### 8.2 Bật Loopback trong VHDL

1. Mở file: `ETH_UART/Sources/ETH_UART.vhd`
2. Tìm (dòng ~330):
```vhdl
CONSTANT LOOPBACK_ENABLE : std_logic := '0';
```
3. Đổi thành:
```vhdl
CONSTANT LOOPBACK_ENABLE : std_logic := '1';
```
4. Tạo lại bitstream và nạp lại FPGA

### 8.3 Kiểm Tra Loopback

1. Cấu hình UART (115200, 8, None)
2. Nhấn **SET CONFIG**
3. Nhấn **START LISTENING**
4. Gửi dữ liệu kiểm tra
5. Xác nhận dữ liệu nhận được khớp với dữ liệu đã gửi

---

## 9. Truyền Thông UART Bên Ngoài

### 9.1 Kết Nối Với Thiết Bị UART Thực

**Kết nối RS-422 4 dây:**
```
        FPGA                          Thiết Bị Bên Ngoài
   ┌────────────┐                   ┌────────────────────┐
   │ V2 (TX+) ──┼──── Đỏ ──────────►│ RX+ (Đầu vào)      │
   │ GND (TX-) ─┼──── Đen ─────────►│ RX- (Đầu vào)      │
   │ U2 (RX+) ◄─┼──── Xanh ─────────│ TX+ (Đầu ra)       │
   │ GND (RX-) ─┼──── Đen ─────────│ TX- (Đầu ra)       │
   │ GND ───────┼──── Đen ─────────│ GND (Chung)        │
   └────────────┘                   └────────────────────┘
```

### 9.2 Khớp Tham Số UART

**Quan trọng**: FPGA và thiết bị PHẢI có tham số khớp nhau!

| Tham số | Giá trị thường gặp | Phải khớp? |
|---------|---------------------|------------|
| Baud Rate | 9600, 115200, v.v. | CÓ - Chính xác |
| Data Bits | 7, 8, 9 | CÓ - Chính xác |
| Parity | None, Odd, Even | CÓ - Chính xác |
| Stop Bits | 1, 2 | CÓ - Chính xác |

---

## 10. Giao Thức Cấu Hình UART

### 10.1 Cấu Trúc Gói Tin Cấu Hình

| Byte | Trường | Giá trị |
|------|--------|---------|
| 0-3 | Header | "UART" (0x55 0x41 0x52 0x54) |
| 4 | Command | 0x01=SET, 0x02=GET, 0x03=RESET |
| 5 | Reserved | 0x00 |
| 6-9 | Baud Rate | Big Endian (ví dụ: 115200 = 0x0001C200) |
| 10 | Parity Mode | 0=Không, 1=Lẻ, 2=Chẵn |
| 11 | Frame Bits | 9-12 |
| 12 | Data Depth | 7-9 |
| 13 | Reserved | 0x00 |
| 14-17 | Checksum | Tổng bytes 0-13 |

---

## 11. Khắc Phục Sự Cố - Các Vấn Đề Thường Gặp

### 11.1 Vấn Đề FPGA

| Vấn đề | Nguyên nhân có thể | Giải pháp |
|--------|-------------------|-----------|
| LED không nhấp nháy | Chưa nạp | Nạp lại FPGA |
| LED không nhấp nháy | Sai bitstream | Tạo lại bitstream |
| LED không nhấp nháy | Vấn đề nguồn | Kiểm tra nguồn 5V |
| JTAG không phát hiện | Chưa cài driver | Cài driver cable |

### 11.2 Vấn Đề Mạng

| Vấn đề | Nguyên nhân có thể | Giải pháp |
|--------|-------------------|-----------|
| Không kết nối | Sai IP | Đặt PC về 192.168.1.x |
| Không kết nối | Sai subnet | Dùng 255.255.255.0 |
| Không kết nối | Vấn đề ARP | Nhấn nút FIX ARP |
| Không kết nối | Tường lửa | Tạm tắt tường lửa |

### 11.3 Vấn Đề UART

| Vấn đề | Nguyên nhân có thể | Giải pháp |
|--------|-------------------|-----------|
| Không nhận dữ liệu | Sai đấu dây | Đổi TX/RX |
| Dữ liệu lỗi | Sai baud rate | Khớp baud rate |
| Dữ liệu lỗi | Sai parity | Khớp cài đặt parity |

### 11.4 Danh Sách Kiểm Tra Debug

- [ ] FPGA có được cấp nguồn không? (Kiểm tra LED nguồn)
- [ ] FPGA đã được nạp chưa? (Kiểm tra LED nhấp nháy 1Hz)
- [ ] Cáp Ethernet đã kết nối chưa? (Kiểm tra LED link trên RJ45)
- [ ] IP đã cấu hình đúng chưa? (Chạy `ipconfig`)
- [ ] Mục ARP đã được đặt chưa? (Chạy `arp -a`)
- [ ] Đã chọn đúng adapter trong ứng dụng chưa?
- [ ] Tường lửa đã tắt hoặc cho phép ứng dụng chưa?
- [ ] Với UART: Dây TX/RX có đúng không?
- [ ] Với UART: Baud rate có khớp không?

---

## 12. Sử Dụng Nâng Cao

### 12.1 Giám Sát Với ILA (Debug Trong Hệ Thống)

Thiết kế FPGA bao gồm ILA (Bộ Phân Tích Logic Tích Hợp) để debug:

1. Trong Vivado, sau khi nạp, nhấn **Hardware Manager**
2. Tìm **ILA Core** trong cây phần cứng
3. Đặt điều kiện trigger
4. Nhấn **Run Trigger**
5. Phân tích các tín hiệu bắt được

### 12.2 Thay Đổi Cài Đặt Mặc Định

Trong `ETH_UART.vhd`, tìm phần GENERIC:
```vhdl
GENERIC (
    CLK_FREQ      : integer := 50000000;  -- Clock hệ thống
    BAUD_RATE     : integer := 115200;    -- Baud mặc định
    PARITY_MODE   : integer := 0;         -- 0=Không
    FRAME_BITS    : integer := 10;        -- 1+8+1
    DEPTH         : integer := 8;         -- 8 data bits
);
```

---

*Cập nhật lần cuối: 2025/11/27*
