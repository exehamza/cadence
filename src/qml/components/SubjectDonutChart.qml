import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0

Item {
    id: root

    property var distributionModel: []
    property real totalHours: 0.0
    property int hoveredIndex: -1

    readonly property color trackColor: Theme.bgActive

    function itemSeconds(item) {
        if (!item) return 0;
        return item.seconds !== undefined ? item.seconds : Math.round((Number(item.hours) || 0) * 3600);
    }

    onDistributionModelChanged: donutCanvas.requestPaint()
    onTotalHoursChanged: donutCanvas.requestPaint()
    onHoveredIndexChanged: donutCanvas.requestPaint()
    onTrackColorChanged: donutCanvas.requestPaint()
    onWidthChanged: donutCanvas.requestPaint()

    RowLayout {
        anchors.fill: parent
        spacing: Theme.space6

        // Left: Hardware-Accelerated Canvas Donut Ring
        Item {
            Layout.preferredWidth: 230
            Layout.preferredHeight: 230
            Layout.alignment: Qt.AlignVCenter

            Canvas {
                id: donutCanvas
                anchors.fill: parent
                antialiasing: true
                renderStrategy: Canvas.Threaded

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();

                    const cx = width / 2;
                    const cy = height / 2;
                    const baseThickness = 24;
                    const radius = Math.min(cx, cy) - baseThickness - 6;

                    // Base ring track
                    ctx.beginPath();
                    ctx.arc(cx, cy, radius, 0, Math.PI * 2, false);
                    ctx.strokeStyle = root.trackColor;
                    ctx.lineWidth = baseThickness;
                    ctx.stroke();

                    const items = root.distributionModel;
                    if (!items || items.length === 0 || Math.round(root.totalHours * 3600) <= 0) {
                        return;
                    }

                    let activeSlices = 0;
                    for (let i = 0; i < items.length; ++i) {
                        if (root.itemSeconds(items[i]) > 0) activeSlices++;
                    }

                    const gapAngle = activeSlices > 1 ? 0.025 : 0.0;
                    let startAngle = -Math.PI / 2;

                    for (let i = 0; i < items.length; ++i) {
                        const share = (Number(items[i].percentage) || 0) / 100.0;
                        if (share <= 0.0001) continue;

                        const sweep = Math.max(0.01, (Math.PI * 2 * share) - gapAngle);
                        const endAngle = startAngle + sweep;
                        const isHovered = (root.hoveredIndex === i);

                        ctx.beginPath();
                        ctx.arc(cx, cy, radius, startAngle, endAngle, false);
                        ctx.strokeStyle = items[i].colorHex;
                        ctx.lineWidth = isHovered ? baseThickness + 5 : baseThickness;
                        ctx.lineCap = "butt";
                        ctx.stroke();

                        startAngle += (Math.PI * 2 * share);
                    }
                }
            }

            // Center Readout
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 2

                Label {
                    id: centerValueLbl
                    Layout.alignment: Qt.AlignHCenter
                    text: {
                        if (root.hoveredIndex >= 0 && root.hoveredIndex < root.distributionModel.length) {
                            return Theme.formatDuration(root.itemSeconds(root.distributionModel[root.hoveredIndex]));
                        }
                        return Theme.formatDuration(Math.round(root.totalHours * 3600));
                    }
                    color: Theme.textPrimary
                    font.pixelSize: centerValueLbl.text.length >= 7
                                    ? Theme.fontHeading + 3
                                    : (centerValueLbl.text.length >= 5 ? Theme.fontDisplay : Theme.fontHero)
                    font.weight: Theme.weightSemiBold
                    font.features: ({ "tnum": 1 })
                }

                Label {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.maximumWidth: 130
                    text: {
                        if (root.hoveredIndex >= 0 && root.hoveredIndex < root.distributionModel.length) {
                            return root.distributionModel[root.hoveredIndex].name;
                        }
                        return "TOTAL FOCUS";
                    }
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontSm
                    font.weight: Theme.weightBold
                    font.letterSpacing: Theme.letterSpacingLabel
                    elide: Text.ElideRight
                }
            }
        }

        // Right: Interactive Color-Coded Subject Breakdown Bars
        ListView {
            id: legendList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Theme.space2 + 2
            model: root.distributionModel
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ThinScrollBar {}

            Label {
                anchors.centerIn: parent
                visible: legendList.count === 0
                text: "No subjects created yet. Add a subject and log a focus session to see analytics."
                color: Theme.textMuted
                font.pixelSize: Theme.fontBase
                wrapMode: Text.WordWrap
                width: parent.width - Theme.space6
                horizontalAlignment: Text.AlignHCenter
            }

            delegate: Rectangle {
                id: legendRow
                required property var modelData
                required property int index

                readonly property bool isHighlighted: root.hoveredIndex === legendRow.index

                width: legendList.width
                height: Theme.rowHeight + 6
                radius: Theme.radiusLg - 1
                color: legendRow.isHighlighted ? Theme.bgHover : Theme.bgPaneAlt
                border.width: Theme.borderThin
                border.color: {
                    if (legendRow.isHighlighted) return legendRow.modelData.colorHex;
                    if (legendRow.activeFocus) return Theme.borderFocus;
                    return Theme.borderSubtle;
                }
                activeFocusOnTab: true

                Behavior on color {
                    ColorAnimation { duration: Theme.durationFast }
                }

                onActiveFocusChanged: {
                    if (legendRow.activeFocus) {
                        root.hoveredIndex = legendRow.index;
                    } else if (root.hoveredIndex === legendRow.index) {
                        root.hoveredIndex = -1;
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.hoveredIndex = legendRow.index
                    onExited: if (root.hoveredIndex === legendRow.index) root.hoveredIndex = -1
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.space3
                    anchors.rightMargin: Theme.space3
                    anchors.topMargin: Theme.space2 - 1
                    anchors.bottomMargin: Theme.space2 - 1
                    spacing: Theme.space1 + 1

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.space2

                        Rectangle {
                            width: 10
                            height: 10
                            radius: Theme.radiusPill
                            color: legendRow.modelData.colorHex
                        }

                        Label {
                            Layout.fillWidth: true
                            text: legendRow.modelData.name
                            color: Theme.textPrimary
                            font.pixelSize: Theme.fontBase
                            font.weight: Theme.weightMedium
                            elide: Text.ElideRight
                        }

                        Label {
                            text: Theme.formatDuration(root.itemSeconds(legendRow.modelData))
                                  + " (" + Math.round(Number(legendRow.modelData.percentage) || 0) + "%)"
                            color: Theme.textSecondary
                            font.pixelSize: Theme.fontMd
                            font.features: ({ "tnum": 1 })
                        }
                    }

                    // Proportional Progress Bar
                    Rectangle {
                        Layout.fillWidth: true
                        height: 5
                        radius: Theme.radiusPill
                        color: Theme.bgActive

                        Rectangle {
                            width: parent.width * Math.min(1.0, (Number(legendRow.modelData.percentage) || 0) / 100.0)
                            height: parent.height
                            radius: Theme.radiusPill
                            color: legendRow.modelData.colorHex
                        }
                    }
                }
            }
        }
    }
}