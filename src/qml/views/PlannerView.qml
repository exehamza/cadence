import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0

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

    Component.onCompleted: ensureChecklistSelected()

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

    Popup {
        id: editReminderDialog
        modal: true
        focus: true
        anchors.centerIn: Overlay.overlay
        width: Math.min(440, parent ? parent.width - 48 : 440)
        padding: 22

        property var editingReminderId: -1
        property var editingSubjectId: -1
        property string editingCategory: "task"
        property string editingDescription: ""
        property string errorMessage: ""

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
            editRemTitle.forceActiveFocus();
        }

        onClosed: {
            editingReminderId = -1;
            editingSubjectId = -1;
            editingDescription = "";
            errorMessage = "";
        }

        background: Rectangle {
            color: "#161B26"
            radius: 16
            border.color: "#2A3244"
            border.width: 1
        }

        contentItem: ColumnLayout {
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                Label {
                    text: "Edit Reminder"
                    color: "#F8FAFC"
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                }
                ToolButton {
                    text: "✕"
                    onClicked: editReminderDialog.close()
                    contentItem: Label {
                        text: "✕"
                        color: "#94A3B8"
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }

            TextField {
                id: editRemTitle
                Layout.fillWidth: true
                placeholderText: "Reminder title"
                color: "#F8FAFC"
                placeholderTextColor: "#64748B"
                background: Rectangle {
                    radius: 8
                    color: "#0F1117"
                    border.color: editRemTitle.activeFocus ? "#6366F1" : "#2A3244"
                }
                onAccepted: if (saveRemBtn.enabled) saveRemBtn.clicked()
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                ComboBox {
                    id: editRemCategory
                    Layout.preferredWidth: 132
                    model: [
                        { label: "Task",        val: "task" },
                        { label: "Assignment",  val: "assignment" },
                        { label: "Examination", val: "examination" }
                    ]
                    textRole: "label"
                }

                ComboBox {
                    id: editRemSubject
                    Layout.fillWidth: true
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
                    textRole: "name"
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                TextField {
                    id: editRemDate
                    Layout.fillWidth: true
                    placeholderText: "YYYY-MM-DD (blank = undated)"
                    color: "#F8FAFC"
                    placeholderTextColor: "#64748B"
                    font.pixelSize: 12
                    background: Rectangle { radius: 8; color: "#0F1117"; border.color: "#2A3244" }
                    onTextEdited: editReminderDialog.errorMessage = ""
                }

                TextField {
                    id: editRemTime
                    Layout.preferredWidth: 74
                    placeholderText: "HH:mm"
                    color: "#F8FAFC"
                    placeholderTextColor: "#64748B"
                    font.pixelSize: 12
                    background: Rectangle { radius: 8; color: "#0F1117"; border.color: "#2A3244" }
                    onTextEdited: editReminderDialog.errorMessage = ""
                }

                ToolButton {
                    text: "Clear"
                    enabled: editRemDate.text.length > 0 || editRemTime.text.length > 0
                    onClicked: {
                        editRemDate.clear();
                        editRemTime.clear();
                        editReminderDialog.errorMessage = "";
                    }
                    contentItem: Label {
                        text: "Clear"
                        color: parent.enabled ? "#94A3B8" : "#475569"
                        font.pixelSize: 12
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }

            Label {
                visible: editReminderDialog.errorMessage.length > 0
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: editReminderDialog.errorMessage
                color: "#FB7185"
                font.pixelSize: 12
            }

            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Button {
                    text: "Cancel"
                    onClicked: editReminderDialog.close()
                }
                Button {
                    id: saveRemBtn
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
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 20

        // =====================================================================
        // LEFT PANE: Categorized Reminders + "Push to Tomorrow"
        // =====================================================================
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 52
            radius: 16
            color: "#141822"
            border.color: "#232A3B"
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 14

                // Header + Filter Bar
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Label {
                        text: "Reminders & Deadlines"
                        color: "#F8FAFC"
                        font.pixelSize: 18
                        font.weight: Font.DemiBold
                        Layout.fillWidth: true
                    }

                    CheckBox {
                        id: showCompletedToggle
                        checked: ReminderFilter.showCompleted
                        text: "Show Done"
                        onToggled: ReminderFilter.showCompleted = checked
                        contentItem: Label {
                            text: showCompletedToggle.text
                            color: "#94A3B8"
                            font.pixelSize: 12
                            leftPadding: showCompletedToggle.indicator.width + 6
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }

                // Category Filter Pills
                RowLayout {
                    spacing: 6
                    Repeater {
                        model: [
                            { label: "All",          val: "all" },
                            { label: "Tasks",        val: "task" },
                            { label: "Assignments",  val: "assignment" },
                            { label: "Examinations", val: "examination" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool active: ReminderFilter.categoryFilter === modelData.val
                            implicitWidth: catLbl.implicitWidth + 22
                            implicitHeight: 30
                            radius: 15
                            color: active ? "#4F46E5" : "#1C2230"
                            border.color: active ? "#6366F1" : "#283044"

                            Label {
                                id: catLbl
                                anchors.centerIn: parent
                                text: modelData.label
                                color: active ? "#FFFFFF" : "#94A3B8"
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    plannerView.pendingDeleteReminderId = -1;
                                    ReminderFilter.categoryFilter = modelData.val;
                                }
                            }
                        }
                    }
                }

                // Quick-Add Reminder Form
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: addFormCol.implicitHeight + 20
                    radius: 12
                    color: "#0F121A"
                    border.color: plannerView.quickAddError.length > 0 ? "#FB7185" : "#22293A"

                    ColumnLayout {
                        id: addFormCol
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            TextField {
                                id: remTitleInput
                                Layout.fillWidth: true
                                placeholderText: "Add task, assignment, or exam..."
                                color: "#F8FAFC"
                                placeholderTextColor: "#64748B"
                                background: Rectangle {
                                    radius: 8
                                    color: "#161B26"
                                    border.color: remTitleInput.activeFocus ? "#6366F1" : "#273043"
                                }
                                onTextEdited: plannerView.quickAddError = ""
                                onAccepted: if (addRemBtn.enabled) addRemBtn.clicked()
                            }

                            ComboBox {
                                id: remCategoryBox
                                Layout.preferredWidth: 132
                                model: [
                                    { label: "Task",        val: "task" },
                                    { label: "Assignment",  val: "assignment" },
                                    { label: "Examination", val: "examination" }
                                ]
                                textRole: "label"
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            ComboBox {
                                id: remSubjectBox
                                Layout.fillWidth: true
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
                                textRole: "name"
                            }

                            TextField {
                                id: remDateInput
                                Layout.preferredWidth: 112
                                text: plannerView.todayIso
                                placeholderText: "YYYY-MM-DD"
                                color: "#F8FAFC"
                                placeholderTextColor: "#64748B"
                                font.pixelSize: 12
                                background: Rectangle { radius: 8; color: "#161B26"; border.color: "#273043" }
                                onTextEdited: plannerView.quickAddError = ""
                            }

                            TextField {
                                id: remTimeInput
                                Layout.preferredWidth: 68
                                text: "23:59"
                                placeholderText: "HH:mm"
                                color: "#F8FAFC"
                                placeholderTextColor: "#64748B"
                                font.pixelSize: 12
                                background: Rectangle { radius: 8; color: "#161B26"; border.color: "#273043" }
                                onTextEdited: plannerView.quickAddError = ""
                            }

                            Button {
                                id: addRemBtn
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
                            color: "#FB7185"
                            font.pixelSize: 12
                        }
                    }
                }

                // Reminders ListView
                ListView {
                    id: remindersList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: ReminderFilter

                    Label {
                        anchors.centerIn: parent
                        visible: remindersList.count === 0
                        text: "No reminders in this view."
                        color: "#64748B"
                        font.pixelSize: 13
                    }

                    delegate: Rectangle {
                        id: remRow
                        readonly property bool isPendingDelete: plannerView.pendingDeleteReminderId === model.reminderId

                        width: remindersList.width
                        height: 64
                        radius: 11
                        color: remRow.isPendingDelete
                               ? "#2A151B"
                               : (model.isCompleted ? "#10141D" : "#181E2C")
                        border.color: remRow.isPendingDelete
                                      ? "#FB7185"
                                      : (model.category === "examination" && !model.isCompleted
                                         ? "#F43F5E"
                                         : "#252E42")
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 10
                            spacing: 10

                            // Subject Color Accent Strip
                            Rectangle {
                                width: 4
                                height: 38
                                radius: 2
                                color: model.subjectColorHex
                            }

                            CheckBox {
                                checked: model.isCompleted
                                onToggled: {
                                    plannerView.pendingDeleteReminderId = -1;
                                    ReminderModel.toggleCompleted(model.reminderId);
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3

                                RowLayout {
                                    spacing: 6
                                    Label {
                                        text: model.title
                                        color: model.isCompleted ? "#64748B" : "#F8FAFC"
                                        font.pixelSize: 14
                                        font.weight: Font.Medium
                                        font.strikeout: model.isCompleted
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }

                                RowLayout {
                                    spacing: 8

                                    // Category Tag
                                    Rectangle {
                                        implicitWidth: catTagText.implicitWidth + 12
                                        implicitHeight: 18
                                        radius: 4
                                        color: model.category === "examination"
                                               ? "#3B1522"
                                               : (model.category === "assignment" ? "#1E293B" : "#1B2436")

                                        Label {
                                            id: catTagText
                                            anchors.centerIn: parent
                                            text: model.category.toUpperCase()
                                            color: model.category === "examination"
                                                   ? "#FDA4AF"
                                                   : (model.category === "assignment" ? "#7DD3FC" : "#94A3B8")
                                            font.pixelSize: 10
                                            font.weight: Font.Bold
                                        }
                                    }

                                    Label {
                                        visible: model.subjectName.length > 0
                                        text: model.subjectName
                                        color: model.subjectColorHex
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                    }

                                    Label {
                                        visible: model.dueDate.length > 0
                                        text: {
                                            if (model.dueDate === plannerView.todayIso) return "• Today";
                                            if (model.dueDate === plannerView.tomorrowIso) return "• Tomorrow";
                                            return "• " + model.dueDate;
                                        }
                                        color: (!model.isCompleted && model.dueDate < plannerView.todayIso && model.dueDate.length > 0)
                                               ? "#FB7185"
                                               : "#94A3B8"
                                        font.pixelSize: 11
                                    }
                                }
                            }

                            ToolButton {
                                visible: !remRow.isPendingDelete
                                text: "Edit"
                                onClicked: editReminderDialog.openForEdit({
                                    reminderId: model.reminderId,
                                    title: model.title,
                                    description: model.description,
                                    category: model.category,
                                    subjectId: model.subjectId,
                                    dueAt: model.dueAt,
                                    dueDate: model.dueDate
                                })
                                contentItem: Label {
                                    text: "Edit"
                                    color: "#38BDF8"
                                    font.pixelSize: 12
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }

                            // One-Click "Push to Tomorrow" Action
                            Button {
                                visible: !remRow.isPendingDelete && !model.isCompleted
                                text: "→ Tomorrow"
                                implicitHeight: 28
                                onClicked: {
                                    plannerView.pendingDeleteReminderId = -1;
                                    ReminderModel.pushToTomorrow(model.reminderId);
                                }
                                background: Rectangle {
                                    radius: 6
                                    color: "#222B3F"
                                    border.color: "#334155"
                                }
                                contentItem: Label {
                                    text: "→ Tomorrow"
                                    color: "#E2E8F0"
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    leftPadding: 8
                                    rightPadding: 8
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }

                            ToolButton {
                                visible: !remRow.isPendingDelete
                                text: "✕"
                                onClicked: plannerView.pendingDeleteReminderId = model.reminderId
                                contentItem: Label {
                                    text: "✕"
                                    color: "#64748B"
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }
                            ToolButton {
                                visible: remRow.isPendingDelete
                                text: "Cancel"
                                onClicked: plannerView.pendingDeleteReminderId = -1
                                contentItem: Label {
                                    text: "Cancel"
                                    color: "#CBD5E1"
                                    font.pixelSize: 11
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }

                            Button {
                                visible: remRow.isPendingDelete
                                text: "Delete"
                                implicitHeight: 26
                                onClicked: {
                                    plannerView.pendingDeleteReminderId = -1;
                                    ReminderModel.removeReminder(model.reminderId);
                                }
                                background: Rectangle {
                                    radius: 6
                                    color: "#DC2626"
                                }
                                contentItem: Label {
                                    text: "Delete"
                                    color: "#FFFFFF"
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    leftPadding: 10
                                    rightPadding: 10
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }
                        }
                    }
                }
            }
        }

        // =====================================================================
        // RIGHT PANE: Long-Term Nested Checklists
        // =====================================================================
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 48
            radius: 16
            color: "#141822"
            border.color: "#232A3B"
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: "Long-Term Checklists"
                        color: "#F8FAFC"
                        font.pixelSize: 18
                        font.weight: Font.DemiBold
                        Layout.fillWidth: true
                    }
                }

                // New Top-Level Checklist Bar
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    TextField {
                        id: newListTitleInput
                        Layout.fillWidth: true
                        placeholderText: "New list (e.g., CS Books to Read)..."
                        color: "#F8FAFC"
                        placeholderTextColor: "#64748B"
                        background: Rectangle {
                            radius: 8
                            color: "#0F121A"
                            border.color: newListTitleInput.activeFocus ? "#10B981" : "#273043"
                        }
                        onAccepted: if (createListBtn.enabled) createListBtn.clicked()
                    }

                    Button {
                        id: createListBtn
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
                ListView {
                    id: checklistTabs
                    Layout.fillWidth: true
                    Layout.preferredHeight: 38
                    orientation: ListView.Horizontal
                    spacing: 8
                    clip: true
                    model: ChecklistModel

                    delegate: Rectangle {
                        readonly property bool selected: ChecklistItemModel.activeChecklistId === model.checklistId
                        readonly property bool markedForDelete: plannerView.pendingDeleteChecklistId === model.checklistId
                        implicitWidth: tabRow.implicitWidth + 24
                        implicitHeight: 36
                        radius: 10
                        color: markedForDelete
                               ? "#2A151B"
                               : (selected ? "#1E293B" : "#0F121A")
                        border.color: markedForDelete
                                      ? "#FB7185"
                                      : (selected ? "#38BDF8" : "#232B3D")

                        RowLayout {
                            id: tabRow
                            anchors.centerIn: parent
                            spacing: 8

                            Label {
                                text: model.title
                                color: selected ? "#F8FAFC" : "#94A3B8"
                                font.pixelSize: 13
                                font.weight: selected ? Font.DemiBold : Font.Normal
                            }

                            Label {
                                text: model.completedCount + "/" + model.totalCount
                                color: "#38BDF8"
                                font.pixelSize: 11
                                font.weight: Font.Bold
                            }

                            MouseArea {
                                visible: selected
                                Layout.preferredWidth: renameTabLbl.implicitWidth + 4
                                Layout.preferredHeight: 18
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    plannerView.clearPendingChecklistDelete();
                                    renameChecklistDialog.openForRename(model.checklistId, model.title);
                                }
                                Label {
                                    id: renameTabLbl
                                    anchors.centerIn: parent
                                    text: "Edit"
                                    color: "#38BDF8"
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                }
                            }

                            MouseArea {
                                Layout.preferredWidth: 14
                                Layout.preferredHeight: 14
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (plannerView.pendingDeleteChecklistId === model.checklistId) {
                                        plannerView.clearPendingChecklistDelete();
                                    } else {
                                        plannerView.pendingDeleteChecklistId = model.checklistId;
                                        plannerView.pendingDeleteChecklistTitle = model.title;
                                        plannerView.pendingDeleteChecklistTotal = model.totalCount;
                                    }
                                }
                                Label {
                                    anchors.centerIn: parent
                                    text: "✕"
                                    color: markedForDelete ? "#FB7185" : "#64748B"
                                    font.pixelSize: 10
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            z: -1
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                plannerView.activeSubGoalParentId = -1;
                                plannerView.editingItemId = -1;
                                plannerView.pendingDeleteItemId = -1;
                                plannerView.clearPendingChecklistDelete();
                                ChecklistItemModel.activeChecklistId = model.checklistId;
                            }
                        }
                    }
                }

                // Inline Checklist Delete Confirmation Banner
                Rectangle {
                    visible: plannerView.pendingDeleteChecklistId > 0
                    Layout.fillWidth: true
                    implicitHeight: deleteBannerRow.implicitHeight + 16
                    radius: 10
                    color: "#2A151B"
                    border.color: "#FB7185"
                    border.width: 1

                    RowLayout {
                        id: deleteBannerRow
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 10
                        spacing: 8

                        Label {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            color: "#FECDD3"
                            font.pixelSize: 12
                            text: {
                                const n = plannerView.pendingDeleteChecklistTotal;
                                const suffix = n <= 0
                                    ? ""
                                    : (n === 1 ? " and its 1 item" : " and its " + n + " items");
                                return "Delete \"" + plannerView.pendingDeleteChecklistTitle + "\"" + suffix + "?";
                            }
                        }

                        ToolButton {
                            text: "Cancel"
                            onClicked: plannerView.clearPendingChecklistDelete()
                            contentItem: Label {
                                text: "Cancel"
                                color: "#CBD5E1"
                                font.pixelSize: 11
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        Button {
                            id: confirmDeleteListBtn
                            text: "Delete"
                            implicitHeight: 26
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
                            background: Rectangle {
                                radius: 6
                                color: "#DC2626"
                            }
                            contentItem: Label {
                                text: "Delete"
                                color: "#FFFFFF"
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                leftPadding: 10
                                rightPadding: 10
                                verticalAlignment: Text.AlignVCenter
                            }
                        }
                    }
                }

                // Add Root Item to Active Checklist
                RowLayout {
                    Layout.fillWidth: true
                    visible: ChecklistItemModel.activeChecklistId > 0
                    spacing: 8

                    TextField {
                        id: rootGoalInput
                        Layout.fillWidth: true
                        placeholderText: "Add top-level goal or milestone..."
                        color: "#F8FAFC"
                        placeholderTextColor: "#64748B"
                        background: Rectangle {
                            radius: 8
                            color: "#0F121A"
                            border.color: rootGoalInput.activeFocus ? "#38BDF8" : "#273043"
                        }
                        onAccepted: if (addRootGoalBtn.enabled) addRootGoalBtn.clicked()
                    }

                    Button {
                        id: addRootGoalBtn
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
                    spacing: 6
                    model: ChecklistItemModel

                    Label {
                        anchors.centerIn: parent
                        visible: ChecklistItemModel.activeChecklistId <= 0
                        text: "Create a checklist above to organize long-term goals."
                        color: "#64748B"
                        font.pixelSize: 13
                    }

                    delegate: ColumnLayout {
                        id: treeItemDelegate
                        width: treeList.width
                        spacing: 4

                        readonly property bool isEditing: plannerView.editingItemId === model.itemId
                        readonly property bool isPendingDelete: plannerView.pendingDeleteItemId === model.itemId

                        function beginEdit() {
                            plannerView.activeSubGoalParentId = -1;
                            plannerView.pendingDeleteItemId = -1;
                            plannerView.editingItemId = model.itemId;
                            editItemField.text = model.title;
                            Qt.callLater(function() {
                                editItemField.forceActiveFocus();
                                editItemField.selectAll();
                            });
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.leftMargin: model.depth * 24
                            height: 44
                            radius: 9
                            color: treeItemDelegate.isPendingDelete
                                   ? "#2A151B"
                                   : (model.depth === 0 ? "#181E2C" : "#121722")
                            border.color: treeItemDelegate.isEditing
                                          ? "#38BDF8"
                                          : (treeItemDelegate.isPendingDelete
                                             ? "#FB7185"
                                             : (model.depth === 0 ? "#273147" : "#1D2434"))

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 8
                                spacing: 8

                                Label {
                                    visible: model.depth > 0
                                    text: "↳"
                                    color: "#475569"
                                    font.pixelSize: 13
                                }

                                CheckBox {
                                    checked: model.isCompleted
                                    onToggled: {
                                        plannerView.clearPendingChecklistDelete();
                                        plannerView.pendingDeleteItemId = -1;
                                        ChecklistItemModel.toggleItem(model.itemId);
                                    }
                                }

                                Label {
                                    visible: !treeItemDelegate.isEditing
                                    text: model.title
                                    color: model.isCompleted ? "#64748B" : "#F8FAFC"
                                    font.pixelSize: model.depth === 0 ? 14 : 13
                                    font.weight: model.depth === 0 ? Font.Medium : Font.Normal
                                    font.strikeout: model.isCompleted
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true

                                    MouseArea {
                                        anchors.fill: parent
                                        onDoubleClicked: treeItemDelegate.beginEdit()
                                    }
                                }

                                TextField {
                                    id: editItemField
                                    visible: treeItemDelegate.isEditing
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 30
                                    color: "#F8FAFC"
                                    font.pixelSize: model.depth === 0 ? 14 : 13
                                    leftPadding: 8
                                    rightPadding: 8
                                    topPadding: 0
                                    bottomPadding: 0
                                    verticalAlignment: Text.AlignVCenter
                                    background: Rectangle {
                                        radius: 6
                                        color: "#0F121A"
                                        border.color: "#38BDF8"
                                    }
                                    Keys.onEscapePressed: plannerView.editingItemId = -1
                                    onAccepted: {
                                        if (editItemField.text.trim().length > 0
                                                && ChecklistItemModel.renameItem(model.itemId, editItemField.text)) {
                                            plannerView.editingItemId = -1;
                                        }
                                    }
                                }

                                Button {
                                    id: saveItemBtn
                                    visible: treeItemDelegate.isEditing
                                    text: "Save"
                                    implicitHeight: 26
                                    enabled: editItemField.text.trim().length > 0
                                    onClicked: {
                                        if (ChecklistItemModel.renameItem(model.itemId, editItemField.text)) {
                                            plannerView.editingItemId = -1;
                                        }
                                    }
                                    background: Rectangle {
                                        radius: 5
                                        color: saveItemBtn.enabled ? "#0284C7" : "#1E293B"
                                    }
                                    contentItem: Label {
                                        text: "Save"
                                        color: saveItemBtn.enabled ? "#FFFFFF" : "#64748B"
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        leftPadding: 8
                                        rightPadding: 8
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }

                                ToolButton {
                                    visible: treeItemDelegate.isEditing
                                    text: "Cancel"
                                    onClicked: plannerView.editingItemId = -1
                                    contentItem: Label {
                                        text: "Cancel"
                                        color: "#94A3B8"
                                        font.pixelSize: 11
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }

                                ToolButton {
                                    visible: !treeItemDelegate.isEditing && !treeItemDelegate.isPendingDelete
                                    text: "Edit"
                                    onClicked: treeItemDelegate.beginEdit()
                                    contentItem: Label {
                                        text: "Edit"
                                        color: "#38BDF8"
                                        font.pixelSize: 11
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }

                                Button {
                                    visible: !treeItemDelegate.isEditing && !treeItemDelegate.isPendingDelete
                                    text: "+ Sub"
                                    implicitHeight: 24
                                    onClicked: {
                                        plannerView.editingItemId = -1;
                                        plannerView.pendingDeleteItemId = -1;
                                        if (plannerView.activeSubGoalParentId === model.itemId) {
                                            plannerView.activeSubGoalParentId = -1;
                                        } else {
                                            plannerView.activeSubGoalParentId = model.itemId;
                                            subGoalField.clear();
                                            Qt.callLater(function() { subGoalField.forceActiveFocus(); });
                                        }
                                    }
                                    background: Rectangle {
                                        radius: 5
                                        color: "#1E2638"
                                    }
                                    contentItem: Label {
                                        text: "+ Sub"
                                        color: "#38BDF8"
                                        font.pixelSize: 11
                                        leftPadding: 7
                                        rightPadding: 7
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }

                                ToolButton {
                                    visible: !treeItemDelegate.isEditing && !treeItemDelegate.isPendingDelete
                                    text: "✕"
                                    onClicked: {
                                        plannerView.clearPendingChecklistDelete();
                                        if (model.hasChildren) {
                                            plannerView.editingItemId = -1;
                                            plannerView.activeSubGoalParentId = -1;
                                            plannerView.pendingDeleteItemId = model.itemId;
                                        } else {
                                            if (plannerView.editingItemId === model.itemId) {
                                                plannerView.editingItemId = -1;
                                            }
                                            if (plannerView.activeSubGoalParentId === model.itemId) {
                                                plannerView.activeSubGoalParentId = -1;
                                            }
                                            ChecklistItemModel.removeItem(model.itemId);
                                        }
                                    }
                                    contentItem: Label {
                                        text: "✕"
                                        color: "#64748B"
                                        font.pixelSize: 12
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }

                                Label {
                                    visible: treeItemDelegate.isPendingDelete
                                    text: "Delete + sub-items?"
                                    color: "#FDA4AF"
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                }

                                ToolButton {
                                    visible: treeItemDelegate.isPendingDelete
                                    text: "Cancel"
                                    onClicked: plannerView.pendingDeleteItemId = -1
                                    contentItem: Label {
                                        text: "Cancel"
                                        color: "#CBD5E1"
                                        font.pixelSize: 11
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }

                                Button {
                                    visible: treeItemDelegate.isPendingDelete
                                    text: "Delete"
                                    implicitHeight: 24
                                    onClicked: {
                                        if (plannerView.activeSubGoalParentId === model.itemId) {
                                            plannerView.activeSubGoalParentId = -1;
                                        }
                                        plannerView.pendingDeleteItemId = -1;
                                        ChecklistItemModel.removeItem(model.itemId);
                                    }
                                    background: Rectangle {
                                        radius: 5
                                        color: "#DC2626"
                                    }
                                    contentItem: Label {
                                        text: "Delete"
                                        color: "#FFFFFF"
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        leftPadding: 8
                                        rightPadding: 8
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                            }
                        }

                        // Inline Sub-Goal Creator Row
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: (model.depth + 1) * 24
                            visible: plannerView.activeSubGoalParentId === model.itemId
                            spacing: 6

                            TextField {
                                id: subGoalField
                                Layout.fillWidth: true
                                placeholderText: "Sub-goal under \"" + model.title + "\"..."
                                color: "#F8FAFC"
                                font.pixelSize: 12
                                background: Rectangle {
                                    radius: 7
                                    color: "#0F121A"
                                    border.color: "#38BDF8"
                                }
                                Keys.onEscapePressed: plannerView.activeSubGoalParentId = -1
                                onAccepted: if (addSubBtn.enabled) addSubBtn.clicked()
                            }

                            Button {
                                id: addSubBtn
                                text: "Add"
                                enabled: subGoalField.text.trim().length > 0
                                onClicked: {
                                    plannerView.clearPendingChecklistDelete();
                                    if (ChecklistItemModel.addItem(subGoalField.text, model.itemId)) {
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

    Popup {
        id: renameChecklistDialog
        modal: true
        focus: true
        anchors.centerIn: Overlay.overlay
        width: Math.min(400, parent ? parent.width - 48 : 400)
        padding: 22

        property var editingChecklistId: -1
        property string errorMessage: ""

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
            errorMessage = "";
        }

        background: Rectangle {
            color: "#161B26"
            radius: 16
            border.color: "#2A3244"
            border.width: 1
        }

        contentItem: ColumnLayout {
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                Label {
                    text: "Rename Checklist"
                    color: "#F8FAFC"
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                }
                ToolButton {
                    text: "✕"
                    onClicked: renameChecklistDialog.close()
                    contentItem: Label {
                        text: "✕"
                        color: "#94A3B8"
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }

            TextField {
                id: renameChecklistField
                Layout.fillWidth: true
                placeholderText: "Checklist title"
                color: "#F8FAFC"
                placeholderTextColor: "#64748B"
                background: Rectangle {
                    radius: 8
                    color: "#0F1117"
                    border.color: renameChecklistField.activeFocus ? "#38BDF8" : "#2A3244"
                }
                onAccepted: if (saveChecklistBtn.enabled) saveChecklistBtn.clicked()
            }

            Label {
                visible: renameChecklistDialog.errorMessage.length > 0
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: renameChecklistDialog.errorMessage
                color: "#FB7185"
                font.pixelSize: 12
            }

            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Button {
                    text: "Cancel"
                    onClicked: renameChecklistDialog.close()
                }
                Button {
                    id: saveChecklistBtn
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
            }
        }
    }
}