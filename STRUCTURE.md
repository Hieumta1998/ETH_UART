# Project Structure / Cấu Trúc Dự Án

**Author / Tác giả:** TRI HIEU LE  
**Project:** ETH_UART Converter / Bộ Chuyển Đổi ETH_UART

---

## 📁 Directory Tree / Cây Thư Mục

```
ETH_UART/
│
├── 📄 README.md                      # Main documentation / Tài liệu chính
├── 📄 STRUCTURE.md                   # This file / File này
├── 📄 PRACTICAL_GUIDE.md             # Practical guide / Hướng dẫn thực hành
├── 📄 THEORY.md                      # Theory document / Tài liệu lý thuyết
│
├── 📂 ETH_UART/                      # FPGA Hardware Project / Dự án phần cứng FPGA
│   │
│   ├── 📂 Sources/                   # VHDL Source Code / Mã nguồn VHDL
│   │   │
│   │   ├── 📄 ETH_UART.vhd          # [TOP] Main system entity / Entity hệ thống chính
│   │   │
│   │   ├── 📂 CORE/                  # Core Processing Modules / Các module xử lý lõi
│   │   │   ├── 📄 CTR_WR_FIFO.vhd   # FIFO Write Controller / Bộ điều khiển ghi FIFO
│   │   │   ├── 📄 PACKET_DATA.vhd   # Packet Assembler / Bộ đóng gói dữ liệu
│   │   │   ├── 📄 UART_CONFIG_CONTROLLER.vhd  # Config Parser / Bộ phân tích cấu hình
│   │   │   └── 📄 UART_CONFIG_REGISTERS.vhd   # Config Registers / Thanh ghi cấu hình
│   │   │
│   │   ├── 📂 Ethernet/              # Ethernet Subsystem / Hệ thống con Ethernet
│   │   │   ├── 📄 ETHERNET_SUB_SYSTEM.vhd    # [SUB-TOP] ETH Manager / Quản lý ETH
│   │   │   ├── 📄 ETHERNET_RX.vhd            # RX Path Handler / Xử lý đường nhận
│   │   │   ├── 📄 ETHERNET_TX.vhd            # TX Path Handler / Xử lý đường gửi
│   │   │   ├── 📄 ETHERNET_PACKING.vhd       # Packet Builder / Bộ tạo gói tin
│   │   │   ├── 📄 PARSER_512BIT.vhd          # 512-bit Parser / Bộ phân tích 512-bit
│   │   │   ├── 📄 TEMAC_WRAPPER.vhd          # MAC Core Wrapper / Bọc lõi MAC
│   │   │   ├── 📄 TEMAC_CORE.vhd             # MAC Core / Lõi MAC
│   │   │   ├── 📄 TEMAC_config_vector_sm.vhd # MAC Config FSM / FSM cấu hình MAC
│   │   │   ├── 📄 TEMAC_reset_sync.vhd       # Reset Synchronizer / Đồng bộ reset
│   │   │   ├── 📄 TEMAC_sync_block.vhd       # Signal Synchronizer / Đồng bộ tín hiệu
│   │   │   ├── 📄 RESET_TEMAC_cfg_vector.vhd # Config Vector Reset / Reset vector cấu hình
│   │   │   ├── 📄 GLOBAL_CLOCK_RESET.vhd     # Clock/Reset Gen / Tạo clock/reset
│   │   │   ├── 📄 AUTO_SPEED.vhd             # Auto Speed Detection / Tự phát hiện tốc độ
│   │   │   └── 📄 BLOCK_ROM.vhd              # ROM Block / Khối ROM
│   │   │
│   │   ├── 📂 RS_422/                # UART/RS-422 Drivers / Driver UART/RS-422
│   │   │   ├── 📄 driver_uart_tx_dynamic.vhd # TX Driver / Driver phát
│   │   │   ├── 📄 driver_uart_rx_dynamic.vhd # RX Driver / Driver nhận
│   │   │   ├── 📄 uart_tx_core_dynamic.vhd   # TX Core / Lõi phát
│   │   │   ├── 📄 uart_rx_core_dynamic.vhd   # RX Core / Lõi nhận
│   │   │   ├── 📄 baud_pulse_dynamic.vhd     # Baud Generator / Tạo xung baud
│   │   │   └── 📄 os_pulse_dynamic.vhd       # Oversampling Pulse / Xung lấy mẫu
│   │   │
│   │   └── 📂 IP_Cores/              # Xilinx IP Cores / IP Cores Xilinx
│   │       ├── 📄 FIFO.xci           # FIFO Generator IP / IP tạo FIFO
│   │       ├── 📄 FIFO_TX.xcix       # TX FIFO / FIFO phát
│   │       ├── 📄 TEMAC_IP.xcix      # Tri-Mode MAC IP / IP MAC Tri-Mode
│   │       ├── 📄 axis_interconnect_512_8.xcix   # 512→8 bit converter
│   │       ├── 📄 axis_interconnect_8_512.xcix   # 8→512 bit converter
│   │       ├── 📄 clk_wiz_master.xcix            # Clock Wizard / Wizard tạo clock
│   │       └── 📄 ila_uart_internal.xci          # ILA Debug Core / Lõi debug ILA
│   │
│   ├── 📂 Constraint/                # Constraint Files / File ràng buộc
│   │   └── 📄 ETH_UART.xdc          # Pin mapping & timing / Ánh xạ chân & timing
│   │
│   ├── 📂 Bitstream/                 # Compiled Bitstream / Bitstream đã biên dịch
│   │   └── 📄 ETH_UART_system.ltx   # Debug probes file / File probe debug
│   │
│   ├── 📂 Vivado/                    # Vivado Project / Dự án Vivado
│   │   └── 📂 ETH_UART_prj/         # Project directory / Thư mục dự án
│   │
│   └── 📄 A7_LITE_GPIO_mạch MCO_new.xlsx  # Hardware schematic / Sơ đồ phần cứng
│
└── 📂 EthUartBridge/                 # Desktop Software / Phần mềm Desktop
    │
    ├── 📄 EthUartBridge.pro         # Qt project file / File dự án Qt
    ├── 📄 main.cpp                  # Application entry point / Điểm vào ứng dụng
    ├── 📄 main.qml                  # QML UI definition / Định nghĩa giao diện QML
    ├── 📄 bridgebackend.h           # Backend header / Header backend
    ├── 📄 bridgebackend.cpp         # Backend implementation / Triển khai backend
    ├── 📄 EthUartBridge_vi_VN.ts    # Vietnamese translation / Bản dịch tiếng Việt
    └── 📄 .gitignore                # Git ignore rules / Quy tắc bỏ qua Git
```

---

## 🔧 Module Descriptions / Mô Tả Module

### 1. Top Level - ETH_UART.vhd

**[EN]**  
The main system entity that integrates all subsystems. It handles:
- Clock domain management (50MHz system clock)
- Reset logic
- Ethernet ↔ UART data path routing
- Port-based packet demultiplexing (Config vs Data)
- Dynamic configuration register management

**[VI]**  
Entity hệ thống chính tích hợp tất cả các hệ thống con. Xử lý:
- Quản lý miền clock (xung clock hệ thống 50MHz)
- Logic reset
- Định tuyến đường dữ liệu Ethernet ↔ UART
- Phân kênh gói tin dựa trên cổng (Cấu hình vs Dữ liệu)
- Quản lý thanh ghi cấu hình động

### 2. Core Modules / Các Module Lõi

#### CTR_WR_FIFO.vhd

**[EN]**  
FIFO Write Controller - Slices 512-bit Ethernet data into 8/9-bit UART chunks with flow control.

**[VI]**  
Bộ điều khiển ghi FIFO - Cắt dữ liệu Ethernet 512-bit thành các phần UART 8/9-bit với điều khiển luồng.

**Key Features / Tính năng chính:**
- Byte-aligned slicing / Cắt thẳng theo byte
- Safety gap mechanism / Cơ chế khoảng trống an toàn
- FIFO full protection / Bảo vệ khi FIFO đầy
- BUSY signal for backpressure / Tín hiệu BUSY cho backpressure

#### PACKET_DATA.vhd

**[EN]**  
Uplink Packet Assembler - Collects UART data and builds 512-bit Ethernet packets.

**[VI]**  
Bộ đóng gói Uplink - Thu thập dữ liệu UART và tạo gói tin Ethernet 512-bit.

**Key Features / Tính năng chính:**
- 5ms timeout mechanism / Cơ chế timeout 5ms
- Variable length support / Hỗ trợ độ dài thay đổi
- Byte boundary preservation / Bảo toàn ranh giới byte

#### UART_CONFIG_CONTROLLER.vhd

**[EN]**  
Configuration Command Parser - Parses UDP config packets and updates UART settings.

**[VI]**  
Bộ phân tích lệnh cấu hình - Phân tích gói tin cấu hình UDP và cập nhật cài đặt UART.

### 3. Ethernet Subsystem / Hệ Thống Con Ethernet

#### ETHERNET_SUB_SYSTEM.vhd

**[EN]**  
Main Ethernet management module connecting MAC, AXI interconnects, and data paths.

**[VI]**  
Module quản lý Ethernet chính kết nối MAC, các interconnect AXI và đường dữ liệu.

#### TEMAC_WRAPPER.vhd

**[EN]**  
Wrapper for Xilinx Tri-Mode Ethernet MAC IP with RGMII interface.

**[VI]**  
Bọc cho IP MAC Ethernet Tri-Mode của Xilinx với giao diện RGMII.

### 4. UART Drivers / Driver UART

#### driver_uart_tx_dynamic.vhd

**[EN]**  
UART TX driver with:
- Integrated FIFO buffer
- Dynamic baud rate generation
- Handshake-based flow control
- Safe start mechanism (10ms delay)

**[VI]**  
Driver UART TX với:
- Bộ đệm FIFO tích hợp
- Tạo baud rate động
- Điều khiển luồng dựa trên bắt tay
- Cơ chế khởi động an toàn (trễ 10ms)

### 5. Software Application / Ứng Dụng Phần Mềm

#### bridgebackend.cpp/h

**[EN]**  
Backend logic handling:
- Network adapter enumeration
- UDP packet transmission
- Raw packet capture (Npcap)
- Multi-threaded receiver
- Auto-save logging

**[VI]**  
Logic backend xử lý:
- Liệt kê adapter mạng
- Truyền gói tin UDP
- Bắt gói tin thô (Npcap)
- Bộ nhận đa luồng
- Ghi log tự động

#### main.qml

**[EN]**  
QML-based UI with:
- Material Design theme
- Dark/Light mode toggle
- Collapsible configuration sections
- Real-time data monitor
- System log console

**[VI]**  
Giao diện dựa trên QML với:
- Chủ đề Material Design
- Chuyển đổi chế độ Tối/Sáng
- Các phần cấu hình có thể thu gọn
- Màn hình giám sát dữ liệu thời gian thực
- Console log hệ thống

---

## 🔄 Data Flow / Luồng Dữ Liệu

### Downlink: Ethernet → UART

```
┌──────────────┐    ┌───────────────┐    ┌────────────────┐    ┌──────────────┐
│ RGMII PHY    │───>│ TEMAC IP     │───>│ AXI Interconn  │───>│ ETHERNET_RX  │
│              │    │ (MAC Layer)   │    │ (8→512 bit)    │    │ (Parser)     │
└──────────────┘    └───────────────┘    └────────────────┘    └──────────────┘
                                                                      │
                                                                      ▼
                                                               ┌──────────────┐
                                                               │ Port Check   │
                                                               │ (0xCC/0xDD)  │
                                                               └──────────────┘
                                                                /            \
                                                               /              \
                                                    ┌──────────────┐   ┌──────────────┐
                                                    │ CONFIG_CTRL  │   │ CTR_WR_FIFO  │
                                                    │ (Port 0xCC)  │   │ (Port 0xDD)  │
                                                    └──────────────┘   └──────────────┘
                                                           │                  │
                                                           ▼                  ▼
                                                    ┌──────────────┐   ┌──────────────┐
                                                    │ Config Regs  │   │ UART TX FIFO │
                                                    └──────────────┘   └──────────────┘
                                                                              │
                                                                              ▼
                                                                       ┌──────────────┐
                                                                       │ UART_TX_CORE │
                                                                       │ (RS-422 OUT) │
                                                                       └──────────────┘
```

### Uplink: UART → Ethernet

```
┌──────────────┐    ┌───────────────┐    ┌────────────────┐    ┌──────────────┐
│ RS-422 IN    │───>│ UART_RX_CORE │───>│ RX FIFO       │───>│ PACKET_DATA  │
│              │    │ (Deserialize) │    │ (Buffer)       │    │ (Assembler)  │
└──────────────┘    └───────────────┘    └────────────────┘    └──────────────┘
                                                                      │
                                                                      ▼
                                                               ┌──────────────┐
                                                               │ ETHERNET_TX  │
                                                               │ (Packet Wrap)│
                                                               └──────────────┘
                                                                      │
                                                                      ▼
                                                               ┌──────────────┐
                                                               │ AXI Interconn│
                                                               │ (512→8 bit)  │
                                                               └──────────────┘
                                                                      │
                                                                      ▼
                                                               ┌──────────────┐
                                                               │ TEMAC IP     │
                                                               │ → RGMII PHY  │
                                                               └──────────────┘
```

---

## ⚙️ Pin Mapping / Ánh Xạ Chân (Artix-7)

| Signal / Tín hiệu | Pin | I/O Standard |
|-------------------|-----|--------------|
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

---

## 📊 Resource Usage / Sử Dụng Tài Nguyên

**[EN]**  
Estimated resource usage on Artix-7 (xc7a35t):

**[VI]**  
Ước tính sử dụng tài nguyên trên Artix-7 (xc7a35t):

| Resource / Tài nguyên | Used / Sử dụng | Available / Khả dụng | % |
|----------------------|----------------|---------------------|---|
| LUT | ~8,000 | 20,800 | ~38% |
| FF | ~6,000 | 41,600 | ~14% |
| BRAM | ~10 | 50 | ~20% |
| DSP | 0 | 90 | 0% |
| BUFG | 4 | 32 | 12.5% |

---

*Last updated / Cập nhật lần cuối: 2025/11/27*
