import QtQuick
import QtQuick.Layouts

Item {
    id: notchRoot

    default property alias content: container.data

    property int paddingX: 22
    property int paddingY: 8

    property int wingRadius: 18
    property int bottomRadius: 22
    property real wingSharpness: 0.75
    property real bottomSharpness: 0.25
    property real wingSmoothness: 0.5

    property color color: "#000000"

    implicitWidth: container.implicitWidth + paddingX + (wingRadius * 2)
    implicitHeight: container.implicitHeight + paddingY

    function repaint() {
        if (canvas.available) canvas.requestPaint();
    }

    onWidthChanged: repaint()
    onHeightChanged: repaint()
    onColorChanged: repaint()
    onWingRadiusChanged: repaint()
    onWingSharpnessChanged: repaint()
    onWingSmoothnessChanged: repaint()
    onBottomRadiusChanged: repaint()
    onBottomSharpnessChanged: repaint()

    Canvas {
        id: canvas
        anchors.fill: parent

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.fillStyle = notchRoot.color;

            //Move para canto esquerdo
            ctx.moveTo(0,0);

            //Aba esquerda e bottomRadius esquerdo
            ctx.bezierCurveTo((wingRadius + bottomRadius) * wingSharpness, wingRadius * wingSmoothness, 
                              (wingRadius + bottomRadius) * bottomSharpness, height, 
                               wingRadius + bottomRadius, height);

            //Linha inferior
            ctx.lineTo(width - (wingRadius + bottomRadius), height);

            //Aba direita e curva inferior direita
            ctx.bezierCurveTo(width - (wingRadius + bottomRadius) * bottomSharpness, height,
                              width - (wingRadius + bottomRadius) * wingSharpness, wingRadius * wingSmoothness,
                              width, 0);

            //Retorna ao inicio
            ctx.lineTo(0,0);

            //Fecha e preenche
            ctx.closePath();
            ctx.fill();
        }
    }

    Item {
        id: container
        anchors.centerIn: parent
        implicitWidth: childrenRect.width
        implicitHeight: childrenRect.height
    }
}