# Project Structure

**Author:** TRI HIEU LE  
**Project:** ETH Bridge (Ethernet to UART Bridge)

---

# ENGLISH

## 📁 Directory Tree

```
ETH_Bridge/
│
├── 📄 README.md                      # Main documentation
├── 📄 STRUCTURE.md                   # This file
├── 📄 PRACTICAL_GUIDE.md             # Practical guide
├── 📄 THEORY.md                      # Theory document
│
├── 📂 ETH_UART/                      # FPGA Hardware Project (internal name)
│   │
│   ├── 📂 Sources/                   # VHDL Source Code
│   │   │
│   │   ├── 📄 ETH_UART.vhd          # [TOP] Main system entity (ETH_UART_system)
│   │   │
│   │   ├── 📂 CORE/                  # Core Processing Modules
│   │   │   ├── 📄 CTR_WR_FIFO.vhd   # FIFO Write Controller (512bit→8bit)
│   │   │   ├── 📄 PACKET_DATA.vhd   # Uplink Packet Assembler (8bit→512bit)
│   │   │   ├── 📄 UART_CONFIG_CONTROLLER.vhd  # Config Command Parser
│   │   │   └── 📄 UART_CONFIG_REGISTERS.vhd   # Config Registers Storage
│   │   │
│   │   ├── 📂 Ethernet/              # Ethernet Subsystem
│   │   │   ├── 📄 ETHERNET_SUB_SYSTEM.vhd    # [SUB-TOP] ETH Manager
│   │   │   ├── 📄 ETHERNET_RX.vhd            # RX Path Handler (Parser)
│   │   │   ├── 📄 ETHERNET_TX.vhd            # TX Path Handler (Packet Builder)
│   │   │   ├── 📄 ETHERNET_PACKING.vhd       # Packet Builder
│   │   │   ├── 📄 PARSER_512BIT.vhd          # 512-bit Parser
│   │   │   ├── 📄 TEMAC_WRAPPER.vhd          # MAC Core Wrapper (RGMII)
│   │   │   ├── 📄 TEMAC_CORE.vhd             # MAC Core
│   │   │   ├── 📄 TEMAC_config_vector_sm.vhd # MAC Config FSM
│   │   │   ├── 📄 TEMAC_reset_sync.vhd       # Reset Synchronizer
│   │   │   ├── 📄 TEMAC_sync_block.vhd       # Signal Synchronizer
│   │   │   ├── 📄 RESET_TEMAC_cfg_vector.vhd # Config Vector Reset
│   │   │   ├── 📄 GLOBAL_CLOCK_RESET.vhd     # Clock/Reset Generator
│   │   │   ├── 📄 AUTO_SPEED.vhd             # Auto Speed Detection
│   │   │   └── 📄 BLOCK_ROM.vhd              # ROM Block
│   │   │
│   │   ├── 📂 RS_422/                # UART/RS-422 Drivers
│   │   │   ├── 📄 driver_uart_tx_dynamic.vhd # TX Driver (with FIFO)
│   │   │   ├── 📄 driver_uart_rx_dynamic.vhd # RX Driver (with FIFO)
│   │   │   ├── 📄 uart_tx_core_dynamic.vhd   # TX Core (Serializer)
│   │   │   ├── 📄 uart_rx_core_dynamic.vhd   # RX Core (Deserializer)
│   │   │   ├── 📄 baud_pulse_dynamic.vhd     # Baud Rate Generator
│   │   │   └── 📄 os_pulse_dynamic.vhd       # Oversampling Pulse Generator
│   │   │
│   │   └── 📂 IP_Cores/              # Xilinx IP Cores
│   │       ├── 📄 FIFO.xci           # FIFO Generator IP
│   │       ├── 📄 FIFO_TX.xcix       # TX FIFO
│   │       ├── 📄 TEMAC_IP.xcix      # Tri-Mode MAC IP
│   │       ├── 📄 axis_interconnect_512_8.xcix   # 512→8 bit converter
│   │       ├── 📄 axis_interconnect_8_512.xcix   # 8→512 bit converter
│   │       ├── 📄 clk_wiz_master.xcix            # Clock Wizard
│   │       └── 📄 ila_uart_internal.xci          # ILA Debug Core
│   │
│   ├── 📂 Constraint/                # Constraint Files
│   │   └── 📄 ETH_UART.xdc          # Pin mapping & timing
│   │
│   ├── 📂 Bitstream/                 # Compiled Bitstream
│   │   └── 📄 ETH_UART_system.ltx   # Debug probes file
│   │
│   ├── 📂 Vivado/                    # Vivado Project
│   │   └── 📂 ETH_UART_prj/         # Project directory
│   │
│   └── 📄 A7_LITE_GPIO_mạch MCO_new.xlsx  # Hardware schematic
│
└── 📂 EthUartBridge/                 # Desktop Software
    │
    ├── 📄 EthUartBridge.pro         # Qt project file
    ├── 📄 main.cpp                  # Application entry point
    ├── 📄 main.qml                  # QML UI definition
    ├── 📄 bridgebackend.h           # Backend header
    ├── 📄 bridgebackend.cpp         # Backend implementation
    ├── 📄 EthUartBridge_vi_VN.ts    # Vietnamese translation
    └── 📄 .gitignore                # Git ignore rules
```

## 🔧 Module Hierarchy (Based on ETH_UART.vhd)

The actual module instantiation in the top-level `ETH_UART_system` entity:

```
ETH_UART_system (ETH_UART.vhd) ─ Top Level
│
├── ETHERNET_SUB_SYSTEM (ETHERNET_INST)
│   ├── GLOBAL_CLOCK_RESET          # Generates CLK_50, CLK_125, CLK_100
│   ├── TEMAC_WRAPPER               # MAC + RGMII Interface
│   ├── axis_interconnect_8_512     # 8-bit to 512-bit AXI Stream
│   ├── ETHERNET_RX                 # RX Parser (extracts UDP payload)
│   ├── ETHERNET_TX                 # TX Packet Builder
│   └── axis_interconnect_512_8     # 512-bit to 8-bit AXI Stream
│
├── CTR_WR_FIFO (CTR_WR_FIFO_INST)
│   └── Slices 512-bit Ethernet data → 8/9-bit UART data
│   └── Outputs BUSY signal for backpressure flow control
│
├── UART_CONFIG_CONTROLLER (UART_CONFIG_CONTROLLER_INST)
│   └── Parses config packets (Port 0xCC)
│   └── Generates config response packets
│
├── UART_CONFIG_REGISTERS (UART_CONFIG_REGISTERS_INST)
│   └── Stores UART parameters (Baud, Parity, Depth)
│
├── DRIVER_UART_TX_DYNAMIC (DRIVER_UART_TX_INST)
│   ├── FIFO                        # TX Buffer FIFO
│   ├── baud_pulse_dynamic          # Baud Rate Generator
│   └── UART_TX_CORE_DYNAMIC        # Serializer Core
│
├── DRIVER_UART_RX_DYNAMIC (DRIVER_UART_RX_INST)
│   ├── os_pulse_dynamic            # Oversampling Generator
│   ├── UART_RX_CORE_DYNAMIC        # Deserializer Core
│   └── FIFO                        # RX Buffer FIFO
│
├── PACKET_DATA (PACKET_DATA_INST)
│   └── Assembles 8-bit UART data → 512-bit Ethernet packets
│   └── 5ms timeout for partial packets
│
└── ILA_CHECK (ILA_CHECK_INST)
    └── Debug probes for internal signals
```

## 🔄 Data Flow

### Downlink: Ethernet → UART (Data Port 0xDD)

```
┌────────────┐   ┌────────────────────────────────────────────────────────┐   ┌────────────┐
│   RGMII    │   │                 ETHERNET_SUB_SYSTEM                    │   │            │
│    PHY     │──►│  TEMAC → axis_8_512 → ETHERNET_RX (Parser)            │──►│            │
└────────────┘   └────────────────────────────────────────────────────────┘   │            │
                                         │                                     │            │
                                         ▼ DATA_FROM_ETH_RX (512-bit)          │            │
                              ┌──────────────────────┐                         │   Port     │
                              │   Port-Based Demux   │                         │   Check    │
                              │   (0xCC vs 0xDD)     │                         │            │
                              └──────────────────────┘                         │            │
                                /                    \                         │            │
                               /                      \                        │            │
                 ┌─────────────────────┐    ┌─────────────────────┐            │            │
                 │ UART_CONFIG_        │    │    CTR_WR_FIFO      │            │            │
                 │ CONTROLLER          │    │  (512→8bit Slicer)  │            │            │
                 │ (Port 0xCC)         │    │  (Port 0xDD)        │            │            │
                 └─────────────────────┘    └─────────────────────┘            │            │
                          │                           │ s_wr_fifo_tx_uart      │            │
                          ▼                           ▼                        │            │
                 ┌─────────────────────┐    ┌─────────────────────┐            │            │
                 │ UART_CONFIG_        │    │ DRIVER_UART_TX_     │            │            │
                 │ REGISTERS           │───►│ DYNAMIC             │───────────►│  TX_RS422  │
                 └─────────────────────┘    │ (FIFO + TX Core)    │            │            │
                                            └─────────────────────┘            └────────────┘
```

### Uplink: UART → Ethernet

```
┌────────────┐    ┌─────────────────────┐    ┌─────────────────────┐
│  RX_RS422  │───►│ DRIVER_UART_RX_     │───►│    PACKET_DATA      │
│            │    │ DYNAMIC             │    │ (8→512bit Assembler)│
└────────────┘    │ (RX Core + FIFO)    │    │ (5ms timeout)       │
                  └─────────────────────┘    └─────────────────────┘
                                                       │
                                                       ▼ packet_data_to_eth
                  ┌─────────────────────┐    ┌─────────────────────┐
                  │ UART_CONFIG_        │    │    ETH TX MUX       │
                  │ CONTROLLER          │───►│ (Config/Data Select)│
                  │ (Status Response)   │    │                     │
                  └─────────────────────┘    └─────────────────────┘
                                                       │
                                                       ▼ DATA_TO_ETH_TX
                  ┌────────────────────────────────────────────────────────┐
                  │                 ETHERNET_SUB_SYSTEM                    │
                  │   ETHERNET_TX → axis_512_8 → TEMAC → RGMII PHY        │
                  └────────────────────────────────────────────────────────┘
```

## ⚙️ Pin Mapping (Artix-7)

| Signal | Pin | I/O Standard |
|--------|-----|--------------|
| CLK_50M | J19 | LVCMOS33 |
| SYS_RESET_N | L18 | LVCMOS33 |
| LED_CORE | M18 | LVCMOS33 |
| RTL1_RGMII_RXC | K18 | LVCMOS33 |
| RTL1_RGMII_RXD[0-3] | L14, M15, L16, M16 | LVCMOS33 |
| RTL1_RGMII_RXCTL | K19 | LVCMOS33 |
| RTL1_RGMII_TXC | K17 | LVCMOS33 |
| RTL1_RGMII_TXD[0-3] | K16, L15, L13, M13 | LVCMOS33 |
| RTL1_RGMII_TXCTL | N20 | LVCMOS33 |
| RTL1_RGMII_RESETN | N22 | LVCMOS33 |
| TX_RS422 | V2 | LVCMOS33 |
| RX_RS422 | U2 | LVCMOS33 |

## 📊 Resource Usage

Estimated resource usage on Artix-7 (xc7a35t):

| Resource | Used | Available | % |
|----------|------|-----------|---|
| LUT | ~8,000 | 20,800 | ~38% |
| FF | ~6,000 | 41,600 | ~14% |
| BRAM | ~10 | 50 | ~20% |
| DSP | 0 | 90 | 0% |
| BUFG | 4 | 32 | 12.5% |

---

# TIẾNG VIỆT

## 📁 Cây Thư Mục

```
ETH_Bridge/
│
├── 📄 README.md                      # Tài liệu chính
├── 📄 STRUCTURE.md                   # File này
├── 📄 PRACTICAL_GUIDE.md             # Hướng dẫn thực hành
├── 📄 THEORY.md                      # Tài liệu lý thuyết
│
├── 📂 ETH_UART/                      # Dự án phần cứng FPGA (tên nội bộ)
│   │
│   ├── 📂 Sources/                   # Mã nguồn VHDL
│   │   │
│   │   ├── 📄 ETH_UART.vhd          # [TOP] Entity hệ thống chính (ETH_UART_system)
│   │   │
│   │   ├── 📂 CORE/                  # Các module xử lý lõi
│   │   │   ├── 📄 CTR_WR_FIFO.vhd   # Bộ điều khiển ghi FIFO (512bit→8bit)
│   │   │   ├── 📄 PACKET_DATA.vhd   # Bộ đóng gói Uplink (8bit→512bit)
│   │   │   ├── 📄 UART_CONFIG_CONTROLLER.vhd  # Bộ phân tích lệnh cấu hình
│   │   │   └── 📄 UART_CONFIG_REGISTERS.vhd   # Thanh ghi lưu cấu hình
│   │   │
│   │   ├── 📂 Ethernet/              # Hệ thống con Ethernet
│   │   │   ├── 📄 ETHERNET_SUB_SYSTEM.vhd    # [SUB-TOP] Quản lý ETH
│   │   │   ├── 📄 ETHERNET_RX.vhd            # Xử lý đường nhận (Parser)
│   │   │   ├── 📄 ETHERNET_TX.vhd            # Xử lý đường gửi (Đóng gói)
│   │   │   ├── 📄 TEMAC_WRAPPER.vhd          # Bọc lõi MAC (RGMII)
│   │   │   ├── 📄 GLOBAL_CLOCK_RESET.vhd     # Tạo clock/reset
│   │   │   └── ...                           # Các module hỗ trợ khác
│   │   │
│   │   ├── 📂 RS_422/                # Driver UART/RS-422
│   │   │   ├── 📄 driver_uart_tx_dynamic.vhd # Driver phát (có FIFO)
│   │   │   ├── 📄 driver_uart_rx_dynamic.vhd # Driver nhận (có FIFO)
│   │   │   ├── 📄 uart_tx_core_dynamic.vhd   # Lõi phát (Tuần tự hóa)
│   │   │   ├── 📄 uart_rx_core_dynamic.vhd   # Lõi nhận (Giải tuần tự)
│   │   │   ├── 📄 baud_pulse_dynamic.vhd     # Tạo xung Baud Rate
│   │   │   └── 📄 os_pulse_dynamic.vhd       # Tạo xung lấy mẫu
│   │   │
│   │   └── 📂 IP_Cores/              # IP Cores Xilinx
│   │
│   ├── 📂 Constraint/                # File ràng buộc
│   ├── 📂 Bitstream/                 # Bitstream đã biên dịch
│   └── 📂 Vivado/                    # Dự án Vivado
│
└── 📂 EthUartBridge/                 # Phần mềm Desktop
    ├── 📄 main.cpp                  # Điểm vào ứng dụng
    ├── 📄 main.qml                  # Định nghĩa giao diện QML
    ├── 📄 bridgebackend.cpp/h       # Logic backend
    └── 📄 EthUartBridge.pro         # File dự án Qt
```

## 🔧 Phân Cấp Module (Dựa trên ETH_UART.vhd)

Các module thực sự được khởi tạo trong entity cấp cao nhất `ETH_UART_system`:

```
ETH_UART_system (ETH_UART.vhd) ─ Cấp Cao Nhất
│
├── ETHERNET_SUB_SYSTEM (ETHERNET_INST)
│   ├── GLOBAL_CLOCK_RESET          # Tạo CLK_50, CLK_125, CLK_100
│   ├── TEMAC_WRAPPER               # MAC + Giao diện RGMII
│   ├── axis_interconnect_8_512     # Chuyển đổi AXI Stream 8-bit → 512-bit
│   ├── ETHERNET_RX                 # Bộ phân tích RX (trích xuất payload UDP)
│   ├── ETHERNET_TX                 # Bộ đóng gói TX
│   └── axis_interconnect_512_8     # Chuyển đổi AXI Stream 512-bit → 8-bit
│
├── CTR_WR_FIFO (CTR_WR_FIFO_INST)
│   └── Cắt dữ liệu Ethernet 512-bit → dữ liệu UART 8/9-bit
│   └── Xuất tín hiệu BUSY cho điều khiển luồng backpressure
│
├── UART_CONFIG_CONTROLLER (UART_CONFIG_CONTROLLER_INST)
│   └── Phân tích gói tin cấu hình (Cổng 0xCC)
│   └── Tạo gói tin phản hồi cấu hình
│
├── UART_CONFIG_REGISTERS (UART_CONFIG_REGISTERS_INST)
│   └── Lưu trữ tham số UART (Baud, Parity, Depth)
│
├── DRIVER_UART_TX_DYNAMIC (DRIVER_UART_TX_INST)
│   ├── FIFO                        # Bộ đệm FIFO phát
│   ├── baud_pulse_dynamic          # Tạo xung Baud Rate
│   └── UART_TX_CORE_DYNAMIC        # Lõi tuần tự hóa
│
├── DRIVER_UART_RX_DYNAMIC (DRIVER_UART_RX_INST)
│   ├── os_pulse_dynamic            # Tạo xung lấy mẫu
│   ├── UART_RX_CORE_DYNAMIC        # Lõi giải tuần tự hóa
│   └── FIFO                        # Bộ đệm FIFO nhận
│
├── PACKET_DATA (PACKET_DATA_INST)
│   └── Đóng gói dữ liệu UART 8-bit → gói tin Ethernet 512-bit
│   └── Timeout 5ms cho gói tin không đầy đủ
│
└── ILA_CHECK (ILA_CHECK_INST)
    └── Probe debug cho tín hiệu nội bộ
```

## 🔄 Luồng Dữ Liệu

### Downlink: Ethernet → UART (Cổng Dữ Liệu 0xDD)

```
┌────────────┐   ┌────────────────────────────────────────────────────────┐   ┌────────────┐
│   RGMII    │   │                 ETHERNET_SUB_SYSTEM                    │   │            │
│    PHY     │──►│  TEMAC → axis_8_512 → ETHERNET_RX (Phân tích)         │──►│            │
└────────────┘   └────────────────────────────────────────────────────────┘   │            │
                                         │                                     │   Kiểm     │
                                         ▼ DATA_FROM_ETH_RX (512-bit)          │   tra      │
                              ┌──────────────────────┐                         │   Cổng     │
                              │ Bộ Phân Kênh Theo    │                         │            │
                              │ Cổng (0xCC vs 0xDD)  │                         │            │
                              └──────────────────────┘                         │            │
                                /                    \                         │            │
                               /                      \                        │            │
                 ┌─────────────────────┐    ┌─────────────────────┐            │            │
                 │ UART_CONFIG_        │    │    CTR_WR_FIFO      │            │            │
                 │ CONTROLLER          │    │  (Cắt 512→8bit)     │            │            │
                 │ (Cổng 0xCC)         │    │  (Cổng 0xDD)        │            │            │
                 └─────────────────────┘    └─────────────────────┘            │            │
                          │                           │                        │            │
                          ▼                           ▼                        │            │
                 ┌─────────────────────┐    ┌─────────────────────┐            │            │
                 │ UART_CONFIG_        │    │ DRIVER_UART_TX_     │            │            │
                 │ REGISTERS           │───►│ DYNAMIC             │───────────►│  TX_RS422  │
                 └─────────────────────┘    │ (FIFO + Lõi TX)     │            │            │
                                            └─────────────────────┘            └────────────┘
```

### Uplink: UART → Ethernet

```
┌────────────┐    ┌─────────────────────┐    ┌─────────────────────┐
│  RX_RS422  │───►│ DRIVER_UART_RX_     │───►│    PACKET_DATA      │
│            │    │ DYNAMIC             │    │ (Đóng gói 8→512bit) │
└────────────┘    │ (Lõi RX + FIFO)     │    │ (Timeout 5ms)       │
                  └─────────────────────┘    └─────────────────────┘
                                                       │
                                                       ▼
                  ┌─────────────────────┐    ┌─────────────────────┐
                  │ UART_CONFIG_        │    │    ETH TX MUX       │
                  │ CONTROLLER          │───►│ (Chọn Config/Data)  │
                  │ (Phản hồi trạng thái)│    │                     │
                  └─────────────────────┘    └─────────────────────┘
                                                       │
                                                       ▼
                  ┌────────────────────────────────────────────────────────┐
                  │                 ETHERNET_SUB_SYSTEM                    │
                  │   ETHERNET_TX → axis_512_8 → TEMAC → RGMII PHY        │
                  └────────────────────────────────────────────────────────┘
```

## ⚙️ Ánh Xạ Chân (Artix-7)

| Tín hiệu | Chân | Chuẩn I/O |
|----------|------|-----------|
| CLK_50M | J19 | LVCMOS33 |
| SYS_RESET_N | L18 | LVCMOS33 |
| LED_CORE | M18 | LVCMOS33 |
| RTL1_RGMII_RXC | K18 | LVCMOS33 |
| RTL1_RGMII_RXD[0-3] | L14, M15, L16, M16 | LVCMOS33 |
| RTL1_RGMII_RXCTL | K19 | LVCMOS33 |
| RTL1_RGMII_TXC | K17 | LVCMOS33 |
| RTL1_RGMII_TXD[0-3] | K16, L15, L13, M13 | LVCMOS33 |
| RTL1_RGMII_TXCTL | N20 | LVCMOS33 |
| RTL1_RGMII_RESETN | N22 | LVCMOS33 |
| TX_RS422 | V2 | LVCMOS33 |
| RX_RS422 | U2 | LVCMOS33 |

## 📊 Sử Dụng Tài Nguyên

Ước tính sử dụng tài nguyên trên Artix-7 (xc7a35t):

| Tài nguyên | Sử dụng | Khả dụng | % |
|------------|---------|----------|---|
| LUT | ~8,000 | 20,800 | ~38% |
| FF | ~6,000 | 41,600 | ~14% |
| BRAM | ~10 | 50 | ~20% |
| DSP | 0 | 90 | 0% |
| BUFG | 4 | 32 | 12.5% |

---

*Cập nhật lần cuối: 2025/11/27*
