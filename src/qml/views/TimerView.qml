import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import QtMultimedia
import Cadence 1.0
import "../components"

Item {
    id: timerView

    property bool isFullscreen: false
    property bool drawerOpen: false
    readonly property bool blocksSpaceShortcut: drawerOpen || subjectPicker.opened
    signal toggleFullscreenRequested()

    readonly property color effectiveAccentColor: FocusTimer.phase === FocusTimer.Break
        ? Theme.success
        : FocusTimer.activeSubjectColor

    // Reusable Obsidian-styled button local to TimerView
    component StudioButton: Button {
        id: btn
        property bool primary: false
        property bool active: false
        property bool subtle: false
        property color accentColor: Theme.accent
        property real buttonOpacity: 0.88

        implicitHeight: Theme.controlHeightMd + 2
        leftPadding: Theme.space3
        rightPadding: Theme.space3
        opacity: btn.enabled ? 1.0 : 0.45

        background: Rectangle {
            radius: Theme.radiusMd
            color: {
                if (btn.primary) {
                    return btn.down ? Theme.accentPressed : btn.accentColor;
                }
                if (btn.active) {
                    return btn.accentColor;
                }
                if (btn.down) return Theme.bgActive;
                if (btn.hovered) return Theme.bgHover;
                return btn.subtle
                       ? Theme.alpha(Theme.bgSurface, 0.72)
                       : Theme.alpha(Theme.bgPane, btn.buttonOpacity);
            }
            border.width: (btn.primary || btn.active) ? (btn.activeFocus ? Theme.borderThin : 0) : Theme.borderThin
            border.color: {
                if (btn.activeFocus) return Theme.borderFocus;
                return btn.subtle ? Theme.borderSubtle : Theme.borderDefault;
            }
            Behavior on color {
                ColorAnimation { duration: Theme.durationFast }
            }
        }

        contentItem: Label {
            text: btn.text
            color: (btn.primary || btn.active)
                   ? Theme.textOnAccent
                   : (btn.subtle ? Theme.textSecondary : Theme.textPrimary)
            font.pixelSize: Theme.fontBase
            font.weight: (btn.primary || btn.active) ? Theme.weightSemiBold : Theme.weightMedium
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    // Reusable Obsidian-styled SpinBox local to TimerView
    component StudioSpinBox: SpinBox {
        id: spin
        implicitWidth: 98
        implicitHeight: Theme.controlHeightMd - 2
        leftPadding: 26
        rightPadding: 26
        topPadding: 0
        bottomPadding: 0
        editable: true

        background: Rectangle {
            radius: Theme.radiusSm
            color: Theme.bgCanvas
            border.width: Theme.borderThin
            border.color: spin.activeFocus ? Theme.borderFocus : Theme.borderDefault
        }

        contentItem: TextInput {
            z: 2
            text: spin.textFromValue(spin.value, spin.locale)
            font.pixelSize: Theme.fontMd
            font.weight: Theme.weightMedium
            font.features: ({ "tnum": 1 })
            color: Theme.textPrimary
            selectionColor: Theme.accent
            selectedTextColor: Theme.textOnAccent
            horizontalAlignment: Qt.AlignHCenter
            verticalAlignment: Qt.AlignVCenter
            readOnly: !spin.editable
            validator: spin.validator
            inputMethodHints: Qt.ImhFormattedNumbersOnly
        }

        down.indicator: Rectangle {
            x: 1
            y: 1
            width: 24
            height: spin.height - 2
            radius: Theme.radiusSm - 1
            color: spin.down.pressed
                   ? Theme.bgActive
                   : (spin.down.hovered ? Theme.bgHover : "transparent")

            Rectangle {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Theme.borderThin
                color: Theme.borderSubtle
            }

            Label {
                anchors.centerIn: parent
                text: "−"
                color: spin.down.hovered ? Theme.textPrimary : Theme.textSecondary
                font.pixelSize: Theme.fontBase
                font.weight: Theme.weightMedium
            }
        }

        up.indicator: Rectangle {
            x: spin.width - width - 1
            y: 1
            width: 24
            height: spin.height - 2
            radius: Theme.radiusSm - 1
            color: spin.up.pressed
                   ? Theme.bgActive
                   : (spin.up.hovered ? Theme.bgHover : "transparent")

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Theme.borderThin
                color: Theme.borderSubtle
            }

            Label {
                anchors.centerIn: parent
                text: "+"
                color: spin.up.hovered ? Theme.textPrimary : Theme.textSecondary
                font.pixelSize: Theme.fontBase
                font.weight: Theme.weightMedium
            }
        }
    }

    // =========================================================================
    // 1. Hardware-Accelerated Backdrop Layer (Solid Color / Image / Looping .mp4)
    // =========================================================================
    Rectangle {
        anchors.fill: parent
        color: FocusTimer.backgroundColor
    }

    Image {
        anchors.fill: parent
        visible: FocusTimer.backgroundType === FocusTimer.Image
                 && FocusTimer.backgroundMediaUrl.toString().length > 0
        source: FocusTimer.backgroundType === FocusTimer.Image ? FocusTimer.backgroundMediaUrl : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
    }

    MediaPlayer {
        id: bgVideoPlayer
        readonly property bool activeVideo: FocusTimer.backgroundType === FocusTimer.Video
                                            && FocusTimer.backgroundMediaUrl.toString().length > 0
        source: activeVideo ? FocusTimer.backgroundMediaUrl : ""
        loops: MediaPlayer.Infinite
        audioOutput: AudioOutput {
            muted: true
            volume: 0.0
        }
        videoOutput: bgVideoSurface

        onActiveVideoChanged: {
            if (activeVideo) play();
            else stop();
        }
        onSourceChanged: {
            if (activeVideo) play();
        }
    }

    VideoOutput {
        id: bgVideoSurface
        anchors.fill: parent
        visible: bgVideoPlayer.activeVideo
        fillMode: VideoOutput.PreserveAspectCrop
    }

    // Contrast scrim so HUD remains readable over bright images/videos
    Rectangle {
        anchors.fill: parent
        visible: FocusTimer.backgroundType !== FocusTimer.SolidColor
        color: Theme.bgVoid
        opacity: 0.58
    }

    // =========================================================================
    // 2. Ambient Focus Audio Engine (Auto-fades & pauses during Breaks)
    // =========================================================================
    AudioOutput {
        id: focusAudioOutput
        volume: FocusTimer.shouldPlayFocusAudio ? FocusTimer.audioVolume : 0.0

        Behavior on volume {
            NumberAnimation {
                duration: 600
                easing.type: Easing.InOutQuad
                onRunningChanged: {
                    if (!running && !FocusTimer.shouldPlayFocusAudio) {
                        focusAudioPlayer.pause();
                    }
                }
            }
        }
    }

    MediaPlayer {
        id: focusAudioPlayer
        source: FocusTimer.audioTrackUrl
        loops: MediaPlayer.Infinite
        audioOutput: focusAudioOutput
    }

    Connections {
        target: FocusTimer
        function onShouldPlayFocusAudioChanged() {
            if (FocusTimer.shouldPlayFocusAudio) {
                focusAudioPlayer.play();
            }
        }
        function onFocusSessionLogged(subjectName, minutesLogged) {
            toastBanner.show("Logged " + minutesLogged + " min to " + subjectName);
        }
        function onSessionDiscardedUnassigned(minutesLogged) {
            toastBanner.show("Session (" + minutesLogged + " min) not saved — create/select a subject first");
        }
        function onBreakFinished() {
            toastBanner.show("Break finished — ready to focus");
        }
    }

    // =========================================================================
    // 3. Top Distraction-Free Control Bar
    // =========================================================================
    RowLayout {
        id: topBar
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.space6
        spacing: Theme.space3

        // Mode Switcher (Pomodoro | Flowtime)
        TabStrip {
            id: modeStrip
            variant: "pill"
            Layout.preferredHeight: Theme.controlHeightMd + 4
            currentValue: FocusTimer.mode
            items: [
                { label: "Pomodoro", value: FocusTimer.Pomodoro },
                { label: "Flowtime", value: FocusTimer.Flowtime }
            ]
            onTabSelected: (value) => FocusTimer.mode = value
        }

        // Active Subject Selector Pill
        Rectangle {
            id: subjectPill
            implicitWidth: subPillRow.implicitWidth + Theme.space6
            implicitHeight: Theme.controlHeightMd + 4
            radius: Theme.radiusPill
            color: subjectPillMouse.containsMouse
                   ? Theme.alpha(Theme.bgHover, 0.92)
                   : Theme.alpha(Theme.bgPane, 0.86)
            border.color: subjectPill.activeFocus
                          ? Theme.borderFocus
                          : FocusTimer.activeSubjectColor
            border.width: Theme.borderThin
            activeFocusOnTab: true

            Behavior on color {
                ColorAnimation { duration: Theme.durationFast }
            }

            Keys.onReturnPressed: (event) => {
                subjectPicker.open();
                event.accepted = true;
            }
            Keys.onEnterPressed: (event) => {
                subjectPicker.open();
                event.accepted = true;
            }
            Keys.onSpacePressed: (event) => {
                subjectPicker.open();
                event.accepted = true;
            }

            RowLayout {
                id: subPillRow
                anchors.centerIn: parent
                spacing: Theme.space2

                Rectangle {
                    width: 10
                    height: 10
                    radius: Theme.radiusPill
                    color: FocusTimer.activeSubjectColor
                }

                Label {
                    text: FocusTimer.activeSubjectName
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontBase
                    font.weight: Theme.weightMedium
                }

                Label {
                    text: "▾"
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontMd
                }
            }

            MouseArea {
                id: subjectPillMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: subjectPicker.open()
            }
        }

        Item { Layout.fillWidth: true }

        StudioButton {
            text: timerView.drawerOpen ? "Close Studio" : "Backdrop & Audio"
            active: timerView.drawerOpen
            accentColor: timerView.effectiveAccentColor
            onClicked: timerView.drawerOpen = !timerView.drawerOpen
        }

        StudioButton {
            text: timerView.isFullscreen ? "Exit Fullscreen" : "Fullscreen"
            onClicked: timerView.toggleFullscreenRequested()
        }
    }

    // =========================================================================
    // 4. Center Focus Gauge, Cycle Dots & Transport Controls
    // =========================================================================
    ColumnLayout {
        anchors.centerIn: parent
        spacing: Theme.space5 + 2

        CircularTimerGauge {
            Layout.alignment: Qt.AlignHCenter
            progress: FocusTimer.progress
            timeText: FocusTimer.formattedTime
            phaseLabel: FocusTimer.phase === FocusTimer.Focus
                        ? "FOCUS"
                        : (FocusTimer.isLongBreak ? "LONG BREAK" : "BREAK")
            modeLabel: FocusTimer.mode === FocusTimer.Pomodoro ? "POMODORO" : "FLOWTIME"
            subjectName: FocusTimer.activeSubjectName
            accentColor: timerView.effectiveAccentColor
        }

        // Pomodoro Long-Break Cycle Progress Pills
        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            visible: FocusTimer.mode === FocusTimer.Pomodoro
            spacing: Theme.space1 + 2

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Theme.space2

                Repeater {
                    model: FocusTimer.pomodorosUntilLongBreak
                    delegate: Rectangle {
                        required property int index
                        readonly property bool completed: index < FocusTimer.completedPomodorosInCycle
                        width: 24
                        height: 6
                        radius: Theme.radiusPill
                        color: completed
                               ? timerView.effectiveAccentColor
                               : Theme.alpha(Theme.textPrimary, 0.16)
                    }
                }
            }

            Label {
                Layout.alignment: Qt.AlignHCenter
                text: FocusTimer.isLongBreak
                      ? "Cycle complete — enjoy your " + FocusTimer.pomodoroLongBreakMinutes + "m long break"
                      : "Session " + FocusTimer.completedPomodorosInCycle + " / " + FocusTimer.pomodorosUntilLongBreak
                        + " until long break"
                color: Theme.textSecondary
                font.pixelSize: Theme.fontSm
                font.weight: Theme.weightMedium
            }
        }

        // Primary Transport Row
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Theme.space3 + 2

            // Start / Pause Button
            StudioButton {
                id: startPauseBtn
                implicitWidth: 148
                implicitHeight: 46
                primary: true
                accentColor: timerView.effectiveAccentColor
                text: FocusTimer.isRunning
                      ? "Pause"
                      : (FocusTimer.isPaused
                         ? "Resume"
                         : (FocusTimer.phase === FocusTimer.Break ? "Start Break" : "Start Focus"))
                onClicked: FocusTimer.toggleStartPause()

                background: Rectangle {
                    radius: Theme.radiusPill
                    color: startPauseBtn.down
                           ? Theme.alpha(timerView.effectiveAccentColor, 0.85)
                           : timerView.effectiveAccentColor
                    border.width: startPauseBtn.activeFocus ? Theme.borderThin : 0
                    border.color: Theme.textPrimary
                }
                contentItem: Label {
                    text: startPauseBtn.text
                    color: Theme.textOnAccent
                    font.pixelSize: Theme.fontTitle - 1
                    font.weight: Theme.weightSemiBold
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            // Complete & Log Session Button (or Skip Break)
            StudioButton {
                id: completeBtn
                visible: FocusTimer.phase === FocusTimer.Break
                         || FocusTimer.elapsedSeconds > 0
                implicitWidth: 148
                implicitHeight: 46
                text: FocusTimer.phase === FocusTimer.Break ? "Skip Break" : "Complete & Log"
                onClicked: FocusTimer.completeAndLogSession()

                background: Rectangle {
                    radius: Theme.radiusPill
                    color: completeBtn.down
                           ? Theme.bgActive
                           : (completeBtn.hovered
                              ? Theme.bgHover
                              : Theme.alpha(Theme.bgSurface, 0.92))
                    border.width: Theme.borderThin
                    border.color: completeBtn.activeFocus ? Theme.borderFocus : Theme.borderDefault
                }
                contentItem: Label {
                    text: completeBtn.text
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontLg
                    font.weight: Theme.weightMedium
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            // Reset Button
            StudioButton {
                id: resetBtn
                visible: FocusTimer.elapsedSeconds > 0 || FocusTimer.phase === FocusTimer.Break
                implicitWidth: 92
                implicitHeight: 46
                subtle: true
                text: "Reset"
                onClicked: FocusTimer.reset()

                background: Rectangle {
                    radius: Theme.radiusPill
                    color: resetBtn.down
                           ? Theme.bgActive
                           : (resetBtn.hovered
                              ? Theme.bgHover
                              : Theme.alpha(Theme.bgSurface, 0.72))
                    border.width: Theme.borderThin
                    border.color: resetBtn.activeFocus ? Theme.borderFocus : Theme.borderSubtle
                }
                contentItem: Label {
                    text: resetBtn.text
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontLg
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }

        Label {
            Layout.alignment: Qt.AlignHCenter
            visible: !timerView.drawerOpen
            text: "Press Space to start / pause • F11 for fullscreen"
            color: Theme.textMuted
            font.pixelSize: Theme.fontSm
        }

        // Flowtime Proportional Break Offer Card
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            visible: FocusTimer.hasPendingBreakOffer
            implicitWidth: offerRow.implicitWidth + Theme.space8
            implicitHeight: 52
            radius: Theme.radiusLg
            color: Theme.alpha(Theme.successMuted, 0.94)
            border.color: Theme.success
            border.width: Theme.borderThin

            RowLayout {
                id: offerRow
                anchors.centerIn: parent
                spacing: Theme.space3 + 2

                Label {
                    text: "Earned a " + FocusTimer.suggestedBreakMinutes + " min proportional break"
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontBase
                    font.weight: Theme.weightMedium
                }

                Button {
                    id: acceptBreakBtn
                    implicitHeight: Theme.controlHeightSm + 2
                    leftPadding: Theme.space3
                    rightPadding: Theme.space3
                    text: "Start Break"
                    onClicked: FocusTimer.acceptFlowtimeBreak()
                    background: Rectangle {
                        radius: Theme.radiusSm
                        color: acceptBreakBtn.hovered
                               ? Theme.alpha(Theme.success, 0.88)
                               : Theme.success
                    }
                    contentItem: Label {
                        text: acceptBreakBtn.text
                        color: Theme.bgVoid
                        font.pixelSize: Theme.fontMd
                        font.weight: Theme.weightBold
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                ToolButton {
                    text: "✕"
                    onClicked: FocusTimer.dismissFlowtimeBreak()
                    contentItem: Label {
                        text: "✕"
                        color: Theme.success
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
    }

    // =========================================================================
    // 5. Slide-Out Studio Drawer (Durations, Long Break, Backdrop & Audio)
    // =========================================================================
    ObsidianPane {
        id: studioDrawer
        width: 344
        anchors.top: topBar.bottom
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.margins: Theme.space6
        padding: Theme.space4 + 2
        contentSpacing: Theme.space3
        color: Theme.alpha(Theme.bgPane, 0.95)
        borderColorOverride: Theme.borderDefault
        radius: Theme.radiusXl
        visible: opacity > 0.01
        opacity: timerView.drawerOpen ? 1.0 : 0.0

        Behavior on opacity {
            NumberAnimation { duration: Theme.durationNormal }
        }

        Flickable {
            id: drawerFlick
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: drawerColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ThinScrollBar {}

            ColumnLayout {
                id: drawerColumn
                width: drawerFlick.width - Theme.space2
                spacing: Theme.space4

                Label {
                    text: "Timer Intervals"
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontTitle - 1
                    font.weight: Theme.weightSemiBold
                }

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        Layout.fillWidth: true
                        text: "Pomodoro Focus (min)"
                        color: Theme.textSecondary
                        font.pixelSize: Theme.fontBase
                    }
                    StudioSpinBox {
                        from: 1
                        to: 180
                        value: FocusTimer.pomodoroFocusMinutes
                        onValueModified: FocusTimer.pomodoroFocusMinutes = value
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        Layout.fillWidth: true
                        text: "Short Break (min)"
                        color: Theme.textSecondary
                        font.pixelSize: Theme.fontBase
                    }
                    StudioSpinBox {
                        from: 1
                        to: 60
                        value: FocusTimer.pomodoroBreakMinutes
                        onValueModified: FocusTimer.pomodoroBreakMinutes = value
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        Layout.fillWidth: true
                        text: "Long Break (min)"
                        color: Theme.textSecondary
                        font.pixelSize: Theme.fontBase
                    }
                    StudioSpinBox {
                        from: 1
                        to: 90
                        value: FocusTimer.pomodoroLongBreakMinutes
                        onValueModified: FocusTimer.pomodoroLongBreakMinutes = value
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        Layout.fillWidth: true
                        text: "Sessions Before Long Break"
                        color: Theme.textSecondary
                        font.pixelSize: Theme.fontBase
                    }
                    StudioSpinBox {
                        from: 2
                        to: 12
                        value: FocusTimer.pomodorosUntilLongBreak
                        onValueModified: FocusTimer.pomodorosUntilLongBreak = value
                    }
                }

                StudioButton {
                    Layout.fillWidth: true
                    text: "Reset Cycle Counter (" + FocusTimer.completedPomodorosInCycle + "/" + FocusTimer.pomodorosUntilLongBreak + ")"
                    enabled: FocusTimer.completedPomodorosInCycle > 0 || FocusTimer.isLongBreak
                    onClicked: FocusTimer.resetPomodoroCycle()
                }

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        Layout.fillWidth: true
                        text: "Flowtime Break Divisor (1/N)"
                        color: Theme.textSecondary
                        font.pixelSize: Theme.fontBase
                    }
                    StudioSpinBox {
                        from: 2
                        to: 10
                        value: FocusTimer.flowtimeBreakDivisor
                        onValueModified: FocusTimer.flowtimeBreakDivisor = value
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: Theme.borderThin
                    color: Theme.borderSubtle
                }

                Label {
                    text: "Focus Backdrop"
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontTitle - 1
                    font.weight: Theme.weightSemiBold
                }

                // Solid Color Presets pulled from Theme surfaces
                RowLayout {
                    spacing: Theme.space2 + 2
                    Repeater {
                        model: [
                            Theme.bgCanvas,
                            Theme.bgVoid,
                            Theme.accentMuted,
                            Theme.successMuted,
                            Theme.warningMuted,
                            Theme.dangerMuted
                        ]
                        delegate: Rectangle {
                            id: swatch
                            required property color modelData
                            readonly property bool selected: FocusTimer.backgroundType === FocusTimer.SolidColor
                                                           && Qt.colorEqual(FocusTimer.backgroundColor, swatch.modelData)
                            width: 28
                            height: 28
                            radius: Theme.radiusPill
                            color: swatch.modelData
                            border.color: swatch.selected ? Theme.textPrimary : Theme.borderStrong
                            border.width: swatch.selected ? 2 : Theme.borderThin

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    FocusTimer.backgroundColor = swatch.modelData.toString();
                                    FocusTimer.backgroundType = FocusTimer.SolidColor;
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    StudioButton {
                        Layout.fillWidth: true
                        text: "Image..."
                        onClicked: imageFileDialog.open()
                    }
                    StudioButton {
                        Layout.fillWidth: true
                        text: "Looping .mp4..."
                        onClicked: videoFileDialog.open()
                    }
                }

                StudioButton {
                    Layout.fillWidth: true
                    visible: FocusTimer.backgroundType !== FocusTimer.SolidColor
                    subtle: true
                    text: "Clear Media Backdrop"
                    onClicked: FocusTimer.clearBackgroundMedia()
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: Theme.borderThin
                    color: Theme.borderSubtle
                }

                Label {
                    text: "Completion Chime & Audio"
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontTitle - 1
                    font.weight: Theme.weightSemiBold
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    CheckBox {
                        id: chimeToggle
                        Layout.fillWidth: true
                        checked: FocusTimer.chimeEnabled
                        text: "Completion chime"
                        onToggled: FocusTimer.chimeEnabled = checked

                        indicator: Rectangle {
                            implicitWidth: 16
                            implicitHeight: 16
                            x: chimeToggle.leftPadding
                            y: parent.height / 2 - height / 2
                            radius: Theme.radiusXs
                            color: chimeToggle.checked ? Theme.accent : Theme.bgCanvas
                            border.width: Theme.borderThin
                            border.color: chimeToggle.checked
                                          ? Theme.accent
                                          : (chimeToggle.activeFocus ? Theme.borderFocus : Theme.borderStrong)

                            Label {
                                visible: chimeToggle.checked
                                anchors.centerIn: parent
                                text: "✓"
                                color: Theme.textOnAccent
                                font.pixelSize: Theme.fontXs
                                font.weight: Theme.weightBold
                            }
                        }

                        contentItem: Label {
                            text: chimeToggle.text
                            color: Theme.textSecondary
                            font.pixelSize: Theme.fontBase
                            leftPadding: chimeToggle.indicator.width + Theme.space2
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    StudioButton {
                        implicitHeight: Theme.controlHeightSm + 2
                        text: "Test"
                        enabled: FocusTimer.chimeEnabled
                        onClicked: FocusTimer.previewChime()
                    }
                }

                Label {
                    Layout.fillWidth: true
                    text: FocusTimer.audioTrackName
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontMd
                    elide: Text.ElideMiddle
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    StudioButton {
                        Layout.fillWidth: true
                        text: "Select Audio..."
                        onClicked: audioFileDialog.open()
                    }
                    StudioButton {
                        text: FocusTimer.audioMuted ? "Unmute" : "Mute"
                        enabled: FocusTimer.audioTrackUrl.toString().length > 0
                        onClicked: FocusTimer.audioMuted = !FocusTimer.audioMuted
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    Label {
                        text: "Volume"
                        color: Theme.textSecondary
                        font.pixelSize: Theme.fontMd
                    }

                    Slider {
                        id: volumeSlider
                        Layout.fillWidth: true
                        from: 0.0
                        to: 1.0
                        value: FocusTimer.audioVolume
                        onMoved: FocusTimer.audioVolume = value

                        background: Rectangle {
                            x: volumeSlider.leftPadding
                            y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                            implicitWidth: 160
                            implicitHeight: 4
                            width: volumeSlider.availableWidth
                            height: implicitHeight
                            radius: Theme.radiusPill
                            color: Theme.bgActive

                            Rectangle {
                                width: volumeSlider.visualPosition * parent.width
                                height: parent.height
                                radius: Theme.radiusPill
                                color: Theme.accent
                            }
                        }

                        handle: Rectangle {
                            x: volumeSlider.leftPadding + volumeSlider.visualPosition * (volumeSlider.availableWidth - width)
                            y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                            implicitWidth: 14
                            implicitHeight: 14
                            radius: Theme.radiusPill
                            color: volumeSlider.pressed ? Theme.accentHover : Theme.textPrimary
                            border.width: Theme.borderThin
                            border.color: volumeSlider.activeFocus ? Theme.borderFocus : Theme.accent
                        }
                    }
                }
            }
        }
    }

    // Toast Notification Banner
    Rectangle {
        id: toastBanner
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: Theme.space6 + 4
        implicitWidth: toastLabel.implicitWidth + Theme.space8
        implicitHeight: 38
        radius: Theme.radiusPill
        color: Theme.bgPane
        border.color: Theme.info
        border.width: Theme.borderThin
        opacity: 0.0
        visible: opacity > 0.01

        function show(msg) {
            toastLabel.text = msg;
            toastAnim.restart();
        }

        SequentialAnimation {
            id: toastAnim
            NumberAnimation { target: toastBanner; property: "opacity"; to: 1.0; duration: Theme.durationNormal }
            PauseAnimation { duration: 2400 }
            NumberAnimation { target: toastBanner; property: "opacity"; to: 0.0; duration: Theme.durationSlow }
        }

        Label {
            id: toastLabel
            anchors.centerIn: parent
            color: Theme.textPrimary
            font.pixelSize: Theme.fontBase
            font.weight: Theme.weightMedium
        }
    }

    SubjectPickerDialog {
        id: subjectPicker
    }

    FileDialog {
        id: imageFileDialog
        title: "Choose Background Image"
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp)"]
        onAccepted: {
            FocusTimer.backgroundMediaUrl = selectedFile;
            FocusTimer.backgroundType = FocusTimer.Image;
        }
    }

    FileDialog {
        id: videoFileDialog
        title: "Choose Looping MP4 Video"
        nameFilters: ["MP4 Videos (*.mp4 *.webm *.mkv)"]
        onAccepted: {
            FocusTimer.backgroundMediaUrl = selectedFile;
            FocusTimer.backgroundType = FocusTimer.Video;
        }
    }

    FileDialog {
        id: audioFileDialog
        title: "Choose Ambient Audio Track"
        nameFilters: ["Audio Files (*.mp3 *.wav *.ogg *.flac *.m4a)"]
        onAccepted: {
            FocusTimer.audioTrackUrl = selectedFile;
            FocusTimer.audioMuted = false;
        }
    }
}