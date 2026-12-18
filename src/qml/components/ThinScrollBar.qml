import QtQuick
import QtQuick.Controls
import Cadence 1.0

ScrollBar {
    id: control

    policy: ScrollBar.AsNeeded
    hoverEnabled: true
    padding: 2

    readonly property bool isVertical: control.orientation === Qt.Vertical
    readonly property bool thumbVisible: control.size < 1.0
                                         && (control.active || control.hovered || control.pressed)

    implicitWidth: isVertical ? (Theme.scrollBarSize + padding * 2) : 0
    implicitHeight: isVertical ? 0 : (Theme.scrollBarSize + padding * 2)

    background: Item {}

    contentItem: Rectangle {
        implicitWidth: control.isVertical ? Theme.scrollBarSize : 36
        implicitHeight: control.isVertical ? 36 : Theme.scrollBarSize
        radius: Theme.radiusPill
        color: control.pressed
               ? Theme.textSecondary
               : (control.hovered ? Theme.textMuted : Theme.borderStrong)
        opacity: control.thumbVisible ? 0.9 : 0.0

        Behavior on opacity {
            NumberAnimation { duration: Theme.durationFast }
        }
        Behavior on color {
            ColorAnimation { duration: Theme.durationFast }
        }
    }
}