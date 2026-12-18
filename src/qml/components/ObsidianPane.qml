import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Cadence 1.0

Rectangle {
    id: pane

    property string title: ""
    property string subtitle: ""
    property string tone: "pane" // "pane" | "alt" | "sunken" | "surface" | "danger"
    property bool showHeaderDivider: false
    property bool highlighted: false
    property color borderColorOverride: "transparent"
    property int padding: Theme.space5
    property int contentSpacing: Theme.space3

    default property alias content: bodySlot.data
    property alias headerActions: headerActionsSlot.data

    readonly property bool hasHeader: pane.title.length > 0
                                      || pane.subtitle.length > 0
                                      || headerActionsSlot.children.length > 0

    radius: Theme.radiusLg
    border.width: Theme.borderThin
    color: {
        switch (pane.tone) {
        case "alt":     return Theme.bgPaneAlt;
        case "sunken":  return Theme.bgCanvas;
        case "surface": return Theme.bgSurface;
        case "danger":  return Theme.dangerMuted;
        default:        return Theme.bgPane;
        }
    }
    border.color: {
        if (pane.borderColorOverride.a > 0) return pane.borderColorOverride;
        if (pane.highlighted) return Theme.borderFocus;
        if (pane.tone === "danger") return Theme.dangerBorder;
        return Theme.borderSubtle;
    }

    implicitWidth: chromeCol.implicitWidth + pane.padding * 2
    implicitHeight: chromeCol.implicitHeight + pane.padding * 2

    ColumnLayout {
        id: chromeCol
        anchors.fill: parent
        anchors.margins: pane.padding
        spacing: pane.contentSpacing

        RowLayout {
            id: headerRow
            Layout.fillWidth: true
            visible: pane.hasHeader
            spacing: Theme.space2

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Label {
                    visible: pane.title.length > 0
                    Layout.fillWidth: true
                    text: pane.title
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontHeading
                    font.weight: Theme.weightSemiBold
                    elide: Text.ElideRight
                }

                Label {
                    visible: pane.subtitle.length > 0
                    Layout.fillWidth: true
                    text: pane.subtitle
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontMd
                    elide: Text.ElideRight
                }
            }

            RowLayout {
                id: headerActionsSlot
                spacing: Theme.space2
            }
        }

        Rectangle {
            Layout.fillWidth: true
            visible: pane.hasHeader && pane.showHeaderDivider
            height: Theme.borderThin
            color: Theme.borderSubtle
        }

        ColumnLayout {
            id: bodySlot
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: pane.contentSpacing
        }
    }
}