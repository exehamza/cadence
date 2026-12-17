import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0

Popup {
    id: dialog
    modal: true
    focus: true
    anchors.centerIn: Overlay.overlay
    width: Math.min(540, parent ? parent.width - 48 : 540)
    padding: 22

    property string selectedColor: "#6366F1"
    property var editingSubjectId: -1
    property bool showArchived: false
    property string formError: ""

    property var pendingDeleteId: -1
    property string pendingDeleteName: ""
    property var pendingDeleteSeconds: 0

    readonly property var colorSwatches: [
        "#6366F1", "#EC4899", "#10B981", "#F59E0B",
        "#06B6D4", "#8B5CF6", "#EF4444", "#14B8A6"
    ]

    function formatMinutes(totalMinutes) {
        const mins = Math.max(0, Math.round(totalMinutes));
        const h = Math.floor(mins / 60);
        const m = mins % 60;
        if (h === 0) return m + "m";
        if (m === 0) return h + "h";
        return h + "h " + m + "m";
    }

    function formatLogged(totalSeconds) {
        const secs = Math.max(0, Math.round(totalSeconds));
        if (secs === 0) return "0m";
        if (secs < 60) return secs + "s";
        if (secs < 3600) return Math.floor(secs / 60) + "m";
        return (secs / 3600).toFixed(1) + "h";
    }

    function hasArchivedWithName(rawName) {
        const target = rawName.trim().toLowerCase();
        for (let i = 0; i < SubjectModel.archivedSubjects.length; ++i) {
            if (SubjectModel.archivedSubjects[i].name.toLowerCase() === target) {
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
        selectedColor = "#6366F1";
        formError = "";
    }

    onClosed: {
        resetForm();
        clearDeleteConfirmation();
    }

    background: Rectangle {
        color: "#161B26"
        radius: 16
        border.color: "#2A3244"
        border.width: 1
    }

    contentItem: ColumnLayout {
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Label {
                text: "Manage Subjects"
                color: "#F8FAFC"
                font.pixelSize: 18
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }
            ToolButton {
                text: "✕"
                onClicked: dialog.close()
                contentItem: Label {
                    text: "✕"
                    color: "#94A3B8"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }

        // Active Subjects List
        ListView {
            id: subList
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(220, Math.max(58, contentHeight))
            clip: true
            spacing: 6
            model: SubjectModel

            Label {
                anchors.centerIn: parent
                visible: subList.count === 0
                text: SubjectModel.archivedCount > 0
                      ? "No active subjects — restore one below or create a new one."
                      : "No subjects created yet."
                color: "#64748B"
                font.pixelSize: 13
            }

            delegate: Rectangle {
                width: subList.width
                height: 50
                radius: 10
                color: dialog.editingSubjectId === model.subjectId ? "#232C40" : "#11151F"
                border.color: dialog.editingSubjectId === model.subjectId ? model.colorHex : "#1E2534"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 6
                    spacing: 8

                    Rectangle {
                        width: 12
                        height: 12
                        radius: 6
                        color: model.colorHex
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Label {
                            text: model.name
                            color: "#F8FAFC"
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }

                        Label {
                            visible: model.targetWeeklyMinutes > 0
                            text: "Goal: " + dialog.formatMinutes(model.targetWeeklyMinutes) + "/wk"
                            color: "#64748B"
                            font.pixelSize: 11
                        }
                    }

                    Label {
                        text: dialog.formatLogged(model.totalSeconds)
                        color: "#94A3B8"
                        font.pixelSize: 12
                        font.features: { "tnum": 1 }
                    }

                    ToolButton {
                        text: "Archive"
                        onClicked: {
                            if (dialog.editingSubjectId === model.subjectId) {
                                dialog.resetForm();
                            }
                            if (dialog.pendingDeleteId === model.subjectId) {
                                dialog.clearDeleteConfirmation();
                            }
                            SubjectModel.archiveSubject(model.subjectId);
                        }
                        contentItem: Label {
                            text: "Archive"
                            color: "#F59E0B"
                            font.pixelSize: 12
                        }
                    }

                    ToolButton {
                        text: "Edit"
                        onClicked: {
                            dialog.editingSubjectId = model.subjectId;
                            nameInput.text = model.name;
                            dialog.selectedColor = model.colorHex;
                            weeklyGoalSpin.value = model.targetWeeklyMinutes;
                            dialog.formError = "";
                        }
                        contentItem: Label {
                            text: "Edit"
                            color: "#38BDF8"
                            font.pixelSize: 12
                        }
                    }

                    ToolButton {
                        text: "✕"
                        onClicked: dialog.requestDelete(model.subjectId, model.name, model.totalSeconds)
                        contentItem: Label {
                            text: "✕"
                            color: "#F87171"
                            font.pixelSize: 12
                        }
                    }
                }
            }
        }

        // Collapsible Archived Subjects Section
        ColumnLayout {
            Layout.fillWidth: true
            visible: SubjectModel.archivedCount > 0
            spacing: 6

            Rectangle {
                Layout.fillWidth: true
                height: 32
                radius: 8
                color: "#11151F"
                border.color: "#1E2534"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10

                    Label {
                        text: (dialog.showArchived ? "▾ " : "▸ ")
                              + "Archived (" + SubjectModel.archivedCount + ")"
                        color: "#94A3B8"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        Layout.fillWidth: true
                    }

                    Label {
                        text: dialog.showArchived ? "Hide" : "Show"
                        color: "#64748B"
                        font.pixelSize: 11
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: dialog.showArchived = !dialog.showArchived
                }
            }

            ListView {
                id: archivedList
                visible: dialog.showArchived
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(132, contentHeight)
                clip: true
                spacing: 6
                model: SubjectModel.archivedSubjects

                delegate: Rectangle {
                    required property var modelData
                    width: archivedList.width
                    height: 44
                    radius: 10
                    color: "#0F131C"
                    border.color: "#1C2331"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 6
                        spacing: 8

                        Rectangle {
                            width: 10
                            height: 10
                            radius: 5
                            color: modelData.colorHex
                            opacity: 0.55
                        }

                        Label {
                            text: modelData.name
                            color: "#94A3B8"
                            font.pixelSize: 13
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }

                        Label {
                            text: dialog.formatLogged(modelData.totalSeconds)
                            color: "#64748B"
                            font.pixelSize: 12
                            font.features: { "tnum": 1 }
                        }

                        ToolButton {
                            text: "Restore"
                            onClicked: {
                                if (dialog.pendingDeleteId === modelData.subjectId) {
                                    dialog.clearDeleteConfirmation();
                                }
                                dialog.formError = "";
                                SubjectModel.restoreSubject(modelData.subjectId);
                            }
                            contentItem: Label {
                                text: "Restore"
                                color: "#34D399"
                                font.pixelSize: 12
                            }
                        }

                        ToolButton {
                            text: "✕"
                            onClicked: dialog.requestDelete(modelData.subjectId, modelData.name, modelData.totalSeconds)
                            contentItem: Label {
                                text: "✕"
                                color: "#F87171"
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }
        }

        // Inline Confirmation Banner for Permanent Deletion
        Rectangle {
            Layout.fillWidth: true
            visible: dialog.pendingDeleteId > 0
            implicitHeight: confirmRow.implicitHeight + 16
            radius: 10
            color: "#2A1215"
            border.color: "#7F1D1D"

            RowLayout {
                id: confirmRow
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: 10
                spacing: 8

                Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    color: "#FECACA"
                    font.pixelSize: 12
                    text: "Permanently delete \"" + dialog.pendingDeleteName + "\" and its "
                          + dialog.formatLogged(dialog.pendingDeleteSeconds) + " of study history? Use Archive to keep history."
                }

                Button {
                    text: "Cancel"
                    onClicked: dialog.clearDeleteConfirmation()
                }

                Button {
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

        Rectangle { Layout.fillWidth: true; height: 1; color: "#262E3F" }

        Label {
            text: dialog.editingSubjectId > 0 ? "Edit Subject" : "Add New Subject"
            color: "#94A3B8"
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            TextField {
                id: nameInput
                Layout.fillWidth: true
                placeholderText: "Subject name (e.g., CS2115)"
                color: "#F8FAFC"
                placeholderTextColor: "#64748B"
                onTextEdited: dialog.formError = ""
                background: Rectangle {
                    radius: 8
                    color: "#0F1117"
                    border.color: nameInput.activeFocus ? dialog.selectedColor : "#2A3244"
                }
            }

            Label {
                text: "Weekly Goal (m):"
                color: "#94A3B8"
                font.pixelSize: 12
            }

            SpinBox {
                id: weeklyGoalSpin
                from: 0
                to: 3600
                stepSize: 30
                value: 0
            }
        }

        Label {
            visible: dialog.formError.length > 0
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            color: "#FCA5A5"
            font.pixelSize: 12
            text: dialog.formError
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Repeater {
                model: dialog.colorSwatches
                delegate: Rectangle {
                    required property string modelData
                    width: 22
                    height: 22
                    radius: 11
                    color: modelData
                    border.color: dialog.selectedColor === modelData ? "#FFFFFF" : "transparent"
                    border.width: 2

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: dialog.selectedColor = modelData
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Button {
                visible: dialog.editingSubjectId > 0
                text: "Cancel"
                onClicked: dialog.resetForm()
            }

            Button {
                text: dialog.editingSubjectId > 0 ? "Save" : "Create"
                enabled: nameInput.text.trim().length > 0
                onClicked: {
                    let ok = false;
                    if (dialog.editingSubjectId > 0) {
                        ok = SubjectModel.editSubject(dialog.editingSubjectId, nameInput.text, dialog.selectedColor, weeklyGoalSpin.value);
                    } else {
                        ok = SubjectModel.addSubject(nameInput.text, dialog.selectedColor, weeklyGoalSpin.value);
                    }

                    if (ok) {
                        dialog.resetForm();
                    } else if (dialog.hasArchivedWithName(nameInput.text)) {
                        dialog.showArchived = true;
                        dialog.formError = "A subject with that name is archived above — click Restore instead.";
                    } else {
                        dialog.formError = "A subject with that name already exists.";
                    }
                }
            }
        }
    }
}