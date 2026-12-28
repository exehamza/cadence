PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS subjects (
    id                    INTEGER PRIMARY KEY AUTOINCREMENT,
    name                  TEXT    NOT NULL UNIQUE COLLATE NOCASE,
    color_hex             TEXT    NOT NULL DEFAULT '#4F46E5',
    target_weekly_minutes INTEGER NOT NULL DEFAULT 0,
    created_at            INTEGER NOT NULL,
    archived              INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS study_sessions (
    id               INTEGER PRIMARY KEY AUTOINCREMENT,
    subject_id       INTEGER NOT NULL,
    mode             TEXT    NOT NULL CHECK(mode IN ('pomodoro', 'flowtime')),
    started_at       INTEGER NOT NULL,
    ended_at         INTEGER NOT NULL,
    duration_seconds INTEGER NOT NULL CHECK(duration_seconds > 0),
    study_date       TEXT    NOT NULL,
    notes            TEXT    NOT NULL DEFAULT '',
    FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_sessions_study_date ON study_sessions(study_date);
CREATE INDEX IF NOT EXISTS idx_sessions_subject_id ON study_sessions(subject_id);

CREATE TABLE IF NOT EXISTS reminders (
    id           INTEGER PRIMARY KEY AUTOINCREMENT,
    subject_id   INTEGER NULL,
    title        TEXT    NOT NULL,
    description  TEXT    NOT NULL DEFAULT '',
    category     TEXT    NOT NULL CHECK(category IN ('task', 'assignment', 'examination')),
    due_at       INTEGER NULL,
    due_date     TEXT    NULL,
    is_completed INTEGER NOT NULL DEFAULT 0,
    completed_at INTEGER NULL,
    created_at   INTEGER NOT NULL,
    FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE SET NULL
);

CREATE INDEX IF NOT EXISTS idx_reminders_due_date     ON reminders(due_date);
CREATE INDEX IF NOT EXISTS idx_reminders_category_due ON reminders(category, due_at);

CREATE TABLE IF NOT EXISTS calendar_events (
    id         INTEGER PRIMARY KEY AUTOINCREMENT,
    subject_id INTEGER NULL,
    title      TEXT    NOT NULL,
    location   TEXT    NOT NULL DEFAULT '',
    color_hex  TEXT    NULL,
    start_at   INTEGER NOT NULL,
    end_at     INTEGER NOT NULL,
    is_all_day INTEGER NOT NULL DEFAULT 0,
    event_date TEXT    NOT NULL,
    FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE SET NULL
);

CREATE INDEX IF NOT EXISTS idx_events_date ON calendar_events(event_date);

CREATE TABLE IF NOT EXISTS checklists (
    id         INTEGER PRIMARY KEY AUTOINCREMENT,
    subject_id INTEGER NULL,
    title      TEXT    NOT NULL,
    sort_order INTEGER NOT NULL DEFAULT 0,
    created_at INTEGER NOT NULL,
    FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS checklist_items (
    id             INTEGER PRIMARY KEY AUTOINCREMENT,
    checklist_id   INTEGER NOT NULL,
    parent_item_id INTEGER NULL,
    title          TEXT    NOT NULL,
    is_completed   INTEGER NOT NULL DEFAULT 0,
    sort_order     INTEGER NOT NULL DEFAULT 0,
    FOREIGN KEY (checklist_id)   REFERENCES checklists(id)      ON DELETE CASCADE,
    FOREIGN KEY (parent_item_id) REFERENCES checklist_items(id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_checklist_items_tree
    ON checklist_items(checklist_id, parent_item_id, sort_order);

CREATE TABLE IF NOT EXISTS library_folders (
    id         INTEGER PRIMARY KEY AUTOINCREMENT,
    name       TEXT    NOT NULL UNIQUE COLLATE NOCASE,
    created_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS library_documents (
    id            INTEGER PRIMARY KEY AUTOINCREMENT,
    folder_id     INTEGER NULL,
    title         TEXT    NOT NULL,
    original_name TEXT    NOT NULL,
    stored_name   TEXT    NOT NULL UNIQUE,
    file_size     INTEGER NOT NULL DEFAULT 0,
    added_at      INTEGER NOT NULL,
    FOREIGN KEY (folder_id) REFERENCES library_folders(id) ON DELETE SET NULL
);

CREATE INDEX IF NOT EXISTS idx_library_documents_folder ON library_documents(folder_id);
CREATE INDEX IF NOT EXISTS idx_library_documents_added  ON library_documents(added_at);