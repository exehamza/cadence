import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0

CommandModal {
    id: dialog

    title: "Manage Subjects"
    preferredWidth: 540

    property string selectedColor: Theme.colorSwatches[0]
    property var editingSubjectId: -1
    property bool showArchived: false

    property var pendingDeleteId: -1
    property string pendingDeleteName: ""
    property var pendingDeleteSeconds: 0

    component ActionButton: Button {
        id: btn
        property bool primary: false
        property bool danger: false

        implicitHeight: Theme.controlHeightMd
        leftPadding: Theme.space3 + 2
        rightPadding: Theme.space3 + 2

        background: Rectangle {
            radius: Theme.radiusSm
            color: {
                if (!btn.enabled) return Theme.bgSurface;
                if (btn.danger) return btn.hovered ? Theme.danger : Theme.dangerSolid;
                if (btn.primary) {
                    if (btn.down) return Theme.accentPressed;
                    return btn.hovered ? Theme.accentHover : Theme.accent;
                }
                if (btn.down) return Theme.bgActive;
                return btn.hovered ? Theme.bgHover : Theme.bgSurface;
            }
            border.width: (btn.primary || btn.danger)
                          ? (btn.activeFocus ? Theme.borderThin : 0)
                          : Theme.borderThin
            border.color: {
                if (btn.primary || btn.danger) return Theme.textPrimary;
                return btn.activeFocus ? Theme.borderFocus : Theme.borderDefault;
            }
            Behavior on color {
                ColorAnimation { duration: Theme.durationFast }
            }
        }

        contentItem: Label {
            text: btn.text
            color: {
                if (!btn.enabled) return Theme.textDisabled;
                if (btn.primary || btn.danger) return Theme.textOnAccent;
                return Theme.textPrimary;
            }
            font.pixelSize: Theme.fontMd
            font.weight: (btn.primary || btn.danger) ? Theme.weightSemiBold : Theme.weightMedium
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    component RowActionButton: ToolButton {
        id: rBtn
        property color labelColor: Theme.textSecondary

        implicitHeight: Theme.controlHeightSm
        leftPadding: Theme.space2
        rightPadding: Theme.space2

        background: Rectangle {
            radius: Theme.radiusSm
            color: rBtn.down
                   ? Theme.bgActive
                   : (rBtn.hovered ? Theme.bgHover : "transparent")
            border.width: rBtn.activeFocus ? Theme.borderThin : 0
            border.color: Theme.borderFocus
        }

        contentItem: Label {
            text: rBtn.text
            color: rBtn.labelColor
            font.pixelSize: Theme.fontMd
            font.weight: Theme.weightMedium
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    function hasArchivedWithName(rawName) {
        const target = rawName.trim().toLowerCase();
        const archived = SubjectModel.archivedSubjects || [];
        for (let i = 0; i < archived.length; ++i) {
            if (String(archived[i].name || "").toLowerCase() === target) {
                return true;
            }
        }
        return false;
    }

    function requestDelete(id, name, seconds) {
        pendingDeleteId = id;
        pendingDeleteName = name;
        pendingDeleteSeconds = seconds;
    }

    function clearDeleteConfirmation() {
        pendingDeleteId = -1;
        pendingDeleteName = "";
        pendingDeleteSeconds = 0;
    }

    function resetForm() {
        editingSubjectId = -1;
        nameInput.clear();
        weeklyGoalSpin.value = 0;
        selectedColor = Theme.colorSwatches[0];
        errorMessage = "";
    }

    onOpened: {
        Qt.callLater(function() { nameInput.forceActiveFocus(); });
    }

    onClosed: {
        resetForm();
        clearDeleteConfirmation();
    }

    // Active Subjects List
    ListView {
        id: subList
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(224, Math.max(58, contentHeight))
        clip: true
        spacing: Theme.space1 + 2
        model: SubjectModel
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ThinScrollBar {}

        Label {
            anchors.centerIn: parent
            visible: subList.count === 0
            text: SubjectModel.archivedCount > 0
                  ? "No active subjects — restore one below or create a new one."
                  : "No subjects created yet."
            color: Theme.textMuted
            font.pixelSize: Theme.fontBase
        }

        delegate: Rectangle {
            id: subRow
            required property var subjectId
            required property string name
            required property string colorHex
            required property var totalSeconds
            required property var targetWeeklyMinutes

            readonly property bool isEditing: dialog.editingSubjectId === subRow.subjectId
            readonly property bool isPendingDelete: dialog.pendingDeleteId === subRow.subjectId

            width: subList.width
            height: 50
            radius: Theme.radiusMd
            color: {
                if (subRow.isPendingDelete) return Theme.dangerMuted;
                if (subRow.isEditing) return Theme.bgSelected;
                return Theme.bgPaneAlt;
            }
            border.width: Theme.borderThin
            border.color: {
                if (subRow.isPendingDelete) return Theme.danger;
                if (subRow.isEditing) return subRow.colorHex;
                return Theme.borderSubtle;
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.space3
                anchors.rightMargin: Theme.space1 + 2
                spacing: Theme.space2

                Rectangle {
                    width: 10
                    height: 10
                    radius: Theme.radiusPill
                    color: subRow.colorHex
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Label {
                        Layout.fillWidth: true
                        text: subRow.name
                        color: Theme.textPrimary
                        font.pixelSize: Theme.fontLg
                        font.weight: Theme.weightMedium
                        elide: Text.ElideRight
                    }

                    Label {
                        visible: Number(subRow.targetWeeklyMinutes) > 0
                        text: "Goal: " + Theme.formatMinutes(subRow.targetWeeklyMinutes) + "/wk"
                        color: Theme.textMuted
                        font.pixelSize: Theme.fontSm
                    }
                }

                Label {
                    text: Theme.formatDuration(subRow.totalSeconds)
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontMd
                    font.features: ({ "tnum": 1 })
                }

                RowActionButton {
                    text: "Archive"
                    labelColor: Theme.warning
                    onClicked: {
                        if (dialog.editingSubjectId === subRow.subjectId) {
                            dialog.resetForm();
                        }
                        if (dialog.pendingDeleteId === subRow.subjectId) {
                            dialog.clearDeleteConfirmation();
                        }
                        SubjectModel.archiveSubject(subRow.subjectId);
                    }
                }

                RowActionButton {
                    text: "Edit"
                    labelColor: Theme.accentText
                    onClicked: {
                        dialog.editingSubjectId = subRow.subjectId;
                        nameInput.text = subRow.name;
                        dialog.selectedColor = subRow.colorHex;
                        weeklyGoalSpin.value = Number(subRow.targetWeeklyMinutes) || 0;
                        dialog.errorMessage = "";
                        Qt.callLater(function() {
                            nameInput.forceActiveFocus();
                            nameInput.selectAll();
                        });
                    }
                }

                RowActionButton {
                    text: "✕"
                    labelColor: Theme.dangerText
                    onClicked: dialog.requestDelete(subRow.subjectId, subRow.name, subRow.totalSeconds)
                }
            }
        }
    }

    // Collapsible Archived Subjects Section
    ColumnLayout {
        Layout.fillWidth: true
        visible: SubjectModel.archivedCount > 0
        spacing: Theme.space1 + 2

        Rectangle {
            id: archivedToggle
            Layout.fillWidth: true
            height: Theme.controlHeightMd
            radius: Theme.radiusMd
            color: archToggleMouse.containsMouse ? Theme.bgHover : Theme.bgPaneAlt
            border.width: Theme.borderThin
            border.color: archivedToggle.activeFocus ? Theme.borderFocus : Theme.borderSubtle
            activeFocusOnTab: true

            Behavior on color {
                ColorAnimation { duration: Theme.durationFast }
            }

            Keys.onReturnPressed: (event) => {
                dialog.showArchived = !dialog.showArchived;
                event.accepted = true;
            }
            Keys.onEnterPressed: (event) => {
                dialog.showArchived = !dialog.showArchived;
                event.accepted = true;
            }
            Keys.onSpacePressed: (event) => {
                dialog.showArchived = !dialog.showArchived;
                event.accepted = true;
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.space3
                anchors.rightMargin: Theme.space3

                Label {
                    Layout.fillWidth: true
                    text: (dialog.showArchived ? "▾ " : "▸ ")
                          + "Archived (" + SubjectModel.archivedCount + ")"
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontMd
                    font.weight: Theme.weightSemiBold
                }

                Label {
                    text: dialog.showArchived ? "Hide" : "Show"
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontSm
                }
            }

            MouseArea {
                id: archToggleMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    archivedToggle.forceActiveFocus();
                    dialog.showArchived = !dialog.showArchived;
                }
            }
        }

        ListView {
            id: archivedList
            visible: dialog.showArchived
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(138, contentHeight)
            clip: true
            spacing: Theme.space1 + 2
            model: SubjectModel.archivedSubjects
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ThinScrollBar {}

            delegate: NavTreeItem {
                id: archRow
                required property var modelData

                width: archivedList.width
                rowHeight: Theme.rowHeight + 2
                text: archRow.modelData.name
                badgeText: Theme.formatDuration(archRow.modelData.totalSeconds)
                danger: dialog.pendingDeleteId === archRow.modelData.subjectId
                showActiveRail: false

                leading: Rectangle {
                    implicitWidth: 10
                    implicitHeight: 10
                    Layout.preferredWidth: 10
                    Layout.preferredHeight: 10
                    radius: Theme.radiusPill
                    color: archRow.modelData.colorHex
                    opacity: 0.55
                }

                RowActionButton {
                    text: "Restore"
                    labelColor: Theme.success
                    onClicked: {
                        if (dialog.pendingDeleteId === archRow.modelData.subjectId) {
                            dialog.clearDeleteConfirmation();
                        }
                        dialog.errorMessage = "";
                        SubjectModel.restoreSubject(archRow.modelData.subjectId);
                    }
                }

                RowActionButton {
                    text: "✕"
                    labelColor: Theme.dangerText
                    onClicked: dialog.requestDelete(
                        archRow.modelData.subjectId,
                        archRow.modelData.name,
                        archRow.modelData.totalSeconds
                    )
                }
            }
        }
    }

    // Inline Confirmation Banner for Permanent Deletion
    ObsidianPane {
        Layout.fillWidth: true
        visible: dialog.pendingDeleteId > 0
        tone: "danger"
        radius: Theme.radiusMd
        padding: Theme.space3
        contentSpacing: Theme.space2

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space2

            Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                color: Theme.dangerText
                font.pixelSize: Theme.fontMd
                text: "Permanently delete \"" + dialog.pendingDeleteName + "\" and its "
                      + Theme.formatDuration(dialog.pendingDeleteSeconds)
                      + " of study history? Use Archive to keep history."
            }

            ActionButton {
                text: "Cancel"
                onClicked: dialog.clearDeleteConfirmation()
            }

            ActionButton {
                danger: true
                text: "Delete"
                onClicked: {
                    const targetId = dialog.pendingDeleteId;
                    if (dialog.editingSubjectId === targetId) {
                        dialog.resetForm();
                    }
                    dialog.clearDeleteConfirmation();
                    SubjectModel.removeSubject(targetId);
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        height: Theme.borderThin
        color: Theme.borderSubtle
    }

    Label {
        text: dialog.editingSubjectId > 0 ? "Edit Subject" : "Add New Subject"
        color: Theme.textSecondary
        font.pixelSize: Theme.fontMd
        font.weight: Theme.weightSemiBold
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space2

        TextField {
            id: nameInput
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.controlHeightMd + 2
            placeholderText: "Subject name (e.g., CS2115)"
            color: Theme.textPrimary
            placeholderTextColor: Theme.textMuted
            font.pixelSize: Theme.fontBase
            leftPadding: Theme.space3
            rightPadding: Theme.space3
            onTextEdited: if (dialog.errorMessage.length > 0) dialog.errorMessage = ""
            onAccepted: if (submitBtn.enabled) submitBtn.clicked()
            background: Rectangle {
                radius: Theme.radiusMd
                color: Theme.bgCanvas
                border.width: Theme.borderThin
                border.color: nameInput.activeFocus ? dialog.selectedColor : Theme.borderDefault
            }
        }

        Label {
            text: "Weekly Goal (m):"
            color: Theme.textSecondary
            font.pixelSize: Theme.fontMd
        }

        SpinBox {
            id: weeklyGoalSpin
            from: 0
            to: 3600
            stepSize: 30
            value: 0
            editable: true
            implicitWidth: 102
            implicitHeight: Theme.controlHeightMd + 2
            leftPadding: 26
            rightPadding: 26
            topPadding: 0
            bottomPadding: 0

            background: Rectangle {
                radius: Theme.radiusSm
                color: Theme.bgCanvas
                border.width: Theme.borderThin
                border.color: weeklyGoalSpin.activeFocus ? Theme.borderFocus : Theme.borderDefault
            }

            contentItem: TextInput {
                z: 2
                text: weeklyGoalSpin.textFromValue(weeklyGoalSpin.value, weeklyGoalSpin.locale)
                font.pixelSize: Theme.fontMd
                font.weight: Theme.weightMedium
                font.features: ({ "tnum": 1 })
                color: Theme.textPrimary
                selectionColor: Theme.accent
                selectedTextColor: Theme.textOnAccent
                horizontalAlignment: Qt.AlignHCenter
                verticalAlignment: Qt.AlignVCenter
                readOnly: !weeklyGoalSpin.editable
                validator: weeklyGoalSpin.validator
                inputMethodHints: Qt.ImhFormattedNumbersOnly
            }

            down.indicator: Rectangle {
                x: 1
                y: 1
                width: 24
                height: weeklyGoalSpin.height - 2
                radius: Theme.radiusSm - 1
                color: weeklyGoalSpin.down.pressed
                       ? Theme.bgActive
                       : (weeklyGoalSpin.down.hovered ? Theme.bgHover : "transparent")

                Rectangle {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: Theme.borderThin
                    color: Theme.borderSubtle
                }

                Label {
                    anchors.centerIn: parent
                    text: "−"
                    color: weeklyGoalSpin.down.hovered ? Theme.textPrimary : Theme.textSecondary
                    font.pixelSize: Theme.fontBase
                    font.weight: Theme.weightMedium
                }
            }

            up.indicator: Rectangle {
                x: weeklyGoalSpin.width - width - 1
                y: 1
                width: 24
                height: weeklyGoalSpin.height - 2
                radius: Theme.radiusSm - 1
                color: weeklyGoalSpin.up.pressed
                       ? Theme.bgActive
                       : (weeklyGoalSpin.up.hovered ? Theme.bgHover : "transparent")

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: Theme.borderThin
                    color: Theme.borderSubtle
                }

                Label {
                    anchors.centerIn: parent
                    text: "+"
                    color: weeklyGoalSpin.up.hovered ? Theme.textPrimary : Theme.textSecondary
                    font.pixelSize: Theme.fontBase
                    font.weight: Theme.weightMedium
                }
            }
        }
    }

    footer: [
        RowLayout {
            spacing: Theme.space2 + 2

            Repeater {
                model: Theme.colorSwatches
                delegate: Rectangle {
                    id: swatch
                    required property string modelData
                    readonly property bool isSelected: dialog.selectedColor.toLowerCase() === swatch.modelData.toLowerCase()

                    width: 22
                    height: 22
                    radius: Theme.radiusPill
                    color: swatch.modelData
                    border.width: 2
                    border.color: swatch.isSelected
                                  ? Theme.textPrimary
                                  : (swatch.activeFocus ? Theme.borderFocus : "transparent")
                    activeFocusOnTab: true

                    Keys.onReturnPressed: (event) => {
                        dialog.selectedColor = swatch.modelData;
                        event.accepted = true;
                    }
                    Keys.onEnterPressed: (event) => {
                        dialog.selectedColor = swatch.modelData;
                        event.accepted = true;
                    }
                    Keys.onSpacePressed: (event) => {
                        dialog.selectedColor = swatch.modelData;
                        event.accepted = true;
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            swatch.forceActiveFocus();
                            dialog.selectedColor = swatch.modelData;
                        }
                    }
                }
            }
        },

        Item { Layout.fillWidth: true },

        ActionButton {
            visible: dialog.editingSubjectId > 0
            text: "Cancel"
            onClicked: dialog.resetForm()
        },

        ActionButton {
            id: submitBtn
            primary: true
            text: dialog.editingSubjectId > 0 ? "Save" : "Create"
            enabled: nameInput.text.trim().length > 0
            onClicked: {
                let ok = false;
                if (dialog.editingSubjectId > 0) {
                    ok = SubjectModel.editSubject(
                        dialog.editingSubjectId,
                        nameInput.text,
                        dialog.selectedColor,
                        weeklyGoalSpin.value
                    );
                } else {
                    ok = SubjectModel.addSubject(
                        nameInput.text,
                        dialog.selectedColor,
                        weeklyGoalSpin.value
                    );
                }

                if (ok) {
                    dialog.resetForm();
                } else if (dialog.hasArchivedWithName(nameInput.text)) {
                    dialog.showArchived = true;
                    dialog.errorMessage = "A subject with that name is archived above — click Restore instead.";
                } else {
                    dialog.errorMessage = "A subject with that name already exists.";
                }
            }
        }
    ]
}