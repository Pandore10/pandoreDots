import Quickshell
import QtQuick

Item {
    id: root

    property bool hovered: hoverArea.containsMouse
    property real revealProgress: hovered ? 1.0 : 0.0

    Behavior on revealProgress {
        NumberAnimation {
            duration: animationDuration
            easing.type: Easing.OutCubic
        }
    }
    
    property color color: "#ffffff"
    property int fontSize: 16
    property bool fontBold: true
    property int animationDuration: 300

    signal clicked()

    implicitHeight: contentRow.implicitHeight
    implicitWidth: contentRow.implicitWidth

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    readonly property string horaAtual: Qt.formatDateTime(clock.date, "HH : mm")
    readonly property string dataFormatada: {
        const raw = clock.date.toLocaleString(Qt.locale("pt_BR"), " : ss - dddd, dd 'de' MMMM 'de' yyyy");
        return raw.charAt(0).toUpperCase() + raw.slice(1);
    }

    Row {
        id: contentRow
        
        anchors.centerIn: parent
        spacing: 0

        Text {
            id: dateText

            text: root.horaAtual
            color: root.color
            font.pixelSize: root.fontSize
            font.bold: root.fontBold
        }

        Item {
            id: extraWrapper

            height: extraText.implicitHeight
            anchors.verticalCenter: dateText.verticalCenter
            clip: true

            implicitWidth: Math.round(extraText.implicitWidth * root.revealProgress)

            Text {
                id: extraText

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: `${root.dataFormatada}`
                color: root.color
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
        cursorShape: Qt.PointingHandCursor

        onClicked: {
            root.clicked()
        }
    }
}
