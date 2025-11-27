# Practical Guide / Hướng Dẫn Thực Hành

**Author / Tác giả:** TRI HIEU LE  
**Project:** ETH_UART Converter / Bộ Chuyển Đổi ETH_UART

---

## 📋 Table of Contents / Mục Lục

1. [Introduction / Giới Thiệu](#1-introduction--giới-thiệu)
2. [Prerequisites / Yêu Cầu Tiên Quyết](#2-prerequisites--yêu-cầu-tiên-quyết)
3. [Hardware Setup / Cài Đặt Phần Cứng](#3-hardware-setup--cài-đặt-phần-cứng)
4. [FPGA Programming / Nạp Chương Trình FPGA](#4-fpga-programming--nạp-chương-trình-fpga)
5. [Software Installation / Cài Đặt Phần Mềm](#5-software-installation--cài-đặt-phần-mềm)
6. [Basic Operation / Vận Hành Cơ Bản](#6-basic-operation--vận-hành-cơ-bản)
7. [Configuration Guide / Hướng Dẫn Cấu Hình](#7-configuration-guide--hướng-dẫn-cấu-hình)
8. [Troubleshooting / Khắc Phục Sự Cố](#8-troubleshooting--khắc-phục-sự-cố)
9. [Advanced Usage / Sử Dụng Nâng Cao](#9-advanced-usage--sử-dụng-nâng-cao)

---

## 1. Introduction / Giới Thiệu

**[EN]**  
This guide provides detailed step-by-step instructions for setting up and using the ETH_UART Converter system. The guide is designed for beginners who may have limited experience with FPGA and Ethernet systems.

The system allows you to:
- Send data from PC (via Ethernet) to UART devices
- Receive data from UART devices and view on PC
- Configure UART parameters (baud rate, parity, data bits) remotely

**[VI]**  
Hướng dẫn này cung cấp các bước chi tiết để cài đặt và sử dụng hệ thống Bộ Chuyển Đổi ETH_UART. Hướng dẫn được thiết kế cho người mới bắt đầu có thể có ít kinh nghiệm với hệ thống FPGA và Ethernet.

Hệ thống cho phép bạn:
- Gửi dữ liệu từ PC (qua Ethernet) đến thiết bị UART
- Nhận dữ liệu từ thiết bị UART và xem trên PC
- Cấu hình các tham số UART (baud rate, parity, data bits) từ xa

---

## 2. Prerequisites / Yêu Cầu Tiên Quyết

### 2.1 Hardware Requirements / Yêu Cầu Phần Cứng

**[EN]**

| Item | Specification | Notes |
|------|---------------|-------|
| FPGA Board | Xilinx Artix-7 | Tested on A7-LITE board |
| Ethernet Cable | Cat5e or better | Standard RJ45 |
| RS-422 Cable | 4-wire | TX+, TX-, RX+, RX- |
| Power Supply | 5V/2A | For FPGA board |
| Computer | Windows 10/11 | With Ethernet port |
| JTAG Programmer | Xilinx Platform Cable USB | Or compatible programmer |

**[VI]**

| Thiết bị | Thông số | Ghi chú |
|----------|----------|---------|
| Bo FPGA | Xilinx Artix-7 | Đã thử nghiệm trên bo A7-LITE |
| Cáp Ethernet | Cat5e hoặc tốt hơn | RJ45 tiêu chuẩn |
| Cáp RS-422 | 4 dây | TX+, TX-, RX+, RX- |
| Nguồn điện | 5V/2A | Cho bo FPGA |
| Máy tính | Windows 10/11 | Có cổng Ethernet |
| Lập trình JTAG | Xilinx Platform Cable USB | Hoặc lập trình viên tương thích |

### 2.2 Software Requirements / Yêu Cầu Phần Mềm

**[EN]**

| Software | Version | Purpose | Download Link |
|----------|---------|---------|---------------|
| Vivado Design Suite | 2020.1+ | FPGA programming | [Xilinx Website](https://www.xilinx.com/support/download.html) |
| Qt Framework | 6.0+ | Desktop application | [Qt Website](https://www.qt.io/download) |
| Npcap | Latest | Packet capture | [Npcap Website](https://npcap.com/#download) |
| Npcap SDK | Latest | Development library | [Npcap SDK](https://npcap.com/#download) |
| Visual Studio | 2019+ | C++ Compiler (optional) | [Microsoft](https://visualstudio.microsoft.com/) |

**[VI]**

| Phần mềm | Phiên bản | Mục đích | Liên kết tải |
|----------|-----------|----------|--------------|
| Vivado Design Suite | 2020.1+ | Lập trình FPGA | [Xilinx Website](https://www.xilinx.com/support/download.html) |
| Qt Framework | 6.0+ | Ứng dụng desktop | [Qt Website](https://www.qt.io/download) |
| Npcap | Mới nhất | Bắt gói tin | [Npcap Website](https://npcap.com/#download) |
| Npcap SDK | Mới nhất | Thư viện phát triển | [Npcap SDK](https://npcap.com/#download) |
| Visual Studio | 2019+ | Trình biên dịch C++ (tùy chọn) | [Microsoft](https://visualstudio.microsoft.com/) |

---

## 3. Hardware Setup / Cài Đặt Phần Cứng

### 3.1 FPGA Board Connection / Kết Nối Bo FPGA

**[EN]**  
Follow these steps to connect your hardware:

**[VI]**  
Thực hiện các bước sau để kết nối phần cứng:

#### Step 1: Power Connection / Bước 1: Kết Nối Nguồn

```
[Power Supply 5V] ────────────────► [FPGA Board Power Jack]
                                              │
                                              ▼
                                    [Power LED ON ✓]
```

**[EN]**  
1. Connect the 5V power adapter to the FPGA board
2. Verify the power LED turns on
3. Wait 2-3 seconds for the board to initialize

**[VI]**  
1. Kết nối bộ nguồn 5V vào bo FPGA
2. Xác nhận đèn LED nguồn sáng lên
3. Đợi 2-3 giây để bo khởi tạo

#### Step 2: Ethernet Connection / Bước 2: Kết Nối Ethernet

```
┌──────────────┐         ┌──────────────┐         ┌──────────────┐
│     PC       │────────►│  Ethernet    │────────►│  FPGA Board  │
│  (Your PC)   │  RJ45   │   Cable      │  RJ45   │  (RJ45 Port) │
└──────────────┘         └──────────────┘         └──────────────┘
```

**⚠️ Important / Quan trọng:**

**[EN]**  
- Connect the Ethernet cable directly from your PC to the FPGA board (no switch/router needed)
- If using a switch, ensure both devices are on the same subnet

**[VI]**  
- Kết nối cáp Ethernet trực tiếp từ PC vào bo FPGA (không cần switch/router)
- Nếu dùng switch, đảm bảo cả hai thiết bị cùng subnet

#### Step 3: RS-422 Connection / Bước 3: Kết Nối RS-422

```
┌──────────────┐         ┌──────────────┐
│  FPGA Board  │         │ UART Device  │
│              │         │              │
│     TX+ ─────┼────────►├───── RX+     │
│     TX- ─────┼────────►├───── RX-     │
│     RX+ ◄────┼─────────┼───── TX+     │
│     RX- ◄────┼─────────┼───── TX-     │
│     GND ─────┼─────────┼───── GND     │
│              │         │              │
└──────────────┘         └──────────────┘
```

**Pin Mapping / Ánh Xạ Chân:**

| FPGA Pin | Signal | Connect To |
|----------|--------|------------|
| V2 | TX_RS422 | Device RX+ |
| U2 | RX_RS422 | Device TX+ |
| GND | Ground | Device GND |

---

## 4. FPGA Programming / Nạp Chương Trình FPGA

### 4.1 Opening the Project / Mở Dự Án

**[EN]**  
Step-by-step instructions to program the FPGA:

**[VI]**  
Hướng dẫn từng bước để nạp chương trình FPGA:

#### Step 1: Launch Vivado / Bước 1: Khởi Động Vivado

**[EN]**  
1. Open Vivado Design Suite from your desktop or Start Menu
2. Wait for Vivado to fully load (this may take 1-2 minutes)

**[VI]**  
1. Mở Vivado Design Suite từ desktop hoặc Start Menu
2. Đợi Vivado tải đầy đủ (có thể mất 1-2 phút)

#### Step 2: Open Project / Bước 2: Mở Dự Án

**[EN]**  
1. Click **File** → **Open Project**
2. Navigate to: `ETH_UART/ETH_UART/Vivado/ETH_UART_prj/`
3. Select the `.xpr` file and click **Open**

**[VI]**  
1. Nhấn **File** → **Open Project**
2. Điều hướng đến: `ETH_UART/ETH_UART/Vivado/ETH_UART_prj/`
3. Chọn file `.xpr` và nhấn **Open**

#### Step 3: Generate Bitstream / Bước 3: Tạo Bitstream

**[EN]**  
If the bitstream is not already generated:

1. In the left panel, find **PROGRAM AND DEBUG**
2. Click **Generate Bitstream**
3. Click **OK** on the dialog (default settings are fine)
4. Wait for synthesis, implementation, and bitstream generation
5. This process may take 10-30 minutes depending on your PC

**[VI]**  
Nếu bitstream chưa được tạo:

1. Trong bảng bên trái, tìm **PROGRAM AND DEBUG**
2. Nhấn **Generate Bitstream**
3. Nhấn **OK** trên hộp thoại (cài đặt mặc định là được)
4. Đợi quá trình tổng hợp, triển khai và tạo bitstream
5. Quá trình này có thể mất 10-30 phút tùy thuộc vào PC

#### Step 4: Connect Hardware / Bước 4: Kết Nối Phần Cứng

**[EN]**  
1. Connect the JTAG programmer to your PC via USB
2. Connect the JTAG programmer to the FPGA board's JTAG port
3. In Vivado, click **Open Hardware Manager**
4. Click **Open Target** → **Auto Connect**

**[VI]**  
1. Kết nối lập trình JTAG vào PC qua USB
2. Kết nối lập trình JTAG vào cổng JTAG của bo FPGA
3. Trong Vivado, nhấn **Open Hardware Manager**
4. Nhấn **Open Target** → **Auto Connect**

#### Step 5: Program FPGA / Bước 5: Nạp Chương Trình FPGA

**[EN]**  
1. Right-click on the detected device (e.g., xc7a35t)
2. Select **Program Device...**
3. The bitstream file should be auto-selected
4. Click **Program**
5. Wait for "Program completed successfully" message

**[VI]**  
1. Nhấn chuột phải vào thiết bị được phát hiện (ví dụ: xc7a35t)
2. Chọn **Program Device...**
3. File bitstream sẽ được tự động chọn
4. Nhấn **Program**
5. Đợi thông báo "Program completed successfully"

**✅ Success Indicator / Chỉ Báo Thành Công:**

**[EN]**  
After programming, the LED on the FPGA board should blink at 1Hz (once per second).

**[VI]**  
Sau khi nạp, đèn LED trên bo FPGA sẽ nhấp nháy ở tần số 1Hz (một lần mỗi giây).

---

## 5. Software Installation / Cài Đặt Phần Mềm

### 5.1 Installing Npcap / Cài Đặt Npcap

**[EN]**  
Npcap is required for raw packet capture:

**[VI]**  
Npcap cần thiết để bắt gói tin thô:

#### Step 1 / Bước 1

**[EN]**  
1. Download Npcap from https://npcap.com/#download
2. Run the installer as Administrator
3. **Important:** Check the option "Install Npcap in WinPcap API-compatible Mode"
4. Complete the installation

**[VI]**  
1. Tải Npcap từ https://npcap.com/#download
2. Chạy trình cài đặt với quyền Administrator
3. **Quan trọng:** Đánh dấu tùy chọn "Install Npcap in WinPcap API-compatible Mode"
4. Hoàn thành cài đặt

#### Step 2: Install Npcap SDK / Bước 2: Cài Đặt Npcap SDK

**[EN]**  
1. Download Npcap SDK from https://npcap.com/#download
2. Extract the ZIP file
3. Copy the extracted folder to `C:\Tools\npcapsdk`
4. Your directory structure should look like:
   ```
   C:\Tools\npcapsdk\
   ├── Include\
   │   ├── pcap.h
   │   └── ...
   └── Lib\
       └── x64\
           ├── wpcap.lib
           └── Packet.lib
   ```

**[VI]**  
1. Tải Npcap SDK từ https://npcap.com/#download
2. Giải nén file ZIP
3. Sao chép thư mục đã giải nén vào `C:\Tools\npcapsdk`
4. Cấu trúc thư mục của bạn sẽ như sau:
   ```
   C:\Tools\npcapsdk\
   ├── Include\
   │   ├── pcap.h
   │   └── ...
   └── Lib\
       └── x64\
           ├── wpcap.lib
           └── Packet.lib
   ```

### 5.2 Installing Qt / Cài Đặt Qt

**[EN]**  
1. Download Qt Online Installer from https://www.qt.io/download-qt-installer
2. Run the installer and create/login to Qt account
3. Select Qt version 6.x (latest stable)
4. Make sure to select:
   - Qt Quick (QML)
   - Qt Network
   - MinGW 64-bit or MSVC compiler
5. Complete the installation

**[VI]**  
1. Tải Qt Online Installer từ https://www.qt.io/download-qt-installer
2. Chạy trình cài đặt và tạo/đăng nhập tài khoản Qt
3. Chọn phiên bản Qt 6.x (phiên bản ổn định mới nhất)
4. Đảm bảo chọn:
   - Qt Quick (QML)
   - Qt Network
   - Trình biên dịch MinGW 64-bit hoặc MSVC
5. Hoàn thành cài đặt

### 5.3 Building the Application / Biên Dịch Ứng Dụng

**[EN]**  
1. Open Qt Creator
2. Click **File** → **Open File or Project**
3. Navigate to `EthUartBridge/EthUartBridge.pro`
4. Select a kit (e.g., "Desktop Qt 6.x.x MinGW 64-bit")
5. Click **Configure Project**
6. Press **Ctrl+B** or click **Build** → **Build Project**
7. Wait for the build to complete

**[VI]**  
1. Mở Qt Creator
2. Nhấn **File** → **Open File or Project**
3. Điều hướng đến `EthUartBridge/EthUartBridge.pro`
4. Chọn một kit (ví dụ: "Desktop Qt 6.x.x MinGW 64-bit")
5. Nhấn **Configure Project**
6. Nhấn **Ctrl+B** hoặc nhấn **Build** → **Build Project**
7. Đợi quá trình build hoàn thành

### 5.4 Running the Application / Chạy Ứng Dụng

**[EN]**  
1. Press **Ctrl+R** or click **Build** → **Run**
2. The "FPGA CONTROL STATION" window should appear
3. If you get a firewall prompt, click **Allow Access**

**[VI]**  
1. Nhấn **Ctrl+R** hoặc nhấn **Build** → **Run**
2. Cửa sổ "FPGA CONTROL STATION" sẽ xuất hiện
3. Nếu có thông báo tường lửa, nhấn **Allow Access**

---

## 6. Basic Operation / Vận Hành Cơ Bản

### 6.1 Application Interface / Giao Diện Ứng Dụng

**[EN]**  
The application window is divided into two main panels:

**[VI]**  
Cửa sổ ứng dụng được chia thành hai panel chính:

```
┌─────────────────────────────────────────────────────────────────────────┐
│                        FPGA CONTROL STATION V1.1                    ☀️ │
├────────────────────────────┬────────────────────────────────────────────┤
│    CONFIGURATION           │         MONITOR DATA                       │
│                            │                                            │
│  1. Network Interface      │  ┌────────────────────────────────────┐   │
│     [Adapter Dropdown]     │  │                                    │   │
│     My PC MAC: XX-XX-XX... │  │   [Received data displays here]   │   │
│     Target IP: [_______]   │  │                                    │   │
│     Target MAC: [______]   │  │                                    │   │
│                            │  └────────────────────────────────────┘   │
│  2. UART Config            │                                            │
│     Baudrate: [115200 ▼]   │  ○ ASCII  ○ HEX  ○ BIN  □ Auto Scroll     │
│     Config Port: [204]     │                                            │
│     Data: [8] Parity: [N]  │  SYSTEM LOG                                │
│     [SET CONFIG] [GET]     │  ┌────────────────────────────────────┐   │
│                            │  │ > System messages appear here      │   │
│  3. Receiver (FPGA→UDP)    │  │                                    │   │
│     [START LISTENING]      │  └────────────────────────────────────┘   │
│                            │                                            │
└────────────────────────────┴────────────────────────────────────────────┘
```

### 6.2 Network Configuration / Cấu Hình Mạng

#### Step 1: Select Network Adapter / Bước 1: Chọn Adapter Mạng

**[EN]**  
1. In section "1. Network Interface", click the dropdown
2. Select the network adapter connected to the FPGA
3. Your PC's MAC address will be displayed automatically

**[VI]**  
1. Trong phần "1. Network Interface", nhấn vào dropdown
2. Chọn adapter mạng được kết nối với FPGA
3. Địa chỉ MAC của PC sẽ được hiển thị tự động

#### Step 2: Configure IP Address / Bước 2: Cấu Hình Địa Chỉ IP

**[EN]**  
**On your PC:**
1. Open **Settings** → **Network & Internet** → **Ethernet**
2. Click on your connection → **IP settings** → **Edit**
3. Select **Manual** and enable **IPv4**
4. Set:
   - IP address: `192.168.1.100`
   - Subnet mask: `255.255.255.0`
   - Gateway: (leave empty)
5. Click **Save**

**In the application:**
1. Enter Target IP: `192.168.1.10` (FPGA's IP address)
2. Enter Target MAC: `D0-D0-D0-D0-D0-D0` (FPGA's MAC address)

**[VI]**  
**Trên PC:**
1. Mở **Settings** → **Network & Internet** → **Ethernet**
2. Nhấn vào kết nối → **IP settings** → **Edit**
3. Chọn **Manual** và bật **IPv4**
4. Đặt:
   - IP address: `192.168.1.100`
   - Subnet mask: `255.255.255.0`
   - Gateway: (để trống)
5. Nhấn **Save**

**Trong ứng dụng:**
1. Nhập Target IP: `192.168.1.10` (địa chỉ IP của FPGA)
2. Nhập Target MAC: `D0-D0-D0-D0-D0-D0` (địa chỉ MAC của FPGA)

#### Step 3: Fix ARP (if needed) / Bước 3: Sửa ARP (nếu cần)

**[EN]**  
If you experience connection issues:
1. Click the **FIX ARP ERROR (ADMIN)** button
2. This will add a static ARP entry
3. You may need to run the application as Administrator

**[VI]**  
Nếu bạn gặp vấn đề kết nối:
1. Nhấn nút **FIX ARP ERROR (ADMIN)**
2. Điều này sẽ thêm một mục ARP tĩnh
3. Bạn có thể cần chạy ứng dụng với quyền Administrator

---

## 7. Configuration Guide / Hướng Dẫn Cấu Hình

### 7.1 UART Configuration / Cấu Hình UART

**[EN]**  
Configure the UART parameters to match your device:

**[VI]**  
Cấu hình các tham số UART để phù hợp với thiết bị của bạn:

| Parameter / Tham số | Options / Tùy chọn | Default / Mặc định |
|---------------------|--------------------|--------------------|
| Baudrate | 9600, 19200, 38400, 57600, 115200, 921600 | 115200 |
| Data Bits / Bit dữ liệu | 7, 8, 9 | 8 |
| Parity | None, Odd, Even / Không, Lẻ, Chẵn | None |
| Stop Bits / Bit dừng | 1, 1.5, 2 | 1 |

#### Setting Configuration / Thiết Lập Cấu Hình

**[EN]**  
1. Select the desired baudrate from dropdown
2. Select data bits, parity, and stop bits
3. Click **SET CONFIG** button
4. Check the System Log for confirmation: "✅ CONFIG SENT."

**[VI]**  
1. Chọn baudrate mong muốn từ dropdown
2. Chọn data bits, parity và stop bits
3. Nhấn nút **SET CONFIG**
4. Kiểm tra System Log để xác nhận: "✅ CONFIG SENT."

#### Getting Current Configuration / Lấy Cấu Hình Hiện Tại

**[EN]**  
1. Click **GET** button
2. The FPGA will respond with current settings
3. View response in the Monitor Data panel

**[VI]**  
1. Nhấn nút **GET**
2. FPGA sẽ phản hồi với cài đặt hiện tại
3. Xem phản hồi trong panel Monitor Data

#### Reset to Default / Reset Về Mặc Định

**[EN]**  
1. Click **RESET** button
2. All UART settings will return to default (115200-8-N-1)

**[VI]**  
1. Nhấn nút **RESET**
2. Tất cả cài đặt UART sẽ trở về mặc định (115200-8-N-1)

### 7.2 Receiving Data / Nhận Dữ Liệu

**[EN]**  
To receive data from UART device through FPGA:

**[VI]**  
Để nhận dữ liệu từ thiết bị UART qua FPGA:

#### Step 1: Configure Receiver / Bước 1: Cấu Hình Bộ Nhận

1. **Filter Source MAC** / Lọc MAC nguồn:
   - Enter the FPGA's MAC: `D0-D0-D0-D0-D0-D0`
   - Leave empty to receive from all sources

2. **Frame Offset** / Độ lệch khung:
   - Default: 0
   - Use if you need to skip header bytes

3. **Listen Port** / Cổng lắng nghe:
   - Default: `65535`
   - Check "Any" to receive on all ports

#### Step 2: Start Listening / Bước 2: Bắt Đầu Lắng Nghe

1. Click **START LISTENING** button
2. Button changes to red "STOP LISTENING"
3. Data will appear in the Monitor panel

#### Step 3: View Data / Bước 3: Xem Dữ Liệu

**[EN]**  
Choose display mode:
- **ASCII**: Shows text data
- **HEX**: Shows hexadecimal bytes
- **BIN**: Shows binary representation

**[VI]**  
Chọn chế độ hiển thị:
- **ASCII**: Hiển thị dữ liệu văn bản
- **HEX**: Hiển thị byte thập lục phân
- **BIN**: Hiển thị biểu diễn nhị phân

### 7.3 Sending Data / Gửi Dữ Liệu

**[EN]**  
Use the Traffic Generator (Section 4) to send data:

**[VI]**  
Sử dụng Traffic Generator (Phần 4) để gửi dữ liệu:

#### Step 1: Select File / Bước 1: Chọn File

1. Click **...** button next to file path
2. Select the file you want to send
3. File path will appear in the text field

#### Step 2: Configure Parameters / Bước 2: Cấu Hình Tham Số

| Parameter | Description | Recommended |
|-----------|-------------|-------------|
| Size | Packet size in bytes | 64-1024 |
| Delay (ms) | Delay between packets | 10-100 |
| Count | Number of packets (Burst mode) | 10-1000 |
| Port | Destination UDP port | 221 |

#### Step 3: Send / Bước 3: Gửi

1. Select mode: **File** (send entire file) or **Burst** (send fixed count)
2. Click **START**
3. Progress bar shows transmission status
4. Click **STOP** to cancel

---

## 8. Troubleshooting / Khắc Phục Sự Cố

### 8.1 Common Issues / Các Vấn Đề Thường Gặp

#### Issue 1: No LED Blinking / Vấn Đề 1: LED Không Nhấp Nháy

**[EN]**  
**Symptom:** LED on FPGA board does not blink after programming

**Causes & Solutions:**
1. **Power issue** - Check power supply connection
2. **Programming failed** - Re-program the FPGA
3. **Wrong bitstream** - Ensure correct bitstream is loaded

**[VI]**  
**Triệu chứng:** LED trên bo FPGA không nhấp nháy sau khi nạp

**Nguyên nhân & Giải pháp:**
1. **Vấn đề nguồn** - Kiểm tra kết nối nguồn điện
2. **Nạp thất bại** - Nạp lại FPGA
3. **Bitstream sai** - Đảm bảo bitstream đúng được tải

#### Issue 2: Cannot Connect to FPGA / Vấn Đề 2: Không Thể Kết Nối FPGA

**[EN]**  
**Symptom:** Application cannot communicate with FPGA

**Solutions:**
1. Check Ethernet cable connection
2. Verify IP configuration (both PC and FPGA on same subnet)
3. Click **FIX ARP ERROR** button
4. Disable Windows Firewall temporarily
5. Try running application as Administrator

**[VI]**  
**Triệu chứng:** Ứng dụng không thể giao tiếp với FPGA

**Giải pháp:**
1. Kiểm tra kết nối cáp Ethernet
2. Xác nhận cấu hình IP (cả PC và FPGA cùng subnet)
3. Nhấn nút **FIX ARP ERROR**
4. Tắt tường lửa Windows tạm thời
5. Thử chạy ứng dụng với quyền Administrator

#### Issue 3: No Data Received / Vấn Đề 3: Không Nhận Được Dữ Liệu

**[EN]**  
**Symptom:** "START LISTENING" is pressed but no data appears

**Solutions:**
1. Check RS-422 cable wiring (TX/RX may be swapped)
2. Verify UART device is sending data
3. Check baud rate configuration matches
4. Try unchecking MAC filter

**[VI]**  
**Triệu chứng:** Đã nhấn "START LISTENING" nhưng không có dữ liệu xuất hiện

**Giải pháp:**
1. Kiểm tra đấu dây cáp RS-422 (TX/RX có thể bị đảo)
2. Xác nhận thiết bị UART đang gửi dữ liệu
3. Kiểm tra cấu hình baud rate phù hợp
4. Thử bỏ chọn bộ lọc MAC

#### Issue 4: Application Crashes / Vấn Đề 4: Ứng Dụng Bị Crash

**[EN]**  
**Symptom:** Application crashes when starting receiver

**Solutions:**
1. Ensure Npcap is installed correctly
2. Reinstall Npcap with "WinPcap compatible mode"
3. Run application as Administrator
4. Check Npcap SDK path in .pro file

**[VI]**  
**Triệu chứng:** Ứng dụng bị crash khi bắt đầu receiver

**Giải pháp:**
1. Đảm bảo Npcap được cài đặt đúng
2. Cài lại Npcap với "WinPcap compatible mode"
3. Chạy ứng dụng với quyền Administrator
4. Kiểm tra đường dẫn Npcap SDK trong file .pro

---

## 9. Advanced Usage / Sử Dụng Nâng Cao

### 9.1 Loopback Testing / Kiểm Tra Loopback

**[EN]**  
Test the system by looping TX back to RX:

1. Connect FPGA TX to FPGA RX (short the pins)
2. Configure UART settings
3. Start Listening
4. Send data using Traffic Generator
5. Verify received data matches sent data

**[VI]**  
Kiểm tra hệ thống bằng cách nối vòng TX với RX:

1. Kết nối TX của FPGA với RX của FPGA (nối tắt các chân)
2. Cấu hình cài đặt UART
3. Bắt đầu Listening
4. Gửi dữ liệu sử dụng Traffic Generator
5. Xác nhận dữ liệu nhận được khớp với dữ liệu đã gửi

### 9.2 Auto-Save Logging / Ghi Log Tự Động

**[EN]**  
To automatically save received data to file:

1. In Receiver section, check "Auto Save to File"
2. Click **...** to select save folder
3. Start Listening
4. Data will be saved to `Log_YYYYMMDD_HHMMSS.bin`

**[VI]**  
Để tự động lưu dữ liệu nhận được vào file:

1. Trong phần Receiver, đánh dấu "Auto Save to File"
2. Nhấn **...** để chọn thư mục lưu
3. Bắt đầu Listening
4. Dữ liệu sẽ được lưu vào `Log_YYYYMMDD_HHMMSS.bin`

### 9.3 Custom Protocol Packet / Gói Tin Giao Thức Tùy Chỉnh

**[EN]**  
Configuration packet structure for developers:

```
Offset  Size  Field           Description
0       1     Header[0]       0x55 'U'
1       1     Header[1]       0x41 'A'
2       1     Header[2]       0x52 'R'
3       1     Header[3]       0x54 'T'
4       1     Command         0x01=SET, 0x02=GET, 0x03=RESET
5       1     Reserved        0x00
6       4     Baud Rate       Big Endian (e.g., 0x0001C200 = 115200)
10      1     Parity Mode     0=None, 1=Odd, 2=Even
11      1     Frame Bits      9-12
12      1     Data Depth      7-9
13      1     Reserved        0x00
14      4     Checksum        Sum of bytes 0-13
```

**[VI]**  
Cấu trúc gói tin cấu hình cho nhà phát triển:

```
Offset  Size  Trường          Mô tả
0       1     Header[0]       0x55 'U'
1       1     Header[1]       0x41 'A'
2       1     Header[2]       0x52 'R'
3       1     Header[3]       0x54 'T'
4       1     Command         0x01=SET, 0x02=GET, 0x03=RESET
5       1     Reserved        0x00
6       4     Baud Rate       Big Endian (ví dụ: 0x0001C200 = 115200)
10      1     Parity Mode     0=Không, 1=Lẻ, 2=Chẵn
11      1     Frame Bits      9-12
12      1     Data Depth      7-9
13      1     Reserved        0x00
14      4     Checksum        Tổng của các byte 0-13
```

---

## 📝 Notes / Ghi Chú

**[EN]**  
- Always disconnect power before changing hardware connections
- The FPGA configuration is volatile - it will be lost when power is removed
- For production use, consider programming to flash memory
- Keep the application log for debugging purposes

**[VI]**  
- Luôn ngắt nguồn trước khi thay đổi kết nối phần cứng
- Cấu hình FPGA là tạm thời - sẽ mất khi ngắt nguồn
- Để sử dụng sản xuất, hãy xem xét nạp vào bộ nhớ flash
- Giữ log ứng dụng cho mục đích gỡ lỗi

---

*Last updated / Cập nhật lần cuối: 2025/11/27*
