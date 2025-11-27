#ifndef BRIDGEBACKEND_H
#define BRIDGEBACKEND_H

#include <QObject>
#include <QUdpSocket>
#include <QNetworkInterface>
#include <QFile>
#include <QUrl>
#include <QTimer>
#include <QStringList>
#include <QProcess>
#include <QThread>
#include <atomic>

// --- THU VIEN NPCAP ---
#define WIN32_LEAN_AND_MEAN
#include <winsock2.h>
#include <windows.h>
#include <pcap.h>

class BridgeBackend : public QObject
{
    Q_OBJECT

    // --- KHAI BAO PROPERY ---
    Q_PROPERTY(QString receivedData READ receivedData NOTIFY dataChanged)
    Q_PROPERTY(float uploadProgress READ uploadProgress NOTIFY progressChanged)
    Q_PROPERTY(QStringList networkList READ networkList NOTIFY networkListChanged)
    Q_PROPERTY(bool isSending READ isSending NOTIFY sendingStateChanged)
    Q_PROPERTY(bool isReceiving READ isReceiving NOTIFY receivingStateChanged)
    Q_PROPERTY(bool isSimulating READ isSimulating NOTIFY simulationStateChanged)

public:
    explicit BridgeBackend(QObject *parent = nullptr);
    ~BridgeBackend();

    // --- QUAN LY MANG ---
    Q_INVOKABLE void refreshNetworkAdapters();
    Q_INVOKABLE QString getMacAddress(int index);
    Q_INVOKABLE void addStaticArp(int adapterIndex, QString ip, QString mac);

    // --- RECEIVER (NPCAP) ---
    Q_INVOKABLE void startReceiver(int adapterIndex, int port, QString macFilter, int frameOffset, bool saveToFile, QString savePath);
    Q_INVOKABLE void stopReceiver();

    // --- SENDER (UDP) ---
    Q_INVOKABLE void sendUartConfig(int adapterIndex, QString targetIp, int targetPort, int baudRate, int dataBits, int parity);
    Q_INVOKABLE void sendGetConfig(int adapterIndex, QString targetIp, int targetPort);
    Q_INVOKABLE void sendResetConfig(int adapterIndex, QString targetIp, int targetPort);

    // --- TRAFFIC GEN ---
    Q_INVOKABLE void startTraffic(int adapterIndex, QString targetIp, int targetPort, QUrl fileUrl, int mode, int packetSize, int totalPackets, int delayMs);
    Q_INVOKABLE void stopTraffic();

    // --- UTILS ---
    Q_INVOKABLE void runLoopbackTest(int adapterIndex, int port, QString message);
    Q_INVOKABLE void startSimulation(int intervalMs);
    Q_INVOKABLE void stopSimulation();
    Q_INVOKABLE void clearLog();
    Q_INVOKABLE void saveLog(QUrl fileUrl);
    Q_INVOKABLE void setDisplayMode(int mode);

    // --- GETTERS ---
    QString receivedData();
    float uploadProgress();
    QStringList networkList();
    bool isSending();
    bool isReceiving();
    bool isSimulating();

signals:
    void dataChanged();
    void progressChanged();
    void networkListChanged();
    void sendingStateChanged();
    void receivingStateChanged();
    void simulationStateChanged();
    void logMessage(QString msg);

private slots:
    void onSendTimerTick();
    void onSimulationTimerTick();
    void onUiRefreshTimerTick(); // Slot cap nhat UI theo timer
    void onPacketCaptured(QByteArray data, QString sourceIp, int srcPort);

private:
    // --- BIEN NPCAP ---
    pcap_t *m_pcapHandle;
    std::atomic<bool> m_stopCapture;
    QThread *m_captureThread;

    // --- BIEN FILE VA BUFFER ---
    QFile m_logFile;
    bool m_isAutoSave;

    QByteArray m_buffer;        // Buffer hien thi len man hinh
    QByteArray m_pendingBuffer; // Buffer trung gian (chong lag)

    // --- TIMERS ---
    QTimer *m_uiRefreshTimer;
    QTimer *m_sendTimer;
    QTimer *m_simTimer;

    // --- TRANG THAI ---
    QUdpSocket *m_sendSocket;
    int m_displayMode;
    bool m_isSending;
    bool m_isReceiving;
    bool m_isSimulating;
    float m_progress;

    // --- DATA ---
    QByteArray m_fileData;
    int m_currentPacketIdx;
    int m_totalPacketsToSen;
    int m_packetSize;
    int m_sendMode;
    int m_rxOffset;
    int m_simCounter;
    QString m_rxMacFilter;
    QString m_targetIp;
    int m_targetPort;

    QList<QNetworkAddressEntry> m_validInterfaces;
    QStringList m_networkList;
    QStringList m_macAddresses;
    QStringList m_interfaceNames;
    QStringList m_pcapDeviceNames;

    // --- HAM NOI BO ---
    void captureLoop(QString deviceName, int port);
    bool prepareSendSocket(int adapterIndex);
    QByteArray buildConfigPacket(quint8 command, uint baudRate, quint8 parityMode, quint8 frameBits, quint8 depth);
};

#endif // BRIDGEBACKEND_H
