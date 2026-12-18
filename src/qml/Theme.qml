pragma Singleton
import QtQuick

QtObject {
    id: theme

    // Layered neutral charcoal surfaces (deepest -> highest elevation)
    readonly property color bgVoid:       "#111113" // Window chrome & recessed sidebars
    readonly property color bgCanvas:     "#161618" // Main workspace background
    readonly property color bgPane:       "#1E1E21" // Primary pane / card surface
    readonly property color bgPaneAlt:    "#1A1A1D" // Secondary pane / tab strip / headers
    readonly property color bgSurface:    "#242428" // Inputs, list rows, secondary buttons
    readonly property color bgHover:      "#2A2A2F" // Hover highlight
    readonly property color bgSelected:   "#2F2C3B" // Selected row / active tab
    readonly property color bgActive:     "#34343A" // Pressed / toggled control
    readonly property color bgOverlay:    "#B309090B" // Modal backdrop (70% alpha)

    // Hairline borders
    readonly property color borderSubtle:  "#27272B"
    readonly property color borderDefault: "#303036"
    readonly property color borderStrong:  "#3F3F46"
    readonly property color borderFocus:   "#8B5CF6"

    // Text hierarchy
    readonly property color textPrimary:   "#E4E4E7"
    readonly property color textSecondary: "#A1A1AA"
    readonly property color textMuted:     "#71717A"
    readonly property color textDisabled:  "#52525B"
    readonly property color textOnAccent:  "#FFFFFF"

    // Accents & semantic states (Obsidian violet + restrained status tones)
    readonly property color accent:        "#8B5CF6"
    readonly property color accentHover:   "#9D75F7"
    readonly property color accentPressed: "#7C3AED"
    readonly property color accentMuted:   "#261E38"
    readonly property color accentText:    "#C4B5FD"

    readonly property color info:          "#38BDF8"
    readonly property color infoMuted:     "#132836"
    readonly property color success:       "#10B981"
    readonly property color successMuted:  "#112921"
    readonly property color warning:       "#F59E0B"
    readonly property color warningMuted:  "#2E2312"

    readonly property color danger:        "#EF4444"
    readonly property color dangerText:    "#FCA5A5"
    readonly property color dangerMuted:   "#2C1618"
    readonly property color dangerBorder:  "#7F1D1D"
    readonly property color dangerSolid:   "#DC2626"

    // Heatmap intensity ramp (Level 0 -> Level 4)
    readonly property var heatmapLevels: [
        "#202024",
        "#14532D",
        "#166534",
        "#22A052",
        "#4ADE80"
    ]

    // Swatches for subject & event pickers
    readonly property var colorSwatches: [
        "#8B5CF6", "#6366F1", "#EC4899", "#10B981",
        "#F59E0B", "#06B6D4", "#EF4444", "#14B8A6"
    ]

    // Spacing scale
    readonly property int space1: 4
    readonly property int space2: 8
    readonly property int space3: 12
    readonly property int space4: 16
    readonly property int space5: 20
    readonly property int space6: 24
    readonly property int space8: 32

    // Radii (tighter Obsidian pane geometry)
    readonly property int radiusXs:   4
    readonly property int radiusSm:   6
    readonly property int radiusMd:   8
    readonly property int radiusLg:   10
    readonly property int radiusXl:   12
    readonly property int radiusPill: 999

    // Borders & control metrics
    readonly property int borderThin:      1
    readonly property int controlHeightSm: 26
    readonly property int controlHeightMd: 32
    readonly property int controlHeightLg: 38
    readonly property int tabHeight:       34
    readonly property int rowHeight:       40
    readonly property int indentStep:      22
    readonly property int scrollBarSize:   6

    // Typography scale
    readonly property int fontXs:      10
    readonly property int fontSm:      11
    readonly property int fontMd:      12
    readonly property int fontBase:    13
    readonly property int fontLg:      14
    readonly property int fontTitle:   16
    readonly property int fontHeading: 18
    readonly property int fontDisplay: 24
    readonly property int fontHero:    28
    readonly property real letterSpacingLabel: 0.7

    readonly property int weightNormal:   Font.Normal
    readonly property int weightMedium:   Font.Medium
    readonly property int weightSemiBold: Font.DemiBold
    readonly property int weightBold:     Font.Bold

    // Motion
    readonly property int durationFast:   120
    readonly property int durationNormal: 180
    readonly property int durationSlow:   260

    // Shared pure helpers
    function alpha(colorValue, opacity) {
        const c = (typeof colorValue === "string") ? Qt.color(colorValue) : colorValue;
        return Qt.rgba(c.r, c.g, c.b, opacity);
    }

    function formatMinutes(totalMinutes) {
        const mins = Math.max(0, Math.round(Number(totalMinutes) || 0));
        const h = Math.floor(mins / 60);
        const m = mins % 60;
        if (h === 0) return m + "m";
        if (m === 0) return h + "h";
        return h + "h " + m + "m";
    }

    function formatDuration(totalSeconds) {
        const secs = Math.max(0, Math.round(Number(totalSeconds) || 0));
        if (secs === 0) return "0m";
        if (secs < 60) return secs + "s";
        return formatMinutes(Math.floor(secs / 60));
    }
}