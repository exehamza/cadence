import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: heatmap

    property var cells: []
    property var monthLabels: []
    property string hoveredSummary: "Hover any day square to inspect study hours"

    readonly property var intensityColors: [
        "#161C28", // Level 0: 0 s
        "#0E4429", // Level 1: 1–25%
        "#006D32", // Level 2: 26–50%
        "#26A641", // Level 3: 51–75%
        "#39D353"  // Level 4: 76–100%
    ]

    function formatDuration(totalSeconds) {
        const secs = Math.max(0, Math.round(totalSeconds));
        if (secs < 60) return secs + "s";
        const h = Math.floor(secs / 3600);
        const m = Math.floor((secs % 3600) / 60);
        if (h === 0) return m + "m";
        if (m === 0) return h + "h";
        return h + "h " + m + "m";
    }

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
        spacing: 8

        // Top Bar: Hover Detail Pill + 5-Level Intensity Legend
        RowLayout {
            Layout.fillWidth: true

            Label {
                text: heatmap.hoveredSummary
                color: "#CBD5E1"
                font.pixelSize: 12
                Layout.fillWidth: true
            }

            RowLayout {
                spacing: 4
                Label { text: "Less"; color: "#64748B"; font.pixelSize: 11 }

                Repeater {
                    model: heatmap.intensityColors
                    delegate: Rectangle {
                        required property string modelData
                        width: 12
                        height: 12
                        radius: 2.5
                        color: modelData
                        border.color: "#232B3D"
                        border.width: 0.5
                    }
                }

                Label { text: "More"; color: "#64748B"; font.pixelSize: 11 }
            }
        }

        // Scrollable 53-Week Contribution Matrix
        Flickable {
            id: gridFlick
            Layout.fillWidth: true
            Layout.preferredHeight: matrixRow.implicitHeight + 4
            contentWidth: matrixRow.implicitWidth
            contentHeight: matrixRow.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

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
                spacing: 8

                // Weekday Y-Axis Labels (same 14px header + 6px gap as right column)
                Column {
                    spacing: 6

                    Item {
                        width: 28
                        height: 14
                    }

                    Column {
                        spacing: 4

                        Repeater {
                            model: ["Mon", "", "Wed", "", "Fri", "", "Sun"]
                            delegate: Item {
                                required property string modelData
                                width: 28
                                height: 14

                                Label {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData
                                    color: "#64748B"
                                    font.pixelSize: 10
                                }
                            }
                        }
                    }
                }

                // Month Headers + 53x7 Square Grid
                Column {
                    spacing: 6

                    // Month Header Row
                    Row {
                        spacing: 4
                        Repeater {
                            model: heatmap.monthLabels
                            delegate: Item {
                                required property string modelData
                                width: 14
                                height: 14

                                Label {
                                    text: modelData
                                    color: "#94A3B8"
                                    font.pixelSize: 10
                                    font.weight: Font.Medium
                                }
                            }
                        }
                    }

                    // 53 Weeks x 7 Days (Column-Major via Grid.TopToBottom)
                    Grid {
                        rows: 7
                        flow: Grid.TopToBottom
                        rowSpacing: 4
                        columnSpacing: 4

                        Repeater {
                            model: heatmap.cells

                            delegate: Rectangle {
                                required property var modelData
                                width: 14
                                height: 14
                                radius: 3
                                opacity: modelData.isFuture ? 0.22 : 1.0
                                color: heatmap.intensityColors[Math.max(0, Math.min(4, modelData.level))]
                                border.color: modelData.isToday ? "#38BDF8" : "#222A3B"
                                border.width: modelData.isToday ? 1.5 : 0.6

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: !modelData.isFuture
                                    hoverEnabled: true
                                    onEntered: {
                                        const secs = modelData.seconds !== undefined
                                            ? modelData.seconds
                                            : (modelData.minutes * 60);
                                        if (secs <= 0) {
                                            heatmap.hoveredSummary = modelData.formattedDate
                                                + " — No focus sessions logged";
                                        } else {
                                            heatmap.hoveredSummary = modelData.formattedDate
                                                + " — " + heatmap.formatDuration(secs)
                                                + " (" + modelData.hours.toFixed(2) + " hrs)";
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