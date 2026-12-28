#pragma once

#include "db/DatabaseManager.hpp"

#include <QHash>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantList>
#include <QVariantMap>
#include <vector>

namespace cadence {

class LibraryViewModel : public QObject {
    Q_OBJECT

    Q_PROPERTY(QVariantList folders READ folders NOTIFY contentChanged)
    Q_PROPERTY(QVariantList documents READ documents NOTIFY contentChanged)
    Q_PROPERTY(int currentFolderId READ currentFolderId WRITE setCurrentFolderId NOTIFY currentFolderChanged)
    Q_PROPERTY(QString currentFolderName READ currentFolderName NOTIFY contentChanged)
    Q_PROPERTY(QString searchQuery READ searchQuery WRITE setSearchQuery NOTIFY searchQueryChanged)
    Q_PROPERTY(int totalDocuments READ totalDocuments NOTIFY contentChanged)
    Q_PROPERTY(int visibleCount READ visibleCount NOTIFY contentChanged)
    Q_PROPERTY(QString visibleSizeLabel READ visibleSizeLabel NOTIFY contentChanged)
    Q_PROPERTY(QString totalSizeLabel READ totalSizeLabel NOTIFY contentChanged)
    Q_PROPERTY(QString storagePath READ storagePath CONSTANT)
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)

public:
    explicit LibraryViewModel(DatabaseManager& db,
                              const QString& libraryDir,
                              QObject* parent = nullptr);

    [[nodiscard]] QVariantList folders() const noexcept { return m_folders; }
    [[nodiscard]] QVariantList documents() const noexcept { return m_documents; }
    [[nodiscard]] int currentFolderId() const noexcept { return m_currentFolderId; }
    void setCurrentFolderId(int folderId);
    [[nodiscard]] QString currentFolderName() const;
    [[nodiscard]] QString searchQuery() const noexcept { return m_searchQuery; }
    void setSearchQuery(const QString& query);
    [[nodiscard]] int totalDocuments() const noexcept { return static_cast<int>(m_allDocuments.size()); }
    [[nodiscard]] int visibleCount() const noexcept { return static_cast<int>(m_documents.size()); }
    [[nodiscard]] QString visibleSizeLabel() const;
    [[nodiscard]] QString totalSizeLabel() const;
    [[nodiscard]] QString storagePath() const noexcept { return m_pdfsDir; }
    [[nodiscard]] QString lastError() const noexcept { return m_lastError; }

    Q_INVOKABLE void refresh();

    Q_INVOKABLE bool createFolder(const QString& name);
    Q_INVOKABLE bool renameFolder(qint64 folderId, const QString& name);
    Q_INVOKABLE bool deleteFolder(qint64 folderId);

    Q_INVOKABLE QVariantMap importPdfs(const QVariantList& filePaths);
    Q_INVOKABLE bool openDocument(qint64 documentId);
    Q_INVOKABLE bool renameDocument(qint64 documentId, const QString& title);
    Q_INVOKABLE bool moveDocument(qint64 documentId, qint64 folderId);
    Q_INVOKABLE bool removeDocument(qint64 documentId);

signals:
    void contentChanged();
    void currentFolderChanged();
    void searchQueryChanged();
    void lastErrorChanged();

private:
    [[nodiscard]] const LibraryDocument* findDocument(qint64 documentId) const;
    [[nodiscard]] QString documentPath(const LibraryDocument& document) const;
    [[nodiscard]] QString thumbnailPath(const LibraryDocument& document) const;
    bool generateThumbnail(const LibraryDocument& document) const;
    void ensureThumbnails() const;
    [[nodiscard]] bool folderNameExists(const QString& name, qint64 exceptId = -1) const;
    void rebuildDocuments();
    void setLastError(const QString& message);

    DatabaseManager&            m_db;
    QString                     m_pdfsDir;
    QString                     m_thumbnailDir;
    QVariantList                m_folders;
    QVariantList                m_documents;
    std::vector<LibraryDocument> m_allDocuments;
    QHash<qint64, QString>      m_folderNames;
    int                         m_currentFolderId{-1};
    QString                     m_searchQuery;
    QString                     m_lastError;
    qint64                      m_visibleBytes{0};
    qint64                      m_totalBytes{0};
};

} // namespace cadence
