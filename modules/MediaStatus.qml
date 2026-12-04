import Quickshell
import Quickshell.Io
import QtQuick

Item { 
    id: root

    property color color: "#ffffff"
    property color secondaryColor: "#b8beca"
    property int fontSize: 13
    property bool fontBold: true
    property int animationDuration: 300

    property int maxDisplayLength: 32
    property int marqueeWidth: 220
    property int marqueeGap: 32
    property int marqueeScrollDuration: 4500

    property string status: ""
    property string title: ""
    property string artist: ""
    property real volume: 1.0

    property bool hoverPeek: false
    readonly property bool containsMouse: mediaMouseArea.containsMouse

    readonly property bool hasMedia: title.length > 0
    readonly property bool isPlaying: status.toLowerCase() === "playing" && root.volume > 0.01
    readonly property bool wantsVisible: root.isPlaying || (root.hoverPeek && root.hasMedia)
    readonly property bool showingMedia: root.wantsVisible|| root.revealProgress > 0.01

    property real revealProgress: wantsVisible ? 1.0 : 0.0

    Behavior on revealProgress {
        NumberAnimation {
            duration: root.animationDuration
            easing.type: Easing.OutCubic
        }
    }

    readonly property string fullMediaText: {
        const cleanTitle = root.title ? root.title.trim() : "";
        const cleanArtist = root.artist ? root.artist.trim() : "";

        if (!cleanTitle) return "";
        if (cleanArtist.length > 0) {
            return `${cleanArtist} - ${cleanTitle}`;
        }

        return cleanTitle;
    }

    property string activeLabelText: ""

    onFullMediaTextChanged: {
        if (root.fullMediaText.length > 0) {
            root.activeLabelText = root.fullMediaText
        }
    }

    onRevealProgressChanged: {
        if (root.revealProgress <= 0.01 && !root.isPlaying) {
            root.activeLabelText = "";
        }
    }

    readonly property string displayedText: root.fullMediaText.length > 0 ? root.fullMediaText : root.activeLabelText
    readonly property bool shouldMarquee: root.showingMedia && root.displayedText.length > root.maxDisplayLength
    readonly property int effectiveLabelWidth: {
        if (!root.shouldMarquee) {
            return Math.ceil(singleLabel.implicitWidth);
        }
        
        return Math.min(root.marqueeWidth, Math.ceil(singleLabel.implicitWidth));
    }

    implicitWidth: root.showingMedia ? (playIcon.implicitWidth + contentRow.spacing + root.effectiveLabelWidth) : 0
    implicitHeight: root.showingMedia ? contentRow.implicitHeight : 0

    visible: root.showingMedia
    opacity: root.revealProgress

    function applyLine(data) {
        const line = String(data || "").replace(/\r?\n$/, "");
        if (!line.trim()) {
            root.status = "";
            root.title = "";
            root.artist = "";
            root.volume = 1.0;
            return;
        }

        const parts = line.split("\t");
        root.status = parts[0] ? parts[0].trim() : "";
        root.title = parts[1] ? parts[1].trim() : "";
        root.artist = parts[2] ? parts[2].trim() : "";
        
        const parsedVol = parts[3] !== undefined && parts[3].trim() !== "" ? parseFloat(parts[3].trim()) : 1.0;
        root.volume = isNaN(parsedVol) ? 1.0 : parsedVol;
    }

    function runPlayerAction(action) {
        if (!["play-pause", "next", "previous"].includes(action)) return;
        if (!controlProc.running) {
            controlProc.command = ["playerctl", "-a", action];
            controlProc.running = true;
        }
    }

    Process {
        id: controlProc
        running: false
    }

    Process {
        id: mediaWatchProc

        command: ["playerctl", "-a", "--follow", "metadata", "--format", "{{status}}\t{{title}}\t{{artist}}\t{{volume}}"]
        running: true

        stdout: SplitParser {
            onRead: data => root.applyLine(data)
        }

        onExited: (code, exitStatus) => {
            if (code !== 0) {
                root.applyLine("");
            }
        }
    }

    Row {
        id: contentRow

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        spacing: 6

        Text {
            id: playIcon

            text: root.isPlaying ? "" : "" 
            color: root.color
            font.pixelSize: root.fontSize
            font.bold: root.fontBold
            anchors.verticalCenter: parent.verticalCenter
        }

        Item {
            id: labelViewport

            width: root.effectiveLabelWidth
            height: singleLabel.implicitHeight
            anchors.verticalCenter: parent.verticalCenter
            clip: true

            Text {
                id: singleLabel

                visible: !root.shouldMarquee
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter

                text: root.fullMediaText
                color: root.color
                font.pixelSize: root.fontSize
                font.bold: root.fontBold

            }

            Row {
                id: marqueeTrack

                visible: root.shouldMarquee
                anchors.verticalCenter: parent.verticalCenter
                spacing: root.marqueeGap
                x: 0

                Text {
                    id: marqueeTextA

                    text: root.fullMediaText
                    color: root.color
                    font.pixelSize: root.fontSize
                    font.bold: root.fontBold
                }

                Text {
                    id: marqueeTextB

                    text: root.fullMediaText
                    color: root.color
                    font.pixelSize: root.fontSize
                    font.bold: root.fontBold
                }

                readonly property real travelDistance: marqueeTextA.implicitWidth + root.marqueeGap

                SequentialAnimation {
                    id: marqueeAnim

                    running: root.shouldMarquee && root.isPlaying
                    loops: Animation.Infinite

                    PauseAnimation { duration: 1000 }

                    NumberAnimation {
                        target: marqueeTrack
                        property: "x"
                        from: 0
                        to: -marqueeTrack.travelDistance
                        duration: root.marqueeScrollDuration
                        easing.type: Easing.Linear
                    }

                    ScriptAction {
                        script: marqueeTrack.x = 0
                    }
                }

                onVisibleChanged: {
                    if (!visible) {
                        marqueeTrack.x = 0;
                    }
                }
            }
        }
    }

    MouseArea {
        id: mediaMouseArea

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) {
                root.runPlayerAction("play-pause");
            } else if (mouse.button === Qt.RightButton) {
                root.runPlayerAction("next");
            }
        }

        onWheel: wheel => {
            if (wheel.angleDelta.y > 0) {
                root.runPlayerAction("previous");
            } else if (wheel.angleDelta < 0) {
                root.runPlayerAction("next");
            }
        }
    }
}