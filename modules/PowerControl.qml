import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: root

    property Item anchorItem: null
    property int topOffset: 32
    property bool isOpen: false
    property int animationDuration: 220

    readonly property bool showingPopup: root.isOpen || revealProgress > 0.01
    property real revealProgress: root.isOpen ? 1.0 : 0.0

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.keyboardFocus: root.isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: root.showingPopup

    Behavior on revealProgress {
        NumberAnimation {
            duration: animationDuration
            easing.type: Easing.OutCubic
        }
    }

    onIsOpenChanged: {
        if (root.isOpen) {
            card.forceActiveFocus();
        } else {
            card.focus = false;
        }
    }

    onVisibleChanged: {
        if (root.visible && root.isOpen) {
            card.forceActiveFocus();
        }
    }

    Process {
        id: actionProc
        running: false
    }

    function runAction(actionId) {
        if (actionProc.running) return;

        root.isOpen = false;

        if (actionId === "shutdown") {
            actionProc.command = ["systemctl", "poweroff"];
        } else if (actionId === "reboot") {
            actionProc.command = ["systemctl", "reboot"];
        } else if (actionId === "suspend") {
            actionProc.command = ["systemctl", "reboot"];
        } else if (actionId === "logoff") {
            actionProc.command = ["niri", "msg", "action", "quit", "--skip-confirmation"];
        } else {
            return;
        }

        actionProc.running = true;
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.isOpen
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: root.isOpen = false;
    }

    Rectangle {
        id: card

        anchors.top: parent.top
        anchors.topMargin: root.topOffset
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: 0

        width: 240
        implicitHeight: col.implicitHeight + 20
        height: implicitHeight
        radius: 8
        color: "#000000"
        border.width: 1
        border.color: "#22ffffff"

        opacity: root.revealProgress
        focus: root.isOpen

        transform: Translate {
            y: (1.0 - root.revealProgress) * -8
        }

        Keys.onEscapePressed: event => {
            if (root.isOpen) {
                root.isOpen = false;
                event.accepted = true;
            }
        }

        MouseArea {
            anchors.fill: parent
            z: 0
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: mouse => {
                mouse.accepted = true;
                card.forceActiveFocus();
            }
        }

        ColumnLayout {
            id: col

            z: 1
            anchors.fill: parent
            anchors.margins: 10
            spacing: 6

            Repeater {
                model: [
                    { id: "shutdown", label: "Desligar", icon: "󰤂", danger: true },
                    { id: "reboot", label: "Reiniciar", icon: "󰦛", danger: false },
                    { id: "suspend", label: "Suspender", icon: "󰏦", danger: false },
                    { id: "logoff", label: "Logoff", icon: "󰿅", danger: false }
                ]

                delegate: Rectangle {
                    required property var modelData
                    readonly property bool hovered: itemMouse.containsMouse
                    readonly property bool pressed: itemMouse.pressed

                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    radius: 8
                    color: pressed ? (modelData.danger ? "#3a1b1e" : "#21252f") : (hovered ? (modelData.danger ? "#291417" : "#1a1e28") : "#101218")
                    border.width: 1
                    border.color: hovered ? (modelData.danger ? "#55ff6b6b" : "#33ffffff") : "#18ffffff"

                    Behavior on color {
                        ColorAnimation { duration: 220 }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 10

                        Text {
                            text: modelData.icon
                            font.pixelSize: 14
                            color: modelData.danger ? "#ff7b7b" : "#e2e6f0"
                        }

                        Text {
                            text: modelData.label
                            font.pixelSize: 13
                            font.bold: modelData.danger
                            color: modelData.danger ? "#ff9494" : "#ffffff"
                            Layout.fillWidth: true
                        }
                    }

                    MouseArea {
                        id: itemMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.runAction(modelData.id)
                    }
                }
            }
        }
    }
}

