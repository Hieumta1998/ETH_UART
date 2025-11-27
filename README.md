# ETH_UART Converter / Bộ Chuyển Đổi ETH_UART

**Author / Tác giả:** TRI HIEU LE  
**Project Date / Ngày dự án:** 2025/11/23

---

## 📖 Overview / Tổng Quan

**[EN]**  
This project is a complete Ethernet to UART (RS-422) Converter system, including both hardware (FPGA) and software (Qt Desktop Application). It enables bidirectional data transmission between Ethernet network and UART devices with dynamic configuration support.

**[VI]**  
Dự án này là hệ thống Bộ Chuyển Đổi Ethernet sang UART (RS-422) hoàn chỉnh, bao gồm cả phần cứng (FPGA) và phần mềm (Ứng dụng Desktop Qt). Hệ thống cho phép truyền dữ liệu hai chiều giữa mạng Ethernet và các thiết bị UART với hỗ trợ cấu hình động.

---

## 🎯 Key Features / Tính Năng Chính

| Feature / Tính năng | Description / Mô tả |
|---------------------|---------------------|
| **Bidirectional Conversion** / Chuyển đổi hai chiều | ETH ↔ UART data transfer / Truyền dữ liệu ETH ↔ UART |
| **RGMII Interface** / Giao diện RGMII | 1Gbps Ethernet via RGMII / Ethernet 1Gbps qua RGMII |
| **RS-422 Support** / Hỗ trợ RS-422 | Industrial standard RS-422 UART / UART chuẩn công nghiệp RS-422 |
| **Dynamic Config** / Cấu hình động | Baudrate, Parity, Data bits configurable via UDP / Cấu hình Baudrate, Parity, Data bits qua UDP |
| **Flow Control** / Điều khiển luồng | Hardware flow control with backpressure / Điều khiển luồng phần cứng với cơ chế backpressure |
| **GUI Application** / Ứng dụng GUI | Qt/QML desktop control station / Trạm điều khiển desktop Qt/QML |
| **Variable Packet Length** / Độ dài gói tin thay đổi | Support dynamic packet length / Hỗ trợ độ dài gói tin động |

---

## 📁 Project Structure / Cấu Trúc Dự Án

```
ETH_UART/
├── ETH_UART/                    # FPGA Hardware / Phần cứng FPGA
│   ├── Sources/                 # VHDL Source files / File mã nguồn VHDL
│   │   ├── ETH_UART.vhd        # Top-level module / Module cấp cao nhất
│   │   ├── CORE/               # Core modules / Các module lõi
│   │   ├── Ethernet/           # Ethernet subsystem / Hệ thống con Ethernet
│   │   ├── RS_422/             # UART drivers / Các driver UART
│   │   └── IP_Cores/           # Xilinx IP cores / IP cores Xilinx
│   ├── Constraint/             # XDC constraint files / File ràng buộc XDC
│   ├── Bitstream/              # Generated bitstream / Bitstream đã tạo
│   └── Vivado/                 # Vivado project / Dự án Vivado
│
└── EthUartBridge/              # Software Application / Ứng dụng phần mềm
    ├── main.cpp                # Application entry / Điểm vào ứng dụng
    ├── main.qml                # QML UI definition / Định nghĩa giao diện QML
    ├── bridgebackend.cpp       # Backend logic / Logic backend
    ├── bridgebackend.h         # Backend header / Header backend
    └── EthUartBridge.pro       # Qt project file / File dự án Qt
```

> See [STRUCTURE.md](./STRUCTURE.md) for detailed structure / Xem [STRUCTURE.md](./STRUCTURE.md) để biết cấu trúc chi tiết

---

## 🛠️ Hardware Requirements / Yêu Cầu Phần Cứng

**[EN]**
- FPGA Board: Xilinx Artix-7 (tested on A7-LITE)
- Ethernet PHY: RTL8211 or compatible RGMII PHY
- RS-422 Transceiver: MAX485 or compatible
- Clock: 50MHz oscillator

**[VI]**
- Bo mạch FPGA: Xilinx Artix-7 (đã thử nghiệm trên A7-LITE)
- Ethernet PHY: RTL8211 hoặc PHY RGMII tương thích
- Bộ thu phát RS-422: MAX485 hoặc tương đương
- Xung clock: Bộ dao động 50MHz

---

## 💻 Software Requirements / Yêu Cầu Phần Mềm

**[EN]**
- **Vivado Design Suite**: 2020.1 or later (for FPGA development)
- **Qt Framework**: 6.x with Quick/QML support
- **Npcap**: For raw packet capture on Windows
- **Npcap SDK**: Development library for Npcap

**[VI]**
- **Vivado Design Suite**: 2020.1 hoặc mới hơn (cho phát triển FPGA)
- **Qt Framework**: 6.x với hỗ trợ Quick/QML
- **Npcap**: Để bắt gói tin thô trên Windows
- **Npcap SDK**: Thư viện phát triển cho Npcap

---

## 🚀 Quick Start / Bắt Đầu Nhanh

### FPGA Setup / Cài Đặt FPGA

**[EN]**
1. Open Vivado and load the project from `ETH_UART/Vivado/ETH_UART_prj`
2. Generate bitstream
3. Program the FPGA board
4. Connect Ethernet and RS-422 cables

**[VI]**
1. Mở Vivado và tải dự án từ `ETH_UART/Vivado/ETH_UART_prj`
2. Tạo bitstream
3. Nạp chương trình vào bo FPGA
4. Kết nối cáp Ethernet và RS-422

### Software Setup / Cài Đặt Phần Mềm

**[EN]**
1. Install Qt 6.x with QML/Quick modules
2. Install Npcap from https://npcap.com
3. Download Npcap SDK and extract to `C:\Tools\npcapsdk`
4. Open `EthUartBridge.pro` in Qt Creator
5. Build and run the application

**[VI]**
1. Cài đặt Qt 6.x với các module QML/Quick
2. Cài đặt Npcap từ https://npcap.com
3. Tải Npcap SDK và giải nén vào `C:\Tools\npcapsdk`
4. Mở `EthUartBridge.pro` trong Qt Creator
5. Build và chạy ứng dụng

---

## 📡 Communication Protocol / Giao Thức Truyền Thông

### UDP Ports / Cổng UDP

| Port | Function / Chức năng |
|------|---------------------|
| `204 (0x00CC)` | Configuration / Cấu hình |
| `221 (0x00DD)` | Data Transfer / Truyền dữ liệu |

### Configuration Packet / Gói Tin Cấu Hình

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

---

## 📚 Documentation / Tài Liệu

| Document / Tài liệu | Description / Mô tả |
|---------------------|---------------------|
| [README.md](./README.md) | This file / File này |
| [STRUCTURE.md](./STRUCTURE.md) | Detailed project structure / Cấu trúc dự án chi tiết |
| [PRACTICAL_GUIDE.md](./PRACTICAL_GUIDE.md) | Step-by-step practical guide / Hướng dẫn thực hành từng bước |
| [THEORY.md](./THEORY.md) | Theory and concepts / Lý thuyết và khái niệm |

---

## ⚡ System Architecture / Kiến Trúc Hệ Thống

```
                    ┌─────────────────────────────────────────────────────────┐
                    │                    FPGA (Artix-7)                       │
                    │                                                          │
  ┌──────────┐      │  ┌─────────────┐    ┌──────────────┐    ┌────────────┐  │      ┌──────────┐
  │ Ethernet │──────┼──│ TEMAC IP   │────│ ETH Subsys   │────│ CTR_WR_FIFO│──┼──────│ RS-422   │
  │   PHY    │ RGMII│  │ (MAC Layer)│    │ (Parser/Mux) │    │            │  │ TX   │ Device   │
  │          │──────┼──│            │────│              │────│            │──┼──────│          │
  └──────────┘      │  └─────────────┘    └──────────────┘    └────────────┘  │      └──────────┘
                    │                           │                    ↑         │
                    │                    ┌──────┴──────┐             │         │
                    │                    │ Config Ctrl │      ┌─────┴──────┐  │
                    │                    └─────────────┘      │ UART Driver│  │
                    │                                         │ (TX/RX)    │  │
                    │  ┌─────────────┐    ┌──────────────┐    └────────────┘  │
                    │  │ PACKET_DATA │────│ ETH TX Block │                    │
                    │  └─────────────┘    └──────────────┘                    │
                    │                                                          │
                    └─────────────────────────────────────────────────────────┘
```

---

## 🤝 Contributing / Đóng Góp

**[EN]**  
Contributions are welcome! Please feel free to submit issues and pull requests.

**[VI]**  
Chào đón mọi đóng góp! Vui lòng gửi issues và pull requests.

---

## 📄 License / Giấy Phép

**[EN]**  
This project is provided for educational and research purposes.

**[VI]**  
Dự án này được cung cấp cho mục đích giáo dục và nghiên cứu.

---

## 📧 Contact / Liên Hệ

**Author / Tác giả:** TRI HIEU LE

---

*Last updated / Cập nhật lần cuối: 2025/11/27*
