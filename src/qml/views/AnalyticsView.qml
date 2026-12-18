import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0
import "../components"

Item {
    id: analyticsView

    onVisibleChanged: {
        if (visible) {
            AnalyticsVM.refresh();
        }
    }

    Flickable {
        id: pageFlick
        anchors.fill: parent
        anchors.leftMargin: Theme.space6
        anchors.topMargin: Theme.space6
        anchors.bottomMargin: Theme.space6
        anchors.rightMargin: Theme.space3
        contentWidth: width
        contentHeight: dashboardCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ThinScrollBar {}

        ColumnLayout {
            id: dashboardCol
            width: pageFlick.width - Theme.space3
            spacing: Theme.space5

            // =================================================================
            // ROW 1: Top KPI Summary Cards
            // =================================================================
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space4

                Repeater {
                    model: [
                        {
                            title: "FOCUS TIME (SELECTED RANGE)",
                            value: Theme.formatDuration(Math.round(AnalyticsVM.totalHoursInRange * 3600)),
                            accent: Theme.accent
                        },
                        {
                            title: "CURRENT STUDY STREAK",
                            value: AnalyticsVM.currentStreakDays + (AnalyticsVM.currentStreakDays === 1 ? " day" : " days"),
                            accent: Theme.success
                        },
                        {
                            title: "LONGEST STREAK (1Y)",
                            value: AnalyticsVM.longestStreakDays + (AnalyticsVM.longestStreakDays === 1 ? " day" : " days"),
                            accent: Theme.info
                        },
                        {
                            title: "ACTIVE STUDY DAYS (1Y)",
                            value: AnalyticsVM.activeDaysLastYear + " days",
                            accent: Theme.warning
                        }
                    ]

                    delegate: ObsidianPane {
                        id: kpiCard
                        required property var modelData

                        Layout.fillWidth: true
                        Layout.preferredWidth: 100
                        padding: Theme.space4
                        contentSpacing: Theme.space1 + 2

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.space1 + 2

                            Rectangle {
                                width: 8
                                height: 8
                                radius: Theme.radiusPill
                                color: kpiCard.modelData.accent
                            }

                            Label {
                                Layout.fillWidth: true
                                text: kpiCard.modelData.title
                                color: Theme.textSecondary
                                font.pixelSize: Theme.fontSm
                                font.weight: Theme.weightBold
                                font.letterSpacing: Theme.letterSpacingLabel
                                elide: Text.ElideRight
                            }
                        }

                        Label {
                            Layout.fillWidth: true
                            text: kpiCard.modelData.value
                            color: Theme.textPrimary
                            font.pixelSize: Theme.fontDisplay
                            font.weight: Theme.weightSemiBold
                            font.features: ({ "tnum": 1 })
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            // =================================================================
            // ROW 2: Subject Time Distribution (Left) + Exam Countdown (Right)
            // =================================================================
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space5

                // Subject Distribution Card
                ObsidianPane {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 60
                    Layout.preferredHeight: 336
                    Layout.minimumHeight: 336
                    padding: Theme.space5
                    contentSpacing: Theme.space3 + 2
                    title: "Subject Time Distribution"
                    showHeaderDivider: true

                    headerActions: TabStrip {
                        id: timeframeStrip
                        variant: "pill"
                        Layout.preferredWidth: 222
                        Layout.minimumWidth: 222
                        currentValue: AnalyticsVM.timeframeIndex
                        items: [
                            { label: "All Time", value: 0 },
                            { label: "30 Days",  value: 1 },
                            { label: "7 Days",   value: 2 }
                        ]
                        onTabSelected: (value) => AnalyticsVM.timeframeIndex = value
                    }

                    SubjectDonutChart {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        distributionModel: AnalyticsVM.subjectDistribution
                        totalHours: AnalyticsVM.totalHoursInRange
                    }
                }

                // Live Exam Countdown Widget Card
                ObsidianPane {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 40
                    Layout.preferredHeight: 336
                    Layout.minimumHeight: 336
                    padding: Theme.space5
                    contentSpacing: Theme.space3 + 2
                    title: "Exam Countdown"
                    showHeaderDivider: true

                    headerActions: Label {
                        text: AnalyticsVM.upcomingExams.length + " upcoming"
                        color: Theme.textSecondary
                        font.pixelSize: Theme.fontMd
                        font.features: ({ "tnum": 1 })
                    }

                    ListView {
                        id: examList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: Theme.space2 + 2
                        model: AnalyticsVM.upcomingExams
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ThinScrollBar {}

                        Label {
                            anchors.centerIn: parent
                            visible: examList.count === 0
                            text: "No upcoming examinations.\nAdd an Examination reminder in Planner to track its countdown."
                            color: Theme.textMuted
                            font.pixelSize: Theme.fontBase
                            wrapMode: Text.WordWrap
                            width: parent.width - Theme.space6
                            horizontalAlignment: Text.AlignHCenter
                        }

                        delegate: ExamCountdownCard {
                            id: examCard
                            required property var modelData
                            width: examList.width
                            examData: examCard.modelData
                        }
                    }
                }
            }

            // =================================================================
            // ROW 3: Weekly Subject Goals Progress
            // =================================================================
            ObsidianPane {
                Layout.fillWidth: true
                padding: Theme.space5
                contentSpacing: Theme.space3 + 2
                title: "Weekly Study Goals"
                subtitle: AnalyticsVM.weekRangeLabel
                showHeaderDivider: true

                headerActions: Label {
                    visible: AnalyticsVM.weeklyGoals.length > 0
                    text: AnalyticsVM.weeklyGoalsCompletedCount + "/" + AnalyticsVM.weeklyGoals.length
                          + " met  •  "
                          + Theme.formatDuration(AnalyticsVM.weeklyGoalLoggedSeconds)
                          + " / " + Theme.formatMinutes(AnalyticsVM.weeklyGoalTargetMinutes)
                          + " (" + AnalyticsVM.weeklyGoalPercentage + "%)"
                    color: AnalyticsVM.weeklyGoalPercentage >= 100 ? Theme.success : Theme.textSecondary
                    font.pixelSize: Theme.fontMd
                    font.weight: Theme.weightMedium
                    font.features: ({ "tnum": 1 })
                }

                // Overall Weekly Progress Bar
                Rectangle {
                    Layout.fillWidth: true
                    visible: AnalyticsVM.weeklyGoals.length > 0
                    height: 6
                    radius: Theme.radiusPill
                    color: Theme.bgActive

                    Rectangle {
                        readonly property real clampedRatio: Math.max(0, Math.min(1, Number(AnalyticsVM.weeklyGoalProgressRatio) || 0))
                        width: parent.width * clampedRatio
                        height: parent.height
                        radius: Theme.radiusPill
                        color: AnalyticsVM.weeklyGoalPercentage >= 100 ? Theme.success : Theme.accent

                        Behavior on width {
                            NumberAnimation { duration: Theme.durationSlow; easing.type: Easing.OutCubic }
                        }
                    }
                }

                Label {
                    visible: AnalyticsVM.weeklyGoals.length === 0
                    Layout.fillWidth: true
                    Layout.topMargin: Theme.space2
                    Layout.bottomMargin: Theme.space2
                    text: "No weekly goals set yet. Open Subjects and assign a Weekly Goal (m) to track your progress here."
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontBase
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }

                GridLayout {
                    Layout.fillWidth: true
                    visible: AnalyticsVM.weeklyGoals.length > 0
                    columns: dashboardCol.width >= 820 ? 2 : 1
                    columnSpacing: Theme.space3 + 2
                    rowSpacing: Theme.space3

                    Repeater {
                        model: AnalyticsVM.weeklyGoals

                        delegate: Rectangle {
                            id: goalTile
                            required property var modelData
                            readonly property color accentColor: goalTile.modelData.isCompleted
                                ? Theme.success
                                : goalTile.modelData.colorHex

                            Layout.fillWidth: true
                            implicitHeight: tileCol.implicitHeight + Theme.space3 * 2
                            radius: Theme.radiusLg
                            color: Theme.bgPaneAlt
                            border.color: goalTile.modelData.isCompleted
                                          ? Theme.alpha(Theme.success, 0.55)
                                          : Theme.borderSubtle
                            border.width: Theme.borderThin

                            ColumnLayout {
                                id: tileCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: Theme.space3
                                spacing: Theme.space2

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.space2

                                    Rectangle {
                                        width: 10
                                        height: 10
                                        radius: Theme.radiusPill
                                        color: goalTile.accentColor
                                    }

                                    Label {
                                        Layout.fillWidth: true
                                        text: goalTile.modelData.name
                                        color: Theme.textPrimary
                                        font.pixelSize: Theme.fontLg
                                        font.weight: Theme.weightMedium
                                        elide: Text.ElideRight
                                    }

                                    Rectangle {
                                        implicitWidth: pctLbl.implicitWidth + Theme.space3 + 2
                                        implicitHeight: 20
                                        radius: Theme.radiusPill
                                        color: Theme.alpha(goalTile.accentColor, 0.16)

                                        Label {
                                            id: pctLbl
                                            anchors.centerIn: parent
                                            text: goalTile.modelData.isCompleted
                                                  ? (goalTile.modelData.percentage > 100
                                                     ? "DONE • " + goalTile.modelData.percentage + "%"
                                                     : "DONE")
                                                  : goalTile.modelData.percentage + "%"
                                            color: goalTile.accentColor
                                            font.pixelSize: Theme.fontXs
                                            font.weight: Theme.weightBold
                                            font.features: ({ "tnum": 1 })
                                        }
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 8
                                    radius: Theme.radiusPill
                                    color: Theme.bgActive

                                    Rectangle {
                                        readonly property real clampedRatio: Math.max(0, Math.min(1, Number(goalTile.modelData.ratio) || 0))
                                        width: parent.width * clampedRatio
                                        height: parent.height
                                        radius: Theme.radiusPill
                                        color: goalTile.accentColor

                                        Behavior on width {
                                            NumberAnimation { duration: Theme.durationSlow; easing.type: Easing.OutCubic }
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true

                                    Label {
                                        Layout.fillWidth: true
                                        text: Theme.formatDuration(goalTile.modelData.loggedSeconds)
                                              + " / " + Theme.formatMinutes(goalTile.modelData.targetMinutes)
                                        color: Theme.textSecondary
                                        font.pixelSize: Theme.fontMd
                                        font.features: ({ "tnum": 1 })
                                    }

                                    Label {
                                        text: goalTile.modelData.isCompleted
                                              ? "Target reached"
                                              : Theme.formatMinutes(goalTile.modelData.remainingMinutes) + " left"
                                        color: goalTile.modelData.isCompleted ? Theme.success : Theme.textSecondary
                                        font.pixelSize: Theme.fontSm
                                        font.weight: goalTile.modelData.isCompleted ? Theme.weightMedium : Theme.weightNormal
                                        font.features: ({ "tnum": 1 })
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
            ObsidianPane {
                Layout.fillWidth: true
                padding: Theme.space5
                contentSpacing: Theme.space3
                title: "Annual Study Consistency"
                showHeaderDivider: true

                ActivityHeatmap {
                    Layout.fillWidth: true
                    cells: AnalyticsVM.heatmapCells
                    monthLabels: AnalyticsVM.heatmapMonthLabels
                }
            }
        }
    }
}