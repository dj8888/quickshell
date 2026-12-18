import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import qs.config
import qs.components
import qs.services

Item {
    id: root
    property string detail: "wifi"
    property var wifiDevice: NetworkService.wifiDevice
    property var selectedNetwork: null
    property string password: ""
    property string errorText: ""
    readonly property var wifiNetworks: wifiDevice ? wifiDevice.networks.values : []
    readonly property var wifiConnection: wifiNetworks.filter(network => network.connected)[0] || null
    readonly property var knownWifi: wifiNetworks.filter(network => network.known || network.connected).sort((a, b) => Number(b.connected) - Number(a.connected))
    readonly property var newWifi: wifiNetworks.filter(network => !network.known && !network.connected).sort((a, b) => b.signalStrength - a.signalStrength)
    readonly property bool stackWifiLists: knownWifi.length > 0 && knownWifi.length <= 2 && newWifi.length > 0
    readonly property bool splitWifiLists: knownWifi.length > 2 && newWifi.length > 0
    readonly property var singleWifiList: newWifi.length > 0 ? newWifi : knownWifi
    readonly property var knownBluetooth: BluetoothService.knownDevices()
    readonly property var discoveredBluetooth: BluetoothService.discoveredDevices()
    readonly property bool stackBluetoothLists: knownBluetooth.length > 0 && knownBluetooth.length <= 2 && discoveredBluetooth.length > 0
    readonly property bool splitBluetoothLists: knownBluetooth.length > 2 && discoveredBluetooth.length > 0
    readonly property var singleBluetoothList: discoveredBluetooth.length > 0 ? discoveredBluetooth : knownBluetooth
    readonly property bool internetConnected: NetworkService.activeDevice !== null
    readonly property bool internetViaWifi: internetConnected && NetworkService.kind === "wifi" && wifiConnection !== null
    readonly property string internetTitle: {
        if (NetworkService.kind === "wifi" && wifiConnection) return "Connected to Wi-Fi";
        if (NetworkService.kind === "usb") return "Connected via USB tethering";
        if (NetworkService.kind === "wired") return "Connected via Ethernet";
        return "No internet connection";
    }
    readonly property string internetDetails: {
        if (NetworkService.kind === "wifi" && wifiConnection)
            return Math.round(wifiConnection.signalStrength * 100) + "% signal · " + NetworkService.interfaceName;
        if (NetworkService.activeDevice)
            return NetworkService.interfaceName;
        return NetworkService.wifiEnabled ? "Choose a nearby Wi-Fi network" : "Wi-Fi is off";
    }

    Component.onCompleted: refreshWifiScan()
    onDetailChanged: {
        if (detail === "wifi") refreshWifiScan();
        else BluetoothService.startDiscovery();
    }

    Timer {
        id: scanRestart
        interval: 180
        onTriggered: if (root.wifiDevice) root.wifiDevice.scannerEnabled = true
    }

    Connections {
        target: root.selectedNetwork
        function onConnectionFailed(reason) { root.errorText = "Connection failed: " + String(reason); }
        function onConnectedChanged() {
            if (root.selectedNetwork && root.selectedNetwork.connected)
                root.cancelPassword();
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 15

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 54
            radius: 14
            color: "transparent"
            border.width: 0
            Row {
                id: segmentRow
                anchors.fill: parent
                anchors.margins: 4
                spacing: 4
                Repeater {
                    model: [
                        { label: "Internet", value: "wifi", icon: "󰤨" },
                        { label: "Bluetooth", value: "bluetooth", icon: "󰂯" }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool active: root.detail === modelData.value
                        width: (segmentRow.width - segmentRow.spacing) / 2
                        height: segmentRow.height
                        radius: 11
                        color: "transparent"
                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 9
                            Text {
                                text: modelData.icon
                                color: parent.parent.active ? Theme.text : Theme.neutralTextSecondary
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 16
                            }
                            Text {
                                text: modelData.label
                                color: parent.parent.active ? Theme.textBright : Theme.neutralTextSecondary
                                font.family: Theme.uiFontFamily
                                font.pixelSize: 15
                                font.weight: parent.parent.active ? Font.DemiBold : Font.Medium
                            }
                        }
                        MouseArea {
                            id: segmentMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.detail = modelData.value
                        }
                        Rectangle {
                            enabled: false
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            height: Theme.underlineHeight
                            radius: height / 2
                            color: active ? Theme.underline : Theme.textSecondary
                            opacity: active ? 1 : segmentMouse.containsMouse ? 0.55 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.fastDuration; easing.type: Easing.OutCubic } }
                        }
                    }
                }
            }
        }

        Rectangle {
            visible: root.detail === "wifi"
            Layout.fillWidth: true
            Layout.preferredHeight: 68
            radius: 15
            color: Theme.connectivitySurface
            border.width: 1
            border.color: Theme.connectivityBorder
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 15
                anchors.rightMargin: 12
                spacing: 12
                Text {
                    text: NetworkService.icon || "󰤭"
                    color: root.internetConnected ? Theme.green : NetworkService.kind === "disconnected" ? Theme.red : Theme.neutralTextSecondary
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 23
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    Text {
                        text: root.internetTitle
                        color: root.internetConnected ? Theme.green : Theme.textBright
                        font.family: Theme.uiFontFamily
                        font.pixelSize: Theme.overlayTextSize + 2
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: root.internetDetails
                        color: Theme.neutralTextSecondary
                        font.family: Theme.uiFontFamily
                        font.pixelSize: Theme.overlayMutedSize + 1
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
                OverlayButton {
                    label: Networking.wifiEnabled ? "On" : "Off"
                    selected: NetworkService.wifiEnabled
                    fontFamily: Theme.uiFontFamily
                    selectedBackground: Theme.connectivitySelected
                    hoverBackground: Theme.connectivityHover
                    outlineColor: Theme.connectivityBorder
                    controlWidth: 58
                    onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                }
                OverlayButton {
                    label: "↻"
                    enabled: NetworkService.wifiEnabled
                    fontFamily: Theme.uiFontFamily
                    controlWidth: 40
                    labelSize: 17
                    onClicked: {
                        root.refreshWifiScan();
                    }
                }
                Rectangle {
                    visible: !!root.wifiConnection
                    implicitWidth: disconnectLabel.implicitWidth + 28
                    implicitHeight: 38
                    radius: 11
                    color: disconnectMouse.containsMouse ? Theme.connectivitySelected : "transparent"
                    border.width: 1
                    border.color: Theme.connectivityBorder
                    Text {
                        id: disconnectLabel
                        anchors.centerIn: parent
                        text: "Disconnect"
                        color: Theme.red
                        font.family: Theme.uiFontFamily
                        font.pixelSize: Theme.overlayTextSize
                        font.weight: Font.DemiBold
                    }
                    MouseArea {
                        id: disconnectMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: if (root.wifiConnection) root.wifiConnection.disconnect()
                    }
                }
            }
        }

        Rectangle {
            visible: root.detail === "bluetooth"
            Layout.fillWidth: true
            Layout.preferredHeight: 68
            Layout.minimumHeight: 68
            Layout.maximumHeight: 68
            radius: 15
            color: Theme.connectivitySurface
            border.width: 1
            border.color: Theme.connectivityBorder
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 15
                anchors.rightMargin: 12
                spacing: 12
                Text {
                    text: "󰂯"
                    color: Theme.neutralTextSecondary
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 23
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    Text {
                        text: BluetoothService.enabled ? "Bluetooth on" : "Bluetooth off"
                        color: Theme.textBright
                        font.family: Theme.uiFontFamily
                        font.pixelSize: Theme.overlayTextSize + 1
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: root.knownBluetooth.length + " paired · " + root.discoveredBluetooth.length + " nearby"
                        color: Theme.neutralTextSecondary
                        font.family: Theme.uiFontFamily
                        font.pixelSize: Theme.overlayMutedSize + 1
                    }
                }
                OverlayButton {
                    label: BluetoothService.enabled ? "On" : "Off"
                    selected: BluetoothService.enabled
                    fontFamily: Theme.uiFontFamily
                    selectedBackground: Theme.connectivitySelected
                    hoverBackground: Theme.connectivityHover
                    outlineColor: Theme.connectivityBorder
                    controlWidth: 58
                    onClicked: BluetoothService.toggleEnabled()
                }
                OverlayButton {
                    label: "↻"
                    enabled: BluetoothService.enabled
                    fontFamily: Theme.uiFontFamily
                    labelSize: 17
                    selectedBackground: Theme.connectivitySelected
                    hoverBackground: Theme.connectivityHover
                    outlineColor: Theme.connectivityBorder
                    controlWidth: 40
                    onClicked: BluetoothService.startDiscovery()
                }
            }
        }

        RowLayout {
            visible: root.detail === "wifi" && root.splitWifiLists
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 18
            DeviceList {
                Layout.fillWidth: true
                Layout.fillHeight: true
                heading: "SAVED NETWORKS"
                count: root.knownWifi.length
                kind: "wifi"
                devices: root.knownWifi
                onActivated: item => root.connectWifi(item)
            }
            DeviceList {
                Layout.fillWidth: true
                Layout.fillHeight: true
                heading: "NEARBY"
                count: root.newWifi.length
                kind: "wifi"
                devices: root.newWifi
                onActivated: item => root.connectWifi(item)
            }
        }

        ColumnLayout {
            visible: root.detail === "wifi" && root.stackWifiLists
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10
            DeviceList {
                Layout.fillWidth: true
                Layout.preferredHeight: 40 + root.knownWifi.length * 64
                heading: "SAVED NETWORKS"
                count: root.knownWifi.length
                kind: "wifi"
                devices: root.knownWifi
                onActivated: item => root.connectWifi(item)
            }
            DeviceList {
                Layout.fillWidth: true
                Layout.fillHeight: true
                heading: "NEARBY NETWORKS"
                count: root.newWifi.length
                kind: "wifi"
                devices: root.newWifi
                onActivated: item => root.connectWifi(item)
            }
        }

        RowLayout {
            visible: root.detail === "bluetooth" && root.splitBluetoothLists
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 18
            DeviceList {
                Layout.fillWidth: true
                Layout.fillHeight: true
                heading: "PAIRED DEVICES"
                count: root.knownBluetooth.length
                kind: "bluetooth"
                devices: root.knownBluetooth
                onActivated: item => root.activateBluetooth(item)
            }
            DeviceList {
                Layout.fillWidth: true
                Layout.fillHeight: true
                heading: "NEARBY"
                count: root.discoveredBluetooth.length
                kind: "bluetooth"
                devices: root.discoveredBluetooth
                onActivated: item => root.activateBluetooth(item)
            }
        }

        ColumnLayout {
            visible: root.detail === "bluetooth" && root.stackBluetoothLists
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10
            DeviceList {
                Layout.fillWidth: true
                Layout.preferredHeight: 40 + root.knownBluetooth.length * 64
                heading: "PAIRED DEVICES"
                count: root.knownBluetooth.length
                kind: "bluetooth"
                devices: root.knownBluetooth
                onActivated: item => root.activateBluetooth(item)
            }
            DeviceList {
                Layout.fillWidth: true
                Layout.fillHeight: true
                heading: "NEARBY DEVICES"
                count: root.discoveredBluetooth.length
                kind: "bluetooth"
                devices: root.discoveredBluetooth
                onActivated: item => root.activateBluetooth(item)
            }
        }

        DeviceList {
            visible: root.detail === "wifi" && !root.splitWifiLists && !root.stackWifiLists
            Layout.fillWidth: true
            Layout.fillHeight: true
            heading: root.newWifi.length > 0 ? "NEARBY NETWORKS" : "SAVED NETWORKS"
            count: root.singleWifiList.length
            kind: "wifi"
            devices: root.singleWifiList
            emptyTitle: "No networks found"
            emptySubtitle: NetworkService.wifiEnabled ? "Searching for nearby networks…" : "Turn Wi-Fi on to find networks"
            onActivated: item => root.connectWifi(item)
        }

        DeviceList {
            visible: root.detail === "bluetooth" && !root.splitBluetoothLists && !root.stackBluetoothLists
            Layout.fillWidth: true
            Layout.fillHeight: true
            heading: root.discoveredBluetooth.length > 0 ? "NEARBY DEVICES" : "PAIRED DEVICES"
            count: root.singleBluetoothList.length
            kind: "bluetooth"
            devices: root.singleBluetoothList
            emptyTitle: "No devices found"
            emptySubtitle: BluetoothService.enabled ? "Searching for nearby devices…" : "Turn Bluetooth on to find devices"
            onActivated: item => root.activateBluetooth(item)
        }

        Rectangle {
            visible: root.detail === "wifi" && root.selectedNetwork !== null
            Layout.fillWidth: true
            Layout.preferredHeight: 92
            radius: 14
            color: Theme.connectivitySurface
            border.width: 1
            border.color: Theme.connectivityBorder
            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 12
                ColumnLayout {
                    Layout.preferredWidth: 155
                    spacing: 4
                    Text {
                        text: "Join network"
                        color: Theme.textBright
                        font.family: Theme.uiFontFamily
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.selectedNetwork ? root.selectedNetwork.name : ""
                        color: Theme.neutralTextSecondary
                        font.family: Theme.uiFontFamily
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 42
                    radius: 10
                    color: Theme.black
                    border.width: psk.activeFocus ? 1 : 0
                    border.color: Theme.neutralTextSecondary
                    TextInput {
                        id: psk
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        color: Theme.textBright
                        font.family: Theme.uiFontFamily
                        font.pixelSize: 14
                        selectByMouse: true
                        onTextChanged: root.password = text
                        Keys.onReturnPressed: root.submitPassword()
                    }
                    Text {
                        anchors.fill: psk
                        verticalAlignment: Text.AlignVCenter
                        text: "Password"
                        color: Theme.neutralTextSecondary
                        font.family: Theme.uiFontFamily
                        font.pixelSize: 14
                        visible: psk.text.length === 0
                        enabled: false
                    }
                }
                OverlayButton {
                    label: root.selectedNetwork && root.selectedNetwork.stateChanging ? "Connecting…" : "Connect"
                    selected: true
                    fontFamily: Theme.uiFontFamily
                    controlWidth: 92
                    controlHeight: 42
                    enabled: root.password.length > 0
                    onClicked: root.submitPassword()
                }
                OverlayButton {
                    label: "Cancel"
                    fontFamily: Theme.uiFontFamily
                    controlWidth: 72
                    controlHeight: 42
                    onClicked: root.cancelPassword()
                }
            }
        }

        Text {
            visible: root.errorText.length > 0 || BluetoothService.discoveryError.length > 0
            text: root.errorText || BluetoothService.discoveryError
            color: Theme.red
            font.family: Theme.uiFontFamily
            font.pixelSize: Theme.overlayMutedSize
        }
    }

    function connectWifi(network) {
        root.errorText = "";
        if (network.connected) return;
        if (network.known) {
            network.connect();
            return;
        }
        const security = network.security;
        if (security === WifiSecurityType.Open || security === WifiSecurityType.Owe) {
            network.connect();
        } else if ([WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(security)) {
            root.selectedNetwork = network;
            root.password = "";
            root.errorText = "";
            psk.text = "";
            psk.forceActiveFocus();
        } else {
            root.errorText = "This network uses enterprise or legacy security and needs a saved profile.";
        }
    }
    function refreshWifiScan() {
        if (!root.wifiDevice || !NetworkService.wifiEnabled) return;
        root.wifiDevice.scannerEnabled = false;
        scanRestart.restart();
    }
    function submitPassword() {
        if (!root.selectedNetwork || root.password.length === 0) return;
        root.errorText = "";
        root.selectedNetwork.connectWithPsk(root.password);
    }
    function cancelPassword() {
        root.selectedNetwork = null;
        root.password = "";
        psk.text = "";
    }
    function activateBluetooth(device) {
        if (device.connected) device.disconnect();
        else if (device.paired || device.bonded) device.connect();
        else device.pair();
    }
}
