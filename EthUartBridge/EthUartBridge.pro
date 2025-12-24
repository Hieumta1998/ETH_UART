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

# =========================================================================
# AUTO DEPLOYMENT: Tự động copy DLL và QML Plugin sau khi Build
# =========================================================================
win32 {
    # 1. Định nghĩa đường dẫn file .exe đầu ra (xử lý cả Debug và Release)
    CONFIG(release, debug|release): OUT_DIR = release
    else: OUT_DIR = debug

    # 2. Lấy đường dẫn tuyệt đối tới file .exe
    TARGET_PATH = $$OUT_PWD/$$OUT_DIR/$${TARGET}.exe

    # 3. Lấy đường dẫn tới công cụ windeployqt
    WINDEPLOYQT_TOOL = $$[QT_INSTALL_BINS]/windeployqt.exe

    # 4. Chuẩn hóa đường dẫn sang dạng Windows (dấu gạch chéo ngược \)
    # Để tránh lỗi cú pháp trong CMD
    TARGET_PATH ~= s,/,\\,g
    PWD_WIN = $$PWD
    PWD_WIN ~= s,/,\\,g

    # 5. Cấu lệnh thực thi (QMAKE_POST_LINK)
    # --qmldir: Quét thư mục source code để tìm các thư viện QML cần thiết
    # --no-compiler-runtime: Không copy DLL của trình biên dịch (nếu muốn gọn),
    # nhưng với MinGW thì nên bỏ cờ này đi để nó copy full cho chắc.

    QMAKE_POST_LINK += $$WINDEPLOYQT_TOOL --qmldir $$PWD_WIN $$TARGET_PATH
}
