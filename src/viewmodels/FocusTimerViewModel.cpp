#include "viewmodels/FocusTimerViewModel.hpp"

#include <QAudioDevice>
#include <QAudioFormat>
#include <QDate>
#include <QDateTime>
#include <QFileInfo>
#include <QMediaDevices>
#include <QSettings>
#include <algorithm>
#include <cmath>
#include <cstring>
#include <vector>

namespace cadence {

FocusTimerViewModel::FocusTimerViewModel(DatabaseManager& db,
                                         SubjectModel& subjectModel,
                                         QObject* parent)
    : QObject(parent),
      m_db(db),
      m_subjectModel(subjectModel) {
    m_tickTimer.setInterval(250);
    m_tickTimer.setTimerType(Qt::CoarseTimer);
    connect(&m_tickTimer, &QTimer::timeout, this, &FocusTimerViewModel::onTick);

    connect(&m_subjectModel, &QAbstractItemModel::rowsInserted,
            this, &FocusTimerViewModel::syncWithSubjectModel);
    connect(&m_subjectModel, &QAbstractItemModel::rowsRemoved,
            this, &FocusTimerViewModel::syncWithSubjectModel);
    connect(&m_subjectModel, &QAbstractItemModel::dataChanged,
            this, &FocusTimerViewModel::syncWithSubjectModel);
    connect(&m_subjectModel, &QAbstractItemModel::modelReset,
            this, &FocusTimerViewModel::syncWithSubjectModel);

    loadSettings();
    syncWithSubjectModel();
}

void FocusTimerViewModel::syncWithSubjectModel() {
    const int count = m_subjectModel.rowCount();

    if (m_activeSubjectId > 0) {
        for (int i = 0; i < count; ++i) {
            const QModelIndex idx = m_subjectModel.index(i, 0);
            if (m_subjectModel.data(idx, SubjectModel::IdRole).toLongLong() == m_activeSubjectId) {
                const QString latestName  = m_subjectModel.data(idx, SubjectModel::NameRole).toString();
                const QString latestColor = m_subjectModel.data(idx, SubjectModel::ColorHexRole).toString();
                if (m_activeSubjectName != latestName || m_activeSubjectColor != latestColor) {
                    m_activeSubjectName  = latestName;
                    m_activeSubjectColor = latestColor;
                    emit activeSubjectChanged();
                }
                return;
            }
        }
    }

    if (count > 0) {
        const QModelIndex first = m_subjectModel.index(0, 0);
        selectSubject(
            m_subjectModel.data(first, SubjectModel::IdRole).toLongLong(),
            m_subjectModel.data(first, SubjectModel::NameRole).toString(),
            m_subjectModel.data(first, SubjectModel::ColorHexRole).toString()
        );
    } else if (m_activeSubjectId != -1 || m_activeSubjectName != QStringLiteral("Unassigned")) {
        selectSubject(-1, QStringLiteral("Unassigned"), QStringLiteral("#6366F1"));
    }
}

qint64 FocusTimerViewModel::currentElapsedMs() const noexcept {
    if (!m_isRunning) {
        return m_accumulatedMs;
    }
    return m_accumulatedMs + m_segmentClock.elapsed();
}

qint64 FocusTimerViewModel::activeTargetDurationMs() const noexcept {
    if (m_phase == Break) {
        const int breakSecs = (m_customBreakDurationSeconds > 0)
            ? m_customBreakDurationSeconds
            : (m_pomodoroBreakMinutes * 60);
        return static_cast<qint64>(breakSecs) * 1000LL;
    }

    if (m_mode == Pomodoro) {
        return static_cast<qint64>(m_pomodoroFocusMinutes) * 60LL * 1000LL;
    }
    return 0; // Flowtime focus counts up indefinitely
}

int FocusTimerViewModel::elapsedSeconds() const noexcept {
    return static_cast<int>(currentElapsedMs() / 1000LL);
}

int FocusTimerViewModel::remainingSeconds() const noexcept {
    const qint64 targetMs = activeTargetDurationMs();
    if (targetMs <= 0) return 0;

    const qint64 remMs = std::max<qint64>(0, targetMs - currentElapsedMs());
    return static_cast<int>((remMs + 999LL) / 1000LL);
}

QString FocusTimerViewModel::formattedTime() const {
    const int totalSecs = (m_mode == Pomodoro || m_phase == Break)
        ? remainingSeconds()
        : elapsedSeconds();

    const int hours   = totalSecs / 3600;
    const int minutes = (totalSecs % 3600) / 60;
    const int seconds = totalSecs % 60;

    if (hours > 0) {
        return QStringLiteral("%1:%2:%3")
            .arg(hours, 2, 10, QLatin1Char('0'))
            .arg(minutes, 2, 10, QLatin1Char('0'))
            .arg(seconds, 2, 10, QLatin1Char('0'));
    }

    return QStringLiteral("%1:%2")
        .arg(minutes, 2, 10, QLatin1Char('0'))
        .arg(seconds, 2, 10, QLatin1Char('0'));
}

double FocusTimerViewModel::progress() const noexcept {
    const qint64 targetMs = activeTargetDurationMs();
    if (targetMs > 0) {
        const double ratio = static_cast<double>(currentElapsedMs()) / static_cast<double>(targetMs);
        return std::clamp(ratio, 0.0, 1.0);
    }

    // In Flowtime count-up mode, sweep the ring smoothly once per minute
    const qint64 cycleMs = currentElapsedMs() % 60000LL;
    return static_cast<double>(cycleMs) / 60000.0;
}

QString FocusTimerViewModel::audioTrackName() const noexcept {
    if (!m_audioTrackUrl.isValid() || m_audioTrackUrl.isEmpty()) {
        return QStringLiteral("No audio selected");
    }
    const QString localPath = m_audioTrackUrl.isLocalFile()
        ? m_audioTrackUrl.toLocalFile()
        : m_audioTrackUrl.toString();
    return QFileInfo(localPath).fileName();
}

bool FocusTimerViewModel::shouldPlayFocusAudio() const noexcept {
    return m_isRunning
        && m_phase == Focus
        && !m_audioMuted
        && m_audioTrackUrl.isValid()
        && !m_audioTrackUrl.isEmpty();
}

void FocusTimerViewModel::setMode(TimerMode newMode) {
    if (m_mode == newMode) return;
    reset();
    m_mode = newMode;
    emit modeChanged();
    emit timeChanged();
}

void FocusTimerViewModel::setPomodoroFocusMinutes(int minutes) {
    const int clamped = std::clamp(minutes, 1, 180);
    if (m_pomodoroFocusMinutes == clamped) return;
    m_pomodoroFocusMinutes = clamped;
    saveSettings();
    emit configChanged();
    emit timeChanged();
}

void FocusTimerViewModel::setPomodoroBreakMinutes(int minutes) {
    const int clamped = std::clamp(minutes, 1, 60);
    if (m_pomodoroBreakMinutes == clamped) return;
    m_pomodoroBreakMinutes = clamped;
    saveSettings();
    emit configChanged();
    emit timeChanged();
}

void FocusTimerViewModel::setPomodoroLongBreakMinutes(int minutes) {
    const int clamped = std::clamp(minutes, 1, 90);
    if (m_pomodoroLongBreakMinutes == clamped) return;
    m_pomodoroLongBreakMinutes = clamped;
    if (m_phase == Break && m_isLongBreak) {
        m_customBreakDurationSeconds = m_pomodoroLongBreakMinutes * 60;
    }
    saveSettings();
    emit configChanged();
    emit timeChanged();
}

void FocusTimerViewModel::setPomodorosUntilLongBreak(int count) {
    const int clamped = std::clamp(count, 2, 12);
    if (m_pomodorosUntilLongBreak == clamped) return;
    m_pomodorosUntilLongBreak = clamped;
    if (m_completedPomodorosInCycle > m_pomodorosUntilLongBreak) {
        m_completedPomodorosInCycle = m_pomodorosUntilLongBreak;
        emit cycleChanged();
    }
    saveSettings();
    emit configChanged();
}

void FocusTimerViewModel::setFlowtimeBreakDivisor(int divisor) {
    const int clamped = std::clamp(divisor, 2, 10);
    if (m_flowtimeBreakDivisor == clamped) return;
    m_flowtimeBreakDivisor = clamped;
    saveSettings();
    emit configChanged();
}

void FocusTimerViewModel::setBackgroundType(BackgroundType type) {
    if (m_backgroundType == type) return;
    m_backgroundType = type;
    saveSettings();
    emit mediaSettingsChanged();
}

void FocusTimerViewModel::setBackgroundColor(const QString& hexColor) {
    if (m_backgroundColor == hexColor) return;
    m_backgroundColor = hexColor;
    saveSettings();
    emit mediaSettingsChanged();
}

void FocusTimerViewModel::setBackgroundMediaUrl(const QUrl& url) {
    if (m_backgroundMediaUrl == url) return;
    m_backgroundMediaUrl = url;
    saveSettings();
    emit mediaSettingsChanged();
}

void FocusTimerViewModel::setAudioTrackUrl(const QUrl& url) {
    if (m_audioTrackUrl == url) return;
    m_audioTrackUrl = url;
    saveSettings();
    emit mediaSettingsChanged();
    emit audioPlaybackStateChanged();
}

void FocusTimerViewModel::setAudioVolume(double volume) {
    const double clamped = std::clamp(volume, 0.0, 1.0);
    if (std::abs(m_audioVolume - clamped) < 0.001) return;
    m_audioVolume = clamped;
    saveSettings();
    emit mediaSettingsChanged();
}

void FocusTimerViewModel::setAudioMuted(bool muted) {
    if (m_audioMuted == muted) return;
    m_audioMuted = muted;
    saveSettings();
    emit mediaSettingsChanged();
    emit audioPlaybackStateChanged();
}

void FocusTimerViewModel::setChimeEnabled(bool enabled) {
    if (m_chimeEnabled == enabled) return;
    m_chimeEnabled = enabled;
    saveSettings();
    emit mediaSettingsChanged();
}

void FocusTimerViewModel::start() {
    if (m_isRunning) return;

    if (m_suggestedBreakSeconds > 0) {
        dismissFlowtimeBreak();
    }

    if (m_accumulatedMs == 0) {
        m_sessionStartedEpoch = QDateTime::currentSecsSinceEpoch();
    }

    m_segmentClock.start();
    m_isRunning = true;
    m_tickTimer.start();

    emit runningChanged();
    emit audioPlaybackStateChanged();
}

void FocusTimerViewModel::pause() {
    if (!m_isRunning) return;

    m_accumulatedMs += m_segmentClock.elapsed();
    m_isRunning = false;
    m_tickTimer.stop();

    emit runningChanged();
    emit timeChanged();
    emit audioPlaybackStateChanged();
}

void FocusTimerViewModel::toggleStartPause() {
    if (m_isRunning) {
        pause();
    } else {
        start();
    }
}

void FocusTimerViewModel::reset() {
    m_tickTimer.stop();
    m_isRunning = false;
    m_accumulatedMs = 0;
    m_sessionStartedEpoch = 0;
    m_customBreakDurationSeconds = 0;

    if (m_isLongBreak) {
        m_isLongBreak = false;
        m_completedPomodorosInCycle = 0;
        emit cycleChanged();
    }

    if (m_phase != Focus) {
        m_phase = Focus;
        emit phaseChanged();
    }

    emit runningChanged();
    emit timeChanged();
    emit audioPlaybackStateChanged();
}

void FocusTimerViewModel::resetPomodoroCycle() {
    if (m_completedPomodorosInCycle == 0 && !m_isLongBreak) return;
    m_completedPomodorosInCycle = 0;
    m_isLongBreak = false;
    if (m_phase == Break && m_mode == Pomodoro) {
        m_customBreakDurationSeconds = 0;
    }
    emit cycleChanged();
    emit timeChanged();
}

void FocusTimerViewModel::completeAndLogSession() {
    if (m_phase != Focus) {
        skipBreak();
        return;
    }

    const int studiedSecs = elapsedSeconds();
    m_tickTimer.stop();
    m_isRunning = false;
    m_accumulatedMs = 0;

    if (studiedSecs > 0) {
        logCompletedFocusSeconds(studiedSecs);
    }

    if (m_mode == Flowtime) {
        if (studiedSecs > 0) {
            playCompletionChime(true);
        }
        if (studiedSecs >= 10) {
            m_suggestedBreakSeconds = std::max(60, studiedSecs / m_flowtimeBreakDivisor);
            emit breakOfferChanged();
        }
        emit runningChanged();
        emit timeChanged();
        emit audioPlaybackStateChanged();
    } else {
        startPomodoroBreak();
    }
}

void FocusTimerViewModel::acceptFlowtimeBreak() {
    if (m_suggestedBreakSeconds <= 0) return;
    m_customBreakDurationSeconds = m_suggestedBreakSeconds;
    m_suggestedBreakSeconds = 0;
    emit breakOfferChanged();

    transitionToPhase(Break);
    start();
}

void FocusTimerViewModel::dismissFlowtimeBreak() {
    if (m_suggestedBreakSeconds == 0) return;
    m_suggestedBreakSeconds = 0;
    emit breakOfferChanged();
}

void FocusTimerViewModel::skipBreak() {
    m_customBreakDurationSeconds = 0;
    if (m_isLongBreak) {
        m_isLongBreak = false;
        m_completedPomodorosInCycle = 0;
        emit cycleChanged();
    }
    transitionToPhase(Focus);
}

void FocusTimerViewModel::selectSubject(qint64 subjectId, const QString& name, const QString& colorHex) {
    const qint64 normalizedId     = subjectId > 0 ? subjectId : -1;
    const QString normalizedName  = normalizedId > 0 ? name : QStringLiteral("Unassigned");
    const QString normalizedColor = normalizedId > 0 ? colorHex : QStringLiteral("#6366F1");

    if (m_activeSubjectId == normalizedId
        && m_activeSubjectName == normalizedName
        && m_activeSubjectColor == normalizedColor) {
        return;
    }

    m_activeSubjectId    = normalizedId;
    m_activeSubjectName  = normalizedName;
    m_activeSubjectColor = normalizedColor;
    saveSettings();
    emit activeSubjectChanged();
}

void FocusTimerViewModel::clearBackgroundMedia() {
    m_backgroundMediaUrl.clear();
    m_backgroundType = SolidColor;
    saveSettings();
    emit mediaSettingsChanged();
}

void FocusTimerViewModel::clearAudioTrack() {
    m_audioTrackUrl.clear();
    saveSettings();
    emit mediaSettingsChanged();
    emit audioPlaybackStateChanged();
}

void FocusTimerViewModel::previewChime() {
    playCompletionChime(true);
}

void FocusTimerViewModel::onTick() {
    if (!m_isRunning) return;

    emit timeChanged();

    const qint64 targetMs = activeTargetDurationMs();
    if (targetMs > 0 && currentElapsedMs() >= targetMs) {
        m_tickTimer.stop();
        m_isRunning = false;
        m_accumulatedMs = 0;

        if (m_phase == Focus) {
            const int loggedSecs = static_cast<int>(targetMs / 1000LL);
            logCompletedFocusSeconds(loggedSecs);
            startPomodoroBreak();
            start(); // Auto-start break countdown
        } else {
            m_customBreakDurationSeconds = 0;
            if (m_isLongBreak) {
                m_isLongBreak = false;
                m_completedPomodorosInCycle = 0;
                emit cycleChanged();
            }
            playCompletionChime(false);
            emit breakFinished();
            transitionToPhase(Focus);
        }
    }
}

void FocusTimerViewModel::startPomodoroBreak() {
    ++m_completedPomodorosInCycle;
    if (m_completedPomodorosInCycle >= m_pomodorosUntilLongBreak) {
        m_isLongBreak = true;
        m_customBreakDurationSeconds = m_pomodoroLongBreakMinutes * 60;
    } else {
        m_isLongBreak = false;
        m_customBreakDurationSeconds = 0;
    }
    emit cycleChanged();
    playCompletionChime(true);
    transitionToPhase(Break);
}

void FocusTimerViewModel::logCompletedFocusSeconds(int durationSeconds) {
    if (durationSeconds <= 0) return;

    const int minsLogged = std::max(1, durationSeconds / 60);
    if (m_activeSubjectId <= 0) {
        emit sessionDiscardedUnassigned(minsLogged);
        return;
    }

    const std::int64_t endEpoch = QDateTime::currentSecsSinceEpoch();
    const std::int64_t startEpoch = (m_sessionStartedEpoch > 0)
        ? m_sessionStartedEpoch
        : (endEpoch - durationSeconds);

    StudySession session;
    session.subjectId       = m_activeSubjectId;
    session.mode            = (m_mode == Pomodoro) ? SessionMode::Pomodoro : SessionMode::Flowtime;
    session.startedAt       = startEpoch;
    session.endedAt         = endEpoch;
    session.durationSeconds = durationSeconds;
    session.studyDate       = QDate::currentDate().toString(Qt::ISODate);

    if (m_db.recordStudySession(session).has_value()) {
        m_subjectModel.appendStudiedSeconds(m_activeSubjectId, durationSeconds);
        emit focusSessionLogged(m_activeSubjectName, minsLogged);
    } else {
        qWarning() << "[FocusTimer] Failed to persist study session to SQLite.";
    }
}

void FocusTimerViewModel::transitionToPhase(TimerPhase nextPhase) {
    m_accumulatedMs = 0;
    m_sessionStartedEpoch = 0;
    if (m_phase != nextPhase) {
        m_phase = nextPhase;
        emit phaseChanged();
    }
    emit runningChanged();
    emit timeChanged();
    emit audioPlaybackStateChanged();
}

void FocusTimerViewModel::playCompletionChime(bool isBreakStarting) {
    if (!m_chimeEnabled) return;

    const QAudioDevice device = QMediaDevices::defaultAudioOutput();
    if (device.isNull()) return;

    QAudioFormat format;
    format.setSampleRate(44100);
    format.setChannelCount(1);
    format.setSampleFormat(QAudioFormat::Int16);
    if (!device.isFormatSupported(format)) {
        format = device.preferredFormat();
    }

    const int sampleRate     = format.sampleRate() > 0 ? format.sampleRate() : 44100;
    const int channels       = std::max(1, format.channelCount());
    const auto sampleFmt     = format.sampleFormat();
    if (sampleFmt != QAudioFormat::Int16 && sampleFmt != QAudioFormat::Float) {
        return;
    }

    struct Tone {
        double freqHz;
        double startSec;
        double durationSec;
        double gain;
    };

    // Ascending C5 -> E5 when focus completes; descending E5 -> C5 when break ends
    const std::vector<Tone> notes = isBreakStarting
        ? std::vector<Tone>{ {523.25, 0.00, 0.45, 0.40}, {659.25, 0.16, 0.55, 0.35} }
        : std::vector<Tone>{ {659.25, 0.00, 0.30, 0.35}, {523.25, 0.18, 0.45, 0.32} };

    const double totalSec       = 0.75;
    const int totalFrames       = static_cast<int>(sampleRate * totalSec);
    const int bytesPerSample    = (sampleFmt == QAudioFormat::Float)
        ? static_cast<int>(sizeof(float))
        : static_cast<int>(sizeof(std::int16_t));

    QByteArray pcm(static_cast<qsizetype>(totalFrames * channels * bytesPerSample), '\0');
    constexpr double kTwoPi = 6.28318530717958647692;

    for (int frame = 0; frame < totalFrames; ++frame) {
        const double t = static_cast<double>(frame) / static_cast<double>(sampleRate);
        double sample = 0.0;

        for (const Tone& n : notes) {
            const double localT = t - n.startSec;
            if (localT < 0.0 || localT > n.durationSec) continue;

            // 12 ms attack + smooth exponential decay avoids speaker clicks
            const double attack = std::min(1.0, localT / 0.012);
            const double decay  = std::exp(-5.0 * localT / n.durationSec);
            sample += n.gain * attack * decay * std::sin(kTwoPi * n.freqHz * localT);
        }

        sample = std::clamp(sample, -0.95, 0.95);
        const qsizetype frameOffset = static_cast<qsizetype>(frame * channels * bytesPerSample);

        if (sampleFmt == QAudioFormat::Float) {
            const float fVal = static_cast<float>(sample);
            for (int ch = 0; ch < channels; ++ch) {
                std::memcpy(pcm.data() + frameOffset + ch * bytesPerSample, &fVal, sizeof(float));
            }
        } else {
            const std::int16_t iVal = static_cast<std::int16_t>(sample * 32767.0);
            for (int ch = 0; ch < channels; ++ch) {
                std::memcpy(pcm.data() + frameOffset + ch * bytesPerSample, &iVal, sizeof(std::int16_t));
            }
        }
    }

    if (m_chimeSink) {
        m_chimeSink->stop();
        m_chimeSink.reset();
    }
    m_chimeBuffer.close();
    m_chimeBuffer.setData(pcm);
    m_chimeBuffer.open(QIODevice::ReadOnly);

    m_chimeSink = std::make_unique<QAudioSink>(device, format);
    m_chimeSink->setVolume(0.6);
    m_chimeSink->start(&m_chimeBuffer);
}

void FocusTimerViewModel::loadSettings() {
    QSettings settings;
    m_pomodoroFocusMinutes     = settings.value(QStringLiteral("timer/focusMinutes"), 25).toInt();
    m_pomodoroBreakMinutes     = settings.value(QStringLiteral("timer/breakMinutes"), 5).toInt();
    m_pomodoroLongBreakMinutes = settings.value(QStringLiteral("timer/longBreakMinutes"), 15).toInt();
    m_pomodorosUntilLongBreak  = settings.value(QStringLiteral("timer/pomodorosUntilLongBreak"), 4).toInt();
    m_flowtimeBreakDivisor     = settings.value(QStringLiteral("timer/flowtimeDivisor"), 5).toInt();

    m_backgroundType     = static_cast<BackgroundType>(settings.value(QStringLiteral("media/bgType"), 0).toInt());
    m_backgroundColor    = settings.value(QStringLiteral("media/bgColor"), QStringLiteral("#0F1117")).toString();
    m_backgroundMediaUrl = settings.value(QStringLiteral("media/bgUrl")).toUrl();
    m_audioTrackUrl      = settings.value(QStringLiteral("media/audioUrl")).toUrl();
    m_audioVolume        = settings.value(QStringLiteral("media/audioVolume"), 0.65).toDouble();
    m_audioMuted         = settings.value(QStringLiteral("media/audioMuted"), false).toBool();
    m_chimeEnabled       = settings.value(QStringLiteral("timer/chimeEnabled"), true).toBool();

    const qint64 savedSubjectId = settings.value(QStringLiteral("timer/subjectId"), -1).toLongLong();
    if (savedSubjectId > 0) {
        m_activeSubjectId = savedSubjectId;
    }
}

void FocusTimerViewModel::saveSettings() const {
    QSettings settings;
    settings.setValue(QStringLiteral("timer/focusMinutes"), m_pomodoroFocusMinutes);
    settings.setValue(QStringLiteral("timer/breakMinutes"), m_pomodoroBreakMinutes);
    settings.setValue(QStringLiteral("timer/longBreakMinutes"), m_pomodoroLongBreakMinutes);
    settings.setValue(QStringLiteral("timer/pomodorosUntilLongBreak"), m_pomodorosUntilLongBreak);
    settings.setValue(QStringLiteral("timer/flowtimeDivisor"), m_flowtimeBreakDivisor);
    settings.setValue(QStringLiteral("timer/subjectId"), static_cast<qlonglong>(m_activeSubjectId));
    settings.setValue(QStringLiteral("timer/chimeEnabled"), m_chimeEnabled);

    settings.setValue(QStringLiteral("media/bgType"), static_cast<int>(m_backgroundType));
    settings.setValue(QStringLiteral("media/bgColor"), m_backgroundColor);
    settings.setValue(QStringLiteral("media/bgUrl"), m_backgroundMediaUrl);
    settings.setValue(QStringLiteral("media/audioUrl"), m_audioTrackUrl);
    settings.setValue(QStringLiteral("media/audioVolume"), m_audioVolume);
    settings.setValue(QStringLiteral("media/audioMuted"), m_audioMuted);
}

} // namespace cadence