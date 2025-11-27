# Theory and Concepts / Lý Thuyết và Khái Niệm

**Author / Tác giả:** TRI HIEU LE  
**Project:** ETH_UART Converter / Bộ Chuyển Đổi ETH_UART

---

## 📋 Table of Contents / Mục Lục

1. [Introduction / Giới Thiệu](#1-introduction--giới-thiệu)
2. [Ethernet Protocol / Giao Thức Ethernet](#2-ethernet-protocol--giao-thức-ethernet)
3. [UART Protocol / Giao Thức UART](#3-uart-protocol--giao-thức-uart)
4. [RS-422 Standard / Chuẩn RS-422](#4-rs-422-standard--chuẩn-rs-422)
5. [Data Framing / Khung Dữ Liệu](#5-data-framing--khung-dữ-liệu)
6. [FPGA-Based Converter Design / Thiết Kế Bộ Chuyển Đổi Trên FPGA](#6-fpga-based-converter-design--thiết-kế-bộ-chuyển-đổi-trên-fpga)
7. [Project Implementation / Triển Khai Dự Án](#7-project-implementation--triển-khai-dự-án)
8. [Performance Considerations / Xem Xét Hiệu Suất](#8-performance-considerations--xem-xét-hiệu-suất)
9. [Future Improvements / Cải Tiến Tương Lai](#9-future-improvements--cải-tiến-tương-lai)

---

## 1. Introduction / Giới Thiệu

**[EN]**  
Communication protocol converters are essential devices in industrial automation, embedded systems, and IoT applications. They bridge different communication standards, enabling legacy devices to connect with modern networks.

This document explains the theoretical foundations of the ETH_UART converter project, covering Ethernet and UART protocols, the advantages of FPGA implementation, and how the project architecture maps to these concepts.

**[VI]**  
Bộ chuyển đổi giao thức truyền thông là thiết bị thiết yếu trong tự động hóa công nghiệp, hệ thống nhúng và ứng dụng IoT. Chúng kết nối các chuẩn truyền thông khác nhau, cho phép các thiết bị cũ kết nối với mạng hiện đại.

Tài liệu này giải thích các nền tảng lý thuyết của dự án chuyển đổi ETH_UART, bao gồm các giao thức Ethernet và UART, ưu điểm của triển khai FPGA, và cách kiến trúc dự án ánh xạ với các khái niệm này.

---

## 2. Ethernet Protocol / Giao Thức Ethernet

### 2.1 Overview / Tổng Quan

**[EN]**  
Ethernet is the predominant wired local area network (LAN) technology. Developed in the 1970s by Xerox PARC and later standardized as IEEE 802.3, it operates at the Data Link Layer (Layer 2) and Physical Layer (Layer 1) of the OSI model.

**[VI]**  
Ethernet là công nghệ mạng cục bộ có dây (LAN) chủ đạo. Được phát triển vào những năm 1970 bởi Xerox PARC và sau đó được chuẩn hóa thành IEEE 802.3, nó hoạt động ở Tầng Liên Kết Dữ Liệu (Tầng 2) và Tầng Vật Lý (Tầng 1) của mô hình OSI.

### 2.2 Ethernet Frame Structure / Cấu Trúc Khung Ethernet

```
┌───────────────────────────────────────────────────────────────────────────────┐
│                         ETHERNET FRAME (IEEE 802.3)                           │
├─────────┬─────────┬───────────┬───────────┬──────────────────┬────────┬───────┤
│Preamble │  SFD    │ Dest MAC  │ Src MAC   │    EtherType/    │Payload │  FCS  │
│ 7 bytes │ 1 byte  │ 6 bytes   │ 6 bytes   │    Length (2B)   │46-1500 │4 bytes│
├─────────┴─────────┴───────────┴───────────┴──────────────────┴────────┴───────┤
│ 10101010...       │ 10101011  │ Destination│ Source Address  │ Type=  │ CRC32 │
│ (Synchronization) │ (Start)   │ Address    │                 │ 0x0800 │       │
│                   │           │            │                 │ (IPv4) │       │
└───────────────────┴───────────┴────────────┴─────────────────┴────────┴───────┘
```

**Frame Fields / Các Trường Khung:**

| Field / Trường | Size / Kích thước | Description / Mô tả |
|----------------|-------------------|---------------------|
| Preamble | 7 bytes | Synchronization pattern (10101010...) / Mẫu đồng bộ |
| SFD (Start Frame Delimiter) | 1 byte | Frame start marker (10101011) / Đánh dấu bắt đầu khung |
| Destination MAC | 6 bytes | Target device address / Địa chỉ thiết bị đích |
| Source MAC | 6 bytes | Sender device address / Địa chỉ thiết bị gửi |
| EtherType/Length | 2 bytes | Protocol type or payload length / Loại giao thức hoặc độ dài |
| Payload | 46-1500 bytes | Actual data / Dữ liệu thực tế |
| FCS | 4 bytes | Frame Check Sequence (CRC-32) / Chuỗi kiểm tra khung |

### 2.3 RGMII Interface / Giao Diện RGMII

**[EN]**  
RGMII (Reduced Gigabit Media Independent Interface) is a standard interface between Ethernet MAC and PHY chips. It uses a reduced pin count compared to GMII.

**[VI]**  
RGMII (Giao Diện Media Độc Lập Gigabit Giảm) là giao diện chuẩn giữa chip MAC và PHY Ethernet. Nó sử dụng số lượng chân giảm so với GMII.

**RGMII Signals / Tín Hiệu RGMII:**

```
┌─────────────┐                           ┌─────────────┐
│    MAC      │    TXC (TX Clock)         │    PHY      │
│   (FPGA)    │ ──────────────────────►   │ (RTL8211)   │
│             │    TXD[3:0] (TX Data)     │             │
│             │ ──────────────────────►   │             │
│             │    TX_CTL (TX Control)    │             │
│             │ ──────────────────────►   │             │
│             │                           │             │
│             │    RXC (RX Clock)         │             │
│             │ ◄──────────────────────   │             │
│             │    RXD[3:0] (RX Data)     │             │
│             │ ◄──────────────────────   │             │
│             │    RX_CTL (RX Control)    │             │
│             │ ◄──────────────────────   │             │
└─────────────┘                           └─────────────┘
```

**[EN]**  
- Data is transferred on both rising and falling edges of the clock (DDR)
- 125MHz clock for 1Gbps operation
- 4-bit data path (8 bits per clock cycle due to DDR)

**[VI]**  
- Dữ liệu được truyền trên cả cạnh lên và cạnh xuống của clock (DDR)
- Clock 125MHz cho hoạt động 1Gbps
- Đường dữ liệu 4-bit (8 bit mỗi chu kỳ clock do DDR)

### 2.4 UDP/IP Stack / Ngăn Xếp UDP/IP

**[EN]**  
This project uses UDP over IP for Ethernet communication due to its simplicity and low latency.

**[VI]**  
Dự án này sử dụng UDP trên IP cho truyền thông Ethernet do tính đơn giản và độ trễ thấp.

```
┌─────────────────────────────────────────────────────────────────┐
│                    UDP/IP PACKET STRUCTURE                       │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │                  ETHERNET HEADER (14B)                  │    │
│  │  Dest MAC (6B) │ Src MAC (6B) │ EtherType 0x0800 (2B)  │    │
│  └─────────────────────────────────────────────────────────┘    │
│                              │                                   │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │                   IP HEADER (20B min)                   │    │
│  │  Ver│IHL│TOS│Total Len│ID│Flags│Frag│TTL│Proto│Chksum │    │
│  │              │ Src IP (4B) │ Dest IP (4B) │             │    │
│  └─────────────────────────────────────────────────────────┘    │
│                              │                                   │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │                    UDP HEADER (8B)                      │    │
│  │    Src Port (2B) │ Dest Port (2B) │ Length │ Checksum  │    │
│  └─────────────────────────────────────────────────────────┘    │
│                              │                                   │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │                      UDP PAYLOAD                        │    │
│  │                    (UART Data)                          │    │
│  └─────────────────────────────────────────────────────────┘    │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

**Project Port Assignments / Phân Công Cổng Dự Án:**

| Port / Cổng | Value / Giá trị | Purpose / Mục đích |
|-------------|-----------------|-------------------|
| Config Port | 0x00CC (204) | UART configuration commands / Lệnh cấu hình UART |
| Data Port | 0x00DD (221) | UART data transfer / Truyền dữ liệu UART |

---

## 3. UART Protocol / Giao Thức UART

### 3.1 Overview / Tổng Quan

**[EN]**  
UART (Universal Asynchronous Receiver/Transmitter) is a serial communication protocol that transmits data bit by bit without a shared clock signal. Instead, both sender and receiver agree on a baud rate (bits per second).

**[VI]**  
UART (Bộ Thu Phát Không Đồng Bộ Đa Năng) là giao thức truyền thông nối tiếp truyền dữ liệu từng bit một mà không có tín hiệu clock chung. Thay vào đó, cả người gửi và người nhận đồng ý về tốc độ baud (bit trên giây).

### 3.2 UART Frame Format / Định Dạng Khung UART

```
                          UART FRAME STRUCTURE
                               
        ┌─────────────────────────────────────────────────────────┐
        │                                                         │
Idle    │ Start │  D0  │  D1  │  D2  │...│  Dn  │Parity│ Stop   │ Idle
 (1)    │  (0)  │      │      │      │   │      │(opt) │ (1/2)  │ (1)
        │       │      │      │      │   │      │      │        │
        └─┬─────┴──────┴──────┴──────┴───┴──────┴──────┴────────┬┘
          │                                                      │
          │◄──────────── Frame Duration ────────────────────────►│
          │      (1/Baud Rate × Total Bits)                      │
          │                                                      │

     ───┐   ┌───┬───┬───┬───┬───┬───┬───┬───┬───┬───┐   ┌───────
        │   │   │ 0 │ 1 │ 0 │ 1 │ 0 │ 1 │ 1 │ P │   │   │
        │   │   │   │   │   │   │   │   │   │   │ S │   │
        └───┘   └───┴───┴───┴───┴───┴───┴───┴───┴───┘   │
        Start    Data Bits (LSB First)     Parity Stop  
```

**Frame Components / Thành Phần Khung:**

| Component / Thành phần | Description / Mô tả |
|------------------------|---------------------|
| **Start Bit** / Bit Bắt đầu | Logic LOW (0), signals frame start / Logic THẤP (0), báo hiệu bắt đầu khung |
| **Data Bits** / Bit Dữ liệu | 5-9 bits, LSB first / 5-9 bit, LSB trước |
| **Parity Bit** / Bit Chẵn lẻ | Optional: None, Odd, Even / Tùy chọn: Không, Lẻ, Chẵn |
| **Stop Bits** / Bit Dừng | 1, 1.5, or 2 bits at Logic HIGH / 1, 1.5 hoặc 2 bit ở Logic CAO |

### 3.3 Baud Rate Calculation / Tính Toán Tốc Độ Baud

**[EN]**  
The baud rate determines the transmission speed. Common baud rates include:

**[VI]**  
Tốc độ baud xác định tốc độ truyền. Các tốc độ baud phổ biến bao gồm:

| Baud Rate | Bit Period / Chu kỳ bit | Byte Duration (8N1) |
|-----------|-------------------------|---------------------|
| 9600 | 104.17 µs | 1.042 ms |
| 115200 | 8.68 µs | 86.8 µs |
| 921600 | 1.085 µs | 10.85 µs |

**Formula / Công thức:**

```
Bit Period = 1 / Baud Rate

Example / Ví dụ:
- Baud Rate = 115200 bps
- Bit Period = 1 / 115200 = 8.68 µs
- Frame Duration (8N1) = (1 + 8 + 0 + 1) × 8.68 µs = 86.8 µs
```

### 3.4 Oversampling / Lấy Mẫu Quá

**[EN]**  
UART receivers use oversampling (typically 16x) to accurately detect bit transitions and sample data at the optimal point (middle of each bit).

**[VI]**  
Bộ thu UART sử dụng lấy mẫu quá (thường là 16x) để phát hiện chính xác các chuyển đổi bit và lấy mẫu dữ liệu tại điểm tối ưu (giữa mỗi bit).

```
                    16x Oversampling Example
                    
     ┌─────────────────────────────────────────────────┐
     │          One Bit Period (16 samples)           │
     ├─┬─┬─┬─┬─┬─┬─┬─┬─┬─┬─┬─┬─┬─┬─┬─┬────────────────┤
     │0│1│2│3│4│5│6│7│8│9│A│B│C│D│E│F│                │
     ├─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴─┴────────────────┤
     │                   ↑                             │
     │            Sample Point (middle)                │
     │          Best accuracy at sample 7-8           │
     └─────────────────────────────────────────────────┘
```

---

## 4. RS-422 Standard / Chuẩn RS-422

### 4.1 Overview / Tổng Quan

**[EN]**  
RS-422 (TIA/EIA-422) is a balanced differential signaling standard for serial communication. It provides better noise immunity and longer cable distances compared to RS-232.

**[VI]**  
RS-422 (TIA/EIA-422) là chuẩn tín hiệu vi sai cân bằng cho truyền thông nối tiếp. Nó cung cấp khả năng chống nhiễu tốt hơn và khoảng cách cáp dài hơn so với RS-232.

### 4.2 RS-422 vs RS-232 Comparison / So Sánh RS-422 và RS-232

| Feature / Tính năng | RS-232 | RS-422 |
|---------------------|--------|--------|
| Signaling / Tín hiệu | Single-ended / Đơn cực | Differential / Vi sai |
| Voltage Range / Dải điện áp | ±3V to ±15V | ±2V to ±6V |
| Max Distance / Khoảng cách tối đa | ~15m | ~1200m |
| Max Data Rate / Tốc độ tối đa | 20 kbps (at 15m) | 10 Mbps (at 12m) |
| Noise Immunity / Chống nhiễu | Low / Thấp | High / Cao |
| Receivers / Số bộ thu | 1 | Up to 10 |

### 4.3 Differential Signaling / Tín Hiệu Vi Sai

```
                    RS-422 Differential Signaling
                    
     Transmitter                              Receiver
     ┌──────────┐                           ┌──────────┐
     │          │     A (Non-inverted)      │          │
     │   TX+    ├───────────────────────────┤   RX+    │
     │          │         ┃                 │          │
     │          │     B (Inverted)          │          │
     │   TX-    ├───────────────────────────┤   RX-    │
     │          │         ┃                 │          │
     │   GND    ├─────────┸─────────────────┤   GND    │
     └──────────┘                           └──────────┘
     
     
     Logic '1': TX+ > TX- (A > B)
     Logic '0': TX+ < TX- (A < B)
     
           TX+  ────┐       ┌────────┐       ┌────
                    │       │        │       │
           TX-  ────┴───────┴────────┴───────┴────
                    │       │        │       │
                    ▼       ▼        ▼       ▼
           Data     1       0        1       0
```

**[EN]**  
**Advantages of differential signaling:**
1. Common-mode noise rejection
2. Higher speeds over longer distances
3. Lower voltage swings reduce EMI

**[VI]**  
**Ưu điểm của tín hiệu vi sai:**
1. Loại bỏ nhiễu chế độ chung
2. Tốc độ cao hơn trên khoảng cách dài hơn
3. Biên độ điện áp thấp giảm EMI

---

## 5. Data Framing / Khung Dữ Liệu

### 5.1 Packet vs Frame / Gói Tin vs Khung

**[EN]**  
Understanding the difference between packets and frames is crucial for protocol converter design:

**[VI]**  
Hiểu sự khác biệt giữa gói tin và khung là rất quan trọng cho thiết kế bộ chuyển đổi giao thức:

```
┌────────────────────────────────────────────────────────────────────┐
│                         TERMINOLOGY                                 │
├────────────────────────────────────────────────────────────────────┤
│                                                                     │
│  Application Layer    →  Message / Thông điệp                      │
│                            ↓                                        │
│  Transport Layer      →  Segment (TCP) / Datagram (UDP)            │
│                            ↓                                        │
│  Network Layer        →  Packet / Gói tin                          │
│                            ↓                                        │
│  Data Link Layer      →  Frame / Khung                             │
│                            ↓                                        │
│  Physical Layer       →  Bits / Bit                                │
│                                                                     │
└────────────────────────────────────────────────────────────────────┘
```

### 5.2 Data Fragmentation / Phân Mảnh Dữ Liệu

**[EN]**  
The converter must handle data size differences between Ethernet (up to 1500 bytes) and UART (byte-by-byte):

**[VI]**  
Bộ chuyển đổi phải xử lý sự khác biệt kích thước dữ liệu giữa Ethernet (tối đa 1500 byte) và UART (từng byte):

```
                    FRAGMENTATION EXAMPLE
                    
     Ethernet Packet (64 bytes)
     ┌─────────────────────────────────────────────────────────┐
     │ B0 │ B1 │ B2 │ B3 │ B4 │ ... │ B62 │ B63              │
     └─────────────────────────────────────────────────────────┘
                              │
                              ▼  FRAGMENTATION
                              
     UART Frames (one byte each)
     ┌───────┐ ┌───────┐ ┌───────┐     ┌───────┐ ┌───────┐
     │  B0   │ │  B1   │ │  B2   │ ... │  B62  │ │  B63  │
     └───────┘ └───────┘ └───────┘     └───────┘ └───────┘
         │         │         │             │         │
         ▼         ▼         ▼             ▼         ▼
     ┌───────────────────────────────────────────────────────┐
     │ Start│Data│Parity│Stop │ Start│Data│Parity│Stop│ ... │
     └───────────────────────────────────────────────────────┘
                    UART Serial Stream
```

### 5.3 Flow Control Considerations / Xem Xét Điều Khiển Luồng

**[EN]**  
Since Ethernet is much faster than UART, flow control is essential:

| Interface / Giao diện | Speed / Tốc độ | Data Rate |
|------------------------|----------------|-----------|
| Gigabit Ethernet | 1 Gbps | 125 MB/s |
| UART (921600 baud) | 921.6 kbps | ~92 KB/s |

**Speed Ratio / Tỷ lệ tốc độ:** ~1360:1

**[VI]**  
Vì Ethernet nhanh hơn nhiều so với UART, điều khiển luồng là cần thiết:

---

## 6. FPGA-Based Converter Design / Thiết Kế Bộ Chuyển Đổi Trên FPGA

### 6.1 Why FPGA? / Tại Sao Chọn FPGA?

**[EN]**  
FPGAs (Field-Programmable Gate Arrays) offer unique advantages for protocol converters:

**[VI]**  
FPGA (Mảng Cổng Có Thể Lập Trình Tại Chỗ) cung cấp các ưu điểm độc đáo cho bộ chuyển đổi giao thức:

| Advantage / Ưu điểm | Description / Mô tả |
|---------------------|---------------------|
| **Parallel Processing** / Xử lý song song | Handle TX and RX simultaneously / Xử lý TX và RX đồng thời |
| **Deterministic Timing** / Thời gian xác định | Precise timing for UART / Thời gian chính xác cho UART |
| **Low Latency** / Độ trễ thấp | No OS overhead / Không có overhead từ HĐH |
| **Flexibility** / Linh hoạt | Reconfigurable logic / Logic có thể cấu hình lại |
| **Integration** / Tích hợp | MAC + UART in one chip / MAC + UART trong một chip |

### 6.2 Hardware Architecture / Kiến Trúc Phần Cứng

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                        FPGA INTERNAL ARCHITECTURE                             │
│                                                                               │
│  ┌─────────────┐    ┌──────────────────────────────────────────────────────┐ │
│  │   Clock     │    │              DATA PROCESSING CORE                    │ │
│  │  Generator  │    │                                                      │ │
│  │  ┌───────┐  │    │  ┌────────────┐    ┌─────────────┐    ┌──────────┐  │ │
│  │  │ PLL   │──┼────┼──│ 512-bit    │────│ FIFO Write  │────│ UART TX  │  │ │
│  │  │50→125 │  │    │  │ Parser     │    │ Controller  │    │ Driver   │──┼─┼─► RS422
│  │  │MHz    │  │    │  │            │    │             │    │          │  │ │   TX
│  │  └───────┘  │    │  └────────────┘    └─────────────┘    └──────────┘  │ │
│  └─────────────┘    │         │                                            │ │
│                     │         ▼                                            │ │
│  ┌─────────────┐    │  ┌─────────────┐                                     │ │
│  │   RGMII     │    │  │ Port-based  │                                     │ │
│  │   MAC IP    │◄───┼──│   Demux     │                                     │ │
│  │             │    │  │ 0xCC/0xDD   │                                     │ │
│  │  ┌───────┐  │    │  └─────────────┘                                     │ │
│  │  │TEMAC  │──┼────┼─────────┘                                            │ │
│  │  │Core   │  │    │                                                      │ │
│  │  └───────┘  │    │  ┌────────────┐    ┌─────────────┐    ┌──────────┐  │ │
│  │      ▲      │    │  │ Config     │────│ Config      │────│ Status   │  │ │
│  │      │      │    │  │ Controller │    │ Registers   │    │ Response │  │ │
│  └──────┼──────┘    │  └────────────┘    └─────────────┘    └──────────┘  │ │
│         │           │                                                      │ │
│         │           │  ┌────────────┐    ┌─────────────┐    ┌──────────┐  │ │
│  PHY◄───┴───────────┼──│ Packet     │◄───│ UART RX     │◄───│ UART RX  │◄─┼─┼─ RS422
│                     │  │ Assembler  │    │ FIFO        │    │ Driver   │  │ │   RX
│                     │  └────────────┘    └─────────────┘    └──────────┘  │ │
│                     │                                                      │ │
│                     └──────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────────────────────────┘
```

### 6.3 Clock Domains / Miền Clock

**[EN]**  
The design involves multiple clock domains that require careful synchronization:

**[VI]**  
Thiết kế liên quan đến nhiều miền clock cần đồng bộ hóa cẩn thận:

```
┌────────────────────────────────────────────────────────────────────┐
│                    CLOCK DOMAIN MAP                                 │
├────────────────────────────────────────────────────────────────────┤
│                                                                     │
│    50 MHz (Input)                                                   │
│        │                                                            │
│        ▼                                                            │
│   ┌─────────┐                                                       │
│   │   PLL   │                                                       │
│   └────┬────┘                                                       │
│        │                                                            │
│        ├──────► 125 MHz ──────► Ethernet MAC (TX/RX)               │
│        │                                                            │
│        ├──────► 100 MHz ──────► Internal Processing                │
│        │                                                            │
│        ├──────► 50 MHz ───────► System Logic / UART                │
│        │                                                            │
│        └──────► 10 MHz ───────► Slow Status Logic                  │
│                                                                     │
│   Clock Domain Crossings (CDC):                                     │
│   • 125MHz ↔ 50MHz: AXI Stream Interconnect (FIFO-based)           │
│   • 50MHz ↔ UART Baud: Baud Rate Generator                         │
│                                                                     │
└────────────────────────────────────────────────────────────────────┘
```

### 6.4 AXI Stream Interface / Giao Diện AXI Stream

**[EN]**  
AXI Stream is used for high-throughput data transfer between modules:

**[VI]**  
AXI Stream được sử dụng để truyền dữ liệu thông lượng cao giữa các module:

```
        AXI STREAM HANDSHAKE
        
        Master                     Slave
          │                          │
    TDATA ├────────────────────────► │
    TKEEP ├────────────────────────► │
    TLAST ├────────────────────────► │
   TVALID ├────────────────────────► │
          │                          │
   TREADY │ ◄────────────────────────┤
          │                          │
          
    Data transfer occurs when TVALID=1 AND TREADY=1
    Truyền dữ liệu xảy ra khi TVALID=1 VÀ TREADY=1
```

**Signal Descriptions / Mô tả tín hiệu:**

| Signal | Width | Description / Mô tả |
|--------|-------|---------------------|
| TDATA | 512 bits | Data payload / Dữ liệu tải |
| TKEEP | 64 bits | Byte valid mask / Mặt nạ byte hợp lệ |
| TLAST | 1 bit | Last beat of packet / Beat cuối của gói |
| TVALID | 1 bit | Data valid indicator / Chỉ báo dữ liệu hợp lệ |
| TREADY | 1 bit | Receiver ready / Bộ thu sẵn sàng |

---

## 7. Project Implementation / Triển Khai Dự Án

### 7.1 Mapping Theory to Project Structure / Ánh Xạ Lý Thuyết Vào Cấu Trúc Dự Án

**[EN]**  
Here's how the theoretical concepts map to actual project modules:

**[VI]**  
Đây là cách các khái niệm lý thuyết ánh xạ vào các module dự án thực tế:

| Theory Concept | Project Module | File |
|----------------|----------------|------|
| Ethernet MAC Layer | TEMAC Core | `TEMAC_CORE.vhd`, `TEMAC_WRAPPER.vhd` |
| RGMII Interface | TEMAC Wrapper | `TEMAC_WRAPPER.vhd` |
| UDP/IP Parsing | Ethernet RX | `ETHERNET_RX.vhd`, `PARSER_512BIT.vhd` |
| UDP/IP Building | Ethernet TX | `ETHERNET_TX.vhd`, `ETHERNET_PACKING.vhd` |
| Data Fragmentation | FIFO Write Ctrl | `CTR_WR_FIFO.vhd` |
| Data Assembly | Packet Data | `PACKET_DATA.vhd` |
| UART TX | TX Driver | `driver_uart_tx_dynamic.vhd` |
| UART RX | RX Driver | `driver_uart_rx_dynamic.vhd` |
| Baud Rate Gen | Baud Pulse | `baud_pulse_dynamic.vhd` |
| Oversampling | OS Pulse | `os_pulse_dynamic.vhd` |
| Flow Control | BUSY signals | `CTR_WR_FIFO.vhd` |
| Dynamic Config | Config Ctrl | `UART_CONFIG_CONTROLLER.vhd` |

### 7.2 Data Flow Implementation / Triển Khai Luồng Dữ Liệu

#### Downlink (Ethernet → UART) / Đường Xuống

```
┌───────────────────────────────────────────────────────────────────────────┐
│                    DOWNLINK DATA FLOW                                      │
├───────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  1. RGMII PHY receives Ethernet frame                                      │
│     Tín hiệu RGMII PHY nhận khung Ethernet                                │
│           │                                                                │
│           ▼                                                                │
│  2. TEMAC IP extracts MAC payload → AXI Stream 8-bit                       │
│     TEMAC IP trích xuất tải MAC → AXI Stream 8-bit                        │
│           │                                                                │
│           ▼                                                                │
│  3. axis_interconnect_8_512 converts 8-bit → 512-bit beats                │
│     axis_interconnect_8_512 chuyển đổi 8-bit → beat 512-bit              │
│           │                                                                │
│           ▼                                                                │
│  4. ETHERNET_RX parses UDP header, extracts payload                        │
│     ETHERNET_RX phân tích header UDP, trích xuất tải                      │
│           │                                                                │
│           ▼                                                                │
│  5. Port check: 0xCC → Config, 0xDD → Data                                 │
│     Kiểm tra cổng: 0xCC → Cấu hình, 0xDD → Dữ liệu                        │
│           │                                                                │
│           ├───► CONFIG path: UART_CONFIG_CONTROLLER                        │
│           │                                                                │
│           └───► DATA path:                                                 │
│                      │                                                     │
│                      ▼                                                     │
│  6. CTR_WR_FIFO slices 512-bit beat → 8-bit bytes                         │
│     CTR_WR_FIFO cắt beat 512-bit → byte 8-bit                             │
│           │                                                                │
│           ▼                                                                │
│  7. UART TX FIFO buffers bytes                                             │
│     UART TX FIFO đệm các byte                                              │
│           │                                                                │
│           ▼                                                                │
│  8. UART_TX_CORE serializes each byte → RS-422                            │
│     UART_TX_CORE tuần tự hóa mỗi byte → RS-422                            │
│                                                                            │
└───────────────────────────────────────────────────────────────────────────┘
```

#### Uplink (UART → Ethernet) / Đường Lên

```
┌───────────────────────────────────────────────────────────────────────────┐
│                    UPLINK DATA FLOW                                        │
├───────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  1. RS-422 RX receives serial data                                         │
│     RS-422 RX nhận dữ liệu nối tiếp                                       │
│           │                                                                │
│           ▼                                                                │
│  2. UART_RX_CORE deserializes → 8-bit bytes                               │
│     UART_RX_CORE giải tuần tự hóa → byte 8-bit                            │
│           │                                                                │
│           ▼                                                                │
│  3. UART RX FIFO buffers received bytes                                    │
│     UART RX FIFO đệm các byte đã nhận                                      │
│           │                                                                │
│           ▼                                                                │
│  4. PACKET_DATA:                                                           │
│     - Waits for 64 bytes OR 5ms timeout                                   │
│     - Đợi 64 byte HOẶC timeout 5ms                                        │
│     - Assembles 512-bit Ethernet beat                                      │
│     - Đóng gói beat Ethernet 512-bit                                      │
│           │                                                                │
│           ▼                                                                │
│  5. ETHERNET_TX adds UDP/IP/ETH headers                                    │
│     ETHERNET_TX thêm header UDP/IP/ETH                                    │
│           │                                                                │
│           ▼                                                                │
│  6. axis_interconnect_512_8 converts 512-bit → 8-bit                      │
│     axis_interconnect_512_8 chuyển đổi 512-bit → 8-bit                   │
│           │                                                                │
│           ▼                                                                │
│  7. TEMAC IP transmits via RGMII                                           │
│     TEMAC IP truyền qua RGMII                                             │
│                                                                            │
└───────────────────────────────────────────────────────────────────────────┘
```

### 7.3 Flow Control Implementation / Triển Khai Điều Khiển Luồng

**[EN]**  
The project implements backpressure-based flow control:

**[VI]**  
Dự án triển khai điều khiển luồng dựa trên backpressure:

```
┌─────────────────────────────────────────────────────────────────────┐
│                    BACKPRESSURE FLOW CONTROL                         │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│   ETHERNET_RX      CTR_WR_FIFO       UART_TX_FIFO      UART_TX      │
│        │                │                  │              │          │
│        │   DATA_NEW     │                  │              │          │
│        ├───────────────►│                  │              │          │
│        │                │    WR_EN         │              │          │
│        │                ├─────────────────►│              │          │
│        │                │                  │    TX_DATA   │          │
│        │                │                  ├─────────────►│          │
│        │                │                  │              │          │
│        │                │    FIFO_FULL     │              │          │
│        │                │◄─────────────────┤              │          │
│        │                │                  │              │          │
│        │      BUSY      │                  │              │          │
│        │◄───────────────┤                  │              │          │
│        │                │                  │              │          │
│        │ (Stop sending) │                  │              │          │
│        │                │                  │              │          │
│                                                                      │
│   When FIFO_FULL → CTR_WR_FIFO sets BUSY → ETHERNET_RX pauses       │
│   Khi FIFO_FULL → CTR_WR_FIFO đặt BUSY → ETHERNET_RX tạm dừng       │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 8. Performance Considerations / Xem Xét Hiệu Suất

### 8.1 Throughput Analysis / Phân Tích Thông Lượng

**[EN]**  
Maximum theoretical throughput:

**[VI]**  
Thông lượng lý thuyết tối đa:

| Direction | Bottleneck | Max Rate |
|-----------|------------|----------|
| ETH → UART | UART TX (921600 baud) | ~92 KB/s |
| UART → ETH | UART RX (921600 baud) | ~92 KB/s |
| Ethernet (theoretical) | 1 Gbps | ~125 MB/s |

**Formula / Công thức:**
```
UART Throughput = Baud Rate / Bits per Frame
                = 921600 / (1 + 8 + 0 + 1)
                = 92160 bytes/second
                ≈ 90 KB/s
```

### 8.2 Latency Factors / Các Yếu Tố Độ Trễ

| Stage / Giai đoạn | Latency / Độ trễ | Notes / Ghi chú |
|-------------------|------------------|-----------------|
| PHY processing | ~100 ns | RGMII interface |
| MAC processing | ~1 µs | TEMAC core |
| AXI FIFO | ~500 ns | Clock domain crossing |
| Parser | ~200 ns | Header extraction |
| UART TX | Variable | 1/Baud Rate per bit |

### 8.3 Buffer Requirements / Yêu Cầu Bộ Đệm

**[EN]**  
FIFO sizing is critical to prevent data loss:

**[VI]**  
Kích thước FIFO rất quan trọng để tránh mất dữ liệu:

```
Required FIFO Depth = (Ethernet Rate - UART Rate) × Max Burst Duration

Example / Ví dụ:
- Ethernet burst: 1500 bytes in ~12 µs
- UART drain rate: 92 KB/s
- Required buffer: 1500 bytes minimum
- Implemented: 256 × 16-bit = 512 bytes (sufficient for controlled bursts)
```

---

## 9. Future Improvements / Cải Tiến Tương Lai

### 9.1 Possible Enhancements / Các Cải Tiến Có Thể

**[EN]**

1. **TCP Support** / Hỗ trợ TCP
   - Add TCP/IP stack for reliable data transfer
   - Handle retransmission and congestion control

2. **Multi-UART Channels** / Nhiều kênh UART
   - Support multiple UART ports (4-8 channels)
   - Independent configuration per channel

3. **Web Interface** / Giao diện Web
   - Embedded web server for configuration
   - No desktop application required

4. **Hardware Flow Control** / Điều khiển luồng phần cứng
   - RTS/CTS support for UART
   - Improved buffer management

5. **Data Encryption** / Mã hóa dữ liệu
   - AES encryption for secure communication
   - TLS support

**[VI]**

1. **Hỗ trợ TCP**
   - Thêm ngăn xếp TCP/IP cho truyền dữ liệu tin cậy
   - Xử lý truyền lại và điều khiển tắc nghẽn

2. **Nhiều kênh UART**
   - Hỗ trợ nhiều cổng UART (4-8 kênh)
   - Cấu hình độc lập mỗi kênh

3. **Giao diện Web**
   - Web server nhúng để cấu hình
   - Không cần ứng dụng desktop

4. **Điều khiển luồng phần cứng**
   - Hỗ trợ RTS/CTS cho UART
   - Quản lý bộ đệm cải tiến

5. **Mã hóa dữ liệu**
   - Mã hóa AES cho truyền thông an toàn
   - Hỗ trợ TLS

### 9.2 Alternative Approaches / Các Phương Pháp Thay Thế

**[EN]**

| Approach | Pros | Cons |
|----------|------|------|
| **Microcontroller** | Lower cost, easier programming | Higher latency, less throughput |
| **SoC FPGA** | Full Linux support, flexibility | More complex, higher cost |
| **ASIC** | Optimal performance, lower power | Very high NRE cost, not flexible |
| **Pure FPGA** (This project) | Good balance of performance and flexibility | Requires HDL expertise |

**[VI]**

| Phương pháp | Ưu điểm | Nhược điểm |
|-------------|---------|------------|
| **Vi điều khiển** | Chi phí thấp hơn, lập trình dễ dàng hơn | Độ trễ cao hơn, thông lượng thấp hơn |
| **SoC FPGA** | Hỗ trợ Linux đầy đủ, linh hoạt | Phức tạp hơn, chi phí cao hơn |
| **ASIC** | Hiệu suất tối ưu, công suất thấp hơn | Chi phí NRE rất cao, không linh hoạt |
| **FPGA thuần** (Dự án này) | Cân bằng tốt giữa hiệu suất và linh hoạt | Yêu cầu chuyên môn HDL |

---

## 📚 References / Tài Liệu Tham Khảo

1. IEEE 802.3 Ethernet Standard
2. TIA/EIA-422 Serial Interface Standard
3. Xilinx Tri-Mode Ethernet MAC (TEMAC) User Guide
4. AXI Reference Guide (Xilinx UG761)
5. Artix-7 FPGA Data Sheet (DS181)

---

*Last updated / Cập nhật lần cuối: 2025/11/27*
