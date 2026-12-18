import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0

Rectangle {
    id: card

    required property var examData

    readonly property bool hasAlert: Boolean(card.examData.isUrgent || card.examData.isOverdue)
    readonly property color accent: card.examData.isOverdue
        ? Theme.danger
        : (card.examData.isUrgent ? Theme.warning : card.examData.colorHex)

    component TimeUnitBlock: ColumnLayout {
        property string valueText: "00"
        property string unitLabel: "DAYS"
        spacing: 0

        Label {
            Layout.alignment: Qt.AlignHCenter
            text: parent.valueText
            color: Theme.textPrimary
            font.pixelSize: Theme.fontHeading
            font.weight: Theme.weightBold
            font.features: ({ "tnum": 1 })
        }

        Label {
            Layout.alignment: Qt.AlignHCenter
            text: parent.unitLabel
            color: Theme.textSecondary
            font.pixelSize: Theme.fontXs
            font.weight: Theme.weightBold
        }
    }

    implicitHeight: 86
    height: 86
    radius: Theme.radiusXl
    color: Theme.bgPaneAlt
    border.color: card.hasAlert ? card.accent : Theme.borderSubtle
    border.width: card.hasAlert ? 1.5 : Theme.borderThin

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.space4
        anchors.rightMargin: Theme.space4
        spacing: Theme.space3

        // Left Subject Color Bar
        Rectangle {
            width: 4
            height: 54
            radius: Theme.radiusPill
            color: card.accent
        }

        // Exam Title & Date Metadata
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.space1

            RowLayout {
                spacing: Theme.space1 + 2

                Rectangle {
                    implicitWidth: subLbl.implicitWidth + Theme.space3
                    implicitHeight: 18
                    radius: Theme.radiusXs
                    color: Theme.alpha(card.accent, 0.18)

                    Label {
                        id: subLbl
                        anchors.centerIn: parent
                        text: card.examData.subjectName
                        color: card.accent
                        font.pixelSize: Theme.fontXs
                        font.weight: Theme.weightBold
                    }
                }
            }

            Label {
                Layout.fillWidth: true
                text: card.examData.title
                color: Theme.textPrimary
                font.pixelSize: Theme.fontLg
                font.weight: Theme.weightSemiBold
                elide: Text.ElideRight
            }

            Label {
                text: card.examData.dueDateFormatted
                color: Theme.textSecondary
                font.pixelSize: Theme.fontSm
            }
        }

        // Live Days / Hours / Minutes Countdown Pill
        Rectangle {
            implicitWidth: countdownRow.implicitWidth + Theme.space5
            implicitHeight: 52
            radius: Theme.radiusLg
            color: Theme.alpha(card.accent, 0.12)
            border.color: Theme.alpha(card.accent, 0.42)
            border.width: Theme.borderThin

            RowLayout {
                id: countdownRow
                anchors.centerIn: parent
                spacing: Theme.space2 + 2

                Label {
                    visible: card.examData.isOverdue
                    text: "DUE NOW"
                    color: Theme.dangerText
                    font.pixelSize: Theme.fontMd
                    font.weight: Theme.weightBold
                }

                TimeUnitBlock {
                    visible: !card.examData.isOverdue
                    valueText: String(card.examData.daysLeft)
                    unitLabel: "DAYS"
                }

                Label {
                    visible: !card.examData.isOverdue
                    text: ":"
                    color: Theme.textDisabled
                    font.pixelSize: Theme.fontTitle
                    font.weight: Theme.weightBold
                }

                TimeUnitBlock {
                    visible: !card.examData.isOverdue
                    valueText: String(card.examData.hoursLeft).padStart(2, "0")
                    unitLabel: "HRS"
                }

                Label {
                    visible: !card.examData.isOverdue
                    text: ":"
                    color: Theme.textDisabled
                    font.pixelSize: Theme.fontTitle
                    font.weight: Theme.weightBold
                }

                TimeUnitBlock {
                    visible: !card.examData.isOverdue
                    valueText: String(card.examData.minutesLeft).padStart(2, "0")
                    unitLabel: "MIN"
                }
            }
        }
    }
}