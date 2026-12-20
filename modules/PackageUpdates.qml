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

    property string terminalCommand: Quickshell.env("TERMINAL") || "kitty"

    implicitHeight: contentRow.implicitHeight
    implicitWidth: contentRow.implicitWidth

    Behavior on revealProgress {
        NumberAnimation {
            duration: animationDuration
            easing.type: Easing.OutCubic
        }
    }

    Process {
        id: tapProc
        running: false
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

    function runInTerminal(command) {
        if (!command || tapProc.running) return;

        tapProc.command = [root.terminalCommand, "-e", "sh", "-c", command]
        tapProc.running = true
    }

    function toHexByte(value) {
        const clamped = Math.max(0, Math.min(255, Math.round(value)));
        return clamped.toString(16).padStart(2, "0");
    }

    function warningColor(numUpdates, alphaHex = "ff") {
        if (!numUpdates || numUpdates <= 0) return "#ffffff";

        const ratio = Math.max(0, Math.min(1, numUpdates / 100));
        const r = Math.round(225 + (234 - 225) * ratio);
        const g = Math.round(161 * (1 - ratio));
        const b = 0;

        const cleanAlpha = String(alphaHex || "ff").replace("#", "").padStart(2, "0").slice(0, 2);
        return "#" + cleanAlpha + toHexByte(r) + toHexByte(g) + toHexByte(b);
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
            implicitWidth: updateIcon.implicitWidth
        
            Text {
                id: updateIcon

                readonly property int mostUpdates: (root.yayUpdates >= root.pacmanUpdates) ? root.yayUpdates : root.pacmanUpdates

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: hovered ? "|" : "󰚰"
                color: root.hovered ? "#ffffff" : warningColor(mostUpdates)
                font.pixelSize: hovered ? 12 : root.fontSize
                font.bold: root.fontBold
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
                color: warningColor(root.pacmanUpdates, pacmanHover.hovered ? "83" : "ff")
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

            TapHandler {
                enabled: root.revealProgress > 0.5
                onTapped: {
                    root.runInTerminal("sudo pacman -Syu");
                }
            }
        }
        
        Text {
            anchors.verticalCenter: parent.verticalCenter

            text: "|"
            color: root.color
            font.bold: root.fontBold
            visible: hovered ? true : false
            opacity: root.revealProgress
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
                color: warningColor(root.yayUpdates, yayHover.hovered ? "83" : "ff")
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

            TapHandler {
                enabled: root.revealProgress > 0.5
                onTapped: {
                    root.runInTerminal("yay -Syu");
                }
            }
        }
    }

    HoverHandler {
        id: rootHover
    }
}