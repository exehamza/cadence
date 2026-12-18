import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0

FocusScope {
    id: strip

    // Array of { label, value, count? }
    property var items: []
    property var currentValue: null
    property string variant: "underline" // "underline" | "pill"
    property bool editable: false
    property bool closable: false
    property var markedForCloseValue: null
    property int tabSpacing: Theme.space1

    signal tabSelected(var value)
    signal tabEditRequested(var value)
    signal tabCloseRequested(var value)

    activeFocusOnTab: true
    implicitHeight: strip.variant === "pill" ? 30 : Theme.tabHeight
    implicitWidth: Math.max(80, tabList.contentWidth + (strip.variant === "pill" ? Theme.space2 : 0))

    function indexOfValue(val) {
        if (!strip.items) return -1;
        for (let i = 0; i < strip.items.length; ++i) {
            if (strip.items[i].value === val) return i;
        }
        return -1;
    }

    function moveSelection(delta) {
        const count = strip.items ? strip.items.length : 0;
        if (count === 0) return;
        const cur = strip.indexOfValue(strip.currentValue);
        const next = cur < 0 ? 0 : (cur + delta + count) % count;
        strip.tabSelected(strip.items[next].value);
        tabList.positionViewAtIndex(next, ListView.Contain);
    }

    function ensureCurrentVisible() {
        const idx = strip.indexOfValue(strip.currentValue);
        if (idx >= 0) {
            tabList.positionViewAtIndex(idx, ListView.Contain);
        }
    }

    onCurrentValueChanged: Qt.callLater(ensureCurrentVisible)
    onItemsChanged: Qt.callLater(ensureCurrentVisible)

    Keys.onLeftPressed: (event) => {
        strip.moveSelection(-1);
        event.accepted = true;
    }
    Keys.onRightPressed: (event) => {
        strip.moveSelection(1);
        event.accepted = true;
    }
    Keys.onPressed: (event) => {
        if (!strip.items || strip.items.length === 0) return;
        if (event.key === Qt.Key_Home) {
            strip.tabSelected(strip.items[0].value);
            tabList.positionViewAtIndex(0, ListView.Contain);
            event.accepted = true;
        } else if (event.key === Qt.Key_End) {
            const last = strip.items.length - 1;
            strip.tabSelected(strip.items[last].value);
            tabList.positionViewAtIndex(last, ListView.Contain);
            event.accepted = true;
        }
    }
    Keys.onDeletePressed: (event) => {
        if (strip.closable && strip.currentValue !== null && strip.currentValue !== undefined) {
            strip.tabCloseRequested(strip.currentValue);
            event.accepted = true;
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: strip.variant === "pill" ? Theme.radiusPill : 0
        color: strip.variant === "pill" ? Theme.bgPaneAlt : "transparent"
        border.width: strip.variant === "pill" ? Theme.borderThin : 0
        border.color: strip.activeFocus ? Theme.borderFocus : Theme.borderSubtle

        // Bottom hairline track for underline tabs
        Rectangle {
            visible: strip.variant === "underline"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: Theme.borderThin
            color: Theme.borderSubtle
        }

        ListView {
            id: tabList
            anchors.fill: parent
            anchors.margins: strip.variant === "pill" ? 3 : 0
            orientation: ListView.Horizontal
            spacing: strip.tabSpacing
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: strip.items
            ScrollBar.horizontal: ThinScrollBar {}

            delegate: Rectangle {
                id: tabDelegate
                required property var modelData
                required property int index

                readonly property bool isActive: strip.currentValue === modelData.value
                readonly property bool markedDanger: strip.markedForCloseValue !== null
                                                     && strip.markedForCloseValue !== undefined
                                                     && strip.markedForCloseValue === modelData.value

                height: tabList.height
                implicitWidth: tabRow.implicitWidth + (strip.variant === "pill" ? 18 : 22)
                radius: strip.variant === "pill" ? Theme.radiusPill : Theme.radiusSm

                color: {
                    if (tabDelegate.markedDanger) return Theme.dangerMuted;
                    if (strip.variant === "pill") {
                        return tabDelegate.isActive
                               ? Theme.accent
                               : (tabMouse.containsMouse ? Theme.bgHover : "transparent");
                    }
                    return tabDelegate.isActive
                           ? Theme.bgPane
                           : (tabMouse.containsMouse ? Theme.bgHover : "transparent");
                }
                border.width: (tabDelegate.markedDanger || (strip.variant === "underline" && tabDelegate.isActive))
                              ? Theme.borderThin
                              : 0
                border.color: tabDelegate.markedDanger ? Theme.danger : Theme.borderDefault

                // Active underline bar
                Rectangle {
                    visible: strip.variant === "underline" && tabDelegate.isActive && !tabDelegate.markedDanger
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 2
                    radius: 1
                    color: strip.activeFocus ? Theme.accentHover : Theme.accent
                }

                MouseArea {
                    id: tabMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        strip.forceActiveFocus();
                        strip.tabSelected(tabDelegate.modelData.value);
                    }
                }

                RowLayout {
                    id: tabRow
                    anchors.centerIn: parent
                    spacing: Theme.space2

                    Label {
                        text: tabDelegate.modelData.label
                        color: {
                            if (tabDelegate.markedDanger) return Theme.dangerText;
                            if (strip.variant === "pill") {
                                return tabDelegate.isActive ? Theme.textOnAccent : Theme.textSecondary;
                            }
                            return tabDelegate.isActive ? Theme.textPrimary : Theme.textMuted;
                        }
                        font.pixelSize: strip.variant === "pill" ? Theme.fontSm : Theme.fontBase
                        font.weight: tabDelegate.isActive ? Theme.weightSemiBold : Theme.weightNormal
                    }

                    Label {
                        visible: tabDelegate.modelData.count !== undefined
                                 && tabDelegate.modelData.count !== null
                        text: tabDelegate.modelData.count
                        color: (strip.variant === "pill" && tabDelegate.isActive)
                               ? Theme.textOnAccent
                               : Theme.accentText
                        font.pixelSize: Theme.fontSm
                        font.weight: Theme.weightBold
                        font.features: ({ "tnum": 1 })
                    }

                    ToolButton {
                        visible: strip.editable && tabDelegate.isActive
                        implicitWidth: editTabLbl.implicitWidth + 6
                        implicitHeight: 18
                        padding: 0
                        focusPolicy: Qt.NoFocus
                        onClicked: strip.tabEditRequested(tabDelegate.modelData.value)
                        contentItem: Label {
                            id: editTabLbl
                            text: "Edit"
                            color: Theme.accentText
                            font.pixelSize: Theme.fontSm
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    ToolButton {
                        visible: strip.closable
                        implicitWidth: 16
                        implicitHeight: 16
                        padding: 0
                        focusPolicy: Qt.NoFocus
                        onClicked: strip.tabCloseRequested(tabDelegate.modelData.value)
                        contentItem: Label {
                            text: "✕"
                            color: tabDelegate.markedDanger ? Theme.danger : Theme.textMuted
                            font.pixelSize: Theme.fontXs
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }
            }
        }
    }
}