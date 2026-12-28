import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import Cadence 1.0
import "../components"

Item {
    id: libraryView

    property string noticeMessage: ""
    property bool noticeIsError: false

    function formatCount(count) {
        return count === 1 ? "1 PDF" : count + " PDFs";
    }

    function showError(message) {
        noticeMessage = message || LibraryVM.lastError || "Something went wrong.";
        noticeIsError = true;
    }

    function showNotice(message, isError) {
        noticeMessage = message;
        noticeIsError = isError === true;
    }

    function clearNotice() {
        noticeMessage = "";
        noticeIsError = false;
    }

    function selectFolder(folderId) {
        LibraryVM.searchQuery = "";
        LibraryVM.currentFolderId = folderId;
        clearNotice();
    }

    function importTargetName() {
        return LibraryVM.currentFolderId > 0 ? LibraryVM.currentFolderName : "Unfiled";
    }

    function findFolderId(name) {
        const target = name.trim().toLowerCase();
        const list = LibraryVM.folders || [];
        for (let i = 0; i < list.length; ++i) {
            if (!list[i].system && list[i].name.toLowerCase() === target) {
                return list[i].id;
            }
        }
        return -1;
    }

    function openPdf(documentId) {
        if (LibraryVM.openDocument(documentId)) {
            clearNotice();
        } else {
            showError(LibraryVM.lastError);
        }
    }

    function openImportDialog() {
        importDialog.open();
    }

    // =========================================================================
    // Local Obsidian Control Primitives
    // =========================================================================
    component ActionButton: Button {
        id: btn
        property bool primary: false
        property bool danger: false
        property bool compact: false

        implicitHeight: btn.compact ? Theme.controlHeightSm : Theme.controlHeightMd
        leftPadding: btn.compact ? Theme.space2 + 2 : Theme.space3 + 2
        rightPadding: btn.compact ? Theme.space2 + 2 : Theme.space3 + 2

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
            elide: Text.ElideRight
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
    // Native File Picker (multi-select PDFs)
    // =========================================================================
    FileDialog {
        id: importDialog
        title: "Add PDFs to " + LibraryVM.currentFolderName
        fileMode: FileDialog.OpenFiles
        nameFilters: ["PDF documents (*.pdf)"]

        onAccepted: {
            const result = LibraryVM.importPdfs(selectedFiles);
            const added = Number(result.added) || 0;
            const skipped = Number(result.skipped) || 0;

            if (added === 0 && skipped === 0) {
                return;
            }
            if (added > 0 && skipped === 0) {
                showNotice("Added " + formatCount(added) + " to " + importTargetName() + ".", false);
            } else if (added > 0) {
                showNotice("Added " + formatCount(added) + ". Skipped " + skipped
                           + (skipped === 1 ? " file that was not a valid PDF." : " files that were not valid PDFs."), true);
            } else {
                showError(LibraryVM.lastError);
            }
        }
    }

    // =========================================================================
    // Create / Rename Folder Dialog
    // =========================================================================
    CommandModal {
        id: folderDialog
        preferredWidth: 410

        property bool renameMode: false
        property var editingFolderId: -1

        function openCreate() {
            renameMode = false;
            editingFolderId = -1;
            title = "New Folder";
            errorMessage = "";
            folderNameField.text = "";
            open();
        }

        function openRename(folderId, currentName) {
            renameMode = true;
            editingFolderId = folderId;
            title = "Rename Folder";
            errorMessage = "";
            folderNameField.text = currentName;
            open();
        }

        onOpened: {
            Qt.callLater(function() {
                folderNameField.forceActiveFocus();
                folderNameField.selectAll();
            });
        }

        ObsidianField {
            id: folderNameField
            Layout.fillWidth: true
            placeholderText: "Folder name (e.g. Linear Algebra)"
            maximumLength: 60
            onTextEdited: folderDialog.errorMessage = ""
            onAccepted: if (folderSaveBtn.enabled) folderSaveBtn.clicked()
        }

        footer: [
            Item { Layout.fillWidth: true },

            ActionButton {
                text: "Cancel"
                onClicked: folderDialog.close()
            },

            ActionButton {
                id: folderSaveBtn
                primary: true
                text: folderDialog.renameMode ? "Rename Folder" : "Create Folder"
                enabled: folderNameField.text.trim().length > 0
                onClicked: {
                    const folderName = folderNameField.text.trim();
                    const saved = folderDialog.renameMode
                        ? LibraryVM.renameFolder(folderDialog.editingFolderId, folderName)
                        : LibraryVM.createFolder(folderName);

                    if (!saved) {
                        folderDialog.errorMessage = LibraryVM.lastError;
                        return;
                    }

                    if (folderDialog.renameMode) {
                        showNotice("Folder renamed to “" + folderName + "”.", false);
                    } else {
                        const newFolderId = findFolderId(folderName);
                        if (newFolderId > 0) {
                            selectFolder(newFolderId);
                        }
                        showNotice("Folder “" + folderName + "” created.", false);
                    }
                    folderDialog.close();
                }
            }
        ]
    }

    // =========================================================================
    // Delete Folder Confirmation
    // =========================================================================
    CommandModal {
        id: deleteFolderDialog
        title: "Delete folder?"
        preferredWidth: 440

        property var targetFolderId: -1
        property string targetFolderName: ""
        property int targetFolderCount: 0

        function openFor(folderId, folderName, documentCount) {
            targetFolderId = folderId;
            targetFolderName = folderName;
            targetFolderCount = documentCount;
            errorMessage = "";
            open();
        }

        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: deleteFolderDialog.targetFolderCount > 0
                  ? "The " + formatCount(deleteFolderDialog.targetFolderCount) + " in “"
                    + deleteFolderDialog.targetFolderName + "” will be moved to Unfiled. "
                    + "The PDF files stay in your library."
                  : "“" + deleteFolderDialog.targetFolderName + "” is empty. Deleting it only removes the folder."
            color: Theme.textSecondary
            font.pixelSize: Theme.fontBase
            lineHeight: 1.25
        }

        footer: [
            Item { Layout.fillWidth: true },

            ActionButton {
                text: "Cancel"
                onClicked: deleteFolderDialog.close()
            },

            ActionButton {
                danger: true
                text: "Delete Folder"
                onClicked: {
                    const movedCount = deleteFolderDialog.targetFolderCount;
                    if (!LibraryVM.deleteFolder(deleteFolderDialog.targetFolderId)) {
                        deleteFolderDialog.errorMessage = LibraryVM.lastError;
                        return;
                    }
                    deleteFolderDialog.close();
                    LibraryVM.searchQuery = "";
                    LibraryVM.currentFolderId = -1;
                    showNotice(movedCount > 0
                               ? "Folder deleted. Its " + formatCount(movedCount) + " moved to Unfiled."
                               : "Folder deleted.", false);
                }
            }
        ]
    }

    // =========================================================================
    // Rename PDF Dialog
    // =========================================================================
    CommandModal {
        id: renameDocumentDialog
        title: "Rename PDF"
        preferredWidth: 410

        property var documentId: -1

        function openFor(document) {
            documentId = document.id;
            errorMessage = "";
            renameDocumentField.text = document.title;
            open();
        }

        onOpened: {
            Qt.callLater(function() {
                renameDocumentField.forceActiveFocus();
                renameDocumentField.selectAll();
            });
        }

        ObsidianField {
            id: renameDocumentField
            Layout.fillWidth: true
            placeholderText: "PDF title"
            maximumLength: 160
            onTextEdited: renameDocumentDialog.errorMessage = ""
            onAccepted: if (renameDocumentBtn.enabled) renameDocumentBtn.clicked()
        }

        footer: [
            Item { Layout.fillWidth: true },

            ActionButton {
                text: "Cancel"
                onClicked: renameDocumentDialog.close()
            },

            ActionButton {
                id: renameDocumentBtn
                primary: true
                text: "Save Title"
                enabled: renameDocumentField.text.trim().length > 0
                onClicked: {
                    if (!LibraryVM.renameDocument(renameDocumentDialog.documentId,
                                                  renameDocumentField.text)) {
                        renameDocumentDialog.errorMessage = LibraryVM.lastError;
                        return;
                    }
                    showNotice("PDF renamed to “" + renameDocumentField.text.trim() + "”.", false);
                    renameDocumentDialog.close();
                }
            }
        ]
    }

    // =========================================================================
    // Move PDF Dialog
    // =========================================================================
    CommandModal {
        id: moveDocumentDialog
        title: "Move PDF"
        preferredWidth: 410

        property var documentId: -1
        property string documentTitle: ""
        property var destinationItems: []

        function openFor(document) {
            documentId = document.id;
            documentTitle = document.title;
            errorMessage = "";

            const items = [{ id: 0, name: "Unfiled" }];
            const folders = LibraryVM.folders || [];
            for (let i = 0; i < folders.length; ++i) {
                if (folders[i].id > 0) {
                    items.push({ id: folders[i].id, name: folders[i].name });
                }
            }
            destinationItems = items;

            let targetIndex = 0;
            for (let j = 0; j < items.length; ++j) {
                if (items[j].id === document.folderId) {
                    targetIndex = j;
                    break;
                }
            }
            moveFolderCombo.currentIndex = targetIndex;
            open();
        }

        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "Move “" + moveDocumentDialog.documentTitle + "” to:"
            color: Theme.textSecondary
            font.pixelSize: Theme.fontBase
        }

        ObsidianComboBox {
            id: moveFolderCombo
            Layout.fillWidth: true
            textRole: "name"
            model: moveDocumentDialog.destinationItems
        }

        footer: [
            Item { Layout.fillWidth: true },

            ActionButton {
                text: "Cancel"
                onClicked: moveDocumentDialog.close()
            },

            ActionButton {
                primary: true
                text: "Move PDF"
                enabled: moveDocumentDialog.destinationItems.length > 0
                         && moveFolderCombo.currentIndex >= 0
                onClicked: {
                    const target = moveDocumentDialog.destinationItems[moveFolderCombo.currentIndex];
                    if (!LibraryVM.moveDocument(moveDocumentDialog.documentId, target.id)) {
                        moveDocumentDialog.errorMessage = LibraryVM.lastError;
                        return;
                    }
                    showNotice("Moved “" + moveDocumentDialog.documentTitle + "” to "
                               + target.name + ".", false);
                    moveDocumentDialog.close();
                }
            }
        ]
    }

    // =========================================================================
    // Remove PDF Confirmation
    // =========================================================================
    CommandModal {
        id: removeDocumentDialog
        title: "Remove PDF?"
        preferredWidth: 440

        property var documentId: -1
        property string documentTitle: ""

        function openFor(document) {
            documentId = document.id;
            documentTitle = document.title;
            errorMessage = "";
            open();
        }

        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "Remove “" + removeDocumentDialog.documentTitle
                  + "” from Cadence? This deletes Cadence's stored copy of the PDF. "
                  + "Your original file on your device is not affected."
            color: Theme.textSecondary
            font.pixelSize: Theme.fontBase
            lineHeight: 1.25
        }

        footer: [
            Item { Layout.fillWidth: true },

            ActionButton {
                text: "Cancel"
                onClicked: removeDocumentDialog.close()
            },

            ActionButton {
                danger: true
                text: "Remove PDF"
                onClicked: {
                    if (!LibraryVM.removeDocument(removeDocumentDialog.documentId)) {
                        removeDocumentDialog.errorMessage = LibraryVM.lastError;
                        return;
                    }
                    showNotice("Removed “" + removeDocumentDialog.documentTitle + "” from your library.", false);
                    removeDocumentDialog.close();
                }
            }
        ]
    }

    // =========================================================================
    // Manage PDF Dialog (opened from a card's Manage button)
    // =========================================================================
    CommandModal {
        id: manageDocumentDialog
        title: "Manage PDF"
        preferredWidth: 390

        property var targetDocument: null

        function openFor(document) {
            targetDocument = document;
            errorMessage = "";
            open();
        }

        onClosed: {
            targetDocument = null;
        }

        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: manageDocumentDialog.targetDocument
                  ? "“" + manageDocumentDialog.targetDocument.title + "”  ·  "
                    + manageDocumentDialog.targetDocument.folderName + "  ·  "
                    + manageDocumentDialog.targetDocument.fileSizeLabel
                  : ""
            color: Theme.textMuted
            font.pixelSize: Theme.fontMd
        }

        ActionButton {
            Layout.fillWidth: true
            text: "Open PDF"
            onClicked: {
                const doc = manageDocumentDialog.targetDocument;
                manageDocumentDialog.close();
                if (doc) libraryView.openPdf(doc.id);
            }
        }

        ActionButton {
            Layout.fillWidth: true
            text: "Rename PDF"
            onClicked: {
                const doc = manageDocumentDialog.targetDocument;
                manageDocumentDialog.close();
                if (doc) Qt.callLater(function() { renameDocumentDialog.openFor(doc); });
            }
        }

        ActionButton {
            Layout.fillWidth: true
            text: "Move to Folder…"
            onClicked: {
                const doc = manageDocumentDialog.targetDocument;
                manageDocumentDialog.close();
                if (doc) Qt.callLater(function() { moveDocumentDialog.openFor(doc); });
            }
        }

        ActionButton {
            Layout.fillWidth: true
            danger: true
            text: "Remove PDF…"
            onClicked: {
                const doc = manageDocumentDialog.targetDocument;
                manageDocumentDialog.close();
                if (doc) Qt.callLater(function() { removeDocumentDialog.openFor(doc); });
            }
        }
    }

    // =========================================================================
    // Workspace
    // =========================================================================
    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.space6
        spacing: Theme.space5

        // ---------------------------------------------------------------------
        // Folder Sidebar
        // ---------------------------------------------------------------------
        ObsidianPane {
            id: folderPane
            Layout.fillHeight: true
            Layout.preferredWidth: 248
            padding: Theme.space4
            contentSpacing: Theme.space3
            title: "Library"
            subtitle: formatCount(LibraryVM.totalDocuments) + " · " + LibraryVM.totalSizeLabel
            showHeaderDivider: true

            headerActions: ActionButton {
                compact: true
                primary: true
                text: "+ New"
                onClicked: folderDialog.openCreate()
            }

            ListView {
                id: folderList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: Theme.space1
                model: LibraryVM.folders
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ThinScrollBar {}

                delegate: Button {
                    id: folderRow
                    required property var modelData
                    readonly property bool isSelected: LibraryVM.currentFolderId === folderRow.modelData.id

                    width: folderList.width
                    height: 42
                    hoverEnabled: true
                    onClicked: libraryView.selectFolder(folderRow.modelData.id)

                    background: Rectangle {
                        radius: Theme.radiusSm
                        color: folderRow.isSelected
                               ? Theme.bgSelected
                               : (folderRow.hovered ? Theme.bgHover : "transparent")
                        border.width: folderRow.activeFocus ? Theme.borderThin : 0
                        border.color: Theme.borderFocus

                        Behavior on color {
                            ColorAnimation { duration: Theme.durationFast }
                        }
                    }

                    contentItem: RowLayout {
                        spacing: Theme.space2

                        Rectangle {
                            Layout.preferredWidth: 3
                            Layout.preferredHeight: 20
                            radius: Theme.radiusPill
                            color: folderRow.isSelected ? Theme.accent : "transparent"
                        }

                        Label {
                            Layout.fillWidth: true
                            text: folderRow.modelData.name
                            color: folderRow.isSelected ? Theme.textPrimary : Theme.textSecondary
                            font.pixelSize: Theme.fontBase
                            font.weight: folderRow.isSelected ? Theme.weightSemiBold : Theme.weightMedium
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                        }

                        Rectangle {
                            Layout.preferredWidth: Math.max(24, folderCountLabel.implicitWidth + 12)
                            Layout.preferredHeight: 20
                            radius: Theme.radiusPill
                            color: folderRow.isSelected ? Theme.accentMuted : Theme.bgCanvas
                            border.width: Theme.borderThin
                            border.color: Theme.borderSubtle

                            Label {
                                id: folderCountLabel
                                anchors.centerIn: parent
                                text: folderRow.modelData.documentCount
                                color: folderRow.isSelected ? Theme.accentText : Theme.textMuted
                                font.pixelSize: Theme.fontXs
                                font.weight: Theme.weightSemiBold
                                font.features: ({ "tnum": 1 })
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.borderThin
                color: Theme.borderSubtle
            }

            Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: "PDFs are copied into Cadence and open in your device's default viewer."
                color: Theme.textMuted
                font.pixelSize: Theme.fontSm
                lineHeight: 1.2
            }
        }

        // ---------------------------------------------------------------------
        // Main PDF Area
        // ---------------------------------------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.space4

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space2

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Label {
                        Layout.fillWidth: true
                        text: LibraryVM.currentFolderName
                        color: Theme.textPrimary
                        font.pixelSize: Theme.fontDisplay
                        font.weight: Theme.weightBold
                        elide: Text.ElideRight
                    }

                    Label {
                        Layout.fillWidth: true
                        text: formatCount(LibraryVM.visibleCount) + " · " + LibraryVM.visibleSizeLabel
                              + (LibraryVM.searchQuery.trim().length > 0
                                 ? " matching “" + LibraryVM.searchQuery.trim() + "”"
                                 : "")
                        color: Theme.textMuted
                        font.pixelSize: Theme.fontMd
                        elide: Text.ElideRight
                    }
                }

                ActionButton {
                    visible: LibraryVM.currentFolderId > 0
                    text: "Rename Folder"
                    onClicked: folderDialog.openRename(LibraryVM.currentFolderId,
                                                       LibraryVM.currentFolderName)
                }

                ActionButton {
                    visible: LibraryVM.currentFolderId > 0
                    text: "Delete Folder"
                    onClicked: {
                        const list = LibraryVM.folders || [];
                        for (let i = 0; i < list.length; ++i) {
                            if (list[i].id === LibraryVM.currentFolderId) {
                                deleteFolderDialog.openFor(list[i].id, list[i].name,
                                                           list[i].documentCount);
                                break;
                            }
                        }
                    }
                }

                ActionButton {
                    primary: true
                    text: "Add PDFs"
                    onClicked: importDialog.open()
                }
            }

            // Search + contextual hint
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space2

                ObsidianField {
                    id: searchField
                    Layout.preferredWidth: 340
                    placeholderText: "Search by title, filename, or folder..."
                    text: LibraryVM.searchQuery
                    onTextEdited: LibraryVM.searchQuery = text
                    onAccepted: LibraryVM.searchQuery = text
                }

                ActionButton {
                    visible: searchField.text.length > 0
                    compact: true
                    text: "Clear"
                    onClicked: {
                        searchField.clear();
                        LibraryVM.searchQuery = "";
                    }
                }

                Item { Layout.fillWidth: true }

                Label {
                    visible: searchField.text.length === 0
                    text: "Double-click a PDF to open it"
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontSm
                }
            }

            // Success / error banner
            Rectangle {
                visible: libraryView.noticeMessage.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: noticeRow.implicitHeight + Theme.space3 * 2
                radius: Theme.radiusMd
                color: libraryView.noticeIsError ? Theme.dangerMuted : Theme.successMuted
                border.width: Theme.borderThin
                border.color: libraryView.noticeIsError ? Theme.dangerBorder : Theme.success

                RowLayout {
                    id: noticeRow
                    anchors.fill: parent
                    anchors.leftMargin: Theme.space3
                    anchors.rightMargin: Theme.space2
                    spacing: Theme.space2

                    Label {
                        Layout.fillWidth: true
                        text: libraryView.noticeMessage
                        color: libraryView.noticeIsError ? Theme.dangerText : Theme.textPrimary
                        font.pixelSize: Theme.fontMd
                        wrapMode: Text.WordWrap
                    }

                    RowActionButton {
                        text: "Dismiss"
                        labelColor: libraryView.noticeIsError ? Theme.dangerText : Theme.textSecondary
                        onClicked: libraryView.clearNotice()
                    }
                }
            }

            // PDF Thumbnail Grid / Empty State
            ObsidianPane {
                Layout.fillWidth: true
                Layout.fillHeight: true
                padding: Theme.space3 + 2
                contentSpacing: 0

                GridView {
                    id: documentsGrid
                    readonly property int minimumCardWidth: 164
                    readonly property int columnCount: Math.max(1, Math.floor(width / minimumCardWidth))

                    visible: LibraryVM.visibleCount > 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    cellWidth: width / columnCount
                    cellHeight: 276
                    model: LibraryVM.documents
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ThinScrollBar {}

                    delegate: Item {
                        id: documentCard
                        required property var modelData

                        readonly property bool hovered: cardHover.hovered

                        width: documentsGrid.cellWidth
                        height: documentsGrid.cellHeight

                        Rectangle {
                            id: cardSurface
                            anchors.fill: parent
                            anchors.margins: Theme.space1
                            radius: Theme.radiusLg
                            color: documentCard.hovered ? Theme.bgHover : Theme.bgSurface
                            border.width: Theme.borderThin
                            border.color: documentCard.hovered ? Theme.borderStrong : Theme.borderSubtle

                            Behavior on color {
                                ColorAnimation { duration: Theme.durationFast }
                            }

                            HoverHandler { id: cardHover }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton
                                cursorShape: Qt.PointingHandCursor
                                onDoubleClicked: libraryView.openPdf(documentCard.modelData.id)
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: Theme.space2 + 1
                                spacing: Theme.space1 + 2

                                // First-page preview (or fallback PDF icon)
                                Rectangle {
                                    id: thumbnailFrame
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 150
                                    radius: Theme.radiusMd
                                    color: Theme.bgCanvas
                                    border.width: Theme.borderThin
                                    border.color: Theme.borderSubtle
                                    clip: true

                                    Image {
                                        id: previewImage
                                        anchors.fill: parent
                                        anchors.margins: 7
                                        visible: documentCard.modelData.hasThumbnail
                                                 && previewImage.status === Image.Ready
                                        source: documentCard.modelData.hasThumbnail
                                                ? documentCard.modelData.thumbnailUrl
                                                : ""
                                        sourceSize.width: 360
                                        sourceSize.height: 520
                                        asynchronous: true
                                        cache: true
                                        mipmap: true
                                        smooth: true
                                        fillMode: Image.PreserveAspectFit
                                        horizontalAlignment: Image.AlignHCenter
                                        verticalAlignment: Image.AlignVCenter
                                    }

                                    ColumnLayout {
                                        visible: !documentCard.modelData.hasThumbnail
                                                 || previewImage.status !== Image.Ready
                                        anchors.centerIn: parent
                                        spacing: Theme.space1 + 2

                                        Rectangle {
                                            Layout.alignment: Qt.AlignHCenter
                                            Layout.preferredWidth: 44
                                            Layout.preferredHeight: 54
                                            radius: Theme.radiusSm
                                            color: Theme.accentMuted
                                            border.width: Theme.borderThin
                                            border.color: Theme.alpha(Theme.accent, 0.55)

                                            Label {
                                                anchors.centerIn: parent
                                                text: "PDF"
                                                color: Theme.accentText
                                                font.pixelSize: Theme.fontSm
                                                font.weight: Theme.weightBold
                                                font.letterSpacing: 0.6
                                            }
                                        }

                                        Label {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: "No preview"
                                            color: Theme.textMuted
                                            font.pixelSize: Theme.fontXs
                                        }
                                    }
                                }

                                Label {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 34
                                    Layout.maximumHeight: 34
                                    text: documentCard.modelData.title
                                    color: Theme.textPrimary
                                    font.pixelSize: Theme.fontBase
                                    font.weight: Theme.weightSemiBold
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                    verticalAlignment: Text.AlignTop
                                }

                                Label {
                                    Layout.fillWidth: true
                                    text: documentCard.modelData.folderName + "  •  "
                                          + documentCard.modelData.fileSizeLabel
                                    color: Theme.textMuted
                                    font.pixelSize: Theme.fontSm
                                    elide: Text.ElideRight
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.space1

                                    ActionButton {
                                        compact: true
                                        primary: true
                                        Layout.fillWidth: true
                                        text: "Open"
                                        onClicked: libraryView.openPdf(documentCard.modelData.id)
                                    }

                                    RowActionButton {
                                        text: "Manage"
                                        onClicked: manageDocumentDialog.openFor(documentCard.modelData)
                                    }
                                }
                            }
                        }
                    }
                }

                Item {
                    visible: LibraryVM.visibleCount === 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: Math.min(parent.width - Theme.space8, 430)
                        spacing: Theme.space3

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: 64
                            Layout.preferredHeight: 76
                            radius: Theme.radiusLg
                            color: Theme.accentMuted
                            border.width: Theme.borderThin
                            border.color: Theme.alpha(Theme.accent, 0.5)

                            Label {
                                anchors.centerIn: parent
                                text: "PDF"
                                color: Theme.accentText
                                font.pixelSize: Theme.fontTitle
                                font.weight: Theme.weightBold
                                font.letterSpacing: 1.2
                            }
                        }

                        Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: LibraryVM.searchQuery.trim().length > 0
                                  ? "No matching PDFs"
                                  : (LibraryVM.totalDocuments === 0
                                     ? "Your library is empty"
                                     : "This folder is empty")
                            color: Theme.textPrimary
                            font.pixelSize: Theme.fontHeading
                            font.weight: Theme.weightSemiBold
                        }

                        Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            lineHeight: 1.25
                            text: {
                                if (LibraryVM.searchQuery.trim().length > 0) {
                                    return "No titles, filenames, or folders match “"
                                           + LibraryVM.searchQuery.trim()
                                           + "”. Try a different search or clear it.";
                                }
                                if (LibraryVM.totalDocuments === 0) {
                                    return "Add PDFs from your device to start building your library. Cadence keeps a copy so your books and notes stay organized here.";
                                }
                                return "Add PDFs to “" + LibraryVM.currentFolderName
                                       + "”. They'll be stored in this folder and open in your device's default PDF viewer.";
                            }
                            color: Theme.textSecondary
                            font.pixelSize: Theme.fontBase
                        }

                        ActionButton {
                            Layout.alignment: Qt.AlignHCenter
                            primary: LibraryVM.searchQuery.trim().length === 0
                            text: LibraryVM.searchQuery.trim().length > 0 ? "Clear Search" : "Add PDFs"
                            onClicked: {
                                if (LibraryVM.searchQuery.trim().length > 0) {
                                    searchField.clear();
                                    LibraryVM.searchQuery = "";
                                } else {
                                    importDialog.open();
                                }
                            }
                        }

                        Label {
                            visible: LibraryVM.totalDocuments === 0
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            text: "Your originals are never changed or moved."
                            color: Theme.textMuted
                            font.pixelSize: Theme.fontSm
                        }
                    }
                }
            }
        }
    }
}
