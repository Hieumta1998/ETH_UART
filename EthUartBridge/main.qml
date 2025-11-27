import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import com.mycompany.hardware 1.0

ApplicationWindow {
    id: window
    visible: true
    width: 1366
    height: 768
    title: "FPGA CONTROL STATION V1.1"

    // Màu nền tổng thể
    color: appTheme.background

    font.family: "Segoe UI"
    font.pixelSize: 13

    // ============================================================
    // 0. THEME MANAGER
    // ============================================================
    QtObject {
        id: appTheme
        property bool isDark: true

        // Dark Mode Colors
        readonly property color darkBg: "#1e1e1e"
        readonly property color darkSurface: "#252526"
        readonly property color darkText: "#ffffff"
        readonly property color darkSubText: "#cccccc"
        readonly property color darkBorder: "#444444"
        readonly property color darkInputBg: "#2d2d30"

        // Light Mode Colors
        readonly property color lightBg: "#f0f0f0"
        readonly property color lightSurface: "#ffffff"
        readonly property color lightText: "#000000"
        readonly property color lightSubText: "#333333"
        readonly property color lightBorder: "#bbbbbb"
        readonly property color lightInputBg: "#ffffff"

        // Active Colors
        property color background: isDark ? darkBg : lightBg
        property color surface: isDark ? darkSurface : lightSurface
        property color text: isDark ? darkText : lightText
        property color subText: isDark ? darkSubText : lightSubText
        property color border: isDark ? darkBorder : lightBorder
        property color inputBg: isDark ? darkInputBg : lightInputBg

        property color accent: "#007acc"
    }

    // ============================================================
    // NÚT CHUYỂN ĐỔI GIAO DIỆN (ĐÃ CHỈNH VỊ TRÍ CAO HƠN)
    // ============================================================
    Button {
        id: btnThemeToggle
        anchors.top: parent.top
        anchors.right: parent.right

        // [FIX] Đẩy nút lên cao hơn (cách mép trên 4px thay vì 10px)
        anchors.topMargin: 4
        anchors.rightMargin: 10

        z: 100

        width: 32
        height: 32

        padding: 0
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0

        text: appTheme.isDark ? "☀" : "☾"
        font.pixelSize: 18

        contentItem: Text {
            text: parent.text
            font: parent.font
            color: appTheme.text
            anchors.centerIn: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            renderType: Text.NativeRendering
        }

        background: Rectangle {
            color: appTheme.surface
            radius: 16
            border.color: appTheme.border
            border.width: 1
        }

        onClicked: {
            appTheme.isDark = !appTheme.isDark
        }
    }

    // ============================================================
    // BACKEND CONNECTION
    // ============================================================
    BridgeBackend {
        id: backend

        onLogMessage: (msg) => {
            logConsole.append("> " + msg)
            logConsole.cursorPosition = logConsole.length
        }
    }

    // ============================================================
    // 1. CUSTOM COMPONENTS
    // ============================================================

    // 1.1 Button
    component ProButton: Button {
        id: btn
        property color btnColor: "#3a3a3a"

        Layout.fillWidth: true
        Layout.preferredHeight: 32

        font.bold: true

        contentItem: Text {
            text: btn.text
            font: btn.font
            color: !btn.enabled ? appTheme.subText : "#ffffff"
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideNone
        }

        background: Rectangle {
            color: !btn.enabled ? (appTheme.isDark ? "#333" : "#ccc") :
                   (btn.down ? Qt.darker(btn.btnColor, 1.2) : btn.btnColor)
            border.color: btn.activeFocus ? appTheme.accent : (appTheme.isDark ? "#555" : "#999")
            border.width: 1
            radius: 4
        }
    }

    // 1.2 TextField
    component CompactTextField: TextField {
        id: tf
        selectByMouse: true

        color: appTheme.text
        selectionColor: appTheme.accent
        font.pixelSize: 13
        placeholderTextColor: appTheme.isDark ? "#aaaaaa" : "#666666"

        background: Rectangle {
            implicitHeight: 32
            color: appTheme.inputBg
            border.color: parent.activeFocus ? appTheme.accent : appTheme.border
            radius: 2
        }

        Layout.fillWidth: true
        Layout.minimumWidth: 60
    }

    // 1.3 ComboBox
    component CompactComboBox: ComboBox {
        id: control

        delegate: ItemDelegate {
            width: control.width
            contentItem: Text {
                text: modelData
                color: appTheme.text
                font: control.font
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
            background: Rectangle {
                color: parent.highlighted ? appTheme.accent : appTheme.surface
            }
            highlighted: control.highlightedIndex === index
        }

        contentItem: Text {
            leftPadding: 10
            rightPadding: control.indicator.width + control.spacing
            text: control.displayText
            font: control.font
            color: appTheme.text
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }

        background: Rectangle {
            implicitHeight: 32
            color: appTheme.inputBg
            border.color: control.activeFocus ? appTheme.accent : appTheme.border
            radius: 2
        }

        Layout.fillWidth: true
        Layout.minimumWidth: 80
    }

    // 1.4 SpinBox
    component CompactSpinBox: SpinBox {
        id: sb
        editable: true
        Layout.fillWidth: true
        Layout.minimumWidth: 80
        Layout.preferredHeight: 32

        contentItem: TextInput {
            text: sb.textFromValue(sb.value, sb.locale)
            font: sb.font
            color: appTheme.text
            selectionColor: appTheme.accent
            horizontalAlignment: Qt.AlignHCenter
            verticalAlignment: Qt.AlignVCenter
            readOnly: !sb.editable
            validator: sb.validator
        }

        down.indicator: Rectangle {
            x: 0
            height: parent.height
            width: 32
            color: sb.down.pressed ? (appTheme.isDark ? "#444" : "#ccc") : appTheme.surface
            border.color: appTheme.border
            radius: 2
            Text {
                text: "−"
                font.pixelSize: 18
                color: appTheme.text
                anchors.centerIn: parent
            }
        }

        up.indicator: Rectangle {
            x: parent.width - width
            height: parent.height
            width: 32
            color: sb.up.pressed ? (appTheme.isDark ? "#444" : "#ccc") : appTheme.surface
            border.color: appTheme.border
            radius: 2
            Text {
                text: "+"
                font.pixelSize: 18
                color: appTheme.text
                anchors.centerIn: parent
            }
        }

        background: Rectangle {
            color: appTheme.inputBg
            border.color: sb.activeFocus ? appTheme.accent : appTheme.border
            radius: 2
        }
    }

    // 1.5 Label
    component SectionLabel: Label {
        color: appTheme.subText
        font.pixelSize: 12
        font.bold: true
        Layout.topMargin: 5
    }

    // 1.6 Group Box
    component SectionGroup: ColumnLayout {
        id: sectionRoot
        property string title: "SECTION"
        property bool isExpanded: true
        default property alias content: innerContent.data

        spacing: 0
        Layout.fillWidth: true

        // Header
        Rectangle {
            Layout.fillWidth: true
            height: 36
            color: appTheme.isDark ? "#2d2d30" : "#e0e0e0"
            border.color: appTheme.border
            radius: 2

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10

                Label {
                    text: sectionRoot.title
                    color: appTheme.text
                    font.bold: true
                    Layout.fillWidth: true
                }

                Label {
                    text: sectionRoot.isExpanded ? "−" : "+"
                    color: appTheme.text
                    font.pixelSize: 18
                    font.bold: true
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: sectionRoot.isExpanded = !sectionRoot.isExpanded
            }
        }

        // Body
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: sectionRoot.isExpanded ? (innerContent.implicitHeight + 20) : 0
            visible: sectionRoot.isExpanded
            clip: true
            color: appTheme.background
            border.color: appTheme.border
            border.width: 1

            ColumnLayout {
                id: innerContent
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 10
                spacing: 10
            }

            Behavior on implicitHeight {
                NumberAnimation { duration: 200 }
            }
        }
    }

    // ============================================================
    // 2. MAIN LAYOUT
    // ============================================================

    SplitView {
        anchors.fill: parent
        orientation: Qt.Horizontal

        // --------------------------------------------------------
        // CỘT TRÁI: CONFIGURATION PANEL
        // --------------------------------------------------------
        Rectangle {
            id: leftPanel
            SplitView.preferredWidth: 460
            SplitView.minimumWidth: 400
            SplitView.maximumWidth: 600
            color: appTheme.background

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                // Tiêu đề Panel
                Rectangle {
                    Layout.fillWidth: true
                    height: 50
                    color: appTheme.background
                    Label {
                        text: "CONFIGURATION"
                        anchors.centerIn: parent
                        font.pointSize: 14
                        font.bold: true
                        color: appTheme.text
                    }
                }

                // Vùng cuộn Settings
                ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    ScrollBar.vertical.policy: ScrollBar.AsNeeded

                    contentWidth: availableWidth

                    ColumnLayout {
                        anchors.fill: parent

                        // Tăng margin phải để tránh dính thanh cuộn
                        anchors.leftMargin: 15
                        anchors.topMargin: 15
                        anchors.bottomMargin: 15
                        anchors.rightMargin: 25

                        spacing: 15

                        // --- 1. NETWORK ---
                        SectionGroup {
                            title: "1. Network Interface"

                            SectionLabel { text: "Select Adapter" }

                            CompactComboBox {
                                id: cbAdapter
                                model: backend.networkList
                                Component.onCompleted: currentIndex = 0
                            }

                            SectionLabel { text: "My PC MAC (Source)" }
                            CompactTextField {
                                text: backend.getMacAddress(cbAdapter.currentIndex)
                                readOnly: true
                                color: "#81c784"
                                font.bold: true
                            }

                            GridLayout {
                                columns: 2
                                Layout.fillWidth: true
                                columnSpacing: 10

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    SectionLabel { text: "Target IP (FPGA)" }
                                    CompactTextField {
                                        id: txtIp
                                        text: "192.168.1.10"
                                        color: appTheme.isDark ? "#fff176" : "#e6b800"
                                        font.bold: true
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    SectionLabel { text: "Target MAC (FPGA)" }
                                    CompactTextField {
                                        id: txtTargetMac
                                        text: "D0-D0-D0-D0-D0-D0"
                                        font.bold: true
                                    }
                                }
                            }

                            ProButton {
                                text: "FIX ARP ERROR (ADMIN)"
                                btnColor: "#c62828"
                                onClicked: backend.addStaticArp(cbAdapter.currentIndex, txtIp.text, txtTargetMac.text)
                            }
                        }

                        // --- 2. UART CONFIG ---
                        SectionGroup {
                            title: "2. UART Config (UDP -> FPGA)"

                            GridLayout {
                                columns: 2
                                Layout.fillWidth: true
                                columnSpacing: 10

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    SectionLabel { text: "Baudrate" }
                                    CompactComboBox {
                                        id: cbBaud
                                        model: ["9600","19200","38400","57600","115200","921600"]
                                        currentIndex: 4
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    SectionLabel { text: "Config Port" }
                                    CompactTextField {
                                        id: txtCfgPort
                                        text: "204"
                                    }
                                }
                            }

                            GridLayout {
                                columns: 3
                                Layout.fillWidth: true
                                columnSpacing: 5

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    SectionLabel{ text:"Data Bits" }
                                    CompactComboBox {
                                        id: cbData
                                        model: ["7","8","9"]
                                        currentIndex: 1
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    SectionLabel{ text:"Parity" }
                                    CompactComboBox {
                                        id: cbParity
                                        model: ["None","Odd","Even"]
                                        currentIndex: 0
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    SectionLabel{ text:"Stop Bits" }
                                    CompactComboBox {
                                        id: cbStop
                                        model: ["1","1.5","2"]
                                        currentIndex: 0
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 5

                                ProButton {
                                    text: "SET CONFIG"
                                    btnColor: "#007acc"
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 2
                                    onClicked: backend.sendUartConfig(cbAdapter.currentIndex, txtIp.text, parseInt(txtCfgPort.text), parseInt(cbBaud.currentText), parseInt(cbData.currentText), cbParity.currentIndex)
                                }

                                ProButton {
                                    text: "GET"
                                    btnColor: "#555"
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    onClicked: backend.sendGetConfig(cbAdapter.currentIndex, txtIp.text, parseInt(txtCfgPort.text))
                                }

                                ProButton {
                                    text: "RESET"
                                    btnColor: "#e65100"
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    onClicked: {
                                        backend.sendResetConfig(cbAdapter.currentIndex, txtIp.text, parseInt(txtCfgPort.text))
                                        cbBaud.currentIndex = 4; txtCfgPort.text = "204"; cbData.currentIndex = 1; cbParity.currentIndex = 0; cbStop.currentIndex = 0
                                    }
                                }
                            }
                        }

                        // --- 3. RECEIVER (FPGA -> UDP) ---
                                                SectionGroup {
                                                    title: "3. Receiver (FPGA -> UDP)"
                                                    isExpanded: true

                                                    // 1. BO LOC MAC NGUON
                                                    SectionLabel { text: "Filter Source MAC" }
                                                    CompactTextField {
                                                        id: txtRxFilterMac
                                                        text: "D0-D0-D0-D0-D0-D0"
                                                        placeholderText: "D0-D0-D0-D0-D0-D0 (Leave empty for all)"
                                                    }

                                                    // 2. [DA KHOI PHUC] MY PC MAC
                                                    // Hien thi MAC cua may tinh de biet ma cau hinh cho FPGA gui toi
                                                    SectionLabel { text: "My PC MAC (Receiver)" }
                                                    RowLayout {
                                                        Layout.fillWidth: true
                                                        spacing: 5

                                                        CompactTextField {
                                                            id: txtMyMacDisplay
                                                            readOnly: true
                                                            placeholderText: "Click Get..."
                                                            color: "#007acc" // Mau xanh noi bat
                                                            Layout.fillWidth: true
                                                        }

                                                        ProButton {
                                                            text: "Get My MAC"
                                                            Layout.preferredWidth: 100
                                                            Layout.fillWidth: false
                                                            btnColor: "#555"
                                                            onClicked: txtMyMacDisplay.text = backend.getMacAddress(cbAdapter.currentIndex)
                                                        }
                                                    }

                                                    // 3. AUTO SAVE LOG (GHI FILE)
                                                    Rectangle { Layout.fillWidth: true; height: 1; color: appTheme.border; Layout.margins: 5 }

                                                    RowLayout {
                                                        Layout.fillWidth: true
                                                        CheckBox {
                                                            id: chkAutoSave
                                                            text: "Auto Save to File"
                                                            checked: false
                                                            contentItem: Text {
                                                                text: parent.text
                                                                color: appTheme.text
                                                                font: parent.font
                                                                verticalAlignment: Text.AlignVCenter
                                                                leftPadding: parent.indicator.width + parent.spacing
                                                            }
                                                        }
                                                    }

                                                    RowLayout {
                                                        visible: chkAutoSave.checked
                                                        Layout.fillWidth: true
                                                        spacing: 5

                                                        CompactTextField {
                                                            id: txtSavePath
                                                            text: folderDialog.currentFolder
                                                            placeholderText: "Default: App Folder"
                                                            readOnly: true
                                                            Layout.fillWidth: true
                                                        }

                                                        ProButton {
                                                                                            text: "..."
                                                                                            Layout.preferredWidth: 30
                                                                                            Layout.fillWidth: false
                                                                                            btnColor: "#555"

                                                                                            // [FIX] Xóa bỏ lề mặc định để không bị đẩy lệch
                                                                                            padding: 0
                                                                                            topPadding: 0
                                                                                            bottomPadding: 0
                                                                                            leftPadding: 0
                                                                                            rightPadding: 0

                                                                                            contentItem: Text {
                                                                                                text: parent.text
                                                                                                font: parent.font
                                                                                                color: "#ffffff"

                                                                                                // [FIX] Neo chặt chữ vào chính giữa tâm nút
                                                                                                anchors.centerIn: parent

                                                                                                horizontalAlignment: Text.AlignHCenter
                                                                                                verticalAlignment: Text.AlignVCenter
                                                                                                renderType: Text.NativeRendering // Giúp chữ nét hơn
                                                                                            }

                                                                                            onClicked: folderDialog.open()
                                                                                        }
                                                    }

                                                    // 4. CAU HINH OFFSET & PORT
                                                                                GridLayout {
                                                                                    columns: 2
                                                                                    Layout.fillWidth: true
                                                                                    columnSpacing: 10
                                                                                    rowSpacing: 2 // Khoảng cách giữa dòng Tiêu đề và dòng Input

                                                                                    // --- DÒNG 1: TIÊU ĐỀ (LABEL) ---
                                                                                    // Đặt cả 2 tiêu đề lên cùng một hàng để đảm bảo ngang nhau
                                                                                    SectionLabel {
                                                                                        text: "Frame Offset"
                                                                                        Layout.alignment: Qt.AlignBottom // Căn đáy chữ
                                                                                    }

                                                                                    SectionLabel {
                                                                                        text: "Listen Port"
                                                                                        Layout.alignment: Qt.AlignBottom
                                                                                    }

                                                                                    // --- DÒNG 2: INPUT (SPINBOX & TEXTFIELD) ---
                                                                                    // Các ô nhập liệu nằm ở hàng dưới, tự động thẳng hàng
                                                                                    CompactSpinBox {
                                                                                        id: spinOffset
                                                                                        from: 0
                                                                                        to: 100
                                                                                        value: 0
                                                                                        Layout.fillWidth: true
                                                                                    }

                                                                                    RowLayout {
                                                                                        Layout.fillWidth: true
                                                                                        CompactTextField {
                                                                                            id: txtRxPort
                                                                                            text: "65535"
                                                                                            Layout.fillWidth: true
                                                                                            enabled: !chkAnyPort.checked
                                                                                            color: enabled ? appTheme.text : appTheme.subText
                                                                                        }
                                                                                        CheckBox {
                                                                                            id: chkAnyPort
                                                                                            text: "Any"
                                                                                            contentItem: Text {
                                                                                                text: parent.text
                                                                                                color: appTheme.text
                                                                                                font: parent.font
                                                                                                verticalAlignment: Text.AlignVCenter
                                                                                                leftPadding: parent.indicator.width + parent.spacing
                                                                                            }
                                                                                        }
                                                                                    }
                                                                                }
                                                    // NUT START/STOP
                                                    ProButton {
                                                        text: backend.isReceiving ? "STOP LISTENING" : "START LISTENING"
                                                        btnColor: backend.isReceiving ? "#c62828" : "#2e7d32"
                                                        onClicked: {
                                                            if(backend.isReceiving) {
                                                                backend.stopReceiver();
                                                            } else {
                                                                var portToListen = chkAnyPort.checked ? 0 : parseInt(txtRxPort.text);
                                                                backend.startReceiver(
                                                                    cbAdapter.currentIndex,
                                                                    portToListen,
                                                                    txtRxFilterMac.text,
                                                                    spinOffset.value,
                                                                    chkAutoSave.checked,
                                                                    txtSavePath.text
                                                                )
                                                            }
                                                        }
                                                    }
                                                }
                        // --- 4. TRAFFIC GENERATOR ---
                        SectionGroup {
                            title: "4. Traffic Generator"
                            isExpanded: false

                            RowLayout {
                                spacing: 5
                                CompactTextField {
                                    id: txtFileDisplay
                                    text: fileDialog.currentFile
                                    placeholderText: "Select File..."
                                    readOnly: true
                                }

                                ProButton {
                                    text: "..."
                                    Layout.preferredWidth: 40
                                    Layout.fillWidth: false
                                    btnColor: "#555"

                                    // Fix padding va neo tam (Center Anchor)
                                    padding: 0
                                    contentItem: Text {
                                        text: parent.text
                                        font: parent.font
                                        color: "#ffffff"
                                        anchors.centerIn: parent // Quan trong nhat
                                        renderType: Text.NativeRendering
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }

                                    onClicked: fileDialog.open()
                                }
                            }

                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                RadioButton {
                                    id: radModeFile
                                    text: "File"
                                    checked: true
                                    contentItem: Text {
                                        text: parent.text
                                        color: appTheme.text
                                        leftPadding: 25
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }

                                RadioButton {
                                    id: radModeBurst
                                    text: "Burst"
                                    contentItem: Text {
                                        text: parent.text
                                        color: appTheme.text
                                        leftPadding: 25
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                            }

                            GridLayout {
                                columns: 2
                                Layout.fillWidth: true
                                columnSpacing: 10
                                rowSpacing: 10

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    SectionLabel{ text:"Size" }
                                    CompactSpinBox{ id: spinSize; from: 1; to: 1500; value: 64 }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    SectionLabel{ text:"Delay (ms)" }
                                    CompactSpinBox{ id: spinDelay; from: 0; to: 5000; value: 10 }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    SectionLabel{ text:"Count" }
                                    CompactSpinBox{ id: spinCount; from: 1; to: 1000000; value: 100; enabled: radModeBurst.checked }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    SectionLabel{ text:"Port" }
                                    CompactTextField{ id: txtDataPort; text: "221" }
                                }
                            }

                            ProgressBar {
                                Layout.fillWidth: true
                                value: backend.uploadProgress
                                from: 0
                                to: 1
                            }

                            GridLayout {
                                columns: 2
                                Layout.fillWidth: true
                                columnSpacing: 10

                                ProButton {
                                    text: "START"
                                    btnColor: "#2e7d32"
                                    enabled: fileDialog.currentFile != "" && !backend.isSending
                                    onClicked: backend.startTraffic(cbAdapter.currentIndex, txtIp.text, parseInt(txtDataPort.text), fileDialog.currentFile, radModeBurst.checked?1:0, spinSize.value, spinCount.value, spinDelay.value)
                                }

                                ProButton {
                                    text: "STOP"
                                    btnColor: "#c62828"
                                    enabled: backend.isSending
                                    onClicked: backend.stopTraffic()
                                }
                            }
                        }

                        // --- 5. DIAGNOSTICS ---
                        SectionGroup {
                            title: "5. Diagnostics (Test)"
                            isExpanded: false

                            SectionLabel { text: "Loopback Message" }

                            RowLayout {
                                CompactTextField {
                                    id: txtLoopbackMsg
                                    text: "TEST_LOOP_123"
                                }

                                ProButton {
                                    text: "Send"
                                    Layout.preferredWidth: 80
                                    Layout.fillWidth: false
                                    btnColor: "#7b1fa2"
                                    onClicked: backend.runLoopbackTest(cbAdapter.currentIndex, parseInt(txtRxPort.text), txtLoopbackMsg.text)
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 1
                                color: appTheme.border
                                Layout.margins: 4
                            }

                            SectionLabel { text: "Simulation Speed (ms)" }

                            RowLayout {
                                CompactSpinBox {
                                    id: spinSimSpeed
                                    from: 10
                                    to: 1000
                                    value: 100
                                }

                                ProButton {
                                    text: backend.isSimulating ? "Stop Sim" : "Simulate"
                                    Layout.preferredWidth: 100
                                    Layout.fillWidth: false
                                    btnColor: backend.isSimulating ? "#c62828" : "#00796b"
                                    onClicked: {
                                        if(backend.isSimulating)
                                            backend.stopSimulation();
                                        else
                                            backend.startSimulation(spinSimSpeed.value)
                                    }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true; height: 50 }
                    }
                }
            }
        }

        // --------------------------------------------------------
        // CỘT PHẢI: MONITOR & LOG PANEL
        // --------------------------------------------------------
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: appTheme.background

            ColumnLayout {
                anchors.fill: parent

                // [FIX] Tăng Top Margin để tránh đè lên nút Theme Toggle
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                anchors.bottomMargin: 10
                anchors.topMargin: 20

                spacing: 5

                Label {
                    text: "MONITOR DATA"
                    font.bold: true
                    color: appTheme.text
                    font.pixelSize: 12
                }

                // --- MÀN HÌNH MONITOR ---
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: appTheme.isDark ? "black" : "#ffffff"
                    border.color: appTheme.border

                    ScrollView {
                        id: scrollMonitor
                        anchors.fill: parent

                        // THANH CUỘN TÙY CHỈNH
                        ScrollBar.vertical: ScrollBar {
                            parent: scrollMonitor.parent
                            anchors.top: scrollMonitor.top
                            anchors.right: scrollMonitor.right
                            anchors.bottom: scrollMonitor.bottom
                            width: 12
                            policy: ScrollBar.AlwaysOn

                            contentItem: Rectangle {
                                implicitWidth: 12
                                implicitHeight: 100
                                radius: 6
                                color: parent.pressed ? appTheme.subText : appTheme.border
                            }

                            background: Rectangle {
                                color: "transparent"
                                width: 12
                            }
                        }

                        TextArea {
                            id: monitorView
                            text: backend.receivedData
                            // Chữ xanh lá trong nền tối, chữ đen trong nền sáng
                            color: appTheme.isDark ? "#00ff00" : "#000000"
                            font.family: "Consolas"
                            font.pixelSize: 13
                            readOnly: true
                            background: null
                            wrapMode: Text.WrapAnywhere
                            selectByMouse: true

                            onTextChanged: {
                                if(chkAutoScroll.checked) {
                                    cursorPosition = length
                                }
                            }
                        }
                    }
                }

                // --- TOOLBAR ---
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 50
                    color: appTheme.surface
                    border.color: appTheme.border
                    radius: 2

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 15
                        anchors.rightMargin: 15
                        spacing: 15

                        Label { text: "View Mode:"; color: appTheme.subText }

                        RowLayout {
                            spacing: 5

                            RadioButton {
                                text: "ASCII"
                                checked: true
                                onCheckedChanged: if(checked) backend.setDisplayMode(0)
                                contentItem: Text {
                                    text: parent.text
                                    color: appTheme.text
                                    leftPadding: 25
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }

                            RadioButton {
                                text: "HEX"
                                onCheckedChanged: if(checked) backend.setDisplayMode(1)
                                contentItem: Text {
                                    text: parent.text
                                    color: appTheme.text
                                    leftPadding: 25
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }

                            RadioButton {
                                text: "BIN"
                                onCheckedChanged: if(checked) backend.setDisplayMode(2)
                                contentItem: Text {
                                    text: parent.text
                                    color: appTheme.text
                                    leftPadding: 25
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }
                        }

                        CheckBox {
                            id: chkAutoScroll
                            text: "Auto Scroll"
                            checked: true
                            contentItem: Text {
                                text: parent.text
                                color: appTheme.subText
                                leftPadding: 25
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        Item { Layout.fillWidth: true }

                        ProButton {
                            text: "Clear"
                            Layout.preferredWidth: 100
                            Layout.fillWidth: false
                            btnColor: "#444"
                            onClicked: backend.clearLog()
                        }

                        ProButton {
                            text: "Save Log"
                            Layout.preferredWidth: 120
                            Layout.fillWidth: false
                            btnColor: "#007acc"
                            onClicked: saveDialog.open()
                        }
                    }
                }

                Label { text: "SYSTEM LOG"; font.bold: true; color: appTheme.text; font.pixelSize: 12 }

                // --- SYSTEM LOG ---
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 120
                    color: appTheme.surface
                    border.color: appTheme.border

                    ScrollView {
                        anchors.fill: parent
                        TextArea {
                            id: logConsole
                            color: appTheme.subText
                            font.family: "Consolas"
                            font.pixelSize: 11
                            readOnly: true
                            background: null
                            selectByMouse: true
                            wrapMode: Text.Wrap
                        }
                    }
                }
            }
        }
    }

    // ============================================================
    // DIALOGS
    // ============================================================

    FileDialog {
        id: fileDialog
        title: "Select File"
        fileMode: FileDialog.OpenFile
    }

    FileDialog {
        id: saveDialog
        title: "Save Log"
        fileMode: FileDialog.SaveFile
        onAccepted: backend.saveLog(currentFile)
    }

    // Dialog chọn thư mục lưu AutoSave
        FolderDialog {
            id: folderDialog
            title: "Select Folder to Save Logs"
        }
}
