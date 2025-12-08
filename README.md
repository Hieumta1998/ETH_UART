# ETH Bridge

**Author:** TRI HIEU LE  
**Project Date:** 2025/11/23

---

# ENGLISH

## 📖 Overview

This project is a complete Ethernet to UART (RS-422) Bridge system, including both hardware (FPGA) and software (Qt Desktop Application). It enables bidirectional data transmission between Ethernet network and UART devices with dynamic configuration support.

## 🎯 Key Features

| Feature | Description |
|---------|-------------|
| Bidirectional Conversion | ETH ↔ UART data transfer |
| RGMII Interface | 1Gbps Ethernet via RGMII |
| RS-422 Support | Industrial standard RS-422 UART |
| Dynamic Config | Baudrate, Parity, Data bits configurable via UDP |
| Flow Control | Hardware flow control with backpressure |
| GUI Application | Qt/QML desktop control station |
| Variable Packet Length | Support dynamic packet length |

## 📁 Project Structure

```
ETH_Bridge/
├── ETH_UART/                    # FPGA Hardware (internal name)
│   ├── Sources/                 # VHDL Source files
│   │   ├── ETH_UART.vhd        # Top-level module
│   │   ├── CORE/               # Core modules
│   │   ├── Ethernet/           # Ethernet subsystem
│   │   ├── RS_422/             # UART drivers
│   │   └── IP_Cores/           # Xilinx IP cores
│   ├── Constraint/             # XDC constraint files
│   ├── Bitstream/              # Generated bitstream
│   └── Vivado/                 # Vivado project
│
└── EthUartBridge/              # Software Application
    ├── main.cpp                # Application entry
    ├── main.qml                # QML UI definition
    ├── bridgebackend.cpp       # Backend logic
    ├── bridgebackend.h         # Backend header
    └── EthUartBridge.pro       # Qt project file
```

> See [STRUCTURE.md](./STRUCTURE.md) for detailed structure

## 🛠️ Hardware Requirements

- FPGA Board: Xilinx Artix-7 (tested on A7-LITE)
- Ethernet PHY: RTL8211 or compatible RGMII PHY
- RS-422 Transceiver: MAX485 or compatible
- Clock: 50MHz oscillator

## 💻 Software Requirements

- **Vivado Design Suite**: 2020.1 or later (for FPGA development)
- **Qt Framework**: 6.x with Quick/QML support
- **Npcap**: For raw packet capture on Windows
- **Npcap SDK**: Development library for Npcap

## 🚀 Quick Start

### FPGA Setup

1. Open Vivado and load the project from `ETH_UART/Vivado/ETH_UART_prj`
2. Generate bitstream
3. Program the FPGA board
4. Connect Ethernet and RS-422 cables

### Software Setup

1. Install Qt 6.x with QML/Quick modules
2. Install Npcap from https://npcap.com
3. Download Npcap SDK and extract to `C:\Tools\npcapsdk`
4. Open `EthUartBridge.pro` in Qt Creator
5. Build and run the application

## 📡 Communication Protocol

### UDP Ports

| Port | Function |
|------|----------|
| `204 (0x00CC)` | Configuration |
| `221 (0x00DD)` | Data Transfer |

### Configuration Packet

```
Header (4 bytes): 0x55 0x41 0x52 0x54 ("UART")
Command (1 byte): 0x01=SET, 0x02=GET, 0x03=RESET
Reserved (1 byte): 0x00
Baud Rate (4 bytes): Big Endian
Parity Mode (1 byte): 0=None, 1=Odd, 2=Even
Frame Bits (1 byte): 9-12
Data Depth (1 byte): 7-9
Reserved (1 byte): 0x00
Checksum (4 bytes): Sum of first 14 bytes
```

## 📚 Documentation

| Document | Description |
|----------|-------------|
| [README.md](./README.md) | This file |
| [STRUCTURE.md](./STRUCTURE.md) | Detailed project structure |
| [PRACTICAL_GUIDE.md](./PRACTICAL_GUIDE.md) | Step-by-step practical guide |
| [THEORY.md](./THEORY.md) | Theory and concepts |

## ⚡ System Architecture

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                            ETH_UART_system (Top Level)                          │
│                                    FPGA (Artix-7)                               │
│                                                                                 │
│  ┌───────────────────────────────────────────────────────────────────────────┐  │
│  │                        ETHERNET_SUB_SYSTEM                                │  │
│  │  ┌─────────────┐  ┌──────────────┐  ┌────────────┐  ┌────────────────┐   │  │
│  │  │GLOBAL_CLOCK │  │ TEMAC_WRAPPER│  │ETHERNET_RX │  │  ETHERNET_TX   │   │  │
│  │  │   _RESET    │  │  (MAC+PHY)   │  │  (Parser)  │  │ (Packet Build) │   │  │
│  │  └─────────────┘  └──────────────┘  └────────────┘  └────────────────┘   │  │
│  └───────────────────────────────────────────────────────────────────────────┘  │
│         │                    │                    │                    │        │
│         │ CLK_50_out         │ DATA_FROM_ETH_RX   │ DATA_TO_ETH_TX     │        │
│         ▼                    ▼                    ▼                    ▼        │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │                         Port-Based Demux (0xCC / 0xDD)                  │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
│              │                                              │                   │
│              │ Config Path (Port 0xCC)                      │ Data Path (0xDD)  │
│              ▼                                              ▼                   │
│  ┌───────────────────────┐                      ┌───────────────────────┐      │
│  │UART_CONFIG_CONTROLLER │                      │     CTR_WR_FIFO       │      │
│  │   (Command Parser)    │                      │ (512bit→8bit Slicer)  │      │
│  └───────────────────────┘                      └───────────────────────┘      │
│              │                                              │                   │
│              ▼                                              ▼                   │
│  ┌───────────────────────┐                      ┌───────────────────────┐      │
│  │UART_CONFIG_REGISTERS  │                      │ DRIVER_UART_TX_DYNAMIC│      │
│  │  (Baud/Parity/Depth)  │─────────────────────►│   (FIFO + TX Core)    │──────┼──► TX_RS422
│  └───────────────────────┘                      └───────────────────────┘      │
│              │                                                                  │
│              │ Config Response                                                  │
│              ▼                                                                  │
│  ┌───────────────────────┐                      ┌───────────────────────┐      │
│  │    ETH TX MUX         │◄─────────────────────│     PACKET_DATA       │      │
│  │ (Config/Data Select)  │                      │ (8bit→512bit Assemble)│      │
│  └───────────────────────┘                      └───────────────────────┘      │
│                                                             ▲                   │
│                                                             │                   │
│                                                 ┌───────────────────────┐      │
│                                                 │DRIVER_UART_RX_DYNAMIC │      │
│                                        RX_RS422─┼──►  (RX Core + FIFO)  │      │
│                                                 └───────────────────────┘      │
│                                                                                 │
│  ┌───────────────────────┐                                                     │
│  │      ILA_CHECK        │ (Debug Probes)                                      │
│  └───────────────────────┘                                                     │
└─────────────────────────────────────────────────────────────────────────────────┘
```

## 🤝 Contributing

Contributions are welcome! Please feel free to submit issues and pull requests.

## 📄 License

This project is provided for educational and research purposes.

---

# TIẾNG VIỆT

## 📖 Tổng Quan

Dự án này là hệ thống Cầu Nối Ethernet sang UART (RS-422) hoàn chỉnh, bao gồm cả phần cứng (FPGA) và phần mềm (Ứng dụng Desktop Qt). Hệ thống cho phép truyền dữ liệu hai chiều giữa mạng Ethernet và các thiết bị UART với hỗ trợ cấu hình động.

## 🎯 Tính Năng Chính

| Tính năng | Mô tả |
|-----------|-------|
| Chuyển đổi hai chiều | Truyền dữ liệu ETH ↔ UART |
| Giao diện RGMII | Ethernet 1Gbps qua RGMII |
| Hỗ trợ RS-422 | UART chuẩn công nghiệp RS-422 |
| Cấu hình động | Cấu hình Baudrate, Parity, Data bits qua UDP |
| Điều khiển luồng | Điều khiển luồng phần cứng với cơ chế backpressure |
| Ứng dụng GUI | Trạm điều khiển desktop Qt/QML |
| Độ dài gói tin thay đổi | Hỗ trợ độ dài gói tin động |

## 📁 Cấu Trúc Dự Án

```
ETH_Bridge/
├── ETH_UART/                    # Phần cứng FPGA (tên nội bộ)
│   ├── Sources/                 # File mã nguồn VHDL
│   │   ├── ETH_UART.vhd        # Module cấp cao nhất
│   │   ├── CORE/               # Các module lõi
│   │   ├── Ethernet/           # Hệ thống con Ethernet
│   │   ├── RS_422/             # Các driver UART
│   │   └── IP_Cores/           # IP cores Xilinx
│   ├── Constraint/             # File ràng buộc XDC
│   ├── Bitstream/              # Bitstream đã tạo
│   └── Vivado/                 # Dự án Vivado
│
└── EthUartBridge/              # Ứng dụng phần mềm
    ├── main.cpp                # Điểm vào ứng dụng
    ├── main.qml                # Định nghĩa giao diện QML
    ├── bridgebackend.cpp       # Logic backend
    ├── bridgebackend.h         # Header backend
    └── EthUartBridge.pro       # File dự án Qt
```

> Xem [STRUCTURE.md](./STRUCTURE.md) để biết cấu trúc chi tiết

## 🛠️ Yêu Cầu Phần Cứng

- Bo mạch FPGA: Xilinx Artix-7 (đã thử nghiệm trên A7-LITE)
- Ethernet PHY: RTL8211 hoặc PHY RGMII tương thích
- Bộ thu phát RS-422: MAX485 hoặc tương đương
- Xung clock: Bộ dao động 50MHz

## 💻 Yêu Cầu Phần Mềm

- **Vivado Design Suite**: 2020.1 hoặc mới hơn (cho phát triển FPGA)
- **Qt Framework**: 6.x với hỗ trợ Quick/QML
- **Npcap**: Để bắt gói tin thô trên Windows
- **Npcap SDK**: Thư viện phát triển cho Npcap

## 🚀 Bắt Đầu Nhanh

### Cài Đặt FPGA

1. Mở Vivado và tải dự án từ `ETH_UART/Vivado/ETH_UART_prj`
2. Tạo bitstream
3. Nạp chương trình vào bo FPGA
4. Kết nối cáp Ethernet và RS-422

### Cài Đặt Phần Mềm

1. Cài đặt Qt 6.x với các module QML/Quick
2. Cài đặt Npcap từ https://npcap.com
3. Tải Npcap SDK và giải nén vào `C:\Tools\npcapsdk`
4. Mở `EthUartBridge.pro` trong Qt Creator
5. Build và chạy ứng dụng

## 📡 Giao Thức Truyền Thông

### Cổng UDP

| Cổng | Chức năng |
|------|-----------|
| `204 (0x00CC)` | Cấu hình |
| `221 (0x00DD)` | Truyền dữ liệu |

### Gói Tin Cấu Hình

```
Header (4 bytes): 0x55 0x41 0x52 0x54 ("UART")
Command (1 byte): 0x01=SET, 0x02=GET, 0x03=RESET
Reserved (1 byte): 0x00
Baud Rate (4 bytes): Big Endian
Parity Mode (1 byte): 0=None, 1=Odd, 2=Even
Frame Bits (1 byte): 9-12
Data Depth (1 byte): 7-9
Reserved (1 byte): 0x00
Checksum (4 bytes): Tổng của 14 byte đầu tiên
```

## 📚 Tài Liệu

| Tài liệu | Mô tả |
|----------|-------|
| [README.md](./README.md) | File này |
| [STRUCTURE.md](./STRUCTURE.md) | Cấu trúc dự án chi tiết |
| [PRACTICAL_GUIDE.md](./PRACTICAL_GUIDE.md) | Hướng dẫn thực hành từng bước |
| [THEORY.md](./THEORY.md) | Lý thuyết và khái niệm |

## ⚡ Kiến Trúc Hệ Thống

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                            ETH_UART_system (Cấp Cao Nhất)                       │
│                                    FPGA (Artix-7)                               │
│                                                                                 │
│  ┌───────────────────────────────────────────────────────────────────────────┐  │
│  │                        ETHERNET_SUB_SYSTEM                                │  │
│  │  ┌─────────────┐  ┌──────────────┐  ┌────────────┐  ┌────────────────┐   │  │
│  │  │GLOBAL_CLOCK │  │ TEMAC_WRAPPER│  │ETHERNET_RX │  │  ETHERNET_TX   │   │  │
│  │  │   _RESET    │  │  (MAC+PHY)   │  │ (Phân tích)│  │ (Đóng gói tin) │   │  │
│  │  └─────────────┘  └──────────────┘  └────────────┘  └────────────────┘   │  │
│  └───────────────────────────────────────────────────────────────────────────┘  │
│         │                    │                    │                    │        │
│         │ CLK_50_out         │ DATA_FROM_ETH_RX   │ DATA_TO_ETH_TX     │        │
│         ▼                    ▼                    ▼                    ▼        │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │                    Bộ Phân Kênh Theo Cổng (0xCC / 0xDD)                 │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
│              │                                              │                   │
│              │ Đường Cấu Hình (Cổng 0xCC)                   │ Đường Dữ Liệu     │
│              ▼                                              ▼                   │
│  ┌───────────────────────┐                      ┌───────────────────────┐      │
│  │UART_CONFIG_CONTROLLER │                      │     CTR_WR_FIFO       │      │
│  │   (Phân tích lệnh)    │                      │ (Cắt 512bit→8bit)     │      │
│  └───────────────────────┘                      └───────────────────────┘      │
│              │                                              │                   │
│              ▼                                              ▼                   │
│  ┌───────────────────────┐                      ┌───────────────────────┐      │
│  │UART_CONFIG_REGISTERS  │                      │ DRIVER_UART_TX_DYNAMIC│      │
│  │  (Baud/Parity/Depth)  │─────────────────────►│   (FIFO + Lõi TX)     │──────┼──► TX_RS422
│  └───────────────────────┘                      └───────────────────────┘      │
│              │                                                                  │
│              │ Phản hồi Cấu hình                                                │
│              ▼                                                                  │
│  ┌───────────────────────┐                      ┌───────────────────────┐      │
│  │    ETH TX MUX         │◄─────────────────────│     PACKET_DATA       │      │
│  │ (Chọn Config/Data)    │                      │ (Đóng gói 8bit→512bit)│      │
│  └───────────────────────┘                      └───────────────────────┘      │
│                                                             ▲                   │
│                                                             │                   │
│                                                 ┌───────────────────────┐      │
│                                                 │DRIVER_UART_RX_DYNAMIC │      │
│                                        RX_RS422─┼──►  (Lõi RX + FIFO)   │      │
│                                                 └───────────────────────┘      │
│                                                                                 │
│  ┌───────────────────────┐                                                     │
│  │      ILA_CHECK        │ (Probe Gỡ Lỗi)                                      │
│  └───────────────────────┘                                                     │
└─────────────────────────────────────────────────────────────────────────────────┘
```

## 🤝 Đóng Góp

Chào đón mọi đóng góp! Vui lòng gửi issues và pull requests.

## 📄 Giấy Phép

Dự án này được cung cấp cho mục đích giáo dục và nghiên cứu.

---

## 📧 Liên Hệ

**Tác giả:** TRI HIEU LE

---

*Cập nhật lần cuối: 2025/11/27*
