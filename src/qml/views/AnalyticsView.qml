import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0
import "../components"

Item {
    id: analyticsView

    function formatMinutes(totalMinutes) {
        const mins = Math.max(0, Math.round(Number(totalMinutes) || 0));
        const h = Math.floor(mins / 60);
        const m = mins % 60;
        if (h === 0) return m + "m";
        if (m === 0) return h + "h";
        return h + "h " + m + "m";
    }

    function formatLoggedSeconds(totalSeconds) {
        const secs = Math.max(0, Math.round(Number(totalSeconds) || 0));
        if (secs === 0) return "0m";
        if (secs < 60) return secs + "s";
        return formatMinutes(Math.floor(secs / 60));
    }

    onVisibleChanged: {
        if (visible) {
            AnalyticsVM.refresh();
        }
    }

    Flickable {
        anchors.fill: parent
        anchors.margins: 24
        contentHeight: dashboardCol.implicitHeight
        clip: true

        ColumnLayout {
            id: dashboardCol
            width: parent.width
            spacing: 20

            // =================================================================
            // ROW 1: Top KPI Summary Cards
            // =================================================================
            RowLayout {
                Layout.fillWidth: true
                spacing: 16

                Repeater {
                    model: [
                        {
                            title: "FOCUS TIME (SELECTED RANGE)",
                            value: analyticsView.formatLoggedSeconds(Math.round(AnalyticsVM.totalHoursInRange * 3600)),
                            accent: "#6366F1"
                        },
                        {
                            title: "CURRENT STUDY STREAK",
                            value: AnalyticsVM.currentStreakDays + (AnalyticsVM.currentStreakDays === 1 ? " day" : " days"),
                            accent: "#10B981"
                        },
                        {
                            title: "LONGEST STREAK (1Y)",
                            value: AnalyticsVM.longestStreakDays + (AnalyticsVM.longestStreakDays === 1 ? " day" : " days"),
                            accent: "#38BDF8"
                        },
                        {
                            title: "ACTIVE STUDY DAYS (1Y)",
                            value: AnalyticsVM.activeDaysLastYear + " days",
                            accent: "#F59E0B"
                        }
                    ]

                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        height: 84
                        radius: 14
                        color: "#141822"
                        border.color: "#232A3B"

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: 6

                            RowLayout {
                                spacing: 6
                                Rectangle {
                                    width: 8
                                    height: 8
                                    radius: 4
                                    color: modelData.accent
                                }
                                Label {
                                    text: modelData.title
                                    color: "#94A3B8"
                                    font.pixelSize: 11
                                    font.weight: Font.Bold
                                    font.letterSpacing: 0.7
                                }
                            }

                            Label {
                                text: modelData.value
                                color: "#F8FAFC"
                                font.pixelSize: 24
                                font.weight: Font.DemiBold
                                font.features: ({ "tnum": 1 })
                            }
                        }
                    }
                }
            }

            // =================================================================
            // ROW 2: Subject Time Distribution (Left) + Exam Countdown (Right)
            // =================================================================
            RowLayout {
                Layout.fillWidth: true
                spacing: 20

                // Subject Distribution Card
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 60
                    height: 330
                    radius: 16
                    color: "#141822"
                    border.color: "#232A3B"

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 20
                        spacing: 14

                        RowLayout {
                            Layout.fillWidth: true

                            Label {
                                text: "Subject Time Distribution"
                                color: "#F8FAFC"
                                font.pixelSize: 18
                                font.weight: Font.DemiBold
                                Layout.fillWidth: true
                            }

                            // Timeframe Selector Pills
                            Rectangle {
                                implicitWidth: tfRow.implicitWidth + 8
                                implicitHeight: 32
                                radius: 16
                                color: "#0F121A"
                                border.color: "#252D40"

                                RowLayout {
                                    id: tfRow
                                    anchors.centerIn: parent
                                    spacing: 4

                                    Repeater {
                                        model: [
                                            { label: "All Time", idx: 0 },
                                            { label: "30 Days",  idx: 1 },
                                            { label: "7 Days",   idx: 2 }
                                        ]
                                        delegate: Rectangle {
                                            required property var modelData
                                            readonly property bool selected: AnalyticsVM.timeframeIndex === modelData.idx
                                            implicitWidth: tfLbl.implicitWidth + 18
                                            implicitHeight: 24
                                            radius: 12
                                            color: selected ? "#4F46E5" : "transparent"

                                            Label {
                                                id: tfLbl
                                                anchors.centerIn: parent
                                                text: modelData.label
                                                color: selected ? "#FFFFFF" : "#94A3B8"
                                                font.pixelSize: 11
                                                font.weight: Font.DemiBold
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: AnalyticsVM.timeframeIndex = modelData.idx
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        SubjectDonutChart {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            distributionModel: AnalyticsVM.subjectDistribution
                            totalHours: AnalyticsVM.totalHoursInRange
                        }
                    }
                }

                // Live Exam Countdown Widget Card
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 40
                    height: 330
                    radius: 16
                    color: "#141822"
                    border.color: "#232A3B"

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 20
                        spacing: 14

                        RowLayout {
                            Layout.fillWidth: true
                            Label {
                                text: "Exam Countdown"
                                color: "#F8FAFC"
                                font.pixelSize: 18
                                font.weight: Font.DemiBold
                                Layout.fillWidth: true
                            }
                            Label {
                                text: AnalyticsVM.upcomingExams.length + " upcoming"
                                color: "#94A3B8"
                                font.pixelSize: 12
                            }
                        }

                        ListView {
                            id: examList
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 10
                            model: AnalyticsVM.upcomingExams

                            Label {
                                anchors.centerIn: parent
                                visible: examList.count === 0
                                text: "No upcoming examinations.\nAdd an Examination reminder in Planner to track its countdown."
                                color: "#64748B"
                                font.pixelSize: 13
                                wrapMode: Text.WordWrap
                                width: parent.width - 24
                                horizontalAlignment: Text.AlignHCenter
                            }

                            delegate: ExamCountdownCard {
                                required property var modelData
                                width: examList.width
                                examData: modelData
                            }
                        }
                    }
                }
            }

            // =================================================================
            // ROW 3: Weekly Subject Goals Progress
            // =================================================================
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: goalsCol.implicitHeight + 40
                radius: 16
                color: "#141822"
                border.color: "#232A3B"

                ColumnLayout {
                    id: goalsCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 20
                    spacing: 14

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Label {
                            text: "Weekly Study Goals"
                            color: "#F8FAFC"
                            font.pixelSize: 18
                            font.weight: Font.DemiBold
                        }

                        Rectangle {
                            implicitWidth: weekRangeLbl.implicitWidth + 16
                            implicitHeight: 22
                            radius: 11
                            color: "#0F121A"
                            border.color: "#252D40"

                            Label {
                                id: weekRangeLbl
                                anchors.centerIn: parent
                                text: AnalyticsVM.weekRangeLabel
                                color: "#94A3B8"
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Label {
                            visible: AnalyticsVM.weeklyGoals.length > 0
                            text: AnalyticsVM.weeklyGoalsCompletedCount + "/" + AnalyticsVM.weeklyGoals.length
                                  + " met  •  "
                                  + analyticsView.formatLoggedSeconds(AnalyticsVM.weeklyGoalLoggedSeconds)
                                  + " / " + analyticsView.formatMinutes(AnalyticsVM.weeklyGoalTargetMinutes)
                                  + " (" + AnalyticsVM.weeklyGoalPercentage + "%)"
                            color: AnalyticsVM.weeklyGoalPercentage >= 100 ? "#34D399" : "#CBD5E1"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            font.features: ({ "tnum": 1 })
                        }
                    }

                    // Overall Weekly Progress Bar
                    Rectangle {
                        Layout.fillWidth: true
                        visible: AnalyticsVM.weeklyGoals.length > 0
                        height: 6
                        radius: 3
                        color: "#1B2232"

                        Rectangle {
                            width: parent.width * AnalyticsVM.weeklyGoalProgressRatio
                            height: parent.height
                            radius: 3
                            color: AnalyticsVM.weeklyGoalPercentage >= 100 ? "#10B981" : "#6366F1"

                            Behavior on width {
                                NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
                            }
                        }
                    }

                    Label {
                        visible: AnalyticsVM.weeklyGoals.length === 0
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        Layout.bottomMargin: 6
                        text: "No weekly goals set yet. Open Subjects and assign a Weekly Goal (m) to track your progress here."
                        color: "#64748B"
                        font.pixelSize: 13
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        visible: AnalyticsVM.weeklyGoals.length > 0
                        columns: dashboardCol.width >= 820 ? 2 : 1
                        columnSpacing: 14
                        rowSpacing: 12

                        Repeater {
                            model: AnalyticsVM.weeklyGoals

                            delegate: Rectangle {
                                required property var modelData
                                readonly property color accentColor: modelData.isCompleted ? "#10B981" : modelData.colorHex

                                Layout.fillWidth: true
                                implicitHeight: tileCol.implicitHeight + 24
                                radius: 12
                                color: "#10141E"
                                border.color: modelData.isCompleted ? "#065F46" : "#222A3B"
                                border.width: 1

                                ColumnLayout {
                                    id: tileCol
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 12
                                    spacing: 8

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Rectangle {
                                            width: 10
                                            height: 10
                                            radius: 5
                                            color: accentColor
                                        }

                                        Label {
                                            text: modelData.name
                                            color: "#F8FAFC"
                                            font.pixelSize: 14
                                            font.weight: Font.Medium
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }

                                        Rectangle {
                                            implicitWidth: pctLbl.implicitWidth + 14
                                            implicitHeight: 20
                                            radius: 10
                                            color: Qt.rgba(Qt.color(accentColor).r,
                                                           Qt.color(accentColor).g,
                                                           Qt.color(accentColor).b,
                                                           0.18)

                                            Label {
                                                id: pctLbl
                                                anchors.centerIn: parent
                                                text: modelData.isCompleted
                                                      ? (modelData.percentage > 100 ? "DONE • " + modelData.percentage + "%" : "DONE")
                                                      : modelData.percentage + "%"
                                                color: accentColor
                                                font.pixelSize: 10
                                                font.weight: Font.Bold
                                                font.features: ({ "tnum": 1 })
                                            }
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 8
                                        radius: 4
                                        color: "#1B2232"

                                        Rectangle {
                                            width: parent.width * modelData.ratio
                                            height: parent.height
                                            radius: 4
                                            color: accentColor

                                            Behavior on width {
                                                NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true

                                        Label {
                                            text: analyticsView.formatLoggedSeconds(modelData.loggedSeconds)
                                                  + " / " + analyticsView.formatMinutes(modelData.targetMinutes)
                                            color: "#CBD5E1"
                                            font.pixelSize: 12
                                            font.features: ({ "tnum": 1 })
                                            Layout.fillWidth: true
                                        }

                                        Label {
                                            text: modelData.isCompleted
                                                  ? "Target reached"
                                                  : analyticsView.formatMinutes(modelData.remainingMinutes) + " left"
                                            color: modelData.isCompleted ? "#34D399" : "#94A3B8"
                                            font.pixelSize: 11
                                            font.weight: modelData.isCompleted ? Font.Medium : Font.Normal
                                            font.features: ({ "tnum": 1 })
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // ROW 4: Annual GitHub-Style Activity Heatmap
            // =================================================================
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: heatmapCol.implicitHeight + 40
                radius: 16
                color: "#141822"
                border.color: "#232A3B"

                ColumnLayout {
                    id: heatmapCol
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 12

                    Label {
                        text: "Annual Study Consistency"
                        color: "#F8FAFC"
                        font.pixelSize: 18
                        font.weight: Font.DemiBold
                    }

                    ActivityHeatmap {
                        Layout.fillWidth: true
                        cells: AnalyticsVM.heatmapCells
                        monthLabels: AnalyticsVM.heatmapMonthLabels
                    }
                }
            }
        }
    }
}