import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0

Item {
    id: item

    property string text: ""
    property string badgeText: ""
    property int depth: 0
    property int indentStep: Theme.indentStep
    property bool selected: false
    property bool expandable: false
    property bool expanded: false
    property bool completed: false
    property bool danger: false
    property bool showActiveRail: true
    property color accentColor: Theme.accent
    property int rowHeight: Theme.rowHeight

    property alias leading: leadingSlot.data
    default property alias trailing: trailingSlot.data

    signal activated()
    signal doubleClicked()
    signal toggleExpanded()

    activeFocusOnTab: true
    implicitHeight: item.rowHeight
    implicitWidth: Math.max(120, contentRow.implicitWidth + (Math.max(0, item.depth) * item.indentStep) + Theme.space4)

    Keys.onReturnPressed: (event) => {
        item.activated();
        event.accepted = true;
    }
    Keys.onEnterPressed: (event) => {
        item.activated();
        event.accepted = true;
    }
    Keys.onSpacePressed: (event) => {
        item.activated();
        event.accepted = true;
    }
    Keys.onLeftPressed: (event) => {
        if (item.expandable && item.expanded) {
            item.toggleExpanded();
            event.accepted = true;
        }
    }
    Keys.onRightPressed: (event) => {
        if (item.expandable && !item.expanded) {
            item.toggleExpanded();
            event.accepted = true;
        }
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        anchors.leftMargin: Math.max(0, item.depth) * item.indentStep
        radius: Theme.radiusMd
        color: {
            if (item.danger) return Theme.dangerMuted;
            if (item.selected) return Theme.bgSelected;
            if (rowMouse.containsMouse) return Theme.bgHover;
            return "transparent";
        }
        border.width: Theme.borderThin
        border.color: {
            if (item.danger) return Theme.danger;
            if (item.activeFocus) return Theme.borderFocus;
            if (item.selected) return Theme.borderDefault;
            return "transparent";
        }

        Behavior on color {
            ColorAnimation { duration: Theme.durationFast }
        }

        // Obsidian active rail
        Rectangle {
            visible: item.showActiveRail && item.selected && !item.danger
            width: 3
            height: parent.height - 14
            radius: Theme.radiusPill
            anchors.left: parent.left
            anchors.leftMargin: 3
            anchors.verticalCenter: parent.verticalCenter
            color: item.accentColor
        }

        // Declared before contentRow so trailing controls receive pointer events first
        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                item.forceActiveFocus();
                item.activated();
            }
            onDoubleClicked: item.doubleClicked()
        }

        RowLayout {
            id: contentRow
            anchors.fill: parent
            anchors.leftMargin: Theme.space3
            anchors.rightMargin: Theme.space2
            spacing: Theme.space2

            ToolButton {
                visible: item.expandable
                implicitWidth: 20
                implicitHeight: 20
                padding: 0
                focusPolicy: Qt.NoFocus
                onClicked: item.toggleExpanded()
                contentItem: Label {
                    text: item.expanded ? "▾" : "▸"
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontSm
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            RowLayout {
                id: leadingSlot
                spacing: Theme.space2
            }

            Label {
                Layout.fillWidth: true
                text: item.text
                color: {
                    if (item.completed) return Theme.textMuted;
                    if (item.selected) return Theme.textPrimary;
                    return Theme.textSecondary;
                }
                font.pixelSize: item.depth === 0 ? Theme.fontLg : Theme.fontBase
                font.weight: (item.selected || item.depth === 0) ? Theme.weightMedium : Theme.weightNormal
                font.strikeout: item.completed
                elide: Text.ElideRight
            }

            Rectangle {
                visible: item.badgeText.length > 0
                implicitWidth: badgeLbl.implicitWidth + Theme.space3
                implicitHeight: 18
                radius: Theme.radiusPill
                color: item.selected ? Theme.accentMuted : Theme.bgSurface

                Label {
                    id: badgeLbl
                    anchors.centerIn: parent
                    text: item.badgeText
                    color: item.selected ? Theme.accentText : Theme.textMuted
                    font.pixelSize: Theme.fontXs
                    font.weight: Theme.weightBold
                    font.features: ({ "tnum": 1 })
                }
            }

            RowLayout {
                id: trailingSlot
                spacing: Theme.space1
            }
        }
    }
}