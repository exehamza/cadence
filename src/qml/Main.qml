import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0
import "views"
import "components"

ApplicationWindow {
    id: root
    width: 1280
    height: 820
    minimumWidth: 980
    minimumHeight: 660
    visible: true
    title: "Cadence — Study & Productivity"
    color: Theme.bgCanvas

    property int activeTab: 0
    readonly property bool isWindowFullscreen: root.visibility === Window.FullScreen

    function toggleFullscreen() {
        if (root.visibility === Window.FullScreen) {
            root.showNormal();
        } else {
            root.showFullScreen();
        }
    }

    Shortcut {
        sequences: ["F11"]
        onActivated: root.toggleFullscreen()
    }

    Shortcut {
        sequences: ["Escape"]
        enabled: root.isWindowFullscreen
                 && !commandPalette.opened
                 && !subjectManagerModal.opened
        onActivated: root.showNormal()
    }

    Shortcut {
        sequences: ["Ctrl+K"]
        enabled: !subjectManagerModal.opened
        onActivated: {
            if (commandPalette.opened) commandPalette.close();
            else commandPalette.open();
        }
    }

    Shortcut {
        sequences: ["Ctrl+1"]
        enabled: !commandPalette.opened && !subjectManagerModal.opened
        onActivated: root.activeTab = 0
    }
    Shortcut {
        sequences: ["Ctrl+2"]
        enabled: !commandPalette.opened && !subjectManagerModal.opened
        onActivated: root.activeTab = 1
    }
    Shortcut {
        sequences: ["Ctrl+3"]
        enabled: !commandPalette.opened && !subjectManagerModal.opened
        onActivated: root.activeTab = 2
    }
    Shortcut {
        sequences: ["Ctrl+4"]
        enabled: !commandPalette.opened && !subjectManagerModal.opened
        onActivated: root.activeTab = 3
    }
    Shortcut {
        sequences: ["Ctrl+5"]
        enabled: !commandPalette.opened && !subjectManagerModal.opened
        onActivated: root.activeTab = 4
    }

    Shortcut {
        sequences: ["Space"]
        enabled: root.activeTab === 0
                 && !subjectManagerModal.opened
                 && !commandPalette.opened
                 && !timerView.blocksSpaceShortcut
                 && !(root.activeFocusItem instanceof TextInput)
                 && !(root.activeFocusItem instanceof AbstractButton)
        onActivated: FocusTimer.toggleStartPause()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Top Navigation Bar (auto-hides during distraction-free Fullscreen Focus)
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 54
            visible: !root.isWindowFullscreen
            color: Theme.bgVoid

            // Bottom chrome hairline
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: Theme.borderThin
                color: Theme.borderSubtle
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.space6
                anchors.rightMargin: Theme.space6
                spacing: Theme.space3 + 2

                Label {
                    text: "CADENCE"
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontTitle - 1
                    font.weight: Theme.weightBold
                    font.letterSpacing: 1.8
                }

                Item { Layout.preferredWidth: Theme.space2 }

                // Workspace Switcher (guaranteed width so horizontal ListView instantiates all 5 tabs)
                TabStrip {
                    id: workspaceTabs
                    variant: "underline"
                    Layout.fillHeight: true
                    Layout.preferredWidth: 468
                    currentValue: root.activeTab
                    items: [
                        { label: "Focus Timer", value: 0 },
                        { label: "Planner",     value: 1 },
                        { label: "Calendar",    value: 2 },
                        { label: "Analytics",   value: 3 },
                        { label: "Library",     value: 4 }
                    ]
                    onTabSelected: (value) => root.activeTab = value
                }

                Item { Layout.fillWidth: true }

                // Live Background Timer Pill when browsing Planner/Calendar/Analytics
                Rectangle {
                    id: livePill
                    visible: root.activeTab !== 0 && (FocusTimer.isRunning || FocusTimer.isPaused)
                    implicitWidth: livePillRow.implicitWidth + Theme.space5
                    implicitHeight: Theme.controlHeightMd
                    radius: Theme.radiusPill
                    color: livePillMouse.containsMouse ? Theme.bgHover : Theme.bgPane
                    border.width: Theme.borderThin
                    border.color: livePill.activeFocus ? Theme.borderFocus : FocusTimer.activeSubjectColor
                    activeFocusOnTab: true

                    Keys.onReturnPressed: (event) => {
                        root.activeTab = 0;
                        event.accepted = true;
                    }
                    Keys.onEnterPressed: (event) => {
                        root.activeTab = 0;
                        event.accepted = true;
                    }
                    Keys.onSpacePressed: (event) => {
                        root.activeTab = 0;
                        event.accepted = true;
                    }

                    RowLayout {
                        id: livePillRow
                        anchors.centerIn: parent
                        spacing: Theme.space2

                        Rectangle {
                            width: 8
                            height: 8
                            radius: Theme.radiusPill
                            color: FocusTimer.isRunning ? Theme.success : Theme.warning
                        }

                        Label {
                            text: FocusTimer.formattedTime + " • " + FocusTimer.activeSubjectName
                            color: Theme.textPrimary
                            font.pixelSize: Theme.fontMd
                            font.weight: Theme.weightSemiBold
                            font.features: ({ "tnum": 1 })
                        }
                    }

                    MouseArea {
                        id: livePillMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activeTab = 0
                    }
                }

                // Command Palette Trigger
                Button {
                    id: commandsBtn
                    implicitHeight: Theme.controlHeightMd
                    leftPadding: Theme.space3
                    rightPadding: Theme.space3
                    onClicked: commandPalette.open()

                    background: Rectangle {
                        radius: Theme.radiusSm
                        color: commandsBtn.down
                               ? Theme.bgActive
                               : (commandsBtn.hovered ? Theme.bgHover : Theme.bgSurface)
                        border.width: Theme.borderThin
                        border.color: commandsBtn.activeFocus ? Theme.borderFocus : Theme.borderDefault
                    }

                    contentItem: RowLayout {
                        spacing: Theme.space2

                        Label {
                            text: "Commands"
                            color: Theme.textSecondary
                            font.pixelSize: Theme.fontMd
                            font.weight: Theme.weightMedium
                        }

                        Rectangle {
                            implicitWidth: cmdKeyLbl.implicitWidth + 8
                            implicitHeight: 18
                            radius: Theme.radiusXs
                            color: Theme.bgCanvas
                            border.width: Theme.borderThin
                            border.color: Theme.borderSubtle

                            Label {
                                id: cmdKeyLbl
                                anchors.centerIn: parent
                                text: "Ctrl+K"
                                color: Theme.textMuted
                                font.pixelSize: Theme.fontXs
                                font.weight: Theme.weightMedium
                            }
                        }
                    }
                }

                Button {
                    id: subjectsBtn
                    implicitHeight: Theme.controlHeightMd
                    leftPadding: Theme.space3
                    rightPadding: Theme.space3
                    text: "Subjects (" + SubjectModel.count + ")"
                    onClicked: subjectManagerModal.open()

                    background: Rectangle {
                        radius: Theme.radiusSm
                        color: subjectsBtn.down
                               ? Theme.bgActive
                               : (subjectsBtn.hovered ? Theme.bgHover : Theme.bgSurface)
                        border.width: Theme.borderThin
                        border.color: subjectsBtn.activeFocus ? Theme.borderFocus : Theme.borderDefault
                    }

                    contentItem: Label {
                        text: subjectsBtn.text
                        color: Theme.textPrimary
                        font.pixelSize: Theme.fontMd
                        font.weight: Theme.weightMedium
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }

        // Persistent Workspace Stack
        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: root.activeTab

            TimerView {
                id: timerView
                isFullscreen: root.isWindowFullscreen
                onToggleFullscreenRequested: root.toggleFullscreen()
            }

            PlannerView {}

            CalendarView {}

            AnalyticsView {}

            LibraryView {
                id: libraryView
            }
        }
    }

    SubjectManagerDialog {
        id: subjectManagerModal
    }

    CommandModal {
        id: commandPalette
        searchMode: true
        preferredWidth: 500
        searchPlaceholder: "Jump to view or run a command..."
        commands: [
            { id: "nav_timer",       category: "Navigate", label: "Go to Focus Timer",             shortcut: "Ctrl+1" },
            { id: "nav_planner",     category: "Navigate", label: "Go to Planner",                 shortcut: "Ctrl+2" },
            { id: "nav_calendar",    category: "Navigate", label: "Go to Calendar",                shortcut: "Ctrl+3" },
            { id: "nav_analytics",   category: "Navigate", label: "Go to Analytics",               shortcut: "Ctrl+4" },
            { id: "nav_library",     category: "Navigate", label: "Go to Library",                 shortcut: "Ctrl+5" },
            { id: "library_add",     category: "Library",  label: "Add PDFs to Library" },
            { id: "timer_toggle",    category: "Timer",    label: "Start / Pause Focus Timer",     shortcut: "Space" },
            { id: "timer_drawer",    category: "Timer",    label: "Toggle Backdrop & Audio Studio" },
            { id: "timer_mode_pomo", category: "Timer",    label: "Switch to Pomodoro Mode" },
            { id: "timer_mode_flow", category: "Timer",    label: "Switch to Flowtime Mode" },
            { id: "cal_today",       category: "Calendar", label: "Jump to Today" },
            { id: "cal_month",       category: "Calendar", label: "Switch to Month View" },
            { id: "cal_week",        category: "Calendar", label: "Switch to Week View" },
            { id: "open_subjects",   category: "Manage",   label: "Open Subjects Manager" },
            { id: "toggle_fs",       category: "Window",   label: "Toggle Fullscreen",             shortcut: "F11" }
        ]
        onCommandTriggered: (commandId) => {
            switch (commandId) {
            case "nav_timer":       root.activeTab = 0; break;
            case "nav_planner":     root.activeTab = 1; break;
            case "nav_calendar":    root.activeTab = 2; break;
            case "nav_analytics":   root.activeTab = 3; break;
            case "nav_library":     root.activeTab = 4; break;
            case "library_add":     root.activeTab = 4; libraryView.openImportDialog(); break;
            case "timer_toggle":    FocusTimer.toggleStartPause(); break;
            case "timer_drawer":    root.activeTab = 0; timerView.drawerOpen = !timerView.drawerOpen; break;
            case "timer_mode_pomo": root.activeTab = 0; FocusTimer.mode = FocusTimer.Pomodoro; break;
            case "timer_mode_flow": root.activeTab = 0; FocusTimer.mode = FocusTimer.Flowtime; break;
            case "cal_today":       root.activeTab = 2; CalendarVM.goToToday(); break;
            case "cal_month":       root.activeTab = 2; CalendarVM.viewMode = CalendarVM.MonthView; break;
            case "cal_week":        root.activeTab = 2; CalendarVM.viewMode = CalendarVM.WeekView; break;
            case "open_subjects":   subjectManagerModal.open(); break;
            case "toggle_fs":       root.toggleFullscreen(); break;
            }
        }
    }
}