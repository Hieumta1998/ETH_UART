# Practical Guide

**Author:** TRI HIEU LE  
**Project:** ETH_UART Converter

---

# ENGLISH

## Table of Contents

1. [Introduction](#1-introduction)
2. [Prerequisites](#2-prerequisites)
3. [Hardware Setup](#3-hardware-setup)
4. [FPGA Programming](#4-fpga-programming)
5. [Software Installation](#5-software-installation)
6. [Basic Operation](#6-basic-operation)
7. [Configuration Guide](#7-configuration-guide)
8. [Troubleshooting](#8-troubleshooting)

---

## 1. Introduction

This guide provides detailed step-by-step instructions for setting up and using the ETH_UART Converter system. The guide is designed for beginners who may have limited experience with FPGA and Ethernet systems.

The system allows you to:
- Send data from PC (via Ethernet) to UART devices
- Receive data from UART devices and view on PC
- Configure UART parameters (baud rate, parity, data bits) remotely

## 2. Prerequisites

### 2.1 Hardware Requirements

| Item | Specification | Notes |
|------|---------------|-------|
| FPGA Board | Xilinx Artix-7 | Tested on A7-LITE board |
| Ethernet Cable | Cat5e or better | Standard RJ45 |
| RS-422 Cable | 4-wire | TX+, TX-, RX+, RX- |
| Power Supply | 5V/2A | For FPGA board |
| Computer | Windows 10/11 | With Ethernet port |
| JTAG Programmer | Xilinx Platform Cable USB | Or compatible programmer |

### 2.2 Software Requirements

| Software | Version | Purpose |
|----------|---------|---------|
| Vivado Design Suite | 2020.1+ | FPGA programming |
| Qt Framework | 6.0+ | Desktop application |
| Npcap | Latest | Packet capture |
| Npcap SDK | Latest | Development library |

## 3. Hardware Setup

### 3.1 Connection Diagram

```
┌────────────┐      ┌─────────────────────────────────────────┐      ┌────────────┐
│            │      │            FPGA Board                   │      │            │
│     PC     │──────│  Ethernet Port      RS-422 Port        │──────│ UART Device│
│            │ RJ45 │                     TX+  TX-  RX+  RX-  │      │            │
└────────────┘      └─────────────────────────────────────────┘      └────────────┘
                           │
                           │ JTAG
                           ▼
                    ┌────────────┐
                    │ Programmer │
                    └────────────┘
```

### 3.2 RS-422 Pin Mapping

| FPGA Pin | Signal | Connect To |
|----------|--------|------------|
| V2 | TX_RS422 | Device RX+ |
| U2 | RX_RS422 | Device TX+ |
| GND | Ground | Device GND |

## 4. FPGA Programming

### Step 1: Open Vivado and Project

1. Launch Vivado Design Suite
2. Click **File** → **Open Project**
3. Navigate to: `ETH_UART/ETH_UART/Vivado/ETH_UART_prj/`
4. Select the `.xpr` file and click **Open**

### Step 2: Generate Bitstream

1. In the left panel, find **PROGRAM AND DEBUG**
2. Click **Generate Bitstream**
3. Wait 10-30 minutes for completion

### Step 3: Program FPGA

1. Connect JTAG programmer to PC and FPGA board
2. Click **Open Hardware Manager** → **Open Target** → **Auto Connect**
3. Right-click device → **Program Device...**
4. Click **Program**

**Success:** LED blinks at 1Hz after programming.

## 5. Software Installation

### 5.1 Installing Npcap

1. Download from https://npcap.com/#download
2. Run installer as Administrator
3. **Important:** Check "Install Npcap in WinPcap API-compatible Mode"

### 5.2 Installing Npcap SDK

1. Download SDK from https://npcap.com/#download
2. Extract to `C:\Tools\npcapsdk`

### 5.3 Building Application

1. Open Qt Creator
2. Open `EthUartBridge/EthUartBridge.pro`
3. Configure and build (**Ctrl+B**)
4. Run (**Ctrl+R**)

## 6. Basic Operation

### 6.1 Network Configuration

1. Set PC IP: `192.168.1.100` (Subnet: `255.255.255.0`)
2. In application, set Target IP: `192.168.1.10`
3. Set Target MAC: `D0-D0-D0-D0-D0-D0`

### 6.2 UART Configuration

| Parameter | Options | Default |
|-----------|---------|---------|
| Baudrate | 9600-921600 | 115200 |
| Data Bits | 7, 8, 9 | 8 |
| Parity | None, Odd, Even | None |

Click **SET CONFIG** to apply settings.

### 6.3 Receiving Data

1. Click **START LISTENING**
2. Data appears in Monitor panel
3. Select view mode: ASCII/HEX/BIN

## 7. Configuration Guide

### Configuration Packet Structure

```
Offset  Field           Description
0-3     Header          0x55 0x41 0x52 0x54 ("UART")
4       Command         0x01=SET, 0x02=GET, 0x03=RESET
5       Reserved        0x00
6-9     Baud Rate       Big Endian
10      Parity Mode     0=None, 1=Odd, 2=Even
11      Frame Bits      9-12
12      Data Depth      7-9
13      Reserved        0x00
14-17   Checksum        Sum of bytes 0-13
```

## 8. Troubleshooting

| Problem | Solution |
|---------|----------|
| LED not blinking | Check power, re-program FPGA |
| No connection | Check Ethernet cable, IP config, click FIX ARP |
| No data received | Check RS-422 wiring (TX/RX may be swapped) |
| App crashes | Reinstall Npcap with WinPcap compatible mode |

---

# TIẾNG VIỆT

## Mục Lục

1. [Giới Thiệu](#1-giới-thiệu)
2. [Yêu Cầu Tiên Quyết](#2-yêu-cầu-tiên-quyết)
3. [Cài Đặt Phần Cứng](#3-cài-đặt-phần-cứng)
4. [Nạp Chương Trình FPGA](#4-nạp-chương-trình-fpga)
5. [Cài Đặt Phần Mềm](#5-cài-đặt-phần-mềm)
6. [Vận Hành Cơ Bản](#6-vận-hành-cơ-bản)
7. [Hướng Dẫn Cấu Hình](#7-hướng-dẫn-cấu-hình)
8. [Khắc Phục Sự Cố](#8-khắc-phục-sự-cố)

---

## 1. Giới Thiệu

Hướng dẫn này cung cấp các bước chi tiết để cài đặt và sử dụng hệ thống Bộ Chuyển Đổi ETH_UART. Hướng dẫn được thiết kế cho người mới bắt đầu.

Hệ thống cho phép bạn:
- Gửi dữ liệu từ PC (qua Ethernet) đến thiết bị UART
- Nhận dữ liệu từ thiết bị UART và xem trên PC
- Cấu hình các tham số UART từ xa

## 2. Yêu Cầu Tiên Quyết

### 2.1 Yêu Cầu Phần Cứng

| Thiết bị | Thông số | Ghi chú |
|----------|----------|---------|
| Bo FPGA | Xilinx Artix-7 | Đã thử nghiệm trên bo A7-LITE |
| Cáp Ethernet | Cat5e hoặc tốt hơn | RJ45 tiêu chuẩn |
| Cáp RS-422 | 4 dây | TX+, TX-, RX+, RX- |
| Nguồn điện | 5V/2A | Cho bo FPGA |
| Máy tính | Windows 10/11 | Có cổng Ethernet |
| Lập trình JTAG | Xilinx Platform Cable USB | Hoặc tương thích |

### 2.2 Yêu Cầu Phần Mềm

| Phần mềm | Phiên bản | Mục đích |
|----------|-----------|----------|
| Vivado Design Suite | 2020.1+ | Lập trình FPGA |
| Qt Framework | 6.0+ | Ứng dụng desktop |
| Npcap | Mới nhất | Bắt gói tin |
| Npcap SDK | Mới nhất | Thư viện phát triển |

## 3. Cài Đặt Phần Cứng

### 3.1 Sơ Đồ Kết Nối

```
┌────────────┐      ┌─────────────────────────────────────────┐      ┌────────────┐
│            │      │            Bo FPGA                      │      │            │
│     PC     │──────│  Cổng Ethernet      Cổng RS-422         │──────│Thiết bị    │
│            │ RJ45 │                     TX+  TX-  RX+  RX-  │      │UART        │
└────────────┘      └─────────────────────────────────────────┘      └────────────┘
                           │
                           │ JTAG
                           ▼
                    ┌────────────┐
                    │ Lập trình  │
                    └────────────┘
```

### 3.2 Ánh Xạ Chân RS-422

| Chân FPGA | Tín hiệu | Kết nối đến |
|-----------|----------|-------------|
| V2 | TX_RS422 | RX+ thiết bị |
| U2 | RX_RS422 | TX+ thiết bị |
| GND | Đất | GND thiết bị |

## 4. Nạp Chương Trình FPGA

### Bước 1: Mở Vivado và Dự Án

1. Khởi động Vivado Design Suite
2. Nhấn **File** → **Open Project**
3. Điều hướng đến: `ETH_UART/ETH_UART/Vivado/ETH_UART_prj/`
4. Chọn file `.xpr` và nhấn **Open**

### Bước 2: Tạo Bitstream

1. Trong bảng bên trái, tìm **PROGRAM AND DEBUG**
2. Nhấn **Generate Bitstream**
3. Đợi 10-30 phút để hoàn thành

### Bước 3: Nạp FPGA

1. Kết nối lập trình JTAG vào PC và bo FPGA
2. Nhấn **Open Hardware Manager** → **Open Target** → **Auto Connect**
3. Chuột phải vào thiết bị → **Program Device...**
4. Nhấn **Program**

**Thành công:** LED nhấp nháy 1Hz sau khi nạp.

## 5. Cài Đặt Phần Mềm

### 5.1 Cài Đặt Npcap

1. Tải từ https://npcap.com/#download
2. Chạy với quyền Administrator
3. **Quan trọng:** Đánh dấu "Install Npcap in WinPcap API-compatible Mode"

### 5.2 Cài Đặt Npcap SDK

1. Tải SDK từ https://npcap.com/#download
2. Giải nén vào `C:\Tools\npcapsdk`

### 5.3 Biên Dịch Ứng Dụng

1. Mở Qt Creator
2. Mở `EthUartBridge/EthUartBridge.pro`
3. Cấu hình và build (**Ctrl+B**)
4. Chạy (**Ctrl+R**)

## 6. Vận Hành Cơ Bản

### 6.1 Cấu Hình Mạng

1. Đặt IP PC: `192.168.1.100` (Subnet: `255.255.255.0`)
2. Trong ứng dụng, đặt Target IP: `192.168.1.10`
3. Đặt Target MAC: `D0-D0-D0-D0-D0-D0`

### 6.2 Cấu Hình UART

| Tham số | Tùy chọn | Mặc định |
|---------|----------|----------|
| Baudrate | 9600-921600 | 115200 |
| Bit dữ liệu | 7, 8, 9 | 8 |
| Parity | Không, Lẻ, Chẵn | Không |

Nhấn **SET CONFIG** để áp dụng.

### 6.3 Nhận Dữ Liệu

1. Nhấn **START LISTENING**
2. Dữ liệu xuất hiện trong panel Monitor
3. Chọn chế độ xem: ASCII/HEX/BIN

## 7. Hướng Dẫn Cấu Hình

### Cấu Trúc Gói Tin Cấu Hình

```
Offset  Trường          Mô tả
0-3     Header          0x55 0x41 0x52 0x54 ("UART")
4       Command         0x01=SET, 0x02=GET, 0x03=RESET
5       Reserved        0x00
6-9     Baud Rate       Big Endian
10      Parity Mode     0=Không, 1=Lẻ, 2=Chẵn
11      Frame Bits      9-12
12      Data Depth      7-9
13      Reserved        0x00
14-17   Checksum        Tổng bytes 0-13
```

## 8. Khắc Phục Sự Cố

| Vấn đề | Giải pháp |
|--------|-----------|
| LED không nhấp nháy | Kiểm tra nguồn, nạp lại FPGA |
| Không kết nối được | Kiểm tra cáp Ethernet, cấu hình IP, nhấn FIX ARP |
| Không nhận dữ liệu | Kiểm tra đấu dây RS-422 (TX/RX có thể bị đảo) |
| Ứng dụng crash | Cài lại Npcap với WinPcap compatible mode |

---

*Cập nhật lần cuối: 2025/11/27*
