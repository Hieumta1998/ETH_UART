#include "bridgebackend.h"
#include <QNetworkDatagram>
#include <QThread>
#include <QDataStream>
#include <QCoreApplication>
#include <QVariant>
#include <QDateTime>
#include <QDir>
#include <atomic>

// ==========================================================================
// BIEN TOAN CUC (GLOBAL STATIC)
// ==========================================================================

static qint64 g_lastStopTimestamp = 0;
static std::atomic<bool> g_isCleaningUp(false);

// ==========================================================================
// CAU TRUC HEADER
// ==========================================================================

struct EthernetHeader
{
    u_char dest[6];
    u_char source[6];
    u_short type;
};

struct IpHeader
{
    u_char ver_ihl;
    u_char tos;
    u_short tlen;
    u_short identification;
    u_short flags_fo;
    u_char ttl;
    u_char proto;
    u_short crc;
    u_char saddr[4];
    u_char daddr[4];
};

struct UdpHeader
{
    u_short sport;
    u_short dport;
    u_short len;
    u_short crc;
};

// ==========================================================================
// KHOI TAO (CONSTRUCTOR)
// ==========================================================================

BridgeBackend::BridgeBackend(QObject *parent)
    : QObject(parent),
    m_sendSocket(nullptr),
    m_displayMode(0),
    m_sendTimer(nullptr),
    m_simTimer(nullptr),
    m_isSending(false),
    m_isReceiving(false),
    m_isSimulating(false),
    m_progress(0),
    m_currentPacketIdx(0),
    m_totalPacketsToSen(0),
    m_packetSize(0),
    m_sendMode(0),
    m_rxOffset(0),
    m_simCounter(0),
    m_targetPort(0),
    m_pcapHandle(nullptr),
    m_captureThread(nullptr),
    m_isAutoSave(false),
    m_uiRefreshTimer(nullptr)
{
    m_sendSocket = new QUdpSocket(this);

    m_sendTimer = new QTimer(this);
    m_sendTimer->setTimerType(Qt::PreciseTimer);
    connect(m_sendTimer, &QTimer::timeout, this, &BridgeBackend::onSendTimerTick);

    m_simTimer = new QTimer(this);
    connect(m_simTimer, &QTimer::timeout, this, &BridgeBackend::onSimulationTimerTick);

    // Timer dieu tiet giao dien (100ms/lan)
    m_uiRefreshTimer = new QTimer(this);
    m_uiRefreshTimer->setInterval(100);
    connect(m_uiRefreshTimer, &QTimer::timeout, this, &BridgeBackend::onUiRefreshTimerTick);

    qRegisterMetaType<QByteArray>("QByteArray");
    qRegisterMetaType<QString>("QString");

    g_isCleaningUp = false;
    refreshNetworkAdapters();
}

BridgeBackend::~BridgeBackend()
{
    stopReceiver();
    if (m_sendSocket->isOpen())
    {
        m_sendSocket->close();
    }
}

// ==========================================================================
// QUAN LY MANG
// ==========================================================================

void BridgeBackend::refreshNetworkAdapters()
{
    m_validInterfaces.clear();
    m_macAddresses.clear();
    m_interfaceNames.clear();
    m_pcapDeviceNames.clear();

    QStringList displayList;
    const QList<QNetworkInterface> interfaces = QNetworkInterface::allInterfaces();

    for (const QNetworkInterface &interface : interfaces)
    {
        if (interface.flags().testFlag(QNetworkInterface::IsUp) && !interface.flags().testFlag(QNetworkInterface::IsLoopBack))
        {
            for (const QNetworkAddressEntry &entry : interface.addressEntries())
            {
                if (entry.ip().protocol() == QAbstractSocket::IPv4Protocol)
                {
                    m_validInterfaces.append(entry);
                    m_macAddresses.append(interface.hardwareAddress().replace(":", "-").toUpper());
                    m_interfaceNames.append(interface.humanReadableName());
                    m_pcapDeviceNames.append(interface.name());
                    displayList.append(interface.humanReadableName() + " [" + entry.ip().toString() + "]");
                }
            }
        }
    }
    m_networkList = displayList;
    emit networkListChanged();
}

QString BridgeBackend::getMacAddress(int index)
{
    if (index >= 0 && index < m_macAddresses.size())
    {
        return m_macAddresses[index];
    }
    return "00-00-00-00-00-00";
}

void BridgeBackend::addStaticArp(int i, QString ip, QString mac)
{
    if (i < 0 || i >= m_interfaceNames.size())
    {
        return;
    }
    QProcess::startDetached("cmd.exe", QStringList() << "/c" << QString("netsh interface ip add neighbors \"%1\" %2 %3").arg(m_interfaceNames[i]).arg(ip).arg(mac.replace(":", "-")));
    emit logMessage("✅ Fix ARP: " + ip + " -> " + mac);
}

// ==========================================================================
// RECEIVER (NPCAP)
// ==========================================================================

void BridgeBackend::startReceiver(int adapterIndex, int port, QString macFilter, int frameOffset, bool saveToFile, QString savePath)
{
    // Kiem tra don dep
    if (g_isCleaningUp)
    {
        emit logMessage("⚠️ He thong dang don dep. Vui long doi!");
        return;
    }

    // Kiem tra thoi gian Cooldown (1s)
    if (QDateTime::currentMSecsSinceEpoch() - g_lastStopTimestamp < 1000)
    {
        return;
    }

    if (m_isReceiving)
    {
        return;
    }

    if (adapterIndex < 0 || adapterIndex >= m_validInterfaces.size())
    {
        emit logMessage("❌ Loi: Chua chon Card mang!");
        return;
    }

    // Thiet lap AutoSave
    m_isAutoSave = saveToFile;
    if (m_isAutoSave)
    {
        QString fileName = QString("Log_%1.bin").arg(QDateTime::currentDateTime().toString("yyyyMMdd_HHmmss"));
        QString fullDir = savePath;

        if (fullDir.startsWith("file:///"))
        {
            fullDir = QUrl(fullDir).toLocalFile();
        }
        if (fullDir.isEmpty())
        {
            fullDir = QDir::currentPath();
        }

        m_logFile.setFileName(QDir(fullDir).filePath(fileName));

        if (!m_logFile.open(QIODevice::WriteOnly | QIODevice::Append))
        {
            emit logMessage("❌ Loi tao file log: " + fullDir);
            m_isAutoSave = false;
        }
        else
        {
            emit logMessage("📂 AutoSave: " + fileName);
        }
    }

    // Tim Driver Npcap
    QHostAddress selectedIp = m_validInterfaces[adapterIndex].ip();
    emit logMessage("------------------------------------------------");
    emit logMessage("🔍 TIM IP: " + selectedIp.toString());

    pcap_if_t *alldevs;
    char errbuf[PCAP_ERRBUF_SIZE];

    if (pcap_findalldevs(&alldevs, errbuf) == -1)
    {
        if (m_logFile.isOpen()) m_logFile.close();
        emit logMessage("❌ Loi Npcap: " + QString::fromLatin1(errbuf));
        return;
    }

    QString foundPcapDevice = "";
    for (pcap_if_t *d = alldevs; d; d = d->next)
    {
        for (pcap_addr_t *a = d->addresses; a; a = a->next)
        {
            if (a->addr && a->addr->sa_family == AF_INET)
            {
                struct sockaddr_in *ipv4 = (struct sockaddr_in *)a->addr;
                char ipChar[INET_ADDRSTRLEN];
                inet_ntop(AF_INET, &(ipv4->sin_addr), ipChar, INET_ADDRSTRLEN);

                if (QString(ipChar) == selectedIp.toString())
                {
                    foundPcapDevice = QString::fromLatin1(d->name);
                    QString desc = d->description ? QString::fromLatin1(d->description) : "No Desc";
                    emit logMessage("✅ MATCH IP: " + QString(ipChar) + " -> " + desc);
                    goto found;
                }
            }
        }
    }
found:
    pcap_freealldevs(alldevs);

    if (foundPcapDevice.isEmpty())
    {
        if (m_logFile.isOpen()) m_logFile.close();
        emit logMessage("❌ KHONG TIM THAY DRIVER!");
        return;
    }

    // Khoi tao tham so
    m_rxOffset = frameOffset;
    m_rxMacFilter = macFilter;
    m_stopCapture = false;
    m_pendingBuffer.clear();

    m_isReceiving = true;
    emit receivingStateChanged();

    // Bat dau Timer
    m_uiRefreshTimer->start();

    // Tao Luong
    m_captureThread = QThread::create([=]() {
        this->captureLoop(foundPcapDevice, port);
    });

    m_captureThread->start();
    emit logMessage("🚀 START CAPTURE.");
}

void BridgeBackend::stopReceiver()
{
    // Nếu chưa Start thì không cần Stop
    if (!m_isReceiving)
    {
        return;
    }

    // 1. CẬP NHẬT GIAO DIỆN NGAY (Để nút bấm không bị đơ)
    m_isReceiving = false;
    emit receivingStateChanged();
    emit logMessage("⏹ Đang dừng tiến trình...");

    // 2. GỬI LỆNH DỪNG CHO DRIVER
    m_stopCapture = true;

    // Phá vỡ vòng lặp Npcap (QUAN TRỌNG)
    if (m_pcapHandle)
    {
        pcap_breakloop(m_pcapHandle);
    }

    // Dừng Timer hiển thị
    if (m_uiRefreshTimer->isActive())
    {
        m_uiRefreshTimer->stop();
    }

    // Đẩy nốt dữ liệu còn sót lại lên màn hình
    onUiRefreshTimerTick();

    // 3. XỬ LÝ LUỒNG (QUAN TRỌNG NHẤT - SỬA LỖI TREO)
    if (m_captureThread)
    {
        // Đánh dấu đang dọn dẹp
        g_isCleaningUp = true;

        // Chờ luồng kết thúc tự nhiên trong 1 giây
        // (Nhờ pcap_breakloop nên thường chỉ mất 10-50ms)
        if (!m_captureThread->wait(1000))
        {
            // Nếu quá lì lợm -> Giết cưỡng chế
            m_captureThread->terminate();
            m_captureThread->wait(); // Chờ xác nhận đã chết hẳn
        }

        // Xóa con trỏ luồng
        delete m_captureThread;
        m_captureThread = nullptr;

        // [FIX LOI] Tự tay reset cờ, không chờ signal nữa
        g_isCleaningUp = false;
    }

    // 4. ĐÓNG FILE LOG AN TOÀN
    // Thực hiện ngay tại luồng chính sau khi luồng con đã tắt
    if (m_logFile.isOpen())
    {
        m_logFile.flush();
        m_logFile.close();
        emit logMessage("📂 Đã đóng file log an toàn.");
    }

    // Ghi lại thời gian để tính Cooldown cho lần bấm sau
    g_lastStopTimestamp = QDateTime::currentMSecsSinceEpoch();

    emit logMessage("✅ Đã dừng hoàn tất.");
}

void BridgeBackend::captureLoop(QString deviceName, int port)
{
    char errbuf[PCAP_ERRBUF_SIZE];

    // Mở thiết bị với timeout 10ms (Rất quan trọng để thoát nhanh)
    if ((m_pcapHandle = pcap_open_live(deviceName.toLatin1().constData(), 65536, 1, 10, errbuf)) == NULL)
    {
        emit logMessage("❌ Lỗi Open: " + QString::fromLatin1(errbuf));
        return;
    }

    struct pcap_pkthdr *header;
    const u_char *pkt_data;
    int res;

    QString filterMacUpper = m_rxMacFilter.toUpper().replace(":", "-");
    bool isFilteringMac = (filterMacUpper.length() >= 12 && filterMacUpper != "00-00-00-00-00-00");

    // VÒNG LẶP THU THẬP
    while (!m_stopCapture)
    {
        res = pcap_next_ex(m_pcapHandle, &header, &pkt_data);

        if (res == -2) break; // Breakloop -> Thoát ngay lập tức
        if (res == 0) continue; // Timeout -> Quay lại kiểm tra m_stopCapture
        if (res == -1) break;   // Lỗi Driver -> Thoát

        // --- LOGIC LỌC VÀ XỬ LÝ (GIỮ NGUYÊN NHƯ CŨ) ---
        // (Tôi rút gọn đoạn này để bạn dễ copy, logic bên trong không đổi so với bản trước)

        // 1. Lọc MAC
        QString srcMacStr = QString("%1-%2-%3-%4-%5-%6")
                                .arg(pkt_data[6],2,16,QChar('0')).arg(pkt_data[7],2,16,QChar('0'))
                                .arg(pkt_data[8],2,16,QChar('0')).arg(pkt_data[9],2,16,QChar('0'))
                                .arg(pkt_data[10],2,16,QChar('0')).arg(pkt_data[11],2,16,QChar('0')).toUpper();

        if (isFilteringMac && srcMacStr != filterMacUpper) continue;

        // 2. Parse Header
        int ethLen = 14;
        u_short type = (pkt_data[12] << 8) | pkt_data[13];
        if (type == 0x8100) { ethLen = 18; type = (pkt_data[16] << 8) | pkt_data[17]; }

        if (type == 0x0800) {
            IpHeader *ih = (IpHeader *)(pkt_data + ethLen);
            int ver = (ih->ver_ihl >> 4);
            int payloadLen = 0;
            const u_char* payloadPtr = nullptr;
            QString srcIp = "RAW";
            int srcPort = 0;

            if (ver == 0) { // RAW
                payloadLen = header->len - ethLen;
                payloadPtr = pkt_data + ethLen;
                srcIp = "RAW(V0)";
            } else if (ver == 4) { // STD
                int ipLen = (ih->ver_ihl & 0xf) * 4;
                UdpHeader *uh = (UdpHeader *)((u_char*)ih + ipLen);
                int dstPort = (uh->dport >> 8) | ((uh->dport & 0xff) << 8);
                if (port != 0 && dstPort != port) continue;

                payloadLen = ((uh->len >> 8) | ((uh->len & 0xff) << 8)) - 8;
                payloadPtr = (u_char*)uh + 8;
                srcIp = QString("%1.%2.%3.%4").arg(ih->saddr[0]).arg(ih->saddr[1]).arg(ih->saddr[2]).arg(ih->saddr[3]);
                srcPort = (uh->sport >> 8) | ((uh->sport & 0xff) << 8);
            }

            if (payloadLen > 0 && payloadLen < 2000 && payloadPtr) {
                QByteArray data((const char*)payloadPtr, payloadLen);
                QMetaObject::invokeMethod(this, "onPacketCaptured", Qt::QueuedConnection,
                                          Q_ARG(QByteArray, data),
                                          Q_ARG(QString, srcIp),
                                          Q_ARG(int, srcPort));
            }
        }
    }

    // Đóng thiết bị trước khi thoát luồng
    if (m_pcapHandle)
    {
        pcap_close(m_pcapHandle);
        m_pcapHandle = nullptr;
    }
}

void BridgeBackend::onPacketCaptured(QByteArray rawData, QString sourceIp, int srcPort)
{
    if (srcPort == 204)
    {
        emit logMessage("System: Config ACK tu " + sourceIp);
    }

    // Ghi file
    if (m_isAutoSave && m_logFile.isOpen())
    {
        m_logFile.write(rawData);
    }

    // Cat Offset
    if (m_rxOffset > 0)
    {
        if (m_rxOffset < rawData.size())
        {
            rawData = rawData.mid(m_rxOffset);
        }
        else
        {
            rawData.clear();
        }
    }

    // Day vao Buffer trung gian
    if (!rawData.isEmpty())
    {
        m_pendingBuffer.append(rawData);
    }
}

void BridgeBackend::onUiRefreshTimerTick()
{
    if (m_pendingBuffer.isEmpty())
    {
        return;
    }

    m_buffer.append(m_pendingBuffer);
    m_pendingBuffer.clear();

    // Gioi han bo nho 100KB
    if (m_buffer.size() > 100000)
    {
        m_buffer = m_buffer.right(100000);
    }

    emit dataChanged();
}

// ==========================================================================
// SENDER & UTILS
// ==========================================================================

bool BridgeBackend::prepareSendSocket(int i)
{
    if (i < 0 || i >= m_validInterfaces.size())
    {
        emit logMessage("Loi: Chua chon Adapter!");
        return false;
    }

    if (m_sendSocket->state() == QAbstractSocket::BoundState && m_sendSocket->localAddress() == m_validInterfaces[i].ip())
    {
        return true;
    }

    m_sendSocket->close();

    if (!m_sendSocket->bind(m_validInterfaces[i].ip(), 0))
    {
        emit logMessage("❌ Loi Bind: " + m_sendSocket->errorString());
        return false;
    }
    return true;
}

QByteArray BridgeBackend::buildConfigPacket(quint8 c, uint b, quint8 p, quint8 f, quint8 d)
{
    QByteArray pkt(18, 0);
    QDataStream s(&pkt, QIODevice::WriteOnly);
    s.setByteOrder(QDataStream::BigEndian);

    s << (quint8)0x55 << (quint8)0x41 << (quint8)0x52 << (quint8)0x54 << c << (quint8)0x00 << (quint32)b << p << f << d << (quint8)0x00;

    quint32 k = 0;
    for (int i = 0; i < 14; i++) k += (quint8)pkt[i];
    s << k;
    return pkt;
}

void BridgeBackend::sendUartConfig(int i, QString ip, int p, int b, int d, int pa)
{
    if (!prepareSendSocket(i)) return;

    quint8 f = 1 + d + (pa > 0 ? 1 : 0) + 1;

    if (m_sendSocket->writeDatagram(buildConfigPacket(0x01, b, (quint8)pa, f, (quint8)d), QHostAddress(ip), p) != -1)
    {
        emit logMessage("✅ CONFIG SENT.");
    }
}

void BridgeBackend::sendGetConfig(int i, QString ip, int p)
{
    if (prepareSendSocket(i))
    {
        m_sendSocket->writeDatagram(buildConfigPacket(0x02,0,0,0,0), QHostAddress(ip), p);
    }
}

void BridgeBackend::sendResetConfig(int i, QString ip, int p)
{
    if (prepareSendSocket(i))
    {
        m_sendSocket->writeDatagram(buildConfigPacket(0x03,0,0,0,0), QHostAddress(ip), p);
    }
}

void BridgeBackend::startTraffic(int i, QString ip, int p, QUrl u, int m, int s, int t, int d)
{
    if (!prepareSendSocket(i)) return;

    QFile f(u.toLocalFile());
    if (!f.open(QIODevice::ReadOnly))
    {
        emit logMessage("❌ Loi File!");
        return;
    }

    m_fileData = f.readAll(); f.close();
    if (m_fileData.isEmpty())
    {
        emit logMessage("❌ File rong!");
        return;
    }

    m_targetIp = ip;
    m_targetPort = p;
    m_packetSize = s;
    m_sendMode = m;
    m_currentPacketIdx = 0;
    m_totalPacketsToSen = (m == 0) ? (m_fileData.size() + s - 1) / s : t;

    m_isSending = true;
    emit sendingStateChanged();

    m_sendTimer->setInterval(d < 1 ? 1 : d);
    m_sendTimer->start();
    emit logMessage("🚀 TRAFFIC START.");
}

void BridgeBackend::stopTraffic()
{
    if (m_isSending)
    {
        m_sendTimer->stop();
        m_isSending = false;
        emit sendingStateChanged();
        emit logMessage("⏹ TRAFFIC STOP.");
    }
}

void BridgeBackend::onSendTimerTick()
{
    if (!m_isSending) return;

    QByteArray pl; int off = 0;

    if (!m_fileData.isEmpty())
    {
        off = (m_currentPacketIdx * m_packetSize) % m_fileData.size();
        pl = m_fileData.mid(off, m_packetSize);
    }

    while (pl.size() < m_packetSize) pl.append((char)0);

    if (m_sendSocket->writeDatagram(pl, QHostAddress(m_targetIp), m_targetPort) == -1)
    {
        stopTraffic();
        return;
    }

    m_currentPacketIdx++;
    m_progress = (m_totalPacketsToSen > 0) ? (float)m_currentPacketIdx / m_totalPacketsToSen : 0;
    emit progressChanged();

    if ((m_sendMode == 0 && off + m_packetSize >= m_fileData.size()) || (m_sendMode == 1 && m_currentPacketIdx >= m_totalPacketsToSen))
    {
        stopTraffic();
        m_progress = 1.0;
        emit progressChanged();
        emit logMessage("✅ DONE.");
    }
}

void BridgeBackend::runLoopbackTest(int i, int p, QString msg)
{
    if (i >= 0)
    {
        QUdpSocket s;
        s.writeDatagram(msg.toUtf8(), QHostAddress::Broadcast, p);
        emit logMessage("✅ Loopback Sent.");
    }
}

void BridgeBackend::startSimulation(int t)
{
    if (!m_isSimulating)
    {
        m_simCounter = 0;
        m_isSimulating = true;
        emit simulationStateChanged();
        m_simTimer->setInterval(t);
        m_simTimer->start();
        emit logMessage("🚀 SIM START.");
    }
}

void BridgeBackend::stopSimulation()
{
    if (m_isSimulating)
    {
        m_simTimer->stop();
        m_isSimulating = false;
        emit simulationStateChanged();
        emit logMessage("⏹ SIM STOP.");
    }
}

void BridgeBackend::onSimulationTimerTick()
{
    m_pendingBuffer.append("[SIM] DATA...\n");
}

void BridgeBackend::setDisplayMode(int m) { m_displayMode = m; emit dataChanged(); }

QString BridgeBackend::receivedData()
{
    if (m_displayMode == 1) return QString(m_buffer.toHex(' ')).toUpper();
    if (m_displayMode == 2)
    {
        QString bin;
        bin.reserve(m_buffer.size() * 9);
        for (char b : m_buffer) bin += QString::number((quint8)b, 2).rightJustified(8, '0') + " ";
        return bin;
    }
    return QString::fromUtf8(m_buffer);
}

QStringList BridgeBackend::networkList() { return m_networkList; }
float BridgeBackend::uploadProgress() { return m_progress; }
void BridgeBackend::clearLog() { m_buffer.clear(); emit dataChanged(); }
void BridgeBackend::saveLog(QUrl u) { QFile f(u.toLocalFile()); if (f.open(QIODevice::WriteOnly)) { f.write(m_buffer); f.close(); } }

// --- GETTERS ---
bool BridgeBackend::isSending() { return m_isSending; }
bool BridgeBackend::isReceiving() { return m_isReceiving; }
bool BridgeBackend::isSimulating() { return m_isSimulating; }
