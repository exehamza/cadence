import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0

Popup {
    id: modal

    property string title: ""
    property string subtitle: ""
    property string errorMessage: ""
    property int preferredWidth: 460

    // Enable for Obsidian Ctrl+K command palette mode
    property bool searchMode: false
    property string searchPlaceholder: "Type a command..."
    property var commands: [] // [{ id, label, category?, shortcut?, hint? }]
    property var filteredCommands: []
    property int highlightedIndex: 0

    default property alias content: bodyCol.data
    property alias footer: footerSlot.data

    signal commandTriggered(string commandId)

    modal: true
    focus: true
    anchors.centerIn: Overlay.overlay
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: Theme.space5
    width: Math.min(modal.preferredWidth, parent ? parent.width - Theme.space8 : modal.preferredWidth)

    Overlay.modal: Rectangle {
        color: Theme.bgOverlay
    }

    function rebuildFilter() {
        if (!modal.searchMode) return;
        const q = searchField.text.trim().toLowerCase();
        const src = modal.commands || [];
        if (q.length === 0) {
            modal.filteredCommands = src.slice();
        } else {
            const out = [];
            for (let i = 0; i < src.length; ++i) {
                const cmd = src[i];
                const haystack = (String(cmd.label || "") + " " + String(cmd.category || "")).toLowerCase();
                if (haystack.indexOf(q) !== -1) {
                    out.push(cmd);
                }
            }
            modal.filteredCommands = out;
        }
        modal.highlightedIndex = modal.filteredCommands.length > 0 ? 0 : -1;
    }

    function moveHighlight(delta) {
        const n = modal.filteredCommands.length;
        if (n === 0) return;
        modal.highlightedIndex = (modal.highlightedIndex + delta + n) % n;
        commandList.positionViewAtIndex(modal.highlightedIndex, ListView.Contain);
    }

    function triggerHighlighted() {
        const idx = modal.highlightedIndex;
        if (idx < 0 || idx >= modal.filteredCommands.length) return;
        const cmdId = String(modal.filteredCommands[idx].id || "");
        modal.close();
        modal.commandTriggered(cmdId);
    }

    onCommandsChanged: rebuildFilter()

    onOpened: {
        errorMessage = "";
        if (searchMode) {
            searchField.clear();
            rebuildFilter();
            Qt.callLater(function() { searchField.forceActiveFocus(); });
        }
    }

    onClosed: {
        errorMessage = "";
        if (searchMode) {
            searchField.clear();
        }
    }

    background: Rectangle {
        color: Theme.bgPane
        radius: Theme.radiusXl
        border.color: Theme.borderDefault
        border.width: Theme.borderThin
    }

    contentItem: ColumnLayout {
        spacing: Theme.space3

        // Header (hidden in pure searchMode when no title is set)
        RowLayout {
            Layout.fillWidth: true
            visible: modal.title.length > 0 || modal.subtitle.length > 0
            spacing: Theme.space2

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Label {
                    visible: modal.title.length > 0
                    Layout.fillWidth: true
                    text: modal.title
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontHeading
                    font.weight: Theme.weightSemiBold
                    elide: Text.ElideRight
                }

                Label {
                    visible: modal.subtitle.length > 0
                    Layout.fillWidth: true
                    text: modal.subtitle
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontMd
                    elide: Text.ElideRight
                }
            }

            ToolButton {
                text: "✕"
                onClicked: modal.close()
                contentItem: Label {
                    text: "✕"
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontMd
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }

        // Command Palette Search Input
        TextField {
            id: searchField
            visible: modal.searchMode
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.controlHeightLg
            placeholderText: modal.searchPlaceholder
            color: Theme.textPrimary
            placeholderTextColor: Theme.textMuted
            font.pixelSize: Theme.fontLg
            leftPadding: Theme.space3
            rightPadding: Theme.space3
            background: Rectangle {
                radius: Theme.radiusMd
                color: Theme.bgCanvas
                border.width: Theme.borderThin
                border.color: searchField.activeFocus ? Theme.borderFocus : Theme.borderDefault
            }
            onTextChanged: modal.rebuildFilter()
            Keys.onDownPressed: (event) => {
                modal.moveHighlight(1);
                event.accepted = true;
            }
            Keys.onUpPressed: (event) => {
                modal.moveHighlight(-1);
                event.accepted = true;
            }
            Keys.onReturnPressed: (event) => {
                modal.triggerHighlighted();
                event.accepted = true;
            }
            Keys.onEnterPressed: (event) => {
                modal.triggerHighlighted();
                event.accepted = true;
            }
        }

        // Command Palette Results List
        ListView {
            id: commandList
            visible: modal.searchMode
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(320, Math.max(52, contentHeight))
            clip: true
            spacing: Theme.space1
            model: modal.filteredCommands
            ScrollBar.vertical: ThinScrollBar {}

            Label {
                anchors.centerIn: parent
                visible: commandList.count === 0
                text: "No matching commands."
                color: Theme.textMuted
                font.pixelSize: Theme.fontBase
            }

            delegate: Rectangle {
                id: cmdRow
                required property var modelData
                required property int index

                readonly property bool isHighlighted: modal.highlightedIndex === index

                width: commandList.width
                height: 38
                radius: Theme.radiusMd
                color: isHighlighted ? Theme.bgSelected : "transparent"
                border.width: isHighlighted ? Theme.borderThin : 0
                border.color: Theme.borderDefault

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: modal.highlightedIndex = cmdRow.index
                    onClicked: {
                        modal.highlightedIndex = cmdRow.index;
                        modal.triggerHighlighted();
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.space3
                    anchors.rightMargin: Theme.space3
                    spacing: Theme.space2

                    Label {
                        visible: cmdRow.modelData.category !== undefined && String(cmdRow.modelData.category).length > 0
                        text: cmdRow.modelData.category
                        color: Theme.accentText
                        font.pixelSize: Theme.fontSm
                        font.weight: Theme.weightSemiBold
                    }

                    Label {
                        Layout.fillWidth: true
                        text: cmdRow.modelData.label
                        color: Theme.textPrimary
                        font.pixelSize: Theme.fontBase
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        visible: cmdRow.modelData.shortcut !== undefined && String(cmdRow.modelData.shortcut).length > 0
                        implicitWidth: scLbl.implicitWidth + 10
                        implicitHeight: 20
                        radius: Theme.radiusXs
                        color: Theme.bgSurface
                        border.width: Theme.borderThin
                        border.color: Theme.borderDefault

                        Label {
                            id: scLbl
                            anchors.centerIn: parent
                            text: cmdRow.modelData.shortcut
                            color: Theme.textSecondary
                            font.pixelSize: Theme.fontXs
                            font.weight: Theme.weightMedium
                        }
                    }
                }
            }
        }

        // Custom Dialog Body
        ColumnLayout {
            id: bodyCol
            visible: !modal.searchMode
            Layout.fillWidth: true
            spacing: Theme.space3
        }

        // Inline Validation Banner
        Label {
            visible: modal.errorMessage.length > 0
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: modal.errorMessage
            color: Theme.dangerText
            font.pixelSize: Theme.fontMd
        }

        // Footer Actions
        RowLayout {
            id: footerSlot
            visible: footerSlot.children.length > 0
            Layout.fillWidth: true
            spacing: Theme.space2
        }
    }
}