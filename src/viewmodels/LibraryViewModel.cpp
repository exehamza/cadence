#include "viewmodels/LibraryViewModel.hpp"

#include <QDateTime>
#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QLocale>
#include <QPainter>
#include <QPdfDocument>
#include <QUrl>
#include <QUuid>
#include <algorithm>

namespace cadence {

namespace {

constexpr int kAllBooksFolderId = -1;
constexpr int kUnfiledFolderId  = 0;
constexpr qint64 kMaxPdfBytes   = 2LL * 1024 * 1024 * 1024; // 2 GiB
constexpr int kThumbnailWidth   = 360;
constexpr int kThumbnailMinH    = 80;
constexpr int kThumbnailMaxH    = 720;

QString formatBytes(qint64 bytes) {
    if (bytes < 1024) {
        return QStringLiteral("%1 B").arg(bytes);
    }
    const double kb = static_cast<double>(bytes) / 1024.0;
    if (kb < 1024.0) {
        return QStringLiteral("%1 KB").arg(QString::number(kb, 'f', kb < 10.0 ? 1 : 0));
    }
    const double mb = kb / 1024.0;
    if (mb < 1024.0) {
        return QStringLiteral("%1 MB").arg(QString::number(mb, 'f', mb < 10.0 ? 1 : 0));
    }
    return QStringLiteral("%1 GB").arg(QString::number(mb / 1024.0, 'f', 2));
}

bool looksLikePdf(const QString& path) {
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) return false;
    const QByteArray header = file.read(1024);
    return header.contains("%PDF-");
}

bool isReservedFolderName(const QString& name) {
    return name.compare(QStringLiteral("All Books"), Qt::CaseInsensitive) == 0
        || name.compare(QStringLiteral("Unfiled"), Qt::CaseInsensitive) == 0;
}

} // namespace

LibraryViewModel::LibraryViewModel(DatabaseManager& db,
                                   const QString& libraryDir,
                                   QObject* parent)
    : QObject(parent),
      m_db(db),
      m_pdfsDir(QDir(libraryDir).filePath(QStringLiteral("pdfs"))),
      m_thumbnailDir(QDir(libraryDir).filePath(QStringLiteral("thumbnails"))) {
    refresh();
}

void LibraryViewModel::setLastError(const QString& message) {
    if (m_lastError == message) return;
    m_lastError = message;
    emit lastErrorChanged();
}

void LibraryViewModel::setCurrentFolderId(int folderId) {
    if (folderId < 0) folderId = kAllBooksFolderId;
    if (m_currentFolderId == folderId) return;

    m_currentFolderId = folderId;
    emit currentFolderChanged();
    rebuildDocuments();
}

void LibraryViewModel::setSearchQuery(const QString& query) {
    if (m_searchQuery == query) return;
    m_searchQuery = query;
    emit searchQueryChanged();
    rebuildDocuments();
}

QString LibraryViewModel::currentFolderName() const {
    for (const QVariant& entry : m_folders) {
        const QVariantMap folder = entry.toMap();
        if (folder.value(QStringLiteral("id")).toInt() == m_currentFolderId) {
            return folder.value(QStringLiteral("name")).toString();
        }
    }
    return QStringLiteral("All Books");
}

QString LibraryViewModel::visibleSizeLabel() const {
    return formatBytes(m_visibleBytes);
}

QString LibraryViewModel::totalSizeLabel() const {
    return formatBytes(m_totalBytes);
}

void LibraryViewModel::refresh() {
    m_allDocuments = m_db.fetchLibraryDocuments();
    ensureThumbnails();
    const std::vector<LibraryFolder> dbFolders = m_db.fetchLibraryFolders();

    m_folderNames.clear();
    m_totalBytes = 0;
    int unfiledCount = 0;

    for (const LibraryDocument& doc : m_allDocuments) {
        m_totalBytes += doc.fileSize;
        if (!doc.folderId.has_value()) {
            ++unfiledCount;
        }
    }

    QVariantList folderList;

    QVariantMap allBooks;
    allBooks.insert(QStringLiteral("id"), kAllBooksFolderId);
    allBooks.insert(QStringLiteral("name"), QStringLiteral("All Books"));
    allBooks.insert(QStringLiteral("documentCount"), static_cast<int>(m_allDocuments.size()));
    allBooks.insert(QStringLiteral("system"), true);
    folderList.push_back(allBooks);

    QVariantMap unfiled;
    unfiled.insert(QStringLiteral("id"), kUnfiledFolderId);
    unfiled.insert(QStringLiteral("name"), QStringLiteral("Unfiled"));
    unfiled.insert(QStringLiteral("documentCount"), unfiledCount);
    unfiled.insert(QStringLiteral("system"), true);
    folderList.push_back(unfiled);

    for (const LibraryFolder& folder : dbFolders) {
        m_folderNames.insert(folder.id, folder.name);

        QVariantMap entry;
        entry.insert(QStringLiteral("id"), static_cast<int>(folder.id));
        entry.insert(QStringLiteral("name"), folder.name);
        entry.insert(QStringLiteral("documentCount"), folder.documentCount);
        entry.insert(QStringLiteral("system"), false);
        folderList.push_back(entry);
    }

    m_folders = folderList;

    if (m_currentFolderId > 0 && !m_folderNames.contains(m_currentFolderId)) {
        m_currentFolderId = kAllBooksFolderId;
        emit currentFolderChanged();
    }

    rebuildDocuments();
}

void LibraryViewModel::rebuildDocuments() {
    m_documents.clear();
    m_visibleBytes = 0;

    const QString query = m_searchQuery.trimmed();
    const QLocale locale;

    for (const LibraryDocument& doc : m_allDocuments) {
        const qint64 folderKey = doc.folderId.value_or(0);

        if (m_currentFolderId > kUnfiledFolderId && folderKey != m_currentFolderId) {
            continue;
        }
        if (m_currentFolderId == kUnfiledFolderId && doc.folderId.has_value()) {
            continue;
        }

        const QString folderName = doc.folderId.has_value()
            ? m_folderNames.value(*doc.folderId, QStringLiteral("Unfiled"))
            : QStringLiteral("Unfiled");

        if (!query.isEmpty()) {
            const bool matches = doc.title.contains(query, Qt::CaseInsensitive)
                || doc.originalName.contains(query, Qt::CaseInsensitive)
                || folderName.contains(query, Qt::CaseInsensitive);
            if (!matches) continue;
        }

        QVariantMap entry;
        entry.insert(QStringLiteral("id"), static_cast<qlonglong>(doc.id));
        entry.insert(QStringLiteral("folderId"), static_cast<int>(folderKey));
        entry.insert(QStringLiteral("folderName"), folderName);
        entry.insert(QStringLiteral("title"), doc.title);
        entry.insert(QStringLiteral("originalName"), doc.originalName);
        entry.insert(QStringLiteral("fileSize"), static_cast<qlonglong>(doc.fileSize));
        entry.insert(QStringLiteral("fileSizeLabel"), formatBytes(doc.fileSize));
        entry.insert(QStringLiteral("addedAt"), static_cast<qlonglong>(doc.addedAt));
        entry.insert(QStringLiteral("addedLabel"),
                     locale.toString(QDateTime::fromSecsSinceEpoch(doc.addedAt).date(),
                                     QLocale::ShortFormat));

        const QString thumbPath = thumbnailPath(doc);
        const bool hasThumbnail = QFileInfo::exists(thumbPath);
        entry.insert(QStringLiteral("hasThumbnail"), hasThumbnail);
        entry.insert(QStringLiteral("thumbnailUrl"),
                     hasThumbnail
                         ? QVariant::fromValue(QUrl::fromLocalFile(QFileInfo(thumbPath).absoluteFilePath()))
                         : QVariant::fromValue(QUrl()));
        m_documents.push_back(entry);
        m_visibleBytes += doc.fileSize;
    }

    emit contentChanged();
}

const LibraryDocument* LibraryViewModel::findDocument(qint64 documentId) const {
    const auto it = std::find_if(m_allDocuments.begin(), m_allDocuments.end(),
                                 [documentId](const LibraryDocument& doc) {
                                     return doc.id == documentId;
                                 });
    return it == m_allDocuments.end() ? nullptr : &(*it);
}

QString LibraryViewModel::documentPath(const LibraryDocument& document) const {
    return QDir(m_pdfsDir).filePath(document.storedName);
}

QString LibraryViewModel::thumbnailPath(const LibraryDocument& document) const {
    const QString baseName = QFileInfo(document.storedName).completeBaseName();
    return QDir(m_thumbnailDir).filePath(baseName + QStringLiteral(".png"));
}

bool LibraryViewModel::generateThumbnail(const LibraryDocument& document) const {
    const QString pdfPath = documentPath(document);
    if (!QFileInfo::exists(pdfPath)) return false;
    if (!QDir().mkpath(m_thumbnailDir)) return false;

    QPdfDocument pdf;
    pdf.load(pdfPath);
    if (pdf.status() != QPdfDocument::Status::Ready || pdf.pageCount() <= 0) {
        return false;
    }

    const QSizeF pageSize = pdf.pagePointSize(0);
    if (pageSize.width() <= 0.0 || pageSize.height() <= 0.0) return false;

    const int targetHeight = qBound(kThumbnailMinH,
                                    qRound(kThumbnailWidth * pageSize.height() / pageSize.width()),
                                    kThumbnailMaxH);
    const QImage pageImage = pdf.render(0, QSize(kThumbnailWidth, targetHeight));
    if (pageImage.isNull()) return false;

    // PDF pages may render with a transparent background; composite onto paper white.
    QImage thumbnail(pageImage.size(), QImage::Format_RGB32);
    thumbnail.fill(Qt::white);
    QPainter painter(&thumbnail);
    painter.setRenderHint(QPainter::SmoothPixmapTransform, true);
    painter.drawImage(0, 0, pageImage);
    painter.end();

    const QString outputPath = thumbnailPath(document);
    if (!thumbnail.save(outputPath, "PNG")) {
        QFile::remove(outputPath);
        return false;
    }
    return true;
}

void LibraryViewModel::ensureThumbnails() const {
    for (const LibraryDocument& doc : m_allDocuments) {
        const QString thumbPath = thumbnailPath(doc);
        if (QFileInfo::exists(thumbPath)) continue;
        if (!QFileInfo::exists(documentPath(doc))) continue;
        generateThumbnail(doc);
    }
}

bool LibraryViewModel::folderNameExists(const QString& name, qint64 exceptId) const {
    for (const QVariant& entry : m_folders) {
        const QVariantMap folder = entry.toMap();
        if (folder.value(QStringLiteral("system")).toBool()) continue;
        if (folder.value(QStringLiteral("id")).toLongLong() == exceptId) continue;
        if (folder.value(QStringLiteral("name")).toString().compare(name, Qt::CaseInsensitive) == 0) {
            return true;
        }
    }
    return false;
}

bool LibraryViewModel::createFolder(const QString& name) {
    const QString trimmed = name.trimmed();
    if (trimmed.isEmpty()) {
        setLastError(QStringLiteral("Enter a folder name."));
        return false;
    }
    if (isReservedFolderName(trimmed)) {
        setLastError(QStringLiteral("“%1” is a built-in library view. Choose another name.").arg(trimmed));
        return false;
    }
    if (folderNameExists(trimmed)) {
        setLastError(QStringLiteral("A folder named “%1” already exists.").arg(trimmed));
        return false;
    }

    if (!m_db.createLibraryFolder(trimmed).has_value()) {
        setLastError(QStringLiteral("Could not create folder “%1”. It may already exist.").arg(trimmed));
        return false;
    }

    refresh();
    setLastError(QString());
    return true;
}

bool LibraryViewModel::renameFolder(qint64 folderId, const QString& name) {
    const QString trimmed = name.trimmed();
    if (folderId <= 0 || !m_folderNames.contains(folderId)) {
        setLastError(QStringLiteral("That folder is no longer available."));
        return false;
    }
    if (trimmed.isEmpty()) {
        setLastError(QStringLiteral("Enter a folder name."));
        return false;
    }
    if (isReservedFolderName(trimmed)) {
        setLastError(QStringLiteral("“%1” is a built-in library view. Choose another name.").arg(trimmed));
        return false;
    }
    if (folderNameExists(trimmed, folderId)) {
        setLastError(QStringLiteral("A folder named “%1” already exists.").arg(trimmed));
        return false;
    }

    if (!m_db.renameLibraryFolder(folderId, trimmed)) {
        setLastError(QStringLiteral("Could not rename the folder. That name may already be in use."));
        return false;
    }

    refresh();
    setLastError(QString());
    return true;
}

bool LibraryViewModel::deleteFolder(qint64 folderId) {
    if (folderId <= 0 || !m_folderNames.contains(folderId)) {
        setLastError(QStringLiteral("That folder is no longer available."));
        return false;
    }

    if (!m_db.deleteLibraryFolder(folderId)) {
        setLastError(QStringLiteral("Could not delete the folder."));
        return false;
    }

    refresh();
    setLastError(QString());
    return true;
}

QVariantMap LibraryViewModel::importPdfs(const QVariantList& filePaths) {
    QVariantMap result;
    int added = 0;
    int skipped = 0;

    if (!QDir().mkpath(m_pdfsDir)) {
        setLastError(QStringLiteral("Could not prepare the library storage folder: %1").arg(m_pdfsDir));
        result.insert(QStringLiteral("added"), 0);
        result.insert(QStringLiteral("skipped"), static_cast<int>(filePaths.size()));
        return result;
    }

    std::optional<std::int64_t> targetFolder;
    if (m_currentFolderId > kUnfiledFolderId && m_folderNames.contains(m_currentFolderId)) {
        targetFolder = static_cast<std::int64_t>(m_currentFolderId);
    }

    for (const QVariant& entry : filePaths) {
        QString localPath = entry.toString().trimmed();
        if (localPath.startsWith(QStringLiteral("file:"), Qt::CaseInsensitive)) {
            localPath = QUrl(localPath).toLocalFile();
        }

        const QFileInfo sourceInfo(localPath);
        if (!sourceInfo.exists() || !sourceInfo.isFile()
            || sourceInfo.suffix().compare(QStringLiteral("pdf"), Qt::CaseInsensitive) != 0
            || sourceInfo.size() <= 0
            || sourceInfo.size() > kMaxPdfBytes
            || !looksLikePdf(sourceInfo.absoluteFilePath())) {
            ++skipped;
            continue;
        }

        const QString storedName = QUuid::createUuid().toString(QUuid::WithoutBraces)
            + QStringLiteral(".pdf");
        const QString destination = QDir(m_pdfsDir).filePath(storedName);

        if (!QFile::copy(sourceInfo.absoluteFilePath(), destination)) {
            ++skipped;
            continue;
        }

        QString title = sourceInfo.completeBaseName().trimmed();
        if (title.isEmpty()) title = sourceInfo.fileName();

        const qint64 fileSize = QFileInfo(destination).size();
        const std::optional<LibraryDocument> created =
            m_db.createLibraryDocument(targetFolder, title, sourceInfo.fileName(),
                                       storedName, fileSize);
        if (!created.has_value()) {
            QFile::remove(destination);
            ++skipped;
            continue;
        }

        // Rendering is best-effort: an unreadable or password-protected PDF still
        // belongs in the library and falls back to a generic PDF icon in the UI.
        generateThumbnail(*created);
        ++added;
    }

    if (added > 0) {
        refresh();
    }

    if (added == 0 && skipped > 0) {
        setLastError(QStringLiteral("No PDFs were added. Choose valid PDF files under 2 GB each."));
    } else {
        setLastError(QString());
    }

    result.insert(QStringLiteral("added"), added);
    result.insert(QStringLiteral("skipped"), skipped);
    return result;
}

bool LibraryViewModel::openDocument(qint64 documentId) {
    const LibraryDocument* doc = findDocument(documentId);
    if (!doc) {
        setLastError(QStringLiteral("That PDF is no longer in your library."));
        return false;
    }

    const QFileInfo fileInfo(documentPath(*doc));
    if (!fileInfo.exists() || !fileInfo.isFile()) {
        setLastError(QStringLiteral("The stored PDF file is missing. Import “%1” again to restore it.")
                         .arg(doc->title));
        return false;
    }

    if (!QDesktopServices::openUrl(QUrl::fromLocalFile(fileInfo.absoluteFilePath()))) {
        setLastError(QStringLiteral("Could not open the PDF in your default viewer."));
        return false;
    }

    setLastError(QString());
    return true;
}

bool LibraryViewModel::renameDocument(qint64 documentId, const QString& title) {
    const QString trimmed = title.trimmed();
    if (!findDocument(documentId)) {
        setLastError(QStringLiteral("That PDF is no longer in your library."));
        return false;
    }
    if (trimmed.isEmpty()) {
        setLastError(QStringLiteral("Enter a title for the PDF."));
        return false;
    }

    if (!m_db.renameLibraryDocument(documentId, trimmed)) {
        setLastError(QStringLiteral("Could not rename the PDF."));
        return false;
    }

    refresh();
    setLastError(QString());
    return true;
}

bool LibraryViewModel::moveDocument(qint64 documentId, qint64 folderId) {
    if (!findDocument(documentId)) {
        setLastError(QStringLiteral("That PDF is no longer in your library."));
        return false;
    }

    std::optional<std::int64_t> targetFolder;
    if (folderId > 0) {
        if (!m_folderNames.contains(folderId)) {
            setLastError(QStringLiteral("The destination folder is no longer available."));
            return false;
        }
        targetFolder = static_cast<std::int64_t>(folderId);
    } else if (folderId < 0) {
        setLastError(QStringLiteral("Choose a folder or Unfiled."));
        return false;
    }

    if (!m_db.moveLibraryDocument(documentId, targetFolder)) {
        setLastError(QStringLiteral("Could not move the PDF."));
        return false;
    }

    refresh();
    setLastError(QString());
    return true;
}

bool LibraryViewModel::removeDocument(qint64 documentId) {
    const LibraryDocument* doc = findDocument(documentId);
    if (!doc) {
        setLastError(QStringLiteral("That PDF is no longer in your library."));
        return false;
    }

    const QString path = documentPath(*doc);
    const QString thumbPath = thumbnailPath(*doc);
    if (!m_db.deleteLibraryDocument(documentId)) {
        setLastError(QStringLiteral("Could not remove the PDF."));
        return false;
    }

    // Only Cadence's managed copy and cached preview are removed; the original
    // source file outside the library is untouched.
    QFile::remove(path);
    QFile::remove(thumbPath);
    refresh();
    setLastError(QString());
    return true;
}

} // namespace cadence
