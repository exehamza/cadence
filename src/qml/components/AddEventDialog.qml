import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0

CommandModal {
    id: eventDialog

    title: eventDialog.isEditMode ? "Edit Calendar Event" : "New Calendar Event"
    preferredWidth: 440

    property bool isEditMode: false
    property var editingEventId: -1
    property var editingSubjectId: -1
    property string defaultDateIso: ""
    property string selectedColor: Theme.colorSwatches[0]
    property int subjectModelRevision: 0

    component FieldInput: TextField {
        id: field
        Layout.preferredHeight: Theme.controlHeightMd + 2
        color: Theme.textPrimary
        placeholderTextColor: Theme.textMuted
        font.pixelSize: Theme.fontBase
        leftPadding: Theme.space3
        rightPadding: Theme.space3
        background: Rectangle {
            radius: Theme.radiusMd
            color: Theme.bgCanvas
            border.width: Theme.borderThin
            border.color: field.activeFocus ? Theme.borderFocus : Theme.borderDefault
        }
    }

    function selectSubjectById(targetId) {
        let targetIdx = 0;
        const items = subjectCombo.model;
        for (let i = 0; i < items.length; ++i) {
            if (items[i].id === targetId) {
                targetIdx = i;
                break;
            }
        }
        subjectCombo.currentIndex = targetIdx;
    }

    function openForCreate(dateIso) {
        isEditMode = false;
        editingEventId = -1;
        editingSubjectId = -1;
        defaultDateIso = dateIso;
        selectedColor = Theme.colorSwatches[0];
        errorMessage = "";
        titleField.clear();
        locationField.clear();
        dateField.text = dateIso;
        startTimeField.text = "09:00";
        endTimeField.text = "10:00";
        allDayCheck.checked = false;
        subjectModelRevision++;
        open();
    }

    function openForEdit(item) {
        isEditMode = true;
        editingEventId = item.itemId;
        editingSubjectId = item.subjectId;
        defaultDateIso = item.eventDate;
        selectedColor = item.colorHex || Theme.colorSwatches[0];
        errorMessage = "";
        titleField.text = item.title;
        locationField.text = item.location;
        dateField.text = item.eventDate;
        allDayCheck.checked = item.isAllDay;
        startTimeField.text = item.startTime;
        endTimeField.text = item.endTime;
        subjectModelRevision++;
        open();
    }

    Connections {
        target: SubjectModel
        function onCountChanged() { eventDialog.subjectModelRevision++; }
        function onDataChanged() { eventDialog.subjectModelRevision++; }
        function onModelReset() { eventDialog.subjectModelRevision++; }
        function onArchivedSubjectsChanged() { eventDialog.subjectModelRevision++; }
    }

    onOpened: {
        selectSubjectById(isEditMode ? editingSubjectId : -1);
        Qt.callLater(function() { titleField.forceActiveFocus(); });
    }

    onClosed: {
        isEditMode = false;
        editingEventId = -1;
        editingSubjectId = -1;
    }

    FieldInput {
        id: titleField
        Layout.fillWidth: true
        placeholderText: "Event title (e.g., CS Quiz, Party Day, Study Group)"
        onTextChanged: if (eventDialog.errorMessage.length > 0) eventDialog.errorMessage = ""
        onAccepted: if (saveEventBtn.enabled) saveEventBtn.clicked()
    }

    FieldInput {
        id: locationField
        Layout.fillWidth: true
        placeholderText: "Location or notes (optional)"
        onAccepted: if (saveEventBtn.enabled) saveEventBtn.clicked()
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space3

        FieldInput {
            id: dateField
            Layout.preferredWidth: 136
            placeholderText: "YYYY-MM-DD"
            font.features: ({ "tnum": 1 })
            onTextChanged: if (eventDialog.errorMessage.length > 0) eventDialog.errorMessage = ""
            onAccepted: if (saveEventBtn.enabled) saveEventBtn.clicked()
        }

        CheckBox {
            id: allDayCheck
            text: "All Day"

            indicator: Rectangle {
                implicitWidth: 16
                implicitHeight: 16
                x: allDayCheck.leftPadding
                y: parent.height / 2 - height / 2
                radius: Theme.radiusXs
                color: allDayCheck.checked ? Theme.accent : Theme.bgCanvas
                border.width: Theme.borderThin
                border.color: allDayCheck.checked
                              ? Theme.accent
                              : (allDayCheck.activeFocus ? Theme.borderFocus : Theme.borderStrong)

                Label {
                    visible: allDayCheck.checked
                    anchors.centerIn: parent
                    text: "✓"
                    color: Theme.textOnAccent
                    font.pixelSize: Theme.fontXs
                    font.weight: Theme.weightBold
                }
            }

            contentItem: Label {
                text: allDayCheck.text
                color: Theme.textSecondary
                font.pixelSize: Theme.fontBase
                leftPadding: allDayCheck.indicator.width + Theme.space2
                verticalAlignment: Text.AlignVCenter
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: !allDayCheck.checked
        spacing: Theme.space2 + 2

        Label {
            text: "From:"
            color: Theme.textSecondary
            font.pixelSize: Theme.fontBase
        }
        FieldInput {
            id: startTimeField
            Layout.preferredWidth: 84
            placeholderText: "09:00"
            font.features: ({ "tnum": 1 })
            onTextChanged: if (eventDialog.errorMessage.length > 0) eventDialog.errorMessage = ""
            onAccepted: if (saveEventBtn.enabled) saveEventBtn.clicked()
        }

        Label {
            text: "To:"
            color: Theme.textSecondary
            font.pixelSize: Theme.fontBase
        }
        FieldInput {
            id: endTimeField
            Layout.preferredWidth: 84
            placeholderText: "10:00"
            font.features: ({ "tnum": 1 })
            onTextChanged: if (eventDialog.errorMessage.length > 0) eventDialog.errorMessage = ""
            onAccepted: if (saveEventBtn.enabled) saveEventBtn.clicked()
        }
    }

    // Optional Subject Link
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space2 + 2

        Label {
            text: "Subject:"
            color: Theme.textSecondary
            font.pixelSize: Theme.fontBase
        }

        ComboBox {
            id: subjectCombo
            Layout.fillWidth: true
            implicitHeight: Theme.controlHeightMd + 2
            textRole: "name"
            model: {
                void eventDialog.subjectModelRevision;
                const archivedLinkId = eventDialog.editingSubjectId;
                let list = [{ id: -1, name: "None (Custom Color)" }];
                let foundLink = false;
                for (let i = 0; i < SubjectModel.rowCount(); ++i) {
                    const idx = SubjectModel.index(i, 0);
                    const sid = SubjectModel.data(idx, SubjectModel.IdRole);
                    if (sid === archivedLinkId) {
                        foundLink = true;
                    }
                    list.push({
                        id: sid,
                        name: SubjectModel.data(idx, SubjectModel.NameRole)
                    });
                }
                if (eventDialog.isEditMode && archivedLinkId > 0 && !foundLink) {
                    let archivedName = "Current Subject (Archived)";
                    const archList = SubjectModel.archivedSubjects || [];
                    for (let i = 0; i < archList.length; ++i) {
                        if (archList[i].subjectId === archivedLinkId) {
                            archivedName = archList[i].name + " (Archived)";
                            break;
                        }
                    }
                    list.push({ id: archivedLinkId, name: archivedName });
                }
                return list;
            }

            contentItem: Label {
                leftPadding: Theme.space3
                rightPadding: subjectCombo.indicator.width + Theme.space2
                text: subjectCombo.displayText
                color: Theme.textPrimary
                font.pixelSize: Theme.fontBase
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }

            indicator: Label {
                x: subjectCombo.width - width - Theme.space3
                y: subjectCombo.topPadding + (subjectCombo.availableHeight - height) / 2
                text: "▾"
                color: Theme.textSecondary
                font.pixelSize: Theme.fontMd
            }

            background: Rectangle {
                radius: Theme.radiusMd
                color: subjectCombo.hovered ? Theme.bgHover : Theme.bgCanvas
                border.width: Theme.borderThin
                border.color: (subjectCombo.activeFocus || subjectCombo.popup.visible)
                              ? Theme.borderFocus
                              : Theme.borderDefault
            }

            delegate: ItemDelegate {
                id: comboDelegate
                required property var modelData
                required property int index
                width: subjectCombo.width
                height: Theme.controlHeightMd
                highlighted: subjectCombo.highlightedIndex === comboDelegate.index

                contentItem: Label {
                    text: comboDelegate.modelData.name
                    color: comboDelegate.highlighted ? Theme.textPrimary : Theme.textSecondary
                    font.pixelSize: Theme.fontBase
                    font.weight: subjectCombo.currentIndex === comboDelegate.index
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
                y: subjectCombo.height + Theme.space1
                width: subjectCombo.width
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
                    model: subjectCombo.popup.visible ? subjectCombo.delegateModel : null
                    currentIndex: subjectCombo.highlightedIndex
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ThinScrollBar {}
                }
            }
        }
    }

    // Custom color swatches when no Subject is linked
    RowLayout {
        visible: subjectCombo.currentIndex === 0
        spacing: Theme.space2 + 2

        Label {
            text: "Color:"
            color: Theme.textSecondary
            font.pixelSize: Theme.fontBase
        }

        Repeater {
            model: Theme.colorSwatches
            delegate: Rectangle {
                id: swatch
                required property string modelData
                width: 22
                height: 22
                radius: Theme.radiusPill
                color: swatch.modelData
                border.color: eventDialog.selectedColor === swatch.modelData ? Theme.textPrimary : "transparent"
                border.width: 2

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: eventDialog.selectedColor = swatch.modelData
                }
            }
        }
    }

    footer: [
        Item { Layout.fillWidth: true },

        Button {
            id: cancelEventBtn
            implicitHeight: Theme.controlHeightMd
            leftPadding: Theme.space4
            rightPadding: Theme.space4
            text: "Cancel"
            onClicked: eventDialog.close()

            background: Rectangle {
                radius: Theme.radiusSm
                color: cancelEventBtn.down
                       ? Theme.bgActive
                       : (cancelEventBtn.hovered ? Theme.bgHover : Theme.bgSurface)
                border.width: Theme.borderThin
                border.color: cancelEventBtn.activeFocus ? Theme.borderFocus : Theme.borderDefault
            }

            contentItem: Label {
                text: cancelEventBtn.text
                color: Theme.textSecondary
                font.pixelSize: Theme.fontBase
                font.weight: Theme.weightMedium
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        },

        Button {
            id: saveEventBtn
            implicitHeight: Theme.controlHeightMd
            leftPadding: Theme.space4
            rightPadding: Theme.space4
            text: eventDialog.isEditMode ? "Save Changes" : "Add Event"
            enabled: titleField.text.trim().length > 0 && dateField.text.trim().length === 10

            background: Rectangle {
                radius: Theme.radiusSm
                color: {
                    if (!saveEventBtn.enabled) return Theme.bgSurface;
                    if (saveEventBtn.down) return Theme.accentPressed;
                    return saveEventBtn.hovered ? Theme.accentHover : Theme.accent;
                }
                border.width: saveEventBtn.activeFocus ? Theme.borderThin : 0
                border.color: Theme.textPrimary
            }

            contentItem: Label {
                text: saveEventBtn.text
                color: saveEventBtn.enabled ? Theme.textOnAccent : Theme.textDisabled
                font.pixelSize: Theme.fontBase
                font.weight: Theme.weightSemiBold
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }

            onClicked: {
                const chosenSubjectId = (subjectCombo.currentIndex >= 0
                                         && subjectCombo.currentIndex < subjectCombo.model.length)
                    ? subjectCombo.model[subjectCombo.currentIndex].id
                    : -1;
                let ok = false;
                if (eventDialog.isEditMode) {
                    ok = CalendarVM.updateStandaloneEvent(
                        eventDialog.editingEventId,
                        titleField.text,
                        locationField.text,
                        eventDialog.selectedColor,
                        dateField.text.trim(),
                        startTimeField.text.trim(),
                        endTimeField.text.trim(),
                        allDayCheck.checked,
                        chosenSubjectId
                    );
                } else {
                    ok = CalendarVM.addStandaloneEvent(
                        titleField.text,
                        locationField.text,
                        eventDialog.selectedColor,
                        dateField.text.trim(),
                        startTimeField.text.trim(),
                        endTimeField.text.trim(),
                        allDayCheck.checked,
                        chosenSubjectId
                    );
                }

                if (ok) {
                    eventDialog.errorMessage = "";
                    eventDialog.close();
                } else {
                    eventDialog.errorMessage = "Invalid date or time format (use YYYY-MM-DD and HH:mm).";
                }
            }
        }
    ]
}