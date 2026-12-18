import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0
import "../components"

Item {
    id: calendarView

    property var pendingDeleteEventId: -1

    onVisibleChanged: {
        if (!visible) {
            pendingDeleteEventId = -1;
        }
    }

    Connections {
        target: CalendarVM
        function onSelectedDateChanged() { calendarView.pendingDeleteEventId = -1; }
        function onViewModeChanged() { calendarView.pendingDeleteEventId = -1; }
        function onGridChanged() { calendarView.pendingDeleteEventId = -1; }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.space6
        spacing: Theme.space5

        // =====================================================================
        // LEFT / CENTER: Monthly & Weekly Unified Grid
        // =====================================================================
        ObsidianPane {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 72
            padding: Theme.space5
            contentSpacing: Theme.space3

            // Calendar Navigation Header
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space2

                Button {
                    id: prevPeriodBtn
                    implicitWidth: Theme.controlHeightMd
                    implicitHeight: Theme.controlHeightMd
                    padding: 0
                    text: "‹"
                    onClicked: CalendarVM.previousPeriod()
                    background: Rectangle {
                        radius: Theme.radiusSm
                        color: prevPeriodBtn.down
                               ? Theme.bgActive
                               : (prevPeriodBtn.hovered ? Theme.bgHover : Theme.bgSurface)
                        border.width: Theme.borderThin
                        border.color: prevPeriodBtn.activeFocus ? Theme.borderFocus : Theme.borderDefault
                    }
                    contentItem: Label {
                        text: prevPeriodBtn.text
                        color: Theme.textPrimary
                        font.pixelSize: Theme.fontTitle
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                Button {
                    id: todayBtn
                    implicitHeight: Theme.controlHeightMd
                    leftPadding: Theme.space3
                    rightPadding: Theme.space3
                    text: "Today"
                    onClicked: CalendarVM.goToToday()
                    background: Rectangle {
                        radius: Theme.radiusSm
                        color: todayBtn.down
                               ? Theme.bgActive
                               : (todayBtn.hovered ? Theme.bgHover : Theme.bgSurface)
                        border.width: Theme.borderThin
                        border.color: todayBtn.activeFocus ? Theme.borderFocus : Theme.borderDefault
                    }
                    contentItem: Label {
                        text: todayBtn.text
                        color: Theme.textPrimary
                        font.pixelSize: Theme.fontMd
                        font.weight: Theme.weightMedium
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                Button {
                    id: nextPeriodBtn
                    implicitWidth: Theme.controlHeightMd
                    implicitHeight: Theme.controlHeightMd
                    padding: 0
                    text: "›"
                    onClicked: CalendarVM.nextPeriod()
                    background: Rectangle {
                        radius: Theme.radiusSm
                        color: nextPeriodBtn.down
                               ? Theme.bgActive
                               : (nextPeriodBtn.hovered ? Theme.bgHover : Theme.bgSurface)
                        border.width: Theme.borderThin
                        border.color: nextPeriodBtn.activeFocus ? Theme.borderFocus : Theme.borderDefault
                    }
                    contentItem: Label {
                        text: nextPeriodBtn.text
                        color: Theme.textPrimary
                        font.pixelSize: Theme.fontTitle
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                Label {
                    Layout.fillWidth: true
                    leftPadding: Theme.space2
                    text: CalendarVM.headerTitle
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontHeading + 2
                    font.weight: Theme.weightSemiBold
                    elide: Text.ElideRight
                }

                TabStrip {
                    id: viewModeStrip
                    variant: "pill"
                    currentValue: CalendarVM.viewMode
                    items: [
                        { label: "Month", value: CalendarVM.MonthView },
                        { label: "Week",  value: CalendarVM.WeekView }
                    ]
                    onTabSelected: (value) => CalendarVM.viewMode = value
                }
            }

            // Weekday Column Headers
            GridLayout {
                Layout.fillWidth: true
                columns: 7
                columnSpacing: Theme.space1 + 2

                Repeater {
                    model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
                    delegate: Label {
                        required property string modelData
                        Layout.fillWidth: true
                        text: modelData
                        color: Theme.textMuted
                        font.pixelSize: Theme.fontMd
                        font.weight: Theme.weightSemiBold
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }

            // Calendar Cells Grid (42 cells in MonthView, 7 tall columns in WeekView)
            GridLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                columns: 7
                columnSpacing: Theme.space1 + 2
                rowSpacing: Theme.space1 + 2

                Repeater {
                    model: CalendarVM.dayCells

                    delegate: Rectangle {
                        id: dayCell
                        required property var modelData

                        readonly property bool inActiveRange: modelData.isCurrentMonth
                                                              || CalendarVM.viewMode === CalendarVM.WeekView

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Theme.radiusMd
                        color: {
                            if (modelData.isSelected) return Theme.bgSelected;
                            if (dayMouse.containsMouse) return Theme.bgHover;
                            return dayCell.inActiveRange ? Theme.bgPaneAlt : Theme.bgVoid;
                        }
                        border.width: Theme.borderThin
                        border.color: {
                            if (modelData.isSelected) return Theme.borderFocus;
                            if (modelData.isToday) return Theme.info;
                            return Theme.borderSubtle;
                        }

                        Behavior on color {
                            ColorAnimation { duration: Theme.durationFast }
                        }

                        MouseArea {
                            id: dayMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: CalendarVM.selectedDateIso = dayCell.modelData.dateIso
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Theme.space2 - 1
                            spacing: Theme.space1

                            RowLayout {
                                Layout.fillWidth: true

                                Rectangle {
                                    width: 24
                                    height: 24
                                    radius: Theme.radiusPill
                                    color: dayCell.modelData.isToday ? Theme.info : "transparent"

                                    Label {
                                        anchors.centerIn: parent
                                        text: dayCell.modelData.dayNumber
                                        color: {
                                            if (dayCell.modelData.isToday) return Theme.bgVoid;
                                            return dayCell.inActiveRange ? Theme.textPrimary : Theme.textDisabled;
                                        }
                                        font.pixelSize: Theme.fontMd
                                        font.weight: dayCell.modelData.isToday ? Theme.weightBold : Theme.weightMedium
                                        font.features: ({ "tnum": 1 })
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                Label {
                                    visible: dayCell.modelData.items.length > 0
                                    text: dayCell.modelData.items.length
                                    color: Theme.textMuted
                                    font.pixelSize: Theme.fontXs
                                    font.features: ({ "tnum": 1 })
                                }
                            }

                            // Unified Color-Coded Pills
                            Repeater {
                                model: {
                                    const maxVisible = CalendarVM.viewMode === CalendarVM.WeekView ? 12 : 3;
                                    return dayCell.modelData.items.slice(0, maxVisible);
                                }

                                delegate: Rectangle {
                                    id: pillItem
                                    required property var modelData
                                    Layout.fillWidth: true
                                    height: CalendarVM.viewMode === CalendarVM.WeekView ? 34 : 19
                                    radius: Theme.radiusXs + 1
                                    color: Theme.alpha(pillItem.modelData.colorHex, 0.2)
                                    border.color: pillItem.modelData.colorHex
                                    border.width: Theme.borderThin

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Theme.space1 + 2
                                        anchors.rightMargin: Theme.space1 + 1
                                        spacing: Theme.space1

                                        Label {
                                            Layout.fillWidth: true
                                            text: pillItem.modelData.title
                                            color: Theme.textPrimary
                                            font.pixelSize: Theme.fontXs
                                            font.weight: Theme.weightMedium
                                            font.strikeout: pillItem.modelData.isCompleted
                                            elide: Text.ElideRight
                                        }
                                    }
                                }
                            }

                            Label {
                                visible: CalendarVM.viewMode === CalendarVM.MonthView
                                         && dayCell.modelData.items.length > 3
                                text: "+" + (dayCell.modelData.items.length - 3) + " more"
                                color: Theme.textSecondary
                                font.pixelSize: Theme.fontXs
                            }

                            Item { Layout.fillHeight: true }
                        }
                    }
                }
            }
        }

        // =====================================================================
        // RIGHT PANE: Selected Day Agenda Inspector
        // =====================================================================
        ObsidianPane {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 28
            padding: Theme.space5
            contentSpacing: Theme.space3
            title: CalendarVM.selectedDateFormatted
            subtitle: "Day Agenda"
            showHeaderDivider: true

            headerActions: Button {
                id: addEventBtn
                implicitHeight: Theme.controlHeightMd
                leftPadding: Theme.space3
                rightPadding: Theme.space3
                text: "+ Event"
                onClicked: {
                    calendarView.pendingDeleteEventId = -1;
                    addEventModal.openForCreate(CalendarVM.selectedDateIso);
                }
                background: Rectangle {
                    radius: Theme.radiusSm
                    color: addEventBtn.down
                           ? Theme.accentPressed
                           : (addEventBtn.hovered ? Theme.accentHover : Theme.accent)
                    border.width: addEventBtn.activeFocus ? Theme.borderThin : 0
                    border.color: Theme.textPrimary
                }
                contentItem: Label {
                    text: addEventBtn.text
                    color: Theme.textOnAccent
                    font.pixelSize: Theme.fontMd
                    font.weight: Theme.weightSemiBold
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            ListView {
                id: agendaList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: Theme.space2 + 2
                model: CalendarVM.selectedDayItems
                ScrollBar.vertical: ThinScrollBar {}

                Label {
                    anchors.centerIn: parent
                    visible: agendaList.count === 0
                    text: "Nothing scheduled for this day."
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontBase
                }

                delegate: Rectangle {
                    id: agendaRow
                    required property var modelData
                    readonly property bool isPendingDelete: !modelData.isReminder
                                                            && calendarView.pendingDeleteEventId === modelData.itemId

                    width: agendaList.width
                    height: 68
                    radius: Theme.radiusMd
                    color: agendaRow.isPendingDelete ? Theme.dangerMuted : Theme.bgSurface
                    border.width: Theme.borderThin
                    border.color: agendaRow.isPendingDelete ? Theme.danger : Theme.borderSubtle

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.space3
                        anchors.rightMargin: Theme.space2 + 2
                        spacing: Theme.space2

                        Rectangle {
                            width: 4
                            height: 42
                            radius: Theme.radiusPill
                            color: agendaRow.modelData.colorHex
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 3

                            Label {
                                Layout.fillWidth: true
                                text: agendaRow.modelData.title
                                color: agendaRow.modelData.isCompleted ? Theme.textMuted : Theme.textPrimary
                                font.pixelSize: Theme.fontLg
                                font.weight: Theme.weightMedium
                                font.strikeout: agendaRow.modelData.isCompleted
                                elide: Text.ElideRight
                            }

                            Label {
                                Layout.fillWidth: true
                                text: agendaRow.modelData.categoryLabel + " • " + agendaRow.modelData.timeLabel
                                      + (agendaRow.modelData.subtitle.length > 0
                                         ? " • " + agendaRow.modelData.subtitle
                                         : "")
                                color: Theme.textSecondary
                                font.pixelSize: Theme.fontSm
                                elide: Text.ElideRight
                            }
                        }

                        ToolButton {
                            visible: !agendaRow.modelData.isReminder && !agendaRow.isPendingDelete
                            text: "Edit"
                            onClicked: {
                                calendarView.pendingDeleteEventId = -1;
                                addEventModal.openForEdit(agendaRow.modelData);
                            }
                            contentItem: Label {
                                text: "Edit"
                                color: Theme.accentText
                                font.pixelSize: Theme.fontMd
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        ToolButton {
                            visible: !agendaRow.modelData.isReminder && !agendaRow.isPendingDelete
                            text: "✕"
                            onClicked: calendarView.pendingDeleteEventId = agendaRow.modelData.itemId
                            contentItem: Label {
                                text: "✕"
                                color: Theme.textMuted
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        ToolButton {
                            visible: agendaRow.isPendingDelete
                            text: "Cancel"
                            leftPadding: Theme.space1
                            rightPadding: Theme.space1
                            onClicked: calendarView.pendingDeleteEventId = -1
                            contentItem: Label {
                                text: "Cancel"
                                color: Theme.textSecondary
                                font.pixelSize: Theme.fontSm
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        Button {
                            id: confirmDeleteEventBtn
                            visible: agendaRow.isPendingDelete
                            text: "Delete"
                            implicitHeight: Theme.controlHeightSm
                            onClicked: {
                                calendarView.pendingDeleteEventId = -1;
                                CalendarVM.removeStandaloneEvent(agendaRow.modelData.itemId);
                            }
                            background: Rectangle {
                                radius: Theme.radiusSm
                                color: confirmDeleteEventBtn.hovered ? Theme.danger : Theme.dangerSolid
                            }
                            contentItem: Label {
                                text: "Delete"
                                color: Theme.textOnAccent
                                font.pixelSize: Theme.fontSm
                                font.weight: Theme.weightSemiBold
                                leftPadding: Theme.space2
                                rightPadding: Theme.space2
                                verticalAlignment: Text.AlignVCenter
                            }
                        }
                    }
                }
            }
        }
    }

    AddEventDialog {
        id: addEventModal
    }
}