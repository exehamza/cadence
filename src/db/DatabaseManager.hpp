#pragma once

#include "models/DomainEntities.hpp"

#include <QSqlDatabase>
#include <QString>
#include <optional>
#include <vector>

namespace cadence {

class DatabaseManager {
public:
    DatabaseManager() = default;
    ~DatabaseManager();

    DatabaseManager(const DatabaseManager&)            = delete;
    DatabaseManager& operator=(const DatabaseManager&) = delete;

    [[nodiscard]] bool initialize(const QString& dbFilePath);

    // --- Subjects ---
    [[nodiscard]] std::vector<Subject> fetchAllSubjects(bool includeArchived = false) const;
    [[nodiscard]] std::optional<Subject> createSubject(const QString& name,
                                                       const QString& colorHex,
                                                       int targetWeeklyMinutes = 0);
    [[nodiscard]] bool updateSubject(std::int64_t id,
                                     const QString& name,
                                     const QString& colorHex,
                                     int targetWeeklyMinutes);
    [[nodiscard]] bool setSubjectArchived(std::int64_t id, bool archived);
    [[nodiscard]] bool deleteSubject(std::int64_t id);

    // --- Study Sessions ---
    [[nodiscard]] std::optional<std::int64_t> recordStudySession(const StudySession& session);

    // --- Reminders ---
    [[nodiscard]] std::vector<Reminder> fetchAllReminders() const;
    [[nodiscard]] std::vector<Reminder> fetchRemindersInRange(const QString& startDateIso,
                                                              const QString& endDateIso) const;
    [[nodiscard]] std::optional<Reminder> createReminder(const Reminder& draft);
    [[nodiscard]] bool updateReminder(const Reminder& reminder);
    [[nodiscard]] bool setReminderCompleted(std::int64_t id, bool completed);
    [[nodiscard]] std::optional<Reminder> pushReminderToTomorrow(std::int64_t id);
    [[nodiscard]] bool deleteReminder(std::int64_t id);

    // --- Standalone Calendar Events ---
    [[nodiscard]] std::vector<CalendarEvent> fetchCalendarEventsInRange(const QString& startDateIso,
                                                                        const QString& endDateIso) const;
    [[nodiscard]] std::optional<CalendarEvent> createCalendarEvent(const CalendarEvent& draft);
    [[nodiscard]] bool updateCalendarEvent(const CalendarEvent& event);
    [[nodiscard]] bool deleteCalendarEvent(std::int64_t id);

    // --- Checklists & Nested Items ---
    [[nodiscard]] std::vector<Checklist> fetchAllChecklists() const;
    [[nodiscard]] std::optional<Checklist> createChecklist(const QString& title,
                                                           std::optional<std::int64_t> subjectId);
    [[nodiscard]] bool renameChecklist(std::int64_t checklistId, const QString& title);
    [[nodiscard]] bool deleteChecklist(std::int64_t checklistId);

    [[nodiscard]] std::vector<ChecklistItem> fetchChecklistTree(std::int64_t checklistId) const;
    [[nodiscard]] std::optional<ChecklistItem> createChecklistItem(
        std::int64_t checklistId,
        std::optional<std::int64_t> parentItemId,
        const QString& title);
    [[nodiscard]] bool renameChecklistItem(std::int64_t itemId, const QString& title);
    [[nodiscard]] bool setChecklistItemCompleted(std::int64_t itemId, bool completed);
    [[nodiscard]] bool deleteChecklistItem(std::int64_t itemId);
    
    // --- PDF Library ---
    [[nodiscard]] std::vector<LibraryFolder> fetchLibraryFolders() const;
    [[nodiscard]] std::optional<LibraryFolder> createLibraryFolder(const QString& name);
    [[nodiscard]] bool renameLibraryFolder(std::int64_t folderId, const QString& name);
    [[nodiscard]] bool deleteLibraryFolder(std::int64_t folderId);

    [[nodiscard]] std::vector<LibraryDocument> fetchLibraryDocuments() const;
    [[nodiscard]] std::optional<LibraryDocument> createLibraryDocument(
        std::optional<std::int64_t> folderId,
        const QString& title,
        const QString& originalName,
        const QString& storedName,
        std::int64_t fileSize);
    [[nodiscard]] bool renameLibraryDocument(std::int64_t documentId, const QString& title);
    [[nodiscard]] bool moveLibraryDocument(std::int64_t documentId,
                                           std::optional<std::int64_t> folderId);
    [[nodiscard]] bool deleteLibraryDocument(std::int64_t documentId);

    // --- Phase 4 Analytics Aggregations ---
    [[nodiscard]] std::vector<SubjectStudyStat> fetchSubjectStudyDistribution(
        const QString& startDateIso = QString(),
        bool includeArchivedWithHistory = false) const;
    [[nodiscard]] std::vector<DailyStudyStat> fetchDailyStudyActivity(
        const QString& startDateIso,
        const QString& endDateIso) const;
    [[nodiscard]] std::vector<UpcomingExam> fetchUpcomingExaminations() const;

private:
    class ScopedTransaction {
    public:
        explicit ScopedTransaction(QSqlDatabase& db);
        ~ScopedTransaction();
        [[nodiscard]] bool isActive() const noexcept { return m_active; }
        [[nodiscard]] bool commit();

    private:
        QSqlDatabase& m_db;
        bool          m_active{false};
        bool          m_committed{false};
    };

    [[nodiscard]] bool applyPragmas();
    [[nodiscard]] bool runSchemaMigrations();

    QSqlDatabase m_db;
    QString      m_connectionName{QStringLiteral("cadence_primary_sqlite")};
};

} // namespace cadence