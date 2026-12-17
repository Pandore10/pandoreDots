import Quickshell
import Quickshell.Io
import QtQuick

Item {
    id: root

    property bool hovered: rootHover.hovered
    property real revealProgress: hovered ? 1.0 : 0.0

    property color color: "#ffffff"
    property int fontSize: 16
    property bool fontBold: true
    property int animationDuration: 300
    property int pollInterval: 300000

    property int pacmanUpdates: 0
    property int yayUpdates: 0

    implicitHeight: contentRow.implicitHeight
    implicitWidth: contentRow.implicitWidth

    Behavior on revealProgress {
        NumberAnimation {
            duration: animationDuration
            easing.type: Easing.OutCubic
        }
    }

    Process {
        id: pacmanProc

        command: ["sh", "-c", "checkupdates 2>/dev/null | wc -l"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const n = parseInt(String(this.text || "").trim(), 10);
                root.pacmanUpdates = Number.isNaN(n) ? 0 : n;
            }
        }
    }

    Process {
        id: yayProc

        command: ["sh", "-c", "yay -Qua 2>/dev/null | wc -l"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const n = parseInt(String(this.text || "").trim(), 10);
                root.yayUpdates = Number.isNaN(n) ? 0 : n;
            }
        }
    }

    Timer {
        id: pollTimer

        interval: root.pollInterval
        running: true
        repeat: true
        triggeredOnStart: true

        onTriggered: {
            if (!pacmanProc.running) {
                pacmanProc.running = true;
            }

            if (!yayProc.running) {
                yayProc.running = true;
            }
        }
    }

    Row {
        id: contentRow

        anchors.centerIn: parent
        spacing: 10

        Item {
            id: iconWrapper

            height: updateIcon.implicitHeight
            anchors.verticalCenter: parent.verticalCenter
            clip: true
            implicitWidth: Math.round(updateIcon.implicitWidth * (1.0 - root.revealProgress))
        
            Text {
                id: updateIcon

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "󰚰"
                color: root.color
                font.pixelSize: root.fontSize
                font.bold: root.fontBold
                opacity: 1.0 - root.revealProgress
            }
        }

        Item {
            id: pacmanWrapper
            
            height: pacmanText.implicitHeight
            anchors.verticalCenter: parent.verticalCenter
            clip: true

            implicitWidth: Math.round(pacmanText.implicitWidth * root.revealProgress)

            Text {
                id: pacmanText

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "󰮯  " + root.pacmanUpdates
                color: pacmanHover.hovered ? "#60ffffff" : root.color
                font.pixelSize: root.fontSize
                font.bold: root.fontBold
                opacity: root.revealProgress

                Behavior on color {
                    ColorAnimation {
                        duration: root.animationDuration
                    }
                }
            }

            HoverHandler {
                id: pacmanHover
            }
        }

        Item {
            id: yayWrapper
            
            height: yayText.implicitHeight
            anchors.verticalCenter: parent.verticalCenter
            clip: true

            implicitWidth: Math.round(yayText.implicitWidth * root.revealProgress)

            Text {
                id: yayText

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "  " + root.yayUpdates
                color: yayHover.hovered ? "#60ffffff" : root.color
                font.pixelSize: root.fontSize
                font.bold: root.fontBold
                opacity: root.revealProgress

                Behavior on color {
                    ColorAnimation {
                        duration: root.animationDuration
                    }
                }
            }

            HoverHandler {
                id: yayHover
            }
        }
    }

    HoverHandler {
        id: rootHover
    }
}