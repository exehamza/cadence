// src/models/ReminderModel.cpp
#include "models/ReminderModel.hpp"

#include <QDate>
#include <algorithm>

namespace cadence {

ReminderModel::ReminderModel(DatabaseManager& db, QObject* parent)
    : QAbstractListModel(parent), m_db(db) {
    reload();
}

int ReminderModel::rowCount(const QModelIndex& parent) const {
    return parent.isValid() ? 0 : static_cast<int>(m_items.size());
}

QVariant ReminderModel::data(const QModelIndex& index, int role) const {
    if (!index.isValid() || index.row() < 0 || index.row() >= rowCount()) {
        return {};
    }

    const Reminder& r = m_items[static_cast<std::size_t>(index.row())];
    switch (role) {
        case IdRole:              return static_cast<qlonglong>(r.id);
        case SubjectIdRole:       return r.subjectId ? static_cast<qlonglong>(*r.subjectId) : -1LL;
        case SubjectNameRole:     return r.subjectName;
        case SubjectColorHexRole: return r.subjectColorHex;
        case TitleRole:           return r.title;
        case DescriptionRole:     return r.description;
        case CategoryRole: {
            const auto sv = toSqlString(r.category);
            return QString::fromUtf8(sv.data(), static_cast<qsizetype>(sv.size()));
        }
        case DueAtRole:           return r.dueAt ? static_cast<qlonglong>(*r.dueAt) : 0LL;
        case DueDateRole:         return r.dueDate;
        case IsCompletedRole:     return r.isCompleted;
        default:                  return {};
    }
}

QHash<int, QByteArray> ReminderModel::roleNames() const {
    return {
        {IdRole,              "reminderId"},
        {SubjectIdRole,       "subjectId"},
        {SubjectNameRole,     "subjectName"},
        {SubjectColorHexRole, "subjectColorHex"},
        {TitleRole,           "title"},
        {DescriptionRole,     "description"},
        {CategoryRole,        "category"},
        {DueAtRole,           "dueAt"},
        {DueDateRole,         "dueDate"},
        {IsCompletedRole,     "isCompleted"}
    };
}

void ReminderModel::reload() {
    beginResetModel();
    m_items = m_db.fetchAllReminders();
    endResetModel();
    emit countChanged();
}

bool ReminderModel::addReminder(const QString& title,
                                const QString& description,
                                const QString& categoryStr,
                                qint64 subjectId,
                                qint64 dueAtEpoch,
                                const QString& dueDateIso) {
    if (title.trimmed().isEmpty()) return false;

    const QString trimmedDate = dueDateIso.trimmed();
    if (!trimmedDate.isEmpty() && !QDate::fromString(trimmedDate, Qt::ISODate).isValid()) {
        return false;
    }

    const QByteArray catBytes = categoryStr.trimmed().toLower().toUtf8();
    Reminder draft;
    draft.subjectId   = subjectId > 0 ? std::optional<std::int64_t>(subjectId) : std::nullopt;
    draft.title       = title;
    draft.description = description;
    draft.category    = reminderCategoryFromSql(
        std::string_view(catBytes.constData(), static_cast<std::size_t>(catBytes.size())));
    draft.dueDate     = trimmedDate;
    draft.dueAt       = (!trimmedDate.isEmpty() && dueAtEpoch > 0)
                            ? std::optional<std::int64_t>(dueAtEpoch)
                            : std::nullopt;

    if (!m_db.createReminder(draft).has_value()) return false;

    reload();
    emit reminderScheduleChanged();
    return true;
}

bool ReminderModel::updateReminder(qint64 id,
                                   const QString& title,
                                   const QString& description,
                                   const QString& categoryStr,
                                   qint64 subjectId,
                                   qint64 dueAtEpoch,
                                   const QString& dueDateIso) {
    if (id <= 0 || title.trimmed().isEmpty()) return false;

    const QString trimmedDate = dueDateIso.trimmed();
    if (!trimmedDate.isEmpty() && !QDate::fromString(trimmedDate, Qt::ISODate).isValid()) {
        return false;
    }

    const QByteArray catBytes = categoryStr.trimmed().toLower().toUtf8();
    Reminder updated;
    updated.id          = id;
    updated.subjectId   = subjectId > 0 ? std::optional<std::int64_t>(subjectId) : std::nullopt;
    updated.title       = title;
    updated.description = description;
    updated.category    = reminderCategoryFromSql(
        std::string_view(catBytes.constData(), static_cast<std::size_t>(catBytes.size())));
    updated.dueDate     = trimmedDate;
    updated.dueAt       = (!trimmedDate.isEmpty() && dueAtEpoch > 0)
                            ? std::optional<std::int64_t>(dueAtEpoch)
                            : std::nullopt;

    if (!m_db.updateReminder(updated)) return false;

    reload();
    emit reminderScheduleChanged();
    return true;
}

bool ReminderModel::toggleCompleted(qint64 id) {
    const auto it = std::find_if(m_items.begin(), m_items.end(),
                                 [id](const Reminder& r) { return r.id == id; });
    if (it == m_items.end()) return false;

    if (!m_db.setReminderCompleted(id, !it->isCompleted)) return false;

    reload();
    emit reminderScheduleChanged();
    return true;
}

bool ReminderModel::pushToTomorrow(qint64 id) {
    if (!m_db.pushReminderToTomorrow(id).has_value()) return false;

    reload();
    emit reminderScheduleChanged();
    return true;
}

bool ReminderModel::removeReminder(qint64 id) {
    if (!m_db.deleteReminder(id)) return false;

    reload();
    emit reminderScheduleChanged();
    return true;
}

} // namespace cadence