import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0

Item {
    id: gauge

    property real progress: 0.0
    property string timeText: "25:00"
    property string phaseLabel: "FOCUS"
    property string modeLabel: "POMODORO"
    property string subjectName: "Unassigned"
    property color accentColor: Theme.accent

    readonly property color trackColor: Theme.alpha(Theme.textPrimary, 0.12)
    readonly property color badgeBgColor: Theme.alpha(gauge.accentColor, 0.18)
    readonly property color badgeBorderColor: Theme.alpha(gauge.accentColor, 0.5)

    property real animatedProgress: progress
    Behavior on animatedProgress {
        NumberAnimation {
            duration: Theme.durationNormal + 40
            easing.type: Easing.OutCubic
        }
    }

    onAnimatedProgressChanged: ringCanvas.requestPaint()
    onAccentColorChanged: ringCanvas.requestPaint()
    onTrackColorChanged: ringCanvas.requestPaint()
    onWidthChanged: ringCanvas.requestPaint()

    implicitWidth: 330
    implicitHeight: 330

    Canvas {
        id: ringCanvas
        anchors.fill: parent
        antialiasing: true
        renderStrategy: Canvas.Threaded

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();

            const cx = width / 2;
            const cy = height / 2;
            const lineWidth = 10;
            const radius = Math.min(cx, cy) - lineWidth - 6;
            const startAngle = -Math.PI / 2;
            const endAngle = startAngle + (Math.PI * 2 * Math.max(0, Math.min(1, gauge.animatedProgress)));

            // Subtle outer track
            ctx.beginPath();
            ctx.arc(cx, cy, radius, 0, Math.PI * 2, false);
            ctx.strokeStyle = gauge.trackColor;
            ctx.lineWidth = lineWidth;
            ctx.stroke();

            // Active progress arc
            if (gauge.animatedProgress > 0.001) {
                ctx.beginPath();
                ctx.arc(cx, cy, radius, startAngle, endAngle, false);
                ctx.strokeStyle = gauge.accentColor;
                ctx.lineWidth = lineWidth;
                ctx.lineCap = "round";
                ctx.stroke();
            }
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: Theme.space2

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: phaseRow.implicitWidth + Theme.space5
            implicitHeight: Theme.controlHeightSm
            radius: Theme.radiusPill
            color: gauge.badgeBgColor
            border.color: gauge.badgeBorderColor
            border.width: Theme.borderThin

            RowLayout {
                id: phaseRow
                anchors.centerIn: parent
                spacing: Theme.space1 + 2

                Rectangle {
                    width: 7
                    height: 7
                    radius: Theme.radiusPill
                    color: gauge.accentColor
                }

                Label {
                    text: gauge.phaseLabel + " • " + gauge.modeLabel
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontSm
                    font.weight: Theme.weightBold
                    font.letterSpacing: Theme.letterSpacingLabel
                }
            }
        }

        Label {
            Layout.alignment: Qt.AlignHCenter
            text: gauge.timeText
            color: Theme.textPrimary
            font.pixelSize: Math.max(Theme.fontHero, Math.round(gauge.width * 0.19))
            font.weight: Font.Light
            font.features: ({ "tnum": 1 })
        }

        Label {
            Layout.alignment: Qt.AlignHCenter
            text: gauge.subjectName
            color: Theme.textSecondary
            font.pixelSize: Theme.fontLg
            font.weight: Theme.weightMedium
            elide: Text.ElideRight
            maximumLineCount: 1
        }
    }
}