import QtQuick

Rectangle {
    id: powerBtn
    
    property var powerControl: null
    
    width: 24
    height: 24
    radius: 8

    color: powerMouse.containsMouse ? "#252934" : "transparent"

    Behavior on color {
        ColorAnimation { duration: 220 }
    }

    Text {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 2
        text: "⏻"
        color: powerMouse.containsMouse ? "#ff7b7b" : "#ffffff"
        font.pixelSize: 15
        font.bold: true

        Behavior on color {
            ColorAnimation { duration: 220 }
        }
    }

    MouseArea {
        id: powerMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (powerBtn.powerControl) {
                powerBtn.powerControl.isOpen = !powerBtn.powerControl.isOpen;
            }
        }
    }
}