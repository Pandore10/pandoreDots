import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

PanelWindow {
    id: root

    property Item anchorItem: null
    property int topOffset: 32
    property int horizontalOffset: 0
    property bool isOpen: false
    property int animationDuration: 300

    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth()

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
            duration: root.animationDuration
            easing.type: Easing.OutCubic
        }
    }

    onIsOpenChanged: {
        if (root.isOpen) {
            const now = new Date();
            root.viewYear = now.getFullYear();
            root.viewMonth = now.getMonth();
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

    function shiftMonth(delta) {
        const d = new Date(root.viewYear, root.viewMonth + delta, 1);
        root.viewYear = d.getFullYear();
        root.viewMonth = d.getMonth();
    }

    function isToday(date) {
        const now = new Date();
        return date.getFullYear() === now.getFullYear() && date.getMonth() === now.getMonth() && date.getDate() === now.getDate();
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.isOpen
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: root.isOpen = false
    }

    Rectangle {
        id: card

        anchors.top: parent.top
        anchors.topMargin: root.topOffset
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: root.horizontalOffset

        width: 280
        implicitHeight: layout.implicitHeight + 24
        height: implicitHeight
        radius: 10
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
                root.isOpen = false
                event.accepted = true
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
            id: layout

            z: 1
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            RowLayout {
                Layout.fillWidth: true

                Rectangle {
                    width: 28
                    height: 28
                    radius: 7
                    color: prevMouse.containsMouse ? "#232834" : "#12151c"

                    Text {
                        anchors.centerIn: parent
                        text: "<"
                        color: "#ffffff"
                        font.pixelSize: 16
                    }

                    MouseArea {
                        id: prevMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.shiftMonth(-1)
                    }
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.locale("pt_BR").standaloneMonthName(root.viewMonth) + " " + root.viewYear
                    color: "#ffffff"
                    font.pixelSize: 13
                    font.bold: true
                }

                Rectangle {
                    width: 28
                    height: 28
                    radius: 7
                    color: nextMouse.containsMouse ? "#232834" : "#12151c"

                    Text {
                        anchors.centerIn: parent
                        text: ">"
                        color: "#ffffff"
                        font.pixelSize: 16
                    }

                    MouseArea {
                        id: nextMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.shiftMonth(1)
                    }
                }
            }

            DayOfWeekRow {
                Layout.fillWidth: true
                locale: Qt.locale("pt_BR")

                delegate: Text {
                    required property var model
                    text: model.shortName
                    color: "#8f98aa"
                    font.pixelSize: 11
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            MonthGrid {
                id: monthGrid

                Layout.fillWidth: true
                Layout.preferredHeight: 190
                month: root.viewMonth
                year: root.viewYear
                locale: Qt.locale("pt_BR")

                delegate: Rectangle {
                    required property var model
                    readonly property bool inMonth: model.month === monthGrid.month
                    readonly property bool today: root.isToday(model.date)

                    radius: 6
                    color: today ? "#2b303c" : (dayMouse.containsMouse ? "#1a1e28" : "transparent")
                    border.width: today ? 1 : 0
                    border.color: "#55ffffff"

                    Text {
                        anchors.centerIn: parent
                        text: model.day
                        font.pixelSize: 12
                        font.bold: today
                        color: today ? "#ffffff" : (inMonth ? "#d6dbe5" : "#555d6e")
                    }

                    MouseArea {
                        id: dayMouse

                        anchors.fill: parent
                        hoverEnabled: true
                    }
                }
            }
        }
    }
}