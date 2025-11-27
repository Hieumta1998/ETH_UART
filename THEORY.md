# Theory and Concepts

**Author:** TRI HIEU LE  
**Project:** ETH_UART Converter

---

# ENGLISH

## Table of Contents

1. [Introduction](#1-introduction)
2. [Ethernet Protocol](#2-ethernet-protocol)
3. [UART Protocol](#3-uart-protocol)
4. [RS-422 Standard](#4-rs-422-standard)
5. [FPGA-Based Converter Design](#5-fpga-based-converter-design)
6. [Project Implementation](#6-project-implementation)
7. [Performance Considerations](#7-performance-considerations)

---

## 1. Introduction

Communication protocol converters are essential devices in industrial automation, embedded systems, and IoT applications. They bridge different communication standards, enabling legacy devices to connect with modern networks.

This document explains the theoretical foundations of the ETH_UART converter project, covering Ethernet and UART protocols, the advantages of FPGA implementation, and how the project architecture maps to these concepts.

## 2. Ethernet Protocol

### 2.1 Overview

Ethernet is the predominant wired local area network (LAN) technology. It operates at the Data Link Layer (Layer 2) and Physical Layer (Layer 1) of the OSI model.

### 2.2 Ethernet Frame Structure

```
┌─────────┬─────────┬───────────┬───────────┬──────────────┬────────┬───────┐
│Preamble │  SFD    │ Dest MAC  │ Src MAC   │  EtherType   │Payload │  FCS  │
│ 7 bytes │ 1 byte  │ 6 bytes   │ 6 bytes   │   2 bytes    │46-1500 │4 bytes│
└─────────┴─────────┴───────────┴───────────┴──────────────┴────────┴───────┘
```

### 2.3 RGMII Interface

RGMII (Reduced Gigabit Media Independent Interface) is used between MAC and PHY:

- 4-bit data bus (DDR - both clock edges)
- 125MHz clock for 1Gbps operation
- 8 bits per clock cycle due to DDR

```
MAC (FPGA) ◄─────────────────────────────────► PHY (RTL8211)
           │  TXC, TXD[3:0], TX_CTL  ──────►  │
           │  RXC, RXD[3:0], RX_CTL  ◄──────  │
```

### 2.4 UDP/IP Stack

This project uses UDP over IP for simplicity and low latency:

**Port Assignments:**

| Port | Function |
|------|----------|
| 0x00CC (204) | Configuration commands |
| 0x00DD (221) | Data transfer |

## 3. UART Protocol

### 3.1 Overview

UART (Universal Asynchronous Receiver/Transmitter) is a serial protocol that transmits data bit by bit without a shared clock signal.

### 3.2 UART Frame Format

```
Idle ─┐   ┌─────┬─────┬─────┬─────┬─────┬─────┬─────┬─────┬────────┐   ┌─ Idle
      │   │Start│ D0  │ D1  │ D2  │ ... │ Dn  │Parity│ Stop│        │   │
      └───┘     │     │     │     │     │     │      │     │        └───┘
           Bit Period = 1/Baud Rate
```

### 3.3 Baud Rate Calculation

Common baud rates and their bit periods:

| Baud Rate | Bit Period | Byte Duration (8N1) |
|-----------|------------|---------------------|
| 9600 | 104.17 µs | 1.042 ms |
| 115200 | 8.68 µs | 86.8 µs |
| 921600 | 1.085 µs | 10.85 µs |

### 3.4 Oversampling

UART receivers use 16x oversampling to accurately detect bit transitions and sample at the middle of each bit.

## 4. RS-422 Standard

### 4.1 Overview

RS-422 (TIA/EIA-422) is a balanced differential signaling standard for serial communication, providing better noise immunity and longer distances than RS-232.

### 4.2 Comparison with RS-232

| Feature | RS-232 | RS-422 |
|---------|--------|--------|
| Signaling | Single-ended | Differential |
| Max Distance | ~15m | ~1200m |
| Max Data Rate | 20 kbps (at 15m) | 10 Mbps (at 12m) |
| Noise Immunity | Low | High |

### 4.3 Differential Signaling

```
TX+ ────┐       ┌────────┐       ┌────
        │       │        │       │
TX- ────┴───────┴────────┴───────┴────

Logic '1': TX+ > TX-
Logic '0': TX+ < TX-
```

## 5. FPGA-Based Converter Design

### 5.1 Why FPGA?

| Advantage | Description |
|-----------|-------------|
| Parallel Processing | Handle TX and RX simultaneously |
| Deterministic Timing | Precise timing for UART |
| Low Latency | No OS overhead |
| Flexibility | Reconfigurable logic |
| Integration | MAC + UART in one chip |

### 5.2 Hardware Architecture

The project implements this architecture on FPGA:

```
┌────────────────────────────────────────────────────────────────────────────┐
│                         ETH_UART_system (Top Level)                        │
│                                                                            │
│  ┌────────────────────────────────────────────────────────────────────┐   │
│  │                    ETHERNET_SUB_SYSTEM                              │   │
│  │  ┌──────────────┐  ┌──────────────┐  ┌────────────┐  ┌───────────┐ │   │
│  │  │GLOBAL_CLOCK  │  │TEMAC_WRAPPER │  │ETHERNET_RX │  │ETHERNET_TX│ │   │
│  │  │   _RESET     │  │  (MAC+PHY)   │  │  (Parser)  │  │(Pkt Build)│ │   │
│  │  └──────────────┘  └──────────────┘  └────────────┘  └───────────┘ │   │
│  └────────────────────────────────────────────────────────────────────┘   │
│                                    │                                       │
│                     ┌──────────────┴──────────────┐                       │
│                     │     Port-Based Demux        │                       │
│                     │      (0xCC / 0xDD)          │                       │
│                     └──────────────┬──────────────┘                       │
│                    ╱               │               ╲                      │
│                   ╱                │                ╲                     │
│  ┌────────────────────┐  ┌────────────────────┐  ┌────────────────────┐  │
│  │UART_CONFIG_        │  │  UART_CONFIG_      │  │    CTR_WR_FIFO     │  │
│  │CONTROLLER          │  │  REGISTERS         │  │ (512bit→8bit)      │  │
│  │(Cmd Parser)        │  │  (Baud/Parity)     │  │                    │  │
│  └────────────────────┘  └─────────┬──────────┘  └─────────┬──────────┘  │
│                                    │                       │              │
│                                    ▼                       ▼              │
│                          ┌────────────────────┐  ┌────────────────────┐  │
│                          │DRIVER_UART_RX_     │  │DRIVER_UART_TX_     │  │
│                          │DYNAMIC             │  │DYNAMIC             │  │
│  ┌────────────────────┐  │(RX Core + FIFO)    │  │(FIFO + TX Core)    │  │
│  │   PACKET_DATA      │◄─┤                    │  │                    │──┼──►TX
│  │(8bit→512bit Assem) │  │                    │  │                    │  │
│  └────────────────────┘  └─────────┬──────────┘  └────────────────────┘  │
│           │                        │                                      │
│           │              RX◄───────┘                                      │
│           ▼                                                               │
│  ┌────────────────────┐                                                  │
│  │   ETH TX MUX       │──────► Back to ETHERNET_SUB_SYSTEM               │
│  │(Config/Data Select)│                                                  │
│  └────────────────────┘                                                  │
└────────────────────────────────────────────────────────────────────────────┘
```

### 5.3 Clock Domains

The design uses multiple clock domains:

| Clock | Frequency | Purpose |
|-------|-----------|---------|
| CLK_50 | 50 MHz | System logic, UART |
| CLK_125 | 125 MHz | Ethernet MAC |
| CLK_100 | 100 MHz | Internal processing |

## 6. Project Implementation

### 6.1 Module Mapping

| Concept | Project Module | File |
|---------|----------------|------|
| Ethernet MAC | TEMAC Core | TEMAC_WRAPPER.vhd |
| UDP/IP Parsing | ETHERNET_RX | ETHERNET_RX.vhd |
| UDP/IP Building | ETHERNET_TX | ETHERNET_TX.vhd |
| Data Fragmentation | CTR_WR_FIFO | CTR_WR_FIFO.vhd |
| Data Assembly | PACKET_DATA | PACKET_DATA.vhd |
| UART TX | DRIVER_UART_TX | driver_uart_tx_dynamic.vhd |
| UART RX | DRIVER_UART_RX | driver_uart_rx_dynamic.vhd |
| Baud Rate Gen | baud_pulse | baud_pulse_dynamic.vhd |
| Config Storage | UART_CONFIG_REGISTERS | UART_CONFIG_REGISTERS.vhd |

### 6.2 Data Flow

**Downlink (Ethernet → UART):**
```
RGMII PHY → TEMAC → axis_8_512 → ETHERNET_RX → Port Check
                                                    │
                        ┌───────────────────────────┴───────────────────────────┐
                        ▼                                                       ▼
               UART_CONFIG_CONTROLLER (0xCC)                        CTR_WR_FIFO (0xDD)
                        │                                                       │
                        ▼                                                       ▼
               UART_CONFIG_REGISTERS                                DRIVER_UART_TX
                                                                            │
                                                                            ▼
                                                                        TX_RS422
```

**Uplink (UART → Ethernet):**
```
RX_RS422 → DRIVER_UART_RX → PACKET_DATA → ETH TX MUX → ETHERNET_TX → TEMAC → RGMII PHY
```

### 6.3 Flow Control

The system implements backpressure-based flow control:

```
ETHERNET_RX ──DATA_NEW──► CTR_WR_FIFO ──WR_EN──► UART TX FIFO
                               │                       │
                         ◄──BUSY──                 FIFO_FULL
```

When FIFO is full, CTR_WR_FIFO sets BUSY signal, which pauses ETHERNET_RX.

## 7. Performance Considerations

### 7.1 Throughput Analysis

| Direction | Bottleneck | Max Rate |
|-----------|------------|----------|
| ETH → UART | UART TX (921600 baud) | ~92 KB/s |
| UART → ETH | UART RX (921600 baud) | ~92 KB/s |
| Ethernet | 1 Gbps | ~125 MB/s |

**Speed Ratio:** Ethernet is ~1360x faster than UART at max baud rate.

### 7.2 Buffer Requirements

FIFO sizing prevents data loss:
- UART TX FIFO: 256 x 16-bit = 512 bytes
- UART RX FIFO: 256 x 16-bit = 512 bytes
- 5ms timeout in PACKET_DATA for partial packets

---

# TIẾNG VIỆT

## Mục Lục

1. [Giới Thiệu](#1-giới-thiệu)
2. [Giao Thức Ethernet](#2-giao-thức-ethernet)
3. [Giao Thức UART](#3-giao-thức-uart)
4. [Chuẩn RS-422](#4-chuẩn-rs-422)
5. [Thiết Kế Bộ Chuyển Đổi Trên FPGA](#5-thiết-kế-bộ-chuyển-đổi-trên-fpga)
6. [Triển Khai Dự Án](#6-triển-khai-dự-án)
7. [Xem Xét Hiệu Suất](#7-xem-xét-hiệu-suất)

---

## 1. Giới Thiệu

Bộ chuyển đổi giao thức truyền thông là thiết bị thiết yếu trong tự động hóa công nghiệp, hệ thống nhúng và ứng dụng IoT. Chúng kết nối các chuẩn truyền thông khác nhau, cho phép các thiết bị cũ kết nối với mạng hiện đại.

Tài liệu này giải thích các nền tảng lý thuyết của dự án chuyển đổi ETH_UART.

## 2. Giao Thức Ethernet

### 2.1 Tổng Quan

Ethernet là công nghệ mạng cục bộ có dây (LAN) chủ đạo. Nó hoạt động ở Tầng Liên Kết Dữ Liệu (Tầng 2) và Tầng Vật Lý (Tầng 1) của mô hình OSI.

### 2.2 Cấu Trúc Khung Ethernet

```
┌─────────┬─────────┬───────────┬───────────┬──────────────┬────────┬───────┐
│Preamble │  SFD    │ Dest MAC  │ Src MAC   │  EtherType   │Payload │  FCS  │
│ 7 bytes │ 1 byte  │ 6 bytes   │ 6 bytes   │   2 bytes    │46-1500 │4 bytes│
└─────────┴─────────┴───────────┴───────────┴──────────────┴────────┴───────┘
```

### 2.3 Giao Diện RGMII

RGMII (Giao Diện Media Độc Lập Gigabit Giảm) được sử dụng giữa MAC và PHY:

- Bus dữ liệu 4-bit (DDR - cả hai cạnh clock)
- Clock 125MHz cho hoạt động 1Gbps
- 8 bit mỗi chu kỳ clock do DDR

### 2.4 Ngăn Xếp UDP/IP

Dự án sử dụng UDP trên IP cho tính đơn giản và độ trễ thấp:

| Cổng | Chức năng |
|------|-----------|
| 0x00CC (204) | Lệnh cấu hình |
| 0x00DD (221) | Truyền dữ liệu |

## 3. Giao Thức UART

### 3.1 Tổng Quan

UART (Bộ Thu Phát Không Đồng Bộ Đa Năng) là giao thức nối tiếp truyền dữ liệu từng bit một mà không có tín hiệu clock chung.

### 3.2 Định Dạng Khung UART

```
Idle ─┐   ┌─────┬─────┬─────┬─────┬─────┬─────┬─────┬─────┬────────┐   ┌─ Idle
      │   │Start│ D0  │ D1  │ D2  │ ... │ Dn  │Parity│ Stop│        │   │
      └───┘     │     │     │     │     │     │      │     │        └───┘
           Chu kỳ bit = 1/Baud Rate
```

### 3.3 Tính Toán Tốc Độ Baud

| Baud Rate | Chu kỳ bit | Thời gian byte (8N1) |
|-----------|------------|----------------------|
| 9600 | 104.17 µs | 1.042 ms |
| 115200 | 8.68 µs | 86.8 µs |
| 921600 | 1.085 µs | 10.85 µs |

### 3.4 Lấy Mẫu Quá

Bộ thu UART sử dụng lấy mẫu quá 16x để phát hiện chính xác các chuyển đổi bit.

## 4. Chuẩn RS-422

### 4.1 Tổng Quan

RS-422 (TIA/EIA-422) là chuẩn tín hiệu vi sai cân bằng cho truyền thông nối tiếp, cung cấp khả năng chống nhiễu tốt hơn và khoảng cách dài hơn so với RS-232.

### 4.2 So Sánh với RS-232

| Tính năng | RS-232 | RS-422 |
|-----------|--------|--------|
| Tín hiệu | Đơn cực | Vi sai |
| Khoảng cách tối đa | ~15m | ~1200m |
| Tốc độ tối đa | 20 kbps (ở 15m) | 10 Mbps (ở 12m) |
| Chống nhiễu | Thấp | Cao |

### 4.3 Tín Hiệu Vi Sai

```
TX+ ────┐       ┌────────┐       ┌────
        │       │        │       │
TX- ────┴───────┴────────┴───────┴────

Logic '1': TX+ > TX-
Logic '0': TX+ < TX-
```

## 5. Thiết Kế Bộ Chuyển Đổi Trên FPGA

### 5.1 Tại Sao Chọn FPGA?

| Ưu điểm | Mô tả |
|---------|-------|
| Xử lý song song | Xử lý TX và RX đồng thời |
| Thời gian xác định | Thời gian chính xác cho UART |
| Độ trễ thấp | Không có overhead từ HĐH |
| Linh hoạt | Logic có thể cấu hình lại |
| Tích hợp | MAC + UART trong một chip |

### 5.2 Kiến Trúc Phần Cứng

Dự án triển khai kiến trúc này trên FPGA:

```
┌────────────────────────────────────────────────────────────────────────────┐
│                     ETH_UART_system (Cấp Cao Nhất)                         │
│                                                                            │
│  ┌────────────────────────────────────────────────────────────────────┐   │
│  │                    ETHERNET_SUB_SYSTEM                              │   │
│  │  ┌──────────────┐  ┌──────────────┐  ┌────────────┐  ┌───────────┐ │   │
│  │  │GLOBAL_CLOCK  │  │TEMAC_WRAPPER │  │ETHERNET_RX │  │ETHERNET_TX│ │   │
│  │  │   _RESET     │  │  (MAC+PHY)   │  │(Phân tích) │  │(Đóng gói) │ │   │
│  │  └──────────────┘  └──────────────┘  └────────────┘  └───────────┘ │   │
│  └────────────────────────────────────────────────────────────────────┘   │
│                                    │                                       │
│                     ┌──────────────┴──────────────┐                       │
│                     │  Bộ Phân Kênh Theo Cổng     │                       │
│                     │      (0xCC / 0xDD)          │                       │
│                     └──────────────┬──────────────┘                       │
│                    ╱               │               ╲                      │
│                   ╱                │                ╲                     │
│  ┌────────────────────┐  ┌────────────────────┐  ┌────────────────────┐  │
│  │UART_CONFIG_        │  │  UART_CONFIG_      │  │    CTR_WR_FIFO     │  │
│  │CONTROLLER          │  │  REGISTERS         │  │ (512bit→8bit)      │  │
│  │(Phân tích lệnh)    │  │  (Baud/Parity)     │  │                    │  │
│  └────────────────────┘  └─────────┬──────────┘  └─────────┬──────────┘  │
│                                    │                       │              │
│                                    ▼                       ▼              │
│                          ┌────────────────────┐  ┌────────────────────┐  │
│                          │DRIVER_UART_RX_     │  │DRIVER_UART_TX_     │  │
│                          │DYNAMIC             │  │DYNAMIC             │  │
│  ┌────────────────────┐  │(Lõi RX + FIFO)     │  │(FIFO + Lõi TX)     │  │
│  │   PACKET_DATA      │◄─┤                    │  │                    │──┼──►TX
│  │(Đóng gói 8→512bit) │  │                    │  │                    │  │
│  └────────────────────┘  └─────────┬──────────┘  └────────────────────┘  │
│           │                        │                                      │
│           │              RX◄───────┘                                      │
│           ▼                                                               │
│  ┌────────────────────┐                                                  │
│  │   ETH TX MUX       │──────► Về lại ETHERNET_SUB_SYSTEM                │
│  │(Chọn Config/Data)  │                                                  │
│  └────────────────────┘                                                  │
└────────────────────────────────────────────────────────────────────────────┘
```

### 5.3 Các Miền Clock

Thiết kế sử dụng nhiều miền clock:

| Clock | Tần số | Mục đích |
|-------|--------|----------|
| CLK_50 | 50 MHz | Logic hệ thống, UART |
| CLK_125 | 125 MHz | Ethernet MAC |
| CLK_100 | 100 MHz | Xử lý nội bộ |

## 6. Triển Khai Dự Án

### 6.1 Ánh Xạ Module

| Khái niệm | Module dự án | File |
|-----------|--------------|------|
| Ethernet MAC | TEMAC Core | TEMAC_WRAPPER.vhd |
| Phân tích UDP/IP | ETHERNET_RX | ETHERNET_RX.vhd |
| Đóng gói UDP/IP | ETHERNET_TX | ETHERNET_TX.vhd |
| Phân mảnh dữ liệu | CTR_WR_FIFO | CTR_WR_FIFO.vhd |
| Đóng gói dữ liệu | PACKET_DATA | PACKET_DATA.vhd |
| UART TX | DRIVER_UART_TX | driver_uart_tx_dynamic.vhd |
| UART RX | DRIVER_UART_RX | driver_uart_rx_dynamic.vhd |
| Tạo Baud Rate | baud_pulse | baud_pulse_dynamic.vhd |
| Lưu cấu hình | UART_CONFIG_REGISTERS | UART_CONFIG_REGISTERS.vhd |

### 6.2 Luồng Dữ Liệu

**Downlink (Ethernet → UART):**
```
RGMII PHY → TEMAC → axis_8_512 → ETHERNET_RX → Kiểm tra Cổng
                                                    │
                        ┌───────────────────────────┴───────────────────────────┐
                        ▼                                                       ▼
               UART_CONFIG_CONTROLLER (0xCC)                        CTR_WR_FIFO (0xDD)
                        │                                                       │
                        ▼                                                       ▼
               UART_CONFIG_REGISTERS                                DRIVER_UART_TX
                                                                            │
                                                                            ▼
                                                                        TX_RS422
```

**Uplink (UART → Ethernet):**
```
RX_RS422 → DRIVER_UART_RX → PACKET_DATA → ETH TX MUX → ETHERNET_TX → TEMAC → RGMII PHY
```

### 6.3 Điều Khiển Luồng

Hệ thống triển khai điều khiển luồng dựa trên backpressure:

Khi FIFO đầy, CTR_WR_FIFO đặt tín hiệu BUSY, điều này tạm dừng ETHERNET_RX.

## 7. Xem Xét Hiệu Suất

### 7.1 Phân Tích Thông Lượng

| Hướng | Nút thắt | Tốc độ tối đa |
|-------|----------|---------------|
| ETH → UART | UART TX (921600 baud) | ~92 KB/s |
| UART → ETH | UART RX (921600 baud) | ~92 KB/s |
| Ethernet | 1 Gbps | ~125 MB/s |

**Tỷ lệ tốc độ:** Ethernet nhanh hơn UART ~1360 lần ở tốc độ baud tối đa.

### 7.2 Yêu Cầu Bộ Đệm

Kích thước FIFO ngăn mất dữ liệu:
- UART TX FIFO: 256 x 16-bit = 512 bytes
- UART RX FIFO: 256 x 16-bit = 512 bytes
- Timeout 5ms trong PACKET_DATA cho gói tin không đầy đủ

---

*Cập nhật lần cuối: 2025/11/27*
