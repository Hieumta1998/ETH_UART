QT += core gui quick network quickcontrols2

CONFIG += c++17
CONFIG += lrelease
CONFIG += embed_translations

# Ten ung dung
TARGET = EthUartBridge
TEMPLATE = app

# --- KHAI BAO CODE C++ ---
SOURCES += \
    main.cpp \
    bridgebackend.cpp

HEADERS += \
    bridgebackend.h \
    bridgebackend.h

# --- KHAI BAO TAI NGUYEN (QML) ---
resources.files = main.qml
resources.prefix = /
RESOURCES += resources

# --- KHAI BAO DICH THUAT (DA NGON NGU) ---
# File nay se chua cac tu vung can dich (neu sau nay ban muon lam app song ngu)
TRANSLATIONS += \
    EthUartBridge_vi_VN.ts

# --- CAU HINH BO SUNG CHO QT CREATOR (MAC DINH) ---
QML_IMPORT_PATH =
QML_DESIGNER_IMPORT_PATH =

# Default rules for deployment.
qnx: target.path = /tmp/$${TARGET}/bin
else: unix:!android: target.path = /opt/$${TARGET}/bin
!isEmpty(target.path): INSTALLS += target


# ==========================================================================
# CAU HINH NPCAP (WIRESHARK ENGINE)
# Duong dan SDK: C:\Tools\npcapsdk
# ==========================================================================

INCLUDEPATH += C:/Tools/npcapsdk/Include

# Lien ket thu vien
LIBS += -LC:/Tools/npcapsdk/Lib/x64 -lwpcap -lPacket -lWs2_32

# Dinh nghia de dung cac ham an toan của Npcap
DEFINES += WPCAP HAVE_REMOTE
