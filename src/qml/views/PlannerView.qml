import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0
import "../components"

Item {
    id: plannerView

    readonly property string todayIso: Qt.formatDate(new Date(), "yyyy-MM-dd")
    readonly property string tomorrowIso: {
        let d = new Date();
        d.setDate(d.getDate() + 1);
        return Qt.formatDate(d, "yyyy-MM-dd");
    }

    property var activeSubGoalParentId: -1
    property var editingItemId: -1
    property var pendingDeleteChecklistId: -1
    property string pendingDeleteChecklistTitle: ""
    property int pendingDeleteChecklistTotal: 0
    property var pendingDeleteReminderId: -1
    property var pendingDeleteItemId: -1
    property string quickAddError: ""
    property int subjectModelRevision: 0
    property var checklistTabItems: []

    // =========================================================================
    // Local Obsidian Control Primitives
    // =========================================================================
    component ActionButton: Button {
        id: btn
        property bool primary: false
        property bool danger: false
        property bool compact: false

        implicitHeight: btn.compact ? Theme.controlHeightSm : Theme.controlHeightMd
        leftPadding: btn.compact ? Theme.space2 : Theme.space3 + 2
        rightPadding: btn.compact ? Theme.space2 : Theme.space3 + 2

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
            font.pixelSize: btn.compact ? Theme.fontSm : Theme.fontMd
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
                   : (rBtn.hovered && rBtn.enabled ? Theme.bgHover : "transparent")
            border.width: rBtn.activeFocus ? Theme.borderThin : 0
            border.color: Theme.borderFocus
        }

        contentItem: Label {
            text: rBtn.text
            color: rBtn.enabled ? rBtn.labelColor : Theme.textDisabled
            font.pixelSize: Theme.fontSm
            font.weight: Theme.weightMedium
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    component ObsidianField: TextField {
        id: field
        property bool error: false

        implicitHeight: Theme.controlHeightMd + 2
        color: Theme.textPrimary
        placeholderTextColor: Theme.textMuted
        font.pixelSize: Theme.fontBase
        leftPadding: Theme.space3
        rightPadding: Theme.space3
        topPadding: 0
        bottomPadding: 0
        verticalAlignment: Text.AlignVCenter
        selectionColor: Theme.accent
        selectedTextColor: Theme.textOnAccent

        background: Rectangle {
            radius: Theme.radiusMd
            color: Theme.bgCanvas
            border.width: Theme.borderThin
            border.color: {
                if (field.error) return Theme.danger;
                if (field.activeFocus) return Theme.borderFocus;
                return Theme.borderDefault;
            }
        }
    }

    component ObsidianCheckBox: CheckBox {
        id: chk
        padding: 0
        spacing: Theme.space2

        indicator: Rectangle {
            implicitWidth: 16
            implicitHeight: 16
            x: chk.leftPadding
            y: parent.height / 2 - height / 2
            radius: Theme.radiusXs
            color: chk.checked ? Theme.accent : Theme.bgCanvas
            border.width: Theme.borderThin
            border.color: chk.checked
                          ? Theme.accent
                          : (chk.activeFocus ? Theme.borderFocus : Theme.borderStrong)

            Behavior on color {
                ColorAnimation { duration: Theme.durationFast }
            }

            Label {
                visible: chk.checked
                anchors.centerIn: parent
                text: "✓"
                color: Theme.textOnAccent
                font.pixelSize: Theme.fontXs
                font.weight: Theme.weightBold
            }
        }

        contentItem: Label {
            visible: chk.text.length > 0
            text: chk.text
            color: Theme.textSecondary
            font.pixelSize: Theme.fontMd
            leftPadding: chk.indicator.width + Theme.space2
            verticalAlignment: Text.AlignVCenter
        }
    }

    component ObsidianComboBox: ComboBox {
        id: combo
        implicitHeight: Theme.controlHeightMd + 2

        contentItem: Label {
            leftPadding: Theme.space3
            rightPadding: combo.indicator.width + Theme.space2
            text: combo.displayText
            color: Theme.textPrimary
            font.pixelSize: Theme.fontBase
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }

        indicator: Label {
            x: combo.width - width - Theme.space3
            y: combo.topPadding + (combo.availableHeight - height) / 2
            text: "▾"
            color: Theme.textSecondary
            font.pixelSize: Theme.fontMd
        }

        background: Rectangle {
            radius: Theme.radiusMd
            color: combo.hovered ? Theme.bgHover : Theme.bgCanvas
            border.width: Theme.borderThin
            border.color: (combo.activeFocus || combo.popup.visible)
                          ? Theme.borderFocus
                          : Theme.borderDefault
        }

        delegate: ItemDelegate {
            id: comboDelegate
            required property var modelData
            required property int index

            width: combo.width
            height: Theme.controlHeightMd
            highlighted: combo.highlightedIndex === comboDelegate.index

            contentItem: Label {
                text: comboDelegate.modelData[combo.textRole]
                color: comboDelegate.highlighted ? Theme.textPrimary : Theme.textSecondary
                font.pixelSize: Theme.fontBase
                font.weight: combo.currentIndex === comboDelegate.index
                             ? Theme.weightSemiBold
                             : Theme.weightNormal
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }

            background: Rectangle {
                radius: Theme.radiusXs
                color: comboDelegate.highlighted ? Theme.bgSelected : "transparent"
            }
        }

        popup: Popup {
            y: combo.height + Theme.space1
            width: combo.width
            implicitHeight: Math.min(240, contentItem.implicitHeight + Theme.space2)
            padding: Theme.space1

            background: Rectangle {
                radius: Theme.radiusMd
                color: Theme.bgPane
                border.width: Theme.borderThin
                border.color: Theme.borderDefault
            }

            contentItem: ListView {
                clip: true
                implicitHeight: contentHeight
                model: combo.popup.visible ? combo.delegateModel : null
                currentIndex: combo.highlightedIndex
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ThinScrollBar {}
            }
        }
    }

    // =========================================================================
    // Helpers & Model Bridges
    // =========================================================================
    function isValidIsoDate(dateStr) {
        const dMatch = /^(\d{4})-(\d{2})-(\d{2})$/.exec(dateStr);
        if (!dMatch) return false;
        const y = parseInt(dMatch[1], 10);
        const m = parseInt(dMatch[2], 10);
        const d = parseInt(dMatch[3], 10);
        const dt = new Date(y, m - 1, d);
        return !isNaN(dt.getTime())
               && dt.getFullYear() === y
               && (dt.getMonth() + 1) === m
               && dt.getDate() === d;
    }

    function parseLocalDateTimeEpoch(dateStr, timeStr) {
        const dMatch = /^(\d{4})-(\d{2})-(\d{2})$/.exec(dateStr);
        if (!dMatch) return 0;
        const tMatch = /^(\d{1,2}):(\d{2})$/.exec(timeStr);
        const hh = tMatch ? parseInt(tMatch[1], 10) : 9;
        const mm = tMatch ? parseInt(tMatch[2], 10) : 0;
        const dt = new Date(
            parseInt(dMatch[1], 10),
            parseInt(dMatch[2], 10) - 1,
            parseInt(dMatch[3], 10),
            hh, mm, 0, 0
        );
        return isNaN(dt.getTime()) ? 0 : Math.floor(dt.getTime() / 1000);
    }

    function clearPendingChecklistDelete() {
        pendingDeleteChecklistId = -1;
        pendingDeleteChecklistTitle = "";
        pendingDeleteChecklistTotal = 0;
    }

    function ensureChecklistSelected() {
        if (ChecklistItemModel.activeChecklistId <= 0 && ChecklistModel.rowCount() > 0) {
            const idx = ChecklistModel.index(0, 0);
            ChecklistItemModel.activeChecklistId = ChecklistModel.data(idx, ChecklistModel.IdRole);
        }
    }

    function findChecklistMeta(targetId) {
        for (let i = 0; i < checklistBridge.count; ++i) {
            const obj = checklistBridge.objectAt(i);
            if (obj && obj.checklistId === targetId) {
                return obj;
            }
        }
        return null;
    }

    function syncChecklistTabs() {
        const out = [];
        for (let i = 0; i < checklistBridge.count; ++i) {
            const obj = checklistBridge.objectAt(i);
            if (obj) {
                out.push({
                    label: obj.title,
                    value: obj.checklistId,
                    count: obj.completedCount + "/" + obj.totalCount
                });
            }
        }
        plannerView.checklistTabItems = out;
    }

    // Mirrors ChecklistModel roles into TabStrip items without requiring extra C++ role enums
    Instantiator {
        id: checklistBridge
        model: ChecklistModel
        delegate: QtObject {
            required property var checklistId
            required property string title
            required property var completedCount
            required property var totalCount

            onTitleChanged: checklistSyncTimer.restart()
            onCompletedCountChanged: checklistSyncTimer.restart()
            onTotalCountChanged: checklistSyncTimer.restart()
        }
        onObjectAdded: checklistSyncTimer.restart()
        onObjectRemoved: checklistSyncTimer.restart()
    }

    Timer {
        id: checklistSyncTimer
        interval: 0
        repeat: false
        onTriggered: plannerView.syncChecklistTabs()
    }

    Component.onCompleted: {
        ensureChecklistSelected();
        syncChecklistTabs();
    }

    Connections {
        target: SubjectModel
        function onCountChanged() { plannerView.subjectModelRevision++; }
        function onDataChanged() { plannerView.subjectModelRevision++; }
        function onModelReset() { plannerView.subjectModelRevision++; }
        function onArchivedSubjectsChanged() { plannerView.subjectModelRevision++; }
    }

    Connections {
        target: ChecklistItemModel
        function onActiveChecklistIdChanged() {
            plannerView.activeSubGoalParentId = -1;
            plannerView.editingItemId = -1;
            plannerView.pendingDeleteItemId = -1;
        }
    }

    // =========================================================================
    // Modals (Edit Reminder & Rename Checklist)
    // =========================================================================
    CommandModal {
        id: editReminderDialog
        title: "Edit Reminder"
        preferredWidth: 440

        property var editingReminderId: -1
        property var editingSubjectId: -1
        property string editingCategory: "task"
        property string editingDescription: ""

        function openForEdit(item) {
            plannerView.pendingDeleteReminderId = -1;
            editingReminderId = item.reminderId;
            editingSubjectId = item.subjectId;
            editingCategory = item.category || "task";
            editingDescription = item.description || "";
            errorMessage = "";
            editRemTitle.text = item.title;
            editRemDate.text = item.dueDate || "";
            editRemTime.text = (item.dueAt > 0)
                ? Qt.formatTime(new Date(item.dueAt * 1000), "HH:mm")
                : "";
            plannerView.subjectModelRevision++;
            open();
        }

        function selectSubjectById(targetId) {
            let targetIdx = 0;
            const items = editRemSubject.model;
            for (let i = 0; i < items.length; ++i) {
                if (items[i].id === targetId) {
                    targetIdx = i;
                    break;
                }
            }
            editRemSubject.currentIndex = targetIdx;
        }

        onOpened: {
            let catIdx = 0;
            for (let i = 0; i < editRemCategory.model.length; ++i) {
                if (editRemCategory.model[i].val === editingCategory) {
                    catIdx = i;
                    break;
                }
            }
            editRemCategory.currentIndex = catIdx;
            selectSubjectById(editingSubjectId);
            Qt.callLater(function() { editRemTitle.forceActiveFocus(); });
        }

        onClosed: {
            editingReminderId = -1;
            editingSubjectId = -1;
            editingDescription = "";
        }

        ObsidianField {
            id: editRemTitle
            Layout.fillWidth: true
            placeholderText: "Reminder title"
            onAccepted: if (saveRemBtn.enabled) saveRemBtn.clicked()
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space2

            ObsidianComboBox {
                id: editRemCategory
                Layout.preferredWidth: 136
                textRole: "label"
                model: [
                    { label: "Task",        val: "task" },
                    { label: "Assignment",  val: "assignment" },
                    { label: "Examination", val: "examination" }
                ]
            }

            ObsidianComboBox {
                id: editRemSubject
                Layout.fillWidth: true
                textRole: "name"
                model: {
                    void plannerView.subjectModelRevision;
                    const archivedLinkId = editReminderDialog.editingSubjectId;
                    let items = [{ id: -1, name: "No Subject" }];
                    let foundLink = false;
                    for (let i = 0; i < SubjectModel.rowCount(); ++i) {
                        const idx = SubjectModel.index(i, 0);
                        const sid = SubjectModel.data(idx, SubjectModel.IdRole);
                        if (sid === archivedLinkId) {
                            foundLink = true;
                        }
                        items.push({
                            id: sid,
                            name: SubjectModel.data(idx, SubjectModel.NameRole)
                        });
                    }
                    if (editReminderDialog.editingReminderId > 0 && archivedLinkId > 0 && !foundLink) {
                        let archivedName = "Current Subject (Archived)";
                        const archList = SubjectModel.archivedSubjects || [];
                        for (let i = 0; i < archList.length; ++i) {
                            if (archList[i].subjectId === archivedLinkId) {
                                archivedName = archList[i].name + " (Archived)";
                                break;
                            }
                        }
                        items.push({ id: archivedLinkId, name: archivedName });
                    }
                    return items;
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space2

            ObsidianField {
                id: editRemDate
                Layout.fillWidth: true
                placeholderText: "YYYY-MM-DD (blank = undated)"
                font.pixelSize: Theme.fontMd
                font.features: ({ "tnum": 1 })
                onTextEdited: editReminderDialog.errorMessage = ""
                onAccepted: if (saveRemBtn.enabled) saveRemBtn.clicked()
            }

            ObsidianField {
                id: editRemTime
                Layout.preferredWidth: 78
                placeholderText: "HH:mm"
                font.pixelSize: Theme.fontMd
                font.features: ({ "tnum": 1 })
                onTextEdited: editReminderDialog.errorMessage = ""
                onAccepted: if (saveRemBtn.enabled) saveRemBtn.clicked()
            }

            RowActionButton {
                text: "Clear"
                enabled: editRemDate.text.length > 0 || editRemTime.text.length > 0
                onClicked: {
                    editRemDate.clear();
                    editRemTime.clear();
                    editReminderDialog.errorMessage = "";
                }
            }
        }

        footer: [
            Item { Layout.fillWidth: true },

            ActionButton {
                text: "Cancel"
                onClicked: editReminderDialog.close()
            },

            ActionButton {
                id: saveRemBtn
                primary: true
                text: "Save Changes"
                enabled: editRemTitle.text.trim().length > 0
                onClicked: {
                    const dateStr = editRemDate.text.trim();
                    let timeStr = editRemTime.text.trim();
                    const catVal = (editRemCategory.currentIndex >= 0
                                    && editRemCategory.currentIndex < editRemCategory.model.length)
                        ? editRemCategory.model[editRemCategory.currentIndex].val
                        : "task";
                    const subId = (editRemSubject.currentIndex >= 0
                                   && editRemSubject.currentIndex < editRemSubject.model.length)
                        ? editRemSubject.model[editRemSubject.currentIndex].id
                        : -1;

                    let epochSec = 0;
                    if (dateStr.length > 0) {
                        if (!plannerView.isValidIsoDate(dateStr)) {
                            editReminderDialog.errorMessage = "Invalid date format (use YYYY-MM-DD, or leave blank for undated).";
                            return;
                        }
                        if (timeStr.length === 0 && catVal === "examination") {
                            timeStr = "23:59";
                        }
                        if (timeStr.length > 0 && !/^([01]?\d|2[0-3]):([0-5]\d)$/.test(timeStr)) {
                            editReminderDialog.errorMessage = "Invalid time format (use 24-hour HH:mm).";
                            return;
                        }
                        if (timeStr.length > 0) {
                            epochSec = plannerView.parseLocalDateTimeEpoch(dateStr, timeStr);
                        }
                    }

                    if (ReminderModel.updateReminder(
                            editReminderDialog.editingReminderId,
                            editRemTitle.text,
                            editReminderDialog.editingDescription,
                            catVal,
                            subId,
                            epochSec,
                            dateStr)) {
                        editReminderDialog.close();
                    } else {
                        editReminderDialog.errorMessage = "Invalid date format (use YYYY-MM-DD, or leave blank for undated).";
                    }
                }
            }
        ]
    }

    CommandModal {
        id: renameChecklistDialog
        title: "Rename Checklist"
        preferredWidth: 400

        property var editingChecklistId: -1

        function openForRename(id, currentTitle) {
            editingChecklistId = id;
            errorMessage = "";
            renameChecklistField.text = currentTitle;
            open();
        }

        onOpened: {
            Qt.callLater(function() {
                renameChecklistField.forceActiveFocus();
                renameChecklistField.selectAll();
            });
        }

        onClosed: {
            editingChecklistId = -1;
        }

        ObsidianField {
            id: renameChecklistField
            Layout.fillWidth: true
            placeholderText: "Checklist title"
            onTextEdited: renameChecklistDialog.errorMessage = ""
            onAccepted: if (saveChecklistBtn.enabled) saveChecklistBtn.clicked()
        }

        footer: [
            Item { Layout.fillWidth: true },

            ActionButton {
                text: "Cancel"
                onClicked: renameChecklistDialog.close()
            },

            ActionButton {
                id: saveChecklistBtn
                primary: true
                text: "Save"
                enabled: renameChecklistField.text.trim().length > 0
                onClicked: {
                    if (ChecklistModel.renameChecklist(
                            renameChecklistDialog.editingChecklistId,
                            renameChecklistField.text)) {
                        renameChecklistDialog.close();
                    } else {
                        renameChecklistDialog.errorMessage = "Could not rename checklist.";
                    }
                }
            }
        ]
    }

    // =========================================================================
    // Main Two-Pane Workspace Layout
    // =========================================================================
    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.space6
        spacing: Theme.space5

        // =====================================================================
        // LEFT PANE: Categorized Reminders + "Push to Tomorrow"
        // =====================================================================
        ObsidianPane {
            id: remindersPane
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 52
            padding: Theme.space5
            contentSpacing: Theme.space3 + 2
            title: "Reminders & Deadlines"
            showHeaderDivider: true

            headerActions: ObsidianCheckBox {
                id: showCompletedToggle
                checked: ReminderFilter.showCompleted
                text: "Show Done"
                onToggled: ReminderFilter.showCompleted = checked
            }

            // Category Filter Pills
            RowLayout {
                Layout.fillWidth: true

                TabStrip {
                    id: categoryFilterStrip
                    variant: "pill"
                    Layout.preferredWidth: 356
                    Layout.maximumWidth: Math.max(200, remindersPane.width - Theme.space5 * 2)
                    currentValue: ReminderFilter.categoryFilter
                    items: [
                        { label: "All",          value: "all" },
                        { label: "Tasks",        value: "task" },
                        { label: "Assignments",  value: "assignment" },
                        { label: "Examinations", value: "examination" }
                    ]
                    onTabSelected: (value) => {
                        plannerView.pendingDeleteReminderId = -1;
                        ReminderFilter.categoryFilter = value;
                    }
                }

                Item { Layout.fillWidth: true }
            }

            // Quick-Add Reminder Form
            ObsidianPane {
                Layout.fillWidth: true
                tone: "sunken"
                radius: Theme.radiusLg
                padding: Theme.space3
                contentSpacing: Theme.space2
                borderColorOverride: plannerView.quickAddError.length > 0
                                     ? Theme.danger
                                     : Theme.borderSubtle

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    ObsidianField {
                        id: remTitleInput
                        Layout.fillWidth: true
                        placeholderText: "Add task, assignment, or exam..."
                        error: plannerView.quickAddError.length > 0
                        onTextEdited: plannerView.quickAddError = ""
                        onAccepted: if (addRemBtn.enabled) addRemBtn.clicked()
                    }

                    ObsidianComboBox {
                        id: remCategoryBox
                        Layout.preferredWidth: 134
                        textRole: "label"
                        model: [
                            { label: "Task",        val: "task" },
                            { label: "Assignment",  val: "assignment" },
                            { label: "Examination", val: "examination" }
                        ]
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    ObsidianComboBox {
                        id: remSubjectBox
                        Layout.fillWidth: true
                        textRole: "name"
                        model: {
                            void plannerView.subjectModelRevision;
                            let items = [{ id: -1, name: "No Subject" }];
                            for (let i = 0; i < SubjectModel.rowCount(); ++i) {
                                const idx = SubjectModel.index(i, 0);
                                items.push({
                                    id: SubjectModel.data(idx, SubjectModel.IdRole),
                                    name: SubjectModel.data(idx, SubjectModel.NameRole)
                                });
                            }
                            return items;
                        }
                    }

                    ObsidianField {
                        id: remDateInput
                        Layout.preferredWidth: 112
                        text: plannerView.todayIso
                        placeholderText: "YYYY-MM-DD"
                        font.pixelSize: Theme.fontMd
                        font.features: ({ "tnum": 1 })
                        onTextEdited: plannerView.quickAddError = ""
                        onAccepted: if (addRemBtn.enabled) addRemBtn.clicked()
                    }

                    ObsidianField {
                        id: remTimeInput
                        Layout.preferredWidth: 72
                        text: "23:59"
                        placeholderText: "HH:mm"
                        font.pixelSize: Theme.fontMd
                        font.features: ({ "tnum": 1 })
                        onTextEdited: plannerView.quickAddError = ""
                        onAccepted: if (addRemBtn.enabled) addRemBtn.clicked()
                    }

                    ActionButton {
                        id: addRemBtn
                        primary: true
                        implicitHeight: Theme.controlHeightMd + 2
                        text: "Add"
                        enabled: remTitleInput.text.trim().length > 0
                        onClicked: {
                            const dateStr = remDateInput.text.trim();
                            let timeStr = remTimeInput.text.trim();
                            const catVal = (remCategoryBox.currentIndex >= 0
                                            && remCategoryBox.currentIndex < remCategoryBox.model.length)
                                ? remCategoryBox.model[remCategoryBox.currentIndex].val
                                : "task";
                            const subId = (remSubjectBox.currentIndex >= 0
                                           && remSubjectBox.currentIndex < remSubjectBox.model.length)
                                ? remSubjectBox.model[remSubjectBox.currentIndex].id
                                : -1;

                            let epochSec = 0;
                            if (dateStr.length > 0) {
                                if (!plannerView.isValidIsoDate(dateStr)) {
                                    plannerView.quickAddError = "Invalid date format (use YYYY-MM-DD, or leave blank for undated).";
                                    return;
                                }
                                if (timeStr.length === 0 && catVal === "examination") {
                                    timeStr = "23:59";
                                }
                                if (timeStr.length > 0 && !/^([01]?\d|2[0-3]):([0-5]\d)$/.test(timeStr)) {
                                    plannerView.quickAddError = "Invalid time format (use 24-hour HH:mm).";
                                    return;
                                }
                                if (timeStr.length > 0) {
                                    epochSec = plannerView.parseLocalDateTimeEpoch(dateStr, timeStr);
                                }
                            }

                            if (ReminderModel.addReminder(remTitleInput.text, "", catVal, subId, epochSec, dateStr)) {
                                remTitleInput.clear();
                                plannerView.quickAddError = "";
                                plannerView.pendingDeleteReminderId = -1;
                            } else {
                                plannerView.quickAddError = "Could not add reminder. Check date and time format.";
                            }
                        }
                    }
                }

                Label {
                    visible: plannerView.quickAddError.length > 0
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: plannerView.quickAddError
                    color: Theme.dangerText
                    font.pixelSize: Theme.fontMd
                }
            }

            // Reminders ListView
            ListView {
                id: remindersList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: Theme.space2
                model: ReminderFilter
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ThinScrollBar {}

                Label {
                    anchors.centerIn: parent
                    visible: remindersList.count === 0
                    text: "No reminders in this view."
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontBase
                }

                delegate: Rectangle {
                    id: remRow
                    required property var reminderId
                    required property string title
                    required property string description
                    required property string category
                    required property var subjectId
                    required property string subjectName
                    required property string subjectColorHex
                    required property var dueAt
                    required property string dueDate
                    required property bool isCompleted

                    readonly property bool isPendingDelete: plannerView.pendingDeleteReminderId === remRow.reminderId
                    readonly property bool isExam: remRow.category === "examination"
                    readonly property bool isOverdue: !remRow.isCompleted
                                                      && remRow.dueDate.length > 0
                                                      && remRow.dueDate < plannerView.todayIso

                    width: remindersList.width
                    height: 64
                    radius: Theme.radiusLg
                    color: {
                        if (remRow.isPendingDelete) return Theme.dangerMuted;
                        if (remRow.isCompleted) return Theme.bgCanvas;
                        return Theme.bgSurface;
                    }
                    border.width: Theme.borderThin
                    border.color: {
                        if (remRow.isPendingDelete) return Theme.danger;
                        if (remRow.isExam && !remRow.isCompleted) return Theme.alpha(Theme.danger, 0.72);
                        return Theme.borderSubtle;
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.space3
                        anchors.rightMargin: Theme.space2 + 2
                        spacing: Theme.space2 + 2

                        // Subject Color Accent Strip
                        Rectangle {
                            width: 4
                            height: 38
                            radius: Theme.radiusPill
                            color: remRow.subjectColorHex
                        }

                        ObsidianCheckBox {
                            checked: remRow.isCompleted
                            onToggled: {
                                plannerView.pendingDeleteReminderId = -1;
                                ReminderModel.toggleCompleted(remRow.reminderId);
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 3

                            Label {
                                Layout.fillWidth: true
                                text: remRow.title
                                color: remRow.isCompleted ? Theme.textMuted : Theme.textPrimary
                                font.pixelSize: Theme.fontLg
                                font.weight: Theme.weightMedium
                                font.strikeout: remRow.isCompleted
                                elide: Text.ElideRight
                            }

                            RowLayout {
                                spacing: Theme.space2

                                // Category Tag
                                Rectangle {
                                    implicitWidth: catTagText.implicitWidth + Theme.space3
                                    implicitHeight: 18
                                    radius: Theme.radiusXs
                                    color: {
                                        if (remRow.isExam) return Theme.dangerMuted;
                                        if (remRow.category === "assignment") return Theme.infoMuted;
                                        return Theme.bgHover;
                                    }

                                    Label {
                                        id: catTagText
                                        anchors.centerIn: parent
                                        text: (remRow.category || "").toUpperCase()
                                        color: {
                                            if (remRow.isExam) return Theme.dangerText;
                                            if (remRow.category === "assignment") return Theme.info;
                                            return Theme.textSecondary;
                                        }
                                        font.pixelSize: Theme.fontXs
                                        font.weight: Theme.weightBold
                                    }
                                }

                                Label {
                                    visible: remRow.subjectName.length > 0
                                    text: remRow.subjectName
                                    color: remRow.subjectColorHex
                                    font.pixelSize: Theme.fontSm
                                    font.weight: Theme.weightSemiBold
                                }

                                Label {
                                    visible: remRow.dueDate.length > 0
                                    text: {
                                        if (remRow.dueDate === plannerView.todayIso) return "• Today";
                                        if (remRow.dueDate === plannerView.tomorrowIso) return "• Tomorrow";
                                        return "• " + remRow.dueDate;
                                    }
                                    color: remRow.isOverdue ? Theme.dangerText : Theme.textSecondary
                                    font.pixelSize: Theme.fontSm
                                    font.features: ({ "tnum": 1 })
                                }
                            }
                        }

                        RowActionButton {
                            visible: !remRow.isPendingDelete
                            text: "Edit"
                            labelColor: Theme.accentText
                            onClicked: editReminderDialog.openForEdit({
                                reminderId: remRow.reminderId,
                                title: remRow.title,
                                description: remRow.description,
                                category: remRow.category,
                                subjectId: remRow.subjectId,
                                dueAt: remRow.dueAt,
                                dueDate: remRow.dueDate
                            })
                        }

                        // One-Click "Push to Tomorrow" Action
                        ActionButton {
                            visible: !remRow.isPendingDelete && !remRow.isCompleted
                            compact: true
                            text: "→ Tomorrow"
                            onClicked: {
                                plannerView.pendingDeleteReminderId = -1;
                                ReminderModel.pushToTomorrow(remRow.reminderId);
                            }
                        }

                        RowActionButton {
                            visible: !remRow.isPendingDelete
                            text: "✕"
                            labelColor: Theme.textMuted
                            onClicked: plannerView.pendingDeleteReminderId = remRow.reminderId
                        }

                        RowActionButton {
                            visible: remRow.isPendingDelete
                            text: "Cancel"
                            labelColor: Theme.textSecondary
                            onClicked: plannerView.pendingDeleteReminderId = -1
                        }

                        ActionButton {
                            visible: remRow.isPendingDelete
                            compact: true
                            danger: true
                            text: "Delete"
                            onClicked: {
                                plannerView.pendingDeleteReminderId = -1;
                                ReminderModel.removeReminder(remRow.reminderId);
                            }
                        }
                    }
                }
            }
        }

        // =====================================================================
        // RIGHT PANE: Long-Term Nested Checklists
        // =====================================================================
        ObsidianPane {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 48
            padding: Theme.space5
            contentSpacing: Theme.space3 + 2
            title: "Long-Term Checklists"
            showHeaderDivider: true

            // New Top-Level Checklist Bar
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space2

                ObsidianField {
                    id: newListTitleInput
                    Layout.fillWidth: true
                    placeholderText: "New list (e.g., CS Books to Read)..."
                    onAccepted: if (createListBtn.enabled) createListBtn.clicked()
                }

                ActionButton {
                    id: createListBtn
                    primary: true
                    implicitHeight: Theme.controlHeightMd + 2
                    text: "+ List"
                    enabled: newListTitleInput.text.trim().length > 0
                    onClicked: {
                        plannerView.clearPendingChecklistDelete();
                        if (ChecklistModel.addChecklist(newListTitleInput.text, -1)) {
                            newListTitleInput.clear();
                            const lastRow = ChecklistModel.rowCount() - 1;
                            const idx = ChecklistModel.index(lastRow, 0);
                            ChecklistItemModel.activeChecklistId = ChecklistModel.data(idx, ChecklistModel.IdRole);
                        }
                    }
                }
            }

            // Horizontal Checklist Selector Tabs
            TabStrip {
                id: checklistTabs
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.tabHeight + 2
                visible: plannerView.checklistTabItems.length > 0
                variant: "underline"
                editable: true
                closable: true
                items: plannerView.checklistTabItems
                currentValue: ChecklistItemModel.activeChecklistId
                markedForCloseValue: plannerView.pendingDeleteChecklistId > 0
                                     ? plannerView.pendingDeleteChecklistId
                                     : null

                onTabSelected: (value) => {
                    plannerView.activeSubGoalParentId = -1;
                    plannerView.editingItemId = -1;
                    plannerView.pendingDeleteItemId = -1;
                    plannerView.clearPendingChecklistDelete();
                    ChecklistItemModel.activeChecklistId = value;
                }

                onTabEditRequested: (value) => {
                    const meta = plannerView.findChecklistMeta(value);
                    if (meta) {
                        plannerView.clearPendingChecklistDelete();
                        renameChecklistDialog.openForRename(meta.checklistId, meta.title);
                    }
                }

                onTabCloseRequested: (value) => {
                    if (plannerView.pendingDeleteChecklistId === value) {
                        plannerView.clearPendingChecklistDelete();
                        return;
                    }
                    const meta = plannerView.findChecklistMeta(value);
                    if (meta) {
                        plannerView.pendingDeleteChecklistId = meta.checklistId;
                        plannerView.pendingDeleteChecklistTitle = meta.title;
                        plannerView.pendingDeleteChecklistTotal = Number(meta.totalCount) || 0;
                    }
                }
            }

            // Inline Checklist Delete Confirmation Banner
            ObsidianPane {
                Layout.fillWidth: true
                visible: plannerView.pendingDeleteChecklistId > 0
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
                        text: {
                            const n = plannerView.pendingDeleteChecklistTotal;
                            const suffix = n <= 0
                                ? ""
                                : (n === 1 ? " and its 1 item" : " and its " + n + " items");
                            return "Delete \"" + plannerView.pendingDeleteChecklistTitle + "\"" + suffix + "?";
                        }
                    }

                    RowActionButton {
                        text: "Cancel"
                        labelColor: Theme.textSecondary
                        onClicked: plannerView.clearPendingChecklistDelete()
                    }

                    ActionButton {
                        id: confirmDeleteListBtn
                        compact: true
                        danger: true
                        text: "Delete"
                        onClicked: {
                            const delId = plannerView.pendingDeleteChecklistId;
                            const deletingActive = (ChecklistItemModel.activeChecklistId === delId);
                            plannerView.clearPendingChecklistDelete();
                            if (ChecklistModel.removeChecklist(delId) && deletingActive) {
                                plannerView.activeSubGoalParentId = -1;
                                plannerView.editingItemId = -1;
                                plannerView.pendingDeleteItemId = -1;
                                ChecklistItemModel.activeChecklistId = -1;
                                plannerView.ensureChecklistSelected();
                            }
                        }
                    }
                }
            }

            // Add Root Item to Active Checklist
            RowLayout {
                Layout.fillWidth: true
                visible: ChecklistItemModel.activeChecklistId > 0
                spacing: Theme.space2

                ObsidianField {
                    id: rootGoalInput
                    Layout.fillWidth: true
                    placeholderText: "Add top-level goal or milestone..."
                    onAccepted: if (addRootGoalBtn.enabled) addRootGoalBtn.clicked()
                }

                ActionButton {
                    id: addRootGoalBtn
                    primary: true
                    implicitHeight: Theme.controlHeightMd + 2
                    text: "Add Goal"
                    enabled: rootGoalInput.text.trim().length > 0
                    onClicked: {
                        plannerView.clearPendingChecklistDelete();
                        if (ChecklistItemModel.addItem(rootGoalInput.text, -1)) {
                            rootGoalInput.clear();
                        }
                    }
                }
            }

            // Hierarchical Nested Checklist Items
            ListView {
                id: treeList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: Theme.space1 + 2
                model: ChecklistItemModel
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ThinScrollBar {}

                Label {
                    anchors.centerIn: parent
                    visible: ChecklistItemModel.activeChecklistId <= 0
                    text: "Create a checklist above to organize long-term goals."
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontBase
                }

                delegate: ColumnLayout {
                    id: treeItemDelegate
                    required property var itemId
                    required property string title
                    required property int depth
                    required property bool isCompleted
                    required property bool hasChildren

                    width: treeList.width
                    spacing: Theme.space1

                    readonly property bool isEditing: plannerView.editingItemId === treeItemDelegate.itemId
                    readonly property bool isPendingDelete: plannerView.pendingDeleteItemId === treeItemDelegate.itemId

                    function beginEdit() {
                        plannerView.activeSubGoalParentId = -1;
                        plannerView.pendingDeleteItemId = -1;
                        plannerView.editingItemId = treeItemDelegate.itemId;
                        editItemField.text = treeItemDelegate.title;
                        Qt.callLater(function() {
                            editItemField.forceActiveFocus();
                            editItemField.selectAll();
                        });
                    }

                    // Display Row (NavTreeItem)
                    NavTreeItem {
                        Layout.fillWidth: true
                        visible: !treeItemDelegate.isEditing
                        depth: treeItemDelegate.depth
                        text: treeItemDelegate.title
                        completed: treeItemDelegate.isCompleted
                        danger: treeItemDelegate.isPendingDelete
                        showActiveRail: false
                        rowHeight: Theme.rowHeight + 2

                        onDoubleClicked: treeItemDelegate.beginEdit()

                        leading: [
                            Label {
                                visible: treeItemDelegate.depth > 0
                                text: "↳"
                                color: Theme.textMuted
                                font.pixelSize: Theme.fontBase
                            },
                            ObsidianCheckBox {
                                checked: treeItemDelegate.isCompleted
                                onToggled: {
                                    plannerView.clearPendingChecklistDelete();
                                    plannerView.pendingDeleteItemId = -1;
                                    ChecklistItemModel.toggleItem(treeItemDelegate.itemId);
                                }
                            }
                        ]

                        RowActionButton {
                            visible: !treeItemDelegate.isPendingDelete
                            text: "Edit"
                            labelColor: Theme.accentText
                            onClicked: treeItemDelegate.beginEdit()
                        }

                        ActionButton {
                            visible: !treeItemDelegate.isPendingDelete
                            compact: true
                            text: "+ Sub"
                            onClicked: {
                                plannerView.editingItemId = -1;
                                plannerView.pendingDeleteItemId = -1;
                                if (plannerView.activeSubGoalParentId === treeItemDelegate.itemId) {
                                    plannerView.activeSubGoalParentId = -1;
                                } else {
                                    plannerView.activeSubGoalParentId = treeItemDelegate.itemId;
                                    subGoalField.clear();
                                    Qt.callLater(function() { subGoalField.forceActiveFocus(); });
                                }
                            }
                        }

                        RowActionButton {
                            visible: !treeItemDelegate.isPendingDelete
                            text: "✕"
                            labelColor: Theme.textMuted
                            onClicked: {
                                plannerView.clearPendingChecklistDelete();
                                if (treeItemDelegate.hasChildren) {
                                    plannerView.editingItemId = -1;
                                    plannerView.activeSubGoalParentId = -1;
                                    plannerView.pendingDeleteItemId = treeItemDelegate.itemId;
                                } else {
                                    if (plannerView.editingItemId === treeItemDelegate.itemId) {
                                        plannerView.editingItemId = -1;
                                    }
                                    if (plannerView.activeSubGoalParentId === treeItemDelegate.itemId) {
                                        plannerView.activeSubGoalParentId = -1;
                                    }
                                    ChecklistItemModel.removeItem(treeItemDelegate.itemId);
                                }
                            }
                        }

                        Label {
                            visible: treeItemDelegate.isPendingDelete
                            text: "Delete + sub-items?"
                            color: Theme.dangerText
                            font.pixelSize: Theme.fontSm
                            font.weight: Theme.weightMedium
                        }

                        RowActionButton {
                            visible: treeItemDelegate.isPendingDelete
                            text: "Cancel"
                            labelColor: Theme.textSecondary
                            onClicked: plannerView.pendingDeleteItemId = -1
                        }

                        ActionButton {
                            visible: treeItemDelegate.isPendingDelete
                            compact: true
                            danger: true
                            text: "Delete"
                            onClicked: {
                                if (plannerView.activeSubGoalParentId === treeItemDelegate.itemId) {
                                    plannerView.activeSubGoalParentId = -1;
                                }
                                plannerView.pendingDeleteItemId = -1;
                                ChecklistItemModel.removeItem(treeItemDelegate.itemId);
                            }
                        }
                    }

                    // Full-Width Inline Edit Row
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: Math.max(0, treeItemDelegate.depth) * Theme.indentStep
                        visible: treeItemDelegate.isEditing
                        height: Theme.rowHeight + 2
                        radius: Theme.radiusMd
                        color: Theme.bgSurface
                        border.width: Theme.borderThin
                        border.color: Theme.borderFocus

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.space2
                            anchors.rightMargin: Theme.space2
                            spacing: Theme.space2

                            ObsidianField {
                                id: editItemField
                                Layout.fillWidth: true
                                implicitHeight: Theme.controlHeightMd - 2
                                font.pixelSize: treeItemDelegate.depth === 0 ? Theme.fontLg : Theme.fontBase
                                Keys.onEscapePressed: (event) => {
                                    plannerView.editingItemId = -1;
                                    event.accepted = true;
                                }
                                onAccepted: {
                                    if (editItemField.text.trim().length > 0
                                            && ChecklistItemModel.renameItem(treeItemDelegate.itemId, editItemField.text)) {
                                        plannerView.editingItemId = -1;
                                    }
                                }
                            }

                            ActionButton {
                                id: saveItemBtn
                                compact: true
                                primary: true
                                text: "Save"
                                enabled: editItemField.text.trim().length > 0
                                onClicked: {
                                    if (ChecklistItemModel.renameItem(treeItemDelegate.itemId, editItemField.text)) {
                                        plannerView.editingItemId = -1;
                                    }
                                }
                            }

                            RowActionButton {
                                text: "Cancel"
                                labelColor: Theme.textSecondary
                                onClicked: plannerView.editingItemId = -1
                            }
                        }
                    }

                    // Inline Sub-Goal Creator Row
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: (Math.max(0, treeItemDelegate.depth) + 1) * Theme.indentStep
                        visible: plannerView.activeSubGoalParentId === treeItemDelegate.itemId
                        spacing: Theme.space1 + 2

                        ObsidianField {
                            id: subGoalField
                            Layout.fillWidth: true
                            implicitHeight: Theme.controlHeightMd
                            font.pixelSize: Theme.fontMd
                            placeholderText: "Sub-goal under \"" + treeItemDelegate.title + "\"..."
                            Keys.onEscapePressed: (event) => {
                                plannerView.activeSubGoalParentId = -1;
                                event.accepted = true;
                            }
                            onAccepted: if (addSubBtn.enabled) addSubBtn.clicked()
                        }

                        ActionButton {
                            id: addSubBtn
                            primary: true
                            compact: true
                            implicitHeight: Theme.controlHeightMd
                            text: "Add"
                            enabled: subGoalField.text.trim().length > 0
                            onClicked: {
                                plannerView.clearPendingChecklistDelete();
                                if (ChecklistItemModel.addItem(subGoalField.text, treeItemDelegate.itemId)) {
                                    subGoalField.clear();
                                    plannerView.activeSubGoalParentId = -1;
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}