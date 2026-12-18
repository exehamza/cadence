import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0

Item {
    id: heatmap

    property var cells: []
    property var monthLabels: []
    property string hoveredSummary: "Hover any day square to inspect study hours"

    onCellsChanged: {
        Qt.callLater(function() {
            if (gridFlick) {
                gridFlick.syncScrollPosition();
            }
        });
    }

    implicitHeight: mainCol.implicitHeight

    ColumnLayout {
        id: mainCol
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Theme.space2

        // Top Bar: Hover Detail Readout + 5-Level Intensity Legend
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space3

            Label {
                Layout.fillWidth: true
                text: heatmap.hoveredSummary
                color: Theme.textSecondary
                font.pixelSize: Theme.fontMd
                font.features: ({ "tnum": 1 })
                elide: Text.ElideRight
            }

            RowLayout {
                spacing: Theme.space1

                Label {
                    text: "Less"
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontSm
                }

                Repeater {
                    model: Theme.heatmapLevels
                    delegate: Rectangle {
                        id: legendCell
                        required property string modelData
                        width: 12
                        height: 12
                        radius: 2.5
                        color: legendCell.modelData
                        border.color: Theme.borderSubtle
                        border.width: 0.5
                    }
                }

                Label {
                    text: "More"
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontSm
                }
            }
        }

        // Scrollable 53-Week Contribution Matrix
        Flickable {
            id: gridFlick
            Layout.fillWidth: true
            Layout.preferredHeight: matrixRow.implicitHeight + Theme.space2 + 2
            contentWidth: matrixRow.implicitWidth
            contentHeight: matrixRow.implicitHeight + Theme.space2 + 2
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.horizontal: ThinScrollBar {
                orientation: Qt.Horizontal
            }

            property bool initialScrollDone: false

            function syncScrollPosition() {
                if (width <= 0 || contentWidth <= 0 || heatmap.cells.length === 0) {
                    return;
                }
                const maxX = Math.max(0, contentWidth - width);
                if (!initialScrollDone) {
                    contentX = maxX;
                    initialScrollDone = true;
                } else if (contentX > maxX) {
                    contentX = maxX;
                } else if (contentX < 0) {
                    contentX = 0;
                }
            }

            onWidthChanged: Qt.callLater(syncScrollPosition)
            onContentWidthChanged: Qt.callLater(syncScrollPosition)
            Component.onCompleted: Qt.callLater(syncScrollPosition)

            Row {
                id: matrixRow
                spacing: Theme.space2

                // Weekday Y-Axis Labels (same 14px header + 6px gap as right column)
                Column {
                    spacing: Theme.space1 + 2

                    Item {
                        width: 28
                        height: 14
                    }

                    Column {
                        spacing: Theme.space1

                        Repeater {
                            model: ["Mon", "", "Wed", "", "Fri", "", "Sun"]
                            delegate: Item {
                                id: dayLabelItem
                                required property string modelData
                                width: 28
                                height: 14

                                Label {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: dayLabelItem.modelData
                                    color: Theme.textMuted
                                    font.pixelSize: Theme.fontXs
                                }
                            }
                        }
                    }
                }

                // Month Headers + 53x7 Square Grid
                Column {
                    spacing: Theme.space1 + 2

                    // Month Header Row
                    Row {
                        spacing: Theme.space1
                        Repeater {
                            model: heatmap.monthLabels
                            delegate: Item {
                                id: monthLabelItem
                                required property string modelData
                                width: 14
                                height: 14

                                Label {
                                    text: monthLabelItem.modelData
                                    color: Theme.textSecondary
                                    font.pixelSize: Theme.fontXs
                                    font.weight: Theme.weightMedium
                                }
                            }
                        }
                    }

                    // 53 Weeks x 7 Days (Column-Major via Grid.TopToBottom)
                    Grid {
                        rows: 7
                        flow: Grid.TopToBottom
                        rowSpacing: Theme.space1
                        columnSpacing: Theme.space1

                        Repeater {
                            model: heatmap.cells

                            delegate: Rectangle {
                                id: dayCell
                                required property var modelData
                                width: 14
                                height: 14
                                radius: Theme.radiusXs - 1
                                opacity: dayCell.modelData.isFuture ? 0.22 : 1.0
                                color: Theme.heatmapLevels[Math.max(0, Math.min(4, dayCell.modelData.level))]
                                border.color: dayCell.modelData.isToday ? Theme.info : Theme.borderSubtle
                                border.width: dayCell.modelData.isToday ? 1.5 : 0.6

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: !dayCell.modelData.isFuture
                                    hoverEnabled: true
                                    onEntered: {
                                        const secs = dayCell.modelData.seconds !== undefined
                                            ? dayCell.modelData.seconds
                                            : (dayCell.modelData.minutes * 60);
                                        if (secs <= 0) {
                                            heatmap.hoveredSummary = dayCell.modelData.formattedDate
                                                + " — No focus sessions logged";
                                        } else {
                                            heatmap.hoveredSummary = dayCell.modelData.formattedDate
                                                + " — " + Theme.formatDuration(secs)
                                                + " (" + dayCell.modelData.hours.toFixed(2) + " hrs)";
                                        }
                                    }
                                    onExited: {
                                        heatmap.hoveredSummary = "Hover any day square to inspect study hours";
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}