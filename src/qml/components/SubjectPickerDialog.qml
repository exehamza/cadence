import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0

CommandModal {
    id: dialog

    title: "Select Active Subject"
    preferredWidth: 440

    property string selectedNewColor: Theme.colorSwatches[0]

    // Existing Subjects List
    ListView {
        id: subjectList
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(228, Math.max(56, contentHeight))
        clip: true
        spacing: Theme.space1 + 2
        model: SubjectModel
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ThinScrollBar {}

        Label {
            anchors.centerIn: parent
            visible: subjectList.count === 0
            text: "No subjects yet — create your first one below."
            color: Theme.textMuted
            font.pixelSize: Theme.fontBase
        }

        delegate: NavTreeItem {
            id: rowItem
            required property var subjectId
            required property string name
            required property string colorHex
            required property var totalSeconds

            width: subjectList.width
            text: rowItem.name
            badgeText: Theme.formatDuration(rowItem.totalSeconds)
            selected: FocusTimer.activeSubjectId === rowItem.subjectId
            accentColor: rowItem.colorHex
            rowHeight: Theme.rowHeight + 2

            leading: Rectangle {
                implicitWidth: 10
                implicitHeight: 10
                Layout.preferredWidth: 10
                Layout.preferredHeight: 10
                radius: Theme.radiusPill
                color: rowItem.colorHex
            }

            onActivated: {
                FocusTimer.selectSubject(rowItem.subjectId, rowItem.name, rowItem.colorHex);
                dialog.close();
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        height: Theme.borderThin
        color: Theme.borderSubtle
    }

    // Quick Add New Subject
    Label {
        text: "Create New Subject"
        color: Theme.textSecondary
        font.pixelSize: Theme.fontMd
        font.weight: Theme.weightSemiBold
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space2

        TextField {
            id: newSubjectInput
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.controlHeightMd + 2
            placeholderText: "e.g., CS2115 Computer Organization"
            color: Theme.textPrimary
            placeholderTextColor: Theme.textMuted
            font.pixelSize: Theme.fontBase
            leftPadding: Theme.space3
            rightPadding: Theme.space3
            background: Rectangle {
                radius: Theme.radiusMd
                color: Theme.bgCanvas
                border.width: Theme.borderThin
                border.color: newSubjectInput.activeFocus ? dialog.selectedNewColor : Theme.borderDefault
            }
            onTextChanged: if (dialog.errorMessage.length > 0) dialog.errorMessage = ""
            onAccepted: if (createBtn.enabled) createBtn.clicked()
        }

        Button {
            id: createBtn
            implicitHeight: Theme.controlHeightMd + 2
            leftPadding: Theme.space4
            rightPadding: Theme.space4
            text: "Add"
            enabled: newSubjectInput.text.trim().length > 0

            background: Rectangle {
                radius: Theme.radiusSm
                color: {
                    if (!createBtn.enabled) return Theme.bgSurface;
                    if (createBtn.down) return Theme.accentPressed;
                    return createBtn.hovered ? Theme.accentHover : Theme.accent;
                }
                border.width: createBtn.activeFocus ? Theme.borderThin : 0
                border.color: Theme.textPrimary
            }

            contentItem: Label {
                text: createBtn.text
                color: createBtn.enabled ? Theme.textOnAccent : Theme.textDisabled
                font.pixelSize: Theme.fontBase
                font.weight: Theme.weightSemiBold
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }

            onClicked: {
                if (SubjectModel.addSubject(newSubjectInput.text, dialog.selectedNewColor, 0)) {
                    const lastIdx = SubjectModel.rowCount() - 1;
                    const idx = SubjectModel.index(lastIdx, 0);
                    FocusTimer.selectSubject(
                        SubjectModel.data(idx, SubjectModel.IdRole),
                        SubjectModel.data(idx, SubjectModel.NameRole),
                        SubjectModel.data(idx, SubjectModel.ColorHexRole)
                    );
                    newSubjectInput.clear();
                    dialog.close();
                } else {
                    dialog.errorMessage = "Could not add subject — it may already exist or be archived.";
                }
            }
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: Theme.space2 + 2

        Repeater {
            model: Theme.colorSwatches
            delegate: Rectangle {
                id: swatch
                required property string modelData
                width: 22
                height: 22
                radius: Theme.radiusPill
                color: swatch.modelData
                border.color: dialog.selectedNewColor === swatch.modelData ? Theme.textPrimary : "transparent"
                border.width: 2

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: dialog.selectedNewColor = swatch.modelData
                }
            }
        }
    }
}