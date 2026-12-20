import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import QtQuick

PanelWindow {
    id: bar

    anchors {
        left: true
        right: true
        top: true
    }

    margins {
        bottom: -5
    }

    implicitHeight: centerIsland.implicitHeight
    color: "transparent"

    Island {
        id: centerIsland

        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        paddingX: 25
        paddingY: 4

        RowLayout {
            spacing: 12

            PowerButton {

                powerControl: powerControl
            }

            Workspaces {
                Layout.alignment: Qt.AlignVCenter
                outputName: bar.screen ? bar.screen.name : ""
            }

            Clock {
                Layout.alignment: Qt.AlignVCenter

                onClicked: {
                    calendarPopup.isOpen = !calendarPopup.isOpen;
                }
            }

            HardwareStatus {
                Layout.alignment: Qt.AlignVCenter
            }

            PackageUpdates {
                Layout.alignment: Qt.AlignVCenter
                fontSize: 17
            }
        }
    }

    Item {
        id: leftIslandPeek

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.leftMargin: 12

        width: Math.max(150, leftIsland.implicitWidth)
        height: bar.implicitHeight

        MouseArea {
            id: leftPeekArea

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
        }

        Island {
            id: leftIsland

            anchors.top: parent.top
            anchors.left: parent.left
            paddingX: 25
            paddingY: 4

            visible: mediaStatus.showingMedia
            opacity: mediaStatus.revealProgress

            MediaStatus {
                id: mediaStatus
                hoverPeek: leftPeekArea.containsMouse || mediaStatus.containsMouse
            }
        }
    }

    PowerControl {
        id: powerControl

        anchorItem: centerIsland
        topOffset: 32
        onIsOpenChanged: {
            if (isOpen) {
                if (typeof calendarPopup !== "undefined") calendarPopup.isOpen = false;
                if (typeof controlPopup !== "undefined") controlPopup.isOpen = false;
            }
        }
    }

    ControlPopup {
        id: controlPopup

        anchorItem: centerIsland
        wallpaperDir: Quickshell.env("HOME") + "/Imagens/Wallpapers"
        onIsOpenChanged: {
            if (isOpen) {
                if (typeof calendarPopup !== "undefined") calendarPopup.isOpen = false;
                if (typeof powerControl !== "undefined") powerControl.isOpen = false;
            }
        }
    }

    Calendar {
        id: calendarPopup

        anchorItem: centerIsland
        topOffset: 32
        onIsOpenChanged: {
            if (isOpen) {
                if (typeof controlPopup !== "undefined") controlPopup.isOpen = false;
                if (typeof powerControl !== "undefined") powerControl.isOpen = false; 
            }
        }
    }

    IpcHandler {
        target: "controlCenter"

        function toggle(): void {
            controlPopup.isOpen = !controlPopup.isOpen;
        }

        function open(): void {
            controlPopup.isOpen = true;
        }

        function close(): void {
            controlPopup.isOpen = false;
        }
    }
}