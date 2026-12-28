# Cadence

A local-first desktop study planner, focus timer, calendar, and analytics app built with C++20, Qt 6 Quick (QML), and SQLite.

## Features

- **Focus Timer (`TimerView`)**: Track focus sessions per subject with a circular progress gauge, a live header timer pill when switching to other views, and quick subject selection via `SubjectPickerDialog`.
- **Planner (`PlannerView`)**:
  - Categorized reminders (`Task`, `Assignment`, `Examination`) with category filter pills, a `Show Done` toggle, and one-click **Push to Tomorrow**.
  - Inline validation for ISO dates (`YYYY-MM-DD`) and 24-hour times (`HH:mm`), undated reminder support, and inline `Cancel` / `Delete` confirmations.
  - Long-term nested checklists with parent goals, recursive sub-goals, horizontal checklist tabs with live `completed/total` counters, in-place tab renaming, double-click inline item editing, and delete guards on lists and parent items.
- **Calendar (`CalendarView`)**: Month/Week views and a Day Agenda that displays standalone events alongside reminders, with inline deletion guards and dark-styled event creation/editing (`AddEventDialog`).
- **Analytics (`AnalyticsView`)**:
  - KPI cards for focus time (selected range), current streak, longest 1-year streak, and active study days.
  - Subject time distribution donut chart (`All Time` / `30 Days` / `7 Days`) with keyboard-focusable legend rows and preserved history for archived subjects.
  - Weekly study goal progress bars (active subjects only), live exam countdown cards for upcoming examinations, and a GitHub-style annual study consistency heatmap.
- **PDF Library (`LibraryView`)**: Organize books and notes into folders and browse them as a responsive thumbnail grid. Each PDF card shows a preview of the **first page**, rendered with Qt PDF and cached as a PNG under `<app-data>/library/thumbnails` (missing previews are generated automatically on the next launch; password-protected or unreadable PDFs fall back to a generic PDF icon). Import multiple PDFs from your device (Cadence stores its own copy under `<app-data>/library/pdfs`), search by title/filename/folder, open any PDF in your device's default viewer with **Open** or a double-click, and use **Manage** to rename, move, or remove it. Deleting a folder moves its PDFs to **Unfiled** instead of deleting them. Originals outside Cadence are never modified.
- **Subject Management (`SubjectManagerDialog`)**: Create, edit, archive, restore, and delete subjects with color swatches and weekly minute goals. Archiving hides a subject from active dropdowns and weekly goals while preserving its historical study time (and shows `(Archived)` labels when editing linked reminders or events). Duplicate-name checks point you to restore archived matches instead of silently colliding.
- **Command Palette (`Ctrl+K`)**: Filter and jump between views or trigger quick actions from the keyboard.
- **Local Persistence**: All data is stored locally in SQLite using the schema bundled at `resources/sql/schema.sql`.

## Keyboard Shortcuts

| Shortcut | Action |
| --- | --- |
| `Ctrl+1` – `Ctrl+5` | Switch between Focus Timer, Planner, Calendar, Analytics, and Library |
| `Ctrl+K` | Open the command palette |
| `F11` | Toggle fullscreen |
| `Esc` | Close active modal or inline editor before exiting fullscreen |
| `Space` | Start / pause the focus timer (when no modal or text input is focused) |
| `Left` / `Right` / `Home` / `End` | Navigate tabs inside `TabStrip` |
| `Delete` | Request closing the focused closable tab (e.g., Planner checklists) |
| Double-click / `Edit` | Rename a checklist item inline in Planner |

## Architecture

Cadence uses a layered Qt Quick architecture with design tokens centralized in a QML singleton (`Theme.qml`) and zero hardcoded hex colors outside it:

```text
Cadence/
├── CMakeLists.txt
├── resources/
│   └── sql/
│       └── schema.sql            # Embedded SQLite schema
└── src/
    ├── main.cpp                  # Application bootstrap & QML context wiring
    ├── core/
    │   └── Types.hpp             # Shared core types
    ├── db/
    │   └── DatabaseManager.*     # SQLite connection & persistence layer
    ├── models/
    │   ├── DomainEntities.hpp    # Domain structs
    │   ├── SubjectModel.*        # Active & archived subjects
    │   ├── ReminderModel.*       # Tasks, assignments, and examinations
    │   ├── ReminderFilterModel.* # Category and completion filtering proxy
    │   └── ChecklistModel.*      # Lists and hierarchical checklist items
    ├── viewmodels/
    │   ├── FocusTimerViewModel.* # Active timer state & session logging
    │   ├── CalendarViewModel.*   # Month/week agenda & standalone events
    │   ├── AnalyticsViewModel.*  # KPIs, streaks, goals, donut & heatmap data
    │   └── LibraryViewModel.*    # PDF folders, imports, first-page previews & default-viewer launch
    └── qml/
        ├── Theme.qml             # QML singleton: palette, spacing, radii, typography, formatters
        ├── Main.qml              # App shell, TabStrip header, shortcuts, command palette
        ├── views/
        │   ├── TimerView.qml
        │   ├── PlannerView.qml
        │   ├── CalendarView.qml
        │   ├── AnalyticsView.qml
        │   └── LibraryView.qml
        └── components/
            ├── ObsidianPane.qml          # Shared surface / sunken / danger container
            ├── TabStrip.qml              # Underline & pill keyboard-navigable tab bar
            ├── NavTreeItem.qml           # Hierarchical tree/list row primitive
            ├── CommandModal.qml          # Modal dialog / command palette shell
            ├── ThinScrollBar.qml         # Custom dark scrollbar
            ├── CircularTimerGauge.qml
            ├── SubjectPickerDialog.qml
            ├── SubjectManagerDialog.qml
            ├── AddEventDialog.qml
            ├── SubjectDonutChart.qml
            ├── ActivityHeatmap.qml
            └── ExamCountdownCard.qml
```

## Requirements

- **CMake** 3.21+
- **C++20 compiler** (GCC, Clang, or MSVC)
- **Ninja** (optional, recommended)
- **Qt 6.10+** with components:
  - `Core`
  - `Gui`
  - `Quick`
  - `QuickControls2`
  - `Sql` (with SQLite driver)
  - `Multimedia`
  - `Pdf` (Qt PDF, used to render first-page thumbnails)

> Qt 6.10 or newer is required because the existing planner proxy model uses `QSortFilterProxyModel::beginFilterChange()` / `endFilterChange()`, and the library uses Qt PDF for thumbnails. Make sure the Qt PDF development package is installed with your Qt SDK (for example, `qt6-pdf-dev` on Debian/Ubuntu or the **Qt PDF** module in the Qt Maintenance Tool). On Windows, add the Qt `bin` directory to `PATH` (or run through `windeployqt`) so the PDF runtime libraries are found.

## Build & Run

```bash
git clone https://github.com/exehamza/cadence.git
cd cadence

# Configure (Release enables interprocedural optimization)
# If Qt 6.10+ is installed in a custom location, also pass:
#   -DCMAKE_PREFIX_PATH=/path/to/Qt/6.10.x/gcc_64
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release

# Build
cmake --build build --parallel

# Run
./build/cadence
```

Compiler warnings are enabled with `-Wall -Wextra -Wpedantic` (GCC/Clang) or `/W4 /permissive-` (MSVC). On Windows and macOS, the target `CadenceApp` outputs `cadence` with `WIN32_EXECUTABLE` and `MACOSX_BUNDLE` enabled.
