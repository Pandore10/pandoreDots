import Quickshell
import Quickshell.Io
import QtQuick

Item {
    id: root

    property color color: "#ffffff"
    property color secondaryColor: "#b8beca"
    property int fontSize: 16
    property bool fontBold: true
    property int pollIntervalMs: 2000
    property int animationDuration: 300

    readonly property bool hovered: hoverArea.containsMouse
    property real revealProgress: hovered ? 1.0 : 0.0

    Behavior on revealProgress {
        NumberAnimation {
            duration: root.animationDuration
            easing.type: Easing.OutCubic
        }
    }

    property string cpuTemp: "--ºC"
    property string cpuUsage: "--%"
    property string gpuTemp: "--ºC"
    property string gpuUsage: "--%"
    property string memUsage: "--%"

    readonly property string extraDetailsText: `   ${root.cpuUsage} (${root.cpuTemp}) · 󰢮  ${root.gpuUsage} (${root.gpuTemp})`

    implicitWidth: contentRow.implicitWidth
    implicitHeight: contentRow.implicitHeight

    readonly property string scriptPath: Quickshell.shellPath("scripts/hardware_status.sh")

    Process {
        id: metricsProc

        command: [root.scriptPath]
        running: false

        stdout: SplitParser {
            onRead: data => {
                const clean = data.trim();
                if (!clean) return;
                const parts = clean.split("|");
                if (parts.length < 5) return;

                const [cTemp, cUse, gUse, gTemp, mUse] = parts;
                root.cpuTemp = cTemp && cTemp !== "--" ? `${cTemp}°C` : "--°C";
                root.cpuUsage = cUse && cUse !== "--" ? `${cUse}%` : "--%";
                root.gpuUsage = gUse && gUse !== "--" ? `${gUse}%` : "--%";
                root.gpuTemp = gTemp && gTemp !== "--" ? `${gTemp}°C` : "--°C";
                root.memUsage = mUse && mUse !== "--" ? `${mUse}%` : "--%";
            }
        }
    }

    Timer {
        id: pollTimer

        interval: root.pollIntervalMs
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!metricsProc.running) {
                metricsProc.running = true;
            }
        }
    }

    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: 0

        Text {
            id: cpuTempText
            text: hovered ? "   " + root.memUsage : root.memUsage
            color: root.color
            font.pixelSize: root.fontSize
            font.bold: root.fontBold
        }

        Item {
            id: detailsWrapper
            height: detailsText.implicitHeight
            anchors.verticalCenter: cpuTempText.verticalCenter
            clip: true

            implicitWidth: Math.round(detailsText.implicitWidth * root.revealProgress)

            Text {
                id: detailsText

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: ` · ${root.extraDetailsText}`
                color: root.secondaryColor
                font.pixelSize: root.fontSize
                font.bold: root.fontBold
                opacity: root.revealProgress
            }
        }
    }

    MouseArea {
        id: hoverArea

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton

        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) {
                Quickshell.execDetached({
                    command: ["kitty", "-e", "btop"]
                });
            }
        }
    }
}