// src/models/SubjectModel.cpp
#include "models/SubjectModel.hpp"

#include <QVariantMap>
#include <algorithm>

namespace cadence {

namespace {

bool nameLessInsensitive(const Subject& a, const Subject& b) {
    return a.name.compare(b.name, Qt::CaseInsensitive) < 0;
}

} // namespace

SubjectModel::SubjectModel(DatabaseManager& db, QObject* parent)
    : QAbstractListModel(parent), m_db(db) {
    reload();
}

int SubjectModel::rowCount(const QModelIndex& parent) const {
    return parent.isValid() ? 0 : static_cast<int>(m_items.size());
}

QVariant SubjectModel::data(const QModelIndex& index, int role) const {
    if (!index.isValid() || index.row() < 0 || index.row() >= rowCount()) {
        return {};
    }

    const Subject& s = m_items[static_cast<std::size_t>(index.row())];
    switch (role) {
        case IdRole:                  return static_cast<qlonglong>(s.id);
        case NameRole:                return s.name;
        case ColorHexRole:            return s.colorHex;
        case TotalSecondsRole:        return static_cast<qlonglong>(s.totalSecondsStudied);
        case TotalHoursRole:          return s.totalHours();
        case TargetWeeklyMinutesRole: return s.targetWeeklyMinutes;
        default:                      return {};
    }
}

QHash<int, QByteArray> SubjectModel::roleNames() const {
    return {
        {IdRole,                  "subjectId"},
        {NameRole,                "name"},
        {ColorHexRole,            "colorHex"},
        {TotalSecondsRole,        "totalSeconds"},
        {TotalHoursRole,          "totalHours"},
        {TargetWeeklyMinutesRole, "targetWeeklyMinutes"}
    };
}

QVariantList SubjectModel::archivedSubjects() const {
    QVariantList list;
    list.reserve(static_cast<int>(m_archivedItems.size()));

    for (const Subject& s : m_archivedItems) {
        QVariantMap row;
        row.insert(QStringLiteral("subjectId"),           static_cast<qlonglong>(s.id));
        row.insert(QStringLiteral("name"),                s.name);
        row.insert(QStringLiteral("colorHex"),            s.colorHex);
        row.insert(QStringLiteral("totalSeconds"),        static_cast<qlonglong>(s.totalSecondsStudied));
        row.insert(QStringLiteral("totalHours"),          s.totalHours());
        row.insert(QStringLiteral("targetWeeklyMinutes"), s.targetWeeklyMinutes);
        list.push_back(std::move(row));
    }
    return list;
}

void SubjectModel::reload() {
    auto all = m_db.fetchAllSubjects(true);

    beginResetModel();
    m_items.clear();
    m_archivedItems.clear();
    m_items.reserve(all.size());
    for (Subject& s : all) {
        if (s.archived) {
            m_archivedItems.push_back(std::move(s));
        } else {
            m_items.push_back(std::move(s));
        }
    }
    std::sort(m_archivedItems.begin(), m_archivedItems.end(), nameLessInsensitive);
    endResetModel();

    emit countChanged();
    emit archivedSubjectsChanged();
}

bool SubjectModel::addSubject(const QString& name, const QString& colorHex, int targetWeeklyMinutes) {
    if (name.trimmed().isEmpty()) return false;

    auto created = m_db.createSubject(name, colorHex, targetWeeklyMinutes);
    if (!created.has_value()) return false;

    const int insertRow = rowCount();
    beginInsertRows(QModelIndex(), insertRow, insertRow);
    m_items.push_back(std::move(*created));
    endInsertRows();
    emit countChanged();
    return true;
}

bool SubjectModel::editSubject(qint64 id, const QString& name, const QString& colorHex, int targetWeeklyMinutes) {
    if (name.trimmed().isEmpty()) return false;
    if (!m_db.updateSubject(id, name, colorHex, targetWeeklyMinutes)) return false;

    const auto it = std::find_if(m_items.begin(), m_items.end(),
                                 [id](const Subject& s) { return s.id == id; });
    if (it == m_items.end()) return false;

    it->name                = name.trimmed();
    it->colorHex            = colorHex;
    it->targetWeeklyMinutes = targetWeeklyMinutes;

    const int row = static_cast<int>(std::distance(m_items.begin(), it));
    const QModelIndex idx = index(row);
    emit dataChanged(idx, idx, {NameRole, ColorHexRole, TargetWeeklyMinutesRole});
    return true;
}

bool SubjectModel::archiveSubject(qint64 id) {
    const auto it = std::find_if(m_items.begin(), m_items.end(),
                                 [id](const Subject& s) { return s.id == id; });
    if (it == m_items.end()) return false;

    if (!m_db.setSubjectArchived(id, true)) return false;

    Subject archived = *it;
    archived.archived = true;

    const int row = static_cast<int>(std::distance(m_items.begin(), it));
    beginRemoveRows(QModelIndex(), row, row);
    m_items.erase(it);
    endRemoveRows();

    const auto archPos = std::lower_bound(m_archivedItems.begin(), m_archivedItems.end(),
                                          archived, nameLessInsensitive);
    m_archivedItems.insert(archPos, std::move(archived));

    emit countChanged();
    emit archivedSubjectsChanged();
    return true;
}

bool SubjectModel::restoreSubject(qint64 id) {
    const auto it = std::find_if(m_archivedItems.begin(), m_archivedItems.end(),
                                 [id](const Subject& s) { return s.id == id; });
    if (it == m_archivedItems.end()) return false;

    if (!m_db.setSubjectArchived(id, false)) return false;

    Subject restored = *it;
    restored.archived = false;
    m_archivedItems.erase(it);

    const auto activePos = std::lower_bound(m_items.begin(), m_items.end(),
                                            restored, nameLessInsensitive);
    const int insertRow = static_cast<int>(std::distance(m_items.begin(), activePos));
    beginInsertRows(QModelIndex(), insertRow, insertRow);
    m_items.insert(activePos, std::move(restored));
    endInsertRows();

    emit countChanged();
    emit archivedSubjectsChanged();
    return true;
}

bool SubjectModel::removeSubject(qint64 id) {
    if (!m_db.deleteSubject(id)) return false;

    const auto activeIt = std::find_if(m_items.begin(), m_items.end(),
                                       [id](const Subject& s) { return s.id == id; });
    if (activeIt != m_items.end()) {
        const int row = static_cast<int>(std::distance(m_items.begin(), activeIt));
        beginRemoveRows(QModelIndex(), row, row);
        m_items.erase(activeIt);
        endRemoveRows();
        emit countChanged();
        return true;
    }

    const auto archIt = std::find_if(m_archivedItems.begin(), m_archivedItems.end(),
                                     [id](const Subject& s) { return s.id == id; });
    if (archIt != m_archivedItems.end()) {
        m_archivedItems.erase(archIt);
        emit archivedSubjectsChanged();
        return true;
    }

    return false;
}

void SubjectModel::appendStudiedSeconds(std::int64_t subjectId, int seconds) {
    const auto it = std::find_if(m_items.begin(), m_items.end(),
                                 [subjectId](const Subject& s) { return s.id == subjectId; });
    if (it == m_items.end()) return;

    it->totalSecondsStudied += seconds;
    const int row = static_cast<int>(std::distance(m_items.begin(), it));
    const QModelIndex idx = index(row);
    emit dataChanged(idx, idx, {TotalSecondsRole, TotalHoursRole});
}

} // namespace cadence