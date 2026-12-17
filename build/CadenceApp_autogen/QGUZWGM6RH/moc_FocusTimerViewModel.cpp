/****************************************************************************
** Meta object code from reading C++ file 'FocusTimerViewModel.hpp'
**
** Created by: The Qt Meta Object Compiler version 69 (Qt 6.11.3)
**
** WARNING! All changes made in this file will be lost!
*****************************************************************************/

#include "../../../src/viewmodels/FocusTimerViewModel.hpp"
#include <QtCore/qmetatype.h>

#include <QtCore/qtmochelpers.h>

#include <memory>


#include <QtCore/qxptype_traits.h>
#if !defined(Q_MOC_OUTPUT_REVISION)
#error "The header file 'FocusTimerViewModel.hpp' doesn't include <QObject>."
#elif Q_MOC_OUTPUT_REVISION != 69
#error "This file was generated using the moc from 6.11.3. It"
#error "cannot be used with the include files from this version of Qt."
#error "(The moc has changed too much.)"
#endif

#ifndef Q_CONSTINIT
#define Q_CONSTINIT
#endif

QT_WARNING_PUSH
QT_WARNING_DISABLE_DEPRECATED
QT_WARNING_DISABLE_GCC("-Wuseless-cast")
namespace {
struct qt_meta_tag_ZN7cadence19FocusTimerViewModelE_t {};
} // unnamed namespace

template <> constexpr inline auto cadence::FocusTimerViewModel::qt_create_metaobjectdata<qt_meta_tag_ZN7cadence19FocusTimerViewModelE_t>()
{
    namespace QMC = QtMocConstants;
    QtMocHelpers::StringRefStorage qt_stringData {
        "cadence::FocusTimerViewModel",
        "modeChanged",
        "",
        "phaseChanged",
        "runningChanged",
        "timeChanged",
        "configChanged",
        "cycleChanged",
        "breakOfferChanged",
        "activeSubjectChanged",
        "mediaSettingsChanged",
        "audioPlaybackStateChanged",
        "focusSessionLogged",
        "subjectName",
        "minutesLogged",
        "sessionDiscardedUnassigned",
        "breakFinished",
        "onTick",
        "syncWithSubjectModel",
        "start",
        "pause",
        "toggleStartPause",
        "reset",
        "resetPomodoroCycle",
        "completeAndLogSession",
        "acceptFlowtimeBreak",
        "dismissFlowtimeBreak",
        "skipBreak",
        "selectSubject",
        "subjectId",
        "name",
        "colorHex",
        "clearBackgroundMedia",
        "clearAudioTrack",
        "previewChime",
        "mode",
        "TimerMode",
        "phase",
        "TimerPhase",
        "isRunning",
        "isPaused",
        "elapsedSeconds",
        "remainingSeconds",
        "formattedTime",
        "progress",
        "pomodoroFocusMinutes",
        "pomodoroBreakMinutes",
        "pomodoroLongBreakMinutes",
        "pomodorosUntilLongBreak",
        "flowtimeBreakDivisor",
        "completedPomodorosInCycle",
        "isLongBreak",
        "hasPendingBreakOffer",
        "suggestedBreakMinutes",
        "activeSubjectId",
        "activeSubjectName",
        "activeSubjectColor",
        "backgroundType",
        "BackgroundType",
        "backgroundColor",
        "backgroundMediaUrl",
        "QUrl",
        "audioTrackUrl",
        "audioTrackName",
        "audioVolume",
        "audioMuted",
        "chimeEnabled",
        "shouldPlayFocusAudio",
        "Pomodoro",
        "Flowtime",
        "Focus",
        "Break",
        "SolidColor",
        "Image",
        "Video"
    };

    QtMocHelpers::UintData qt_methods {
        // Signal 'modeChanged'
        QtMocHelpers::SignalData<void()>(1, 2, QMC::AccessPublic, QMetaType::Void),
        // Signal 'phaseChanged'
        QtMocHelpers::SignalData<void()>(3, 2, QMC::AccessPublic, QMetaType::Void),
        // Signal 'runningChanged'
        QtMocHelpers::SignalData<void()>(4, 2, QMC::AccessPublic, QMetaType::Void),
        // Signal 'timeChanged'
        QtMocHelpers::SignalData<void()>(5, 2, QMC::AccessPublic, QMetaType::Void),
        // Signal 'configChanged'
        QtMocHelpers::SignalData<void()>(6, 2, QMC::AccessPublic, QMetaType::Void),
        // Signal 'cycleChanged'
        QtMocHelpers::SignalData<void()>(7, 2, QMC::AccessPublic, QMetaType::Void),
        // Signal 'breakOfferChanged'
        QtMocHelpers::SignalData<void()>(8, 2, QMC::AccessPublic, QMetaType::Void),
        // Signal 'activeSubjectChanged'
        QtMocHelpers::SignalData<void()>(9, 2, QMC::AccessPublic, QMetaType::Void),
        // Signal 'mediaSettingsChanged'
        QtMocHelpers::SignalData<void()>(10, 2, QMC::AccessPublic, QMetaType::Void),
        // Signal 'audioPlaybackStateChanged'
        QtMocHelpers::SignalData<void()>(11, 2, QMC::AccessPublic, QMetaType::Void),
        // Signal 'focusSessionLogged'
        QtMocHelpers::SignalData<void(const QString &, int)>(12, 2, QMC::AccessPublic, QMetaType::Void, {{
            { QMetaType::QString, 13 }, { QMetaType::Int, 14 },
        }}),
        // Signal 'sessionDiscardedUnassigned'
        QtMocHelpers::SignalData<void(int)>(15, 2, QMC::AccessPublic, QMetaType::Void, {{
            { QMetaType::Int, 14 },
        }}),
        // Signal 'breakFinished'
        QtMocHelpers::SignalData<void()>(16, 2, QMC::AccessPublic, QMetaType::Void),
        // Slot 'onTick'
        QtMocHelpers::SlotData<void()>(17, 2, QMC::AccessPrivate, QMetaType::Void),
        // Slot 'syncWithSubjectModel'
        QtMocHelpers::SlotData<void()>(18, 2, QMC::AccessPrivate, QMetaType::Void),
        // Method 'start'
        QtMocHelpers::MethodData<void()>(19, 2, QMC::AccessPublic, QMetaType::Void),
        // Method 'pause'
        QtMocHelpers::MethodData<void()>(20, 2, QMC::AccessPublic, QMetaType::Void),
        // Method 'toggleStartPause'
        QtMocHelpers::MethodData<void()>(21, 2, QMC::AccessPublic, QMetaType::Void),
        // Method 'reset'
        QtMocHelpers::MethodData<void()>(22, 2, QMC::AccessPublic, QMetaType::Void),
        // Method 'resetPomodoroCycle'
        QtMocHelpers::MethodData<void()>(23, 2, QMC::AccessPublic, QMetaType::Void),
        // Method 'completeAndLogSession'
        QtMocHelpers::MethodData<void()>(24, 2, QMC::AccessPublic, QMetaType::Void),
        // Method 'acceptFlowtimeBreak'
        QtMocHelpers::MethodData<void()>(25, 2, QMC::AccessPublic, QMetaType::Void),
        // Method 'dismissFlowtimeBreak'
        QtMocHelpers::MethodData<void()>(26, 2, QMC::AccessPublic, QMetaType::Void),
        // Method 'skipBreak'
        QtMocHelpers::MethodData<void()>(27, 2, QMC::AccessPublic, QMetaType::Void),
        // Method 'selectSubject'
        QtMocHelpers::MethodData<void(qint64, const QString &, const QString &)>(28, 2, QMC::AccessPublic, QMetaType::Void, {{
            { QMetaType::LongLong, 29 }, { QMetaType::QString, 30 }, { QMetaType::QString, 31 },
        }}),
        // Method 'clearBackgroundMedia'
        QtMocHelpers::MethodData<void()>(32, 2, QMC::AccessPublic, QMetaType::Void),
        // Method 'clearAudioTrack'
        QtMocHelpers::MethodData<void()>(33, 2, QMC::AccessPublic, QMetaType::Void),
        // Method 'previewChime'
        QtMocHelpers::MethodData<void()>(34, 2, QMC::AccessPublic, QMetaType::Void),
    };
    QtMocHelpers::UintData qt_properties {
        // property 'mode'
        QtMocHelpers::PropertyData<enum TimerMode>(35, 0x80000000 | 36, QMC::DefaultPropertyFlags | QMC::Writable | QMC::EnumOrFlag | QMC::StdCppSet, 0),
        // property 'phase'
        QtMocHelpers::PropertyData<enum TimerPhase>(37, 0x80000000 | 38, QMC::DefaultPropertyFlags | QMC::EnumOrFlag, 1),
        // property 'isRunning'
        QtMocHelpers::PropertyData<bool>(39, QMetaType::Bool, QMC::DefaultPropertyFlags, 2),
        // property 'isPaused'
        QtMocHelpers::PropertyData<bool>(40, QMetaType::Bool, QMC::DefaultPropertyFlags, 2),
        // property 'elapsedSeconds'
        QtMocHelpers::PropertyData<int>(41, QMetaType::Int, QMC::DefaultPropertyFlags, 3),
        // property 'remainingSeconds'
        QtMocHelpers::PropertyData<int>(42, QMetaType::Int, QMC::DefaultPropertyFlags, 3),
        // property 'formattedTime'
        QtMocHelpers::PropertyData<QString>(43, QMetaType::QString, QMC::DefaultPropertyFlags, 3),
        // property 'progress'
        QtMocHelpers::PropertyData<double>(44, QMetaType::Double, QMC::DefaultPropertyFlags, 3),
        // property 'pomodoroFocusMinutes'
        QtMocHelpers::PropertyData<int>(45, QMetaType::Int, QMC::DefaultPropertyFlags | QMC::Writable | QMC::StdCppSet, 4),
        // property 'pomodoroBreakMinutes'
        QtMocHelpers::PropertyData<int>(46, QMetaType::Int, QMC::DefaultPropertyFlags | QMC::Writable | QMC::StdCppSet, 4),
        // property 'pomodoroLongBreakMinutes'
        QtMocHelpers::PropertyData<int>(47, QMetaType::Int, QMC::DefaultPropertyFlags | QMC::Writable | QMC::StdCppSet, 4),
        // property 'pomodorosUntilLongBreak'
        QtMocHelpers::PropertyData<int>(48, QMetaType::Int, QMC::DefaultPropertyFlags | QMC::Writable | QMC::StdCppSet, 4),
        // property 'flowtimeBreakDivisor'
        QtMocHelpers::PropertyData<int>(49, QMetaType::Int, QMC::DefaultPropertyFlags | QMC::Writable | QMC::StdCppSet, 4),
        // property 'completedPomodorosInCycle'
        QtMocHelpers::PropertyData<int>(50, QMetaType::Int, QMC::DefaultPropertyFlags, 5),
        // property 'isLongBreak'
        QtMocHelpers::PropertyData<bool>(51, QMetaType::Bool, QMC::DefaultPropertyFlags, 5),
        // property 'hasPendingBreakOffer'
        QtMocHelpers::PropertyData<bool>(52, QMetaType::Bool, QMC::DefaultPropertyFlags, 6),
        // property 'suggestedBreakMinutes'
        QtMocHelpers::PropertyData<int>(53, QMetaType::Int, QMC::DefaultPropertyFlags, 6),
        // property 'activeSubjectId'
        QtMocHelpers::PropertyData<qint64>(54, QMetaType::LongLong, QMC::DefaultPropertyFlags, 7),
        // property 'activeSubjectName'
        QtMocHelpers::PropertyData<QString>(55, QMetaType::QString, QMC::DefaultPropertyFlags, 7),
        // property 'activeSubjectColor'
        QtMocHelpers::PropertyData<QString>(56, QMetaType::QString, QMC::DefaultPropertyFlags, 7),
        // property 'backgroundType'
        QtMocHelpers::PropertyData<enum BackgroundType>(57, 0x80000000 | 58, QMC::DefaultPropertyFlags | QMC::Writable | QMC::EnumOrFlag | QMC::StdCppSet, 8),
        // property 'backgroundColor'
        QtMocHelpers::PropertyData<QString>(59, QMetaType::QString, QMC::DefaultPropertyFlags | QMC::Writable | QMC::StdCppSet, 8),
        // property 'backgroundMediaUrl'
        QtMocHelpers::PropertyData<QUrl>(60, 0x80000000 | 61, QMC::DefaultPropertyFlags | QMC::Writable | QMC::EnumOrFlag | QMC::StdCppSet, 8),
        // property 'audioTrackUrl'
        QtMocHelpers::PropertyData<QUrl>(62, 0x80000000 | 61, QMC::DefaultPropertyFlags | QMC::Writable | QMC::EnumOrFlag | QMC::StdCppSet, 8),
        // property 'audioTrackName'
        QtMocHelpers::PropertyData<QString>(63, QMetaType::QString, QMC::DefaultPropertyFlags, 8),
        // property 'audioVolume'
        QtMocHelpers::PropertyData<double>(64, QMetaType::Double, QMC::DefaultPropertyFlags | QMC::Writable | QMC::StdCppSet, 8),
        // property 'audioMuted'
        QtMocHelpers::PropertyData<bool>(65, QMetaType::Bool, QMC::DefaultPropertyFlags | QMC::Writable | QMC::StdCppSet, 8),
        // property 'chimeEnabled'
        QtMocHelpers::PropertyData<bool>(66, QMetaType::Bool, QMC::DefaultPropertyFlags | QMC::Writable | QMC::StdCppSet, 8),
        // property 'shouldPlayFocusAudio'
        QtMocHelpers::PropertyData<bool>(67, QMetaType::Bool, QMC::DefaultPropertyFlags, 9),
    };
    QtMocHelpers::UintData qt_enums {
        // enum 'TimerMode'
        QtMocHelpers::EnumData<enum TimerMode>(36, 36, QMC::EnumFlags{}).add({
            {   68, TimerMode::Pomodoro },
            {   69, TimerMode::Flowtime },
        }),
        // enum 'TimerPhase'
        QtMocHelpers::EnumData<enum TimerPhase>(38, 38, QMC::EnumFlags{}).add({
            {   70, TimerPhase::Focus },
            {   71, TimerPhase::Break },
        }),
        // enum 'BackgroundType'
        QtMocHelpers::EnumData<enum BackgroundType>(58, 58, QMC::EnumFlags{}).add({
            {   72, BackgroundType::SolidColor },
            {   73, BackgroundType::Image },
            {   74, BackgroundType::Video },
        }),
    };
    return QtMocHelpers::metaObjectData<FocusTimerViewModel, qt_meta_tag_ZN7cadence19FocusTimerViewModelE_t>(QMC::MetaObjectFlag{}, qt_stringData,
            qt_methods, qt_properties, qt_enums);
}
Q_CONSTINIT const QMetaObject cadence::FocusTimerViewModel::staticMetaObject = { {
    QMetaObject::SuperData::link<QObject::staticMetaObject>(),
    qt_staticMetaObjectStaticContent<qt_meta_tag_ZN7cadence19FocusTimerViewModelE_t>.stringdata,
    qt_staticMetaObjectStaticContent<qt_meta_tag_ZN7cadence19FocusTimerViewModelE_t>.data,
    qt_static_metacall,
    nullptr,
    qt_staticMetaObjectRelocatingContent<qt_meta_tag_ZN7cadence19FocusTimerViewModelE_t>.metaTypes,
    nullptr
} };

void cadence::FocusTimerViewModel::qt_static_metacall(QObject *_o, QMetaObject::Call _c, int _id, void **_a)
{
    auto *_t = static_cast<FocusTimerViewModel *>(_o);
    if (_c == QMetaObject::InvokeMetaMethod) {
        switch (_id) {
        case 0: _t->modeChanged(); break;
        case 1: _t->phaseChanged(); break;
        case 2: _t->runningChanged(); break;
        case 3: _t->timeChanged(); break;
        case 4: _t->configChanged(); break;
        case 5: _t->cycleChanged(); break;
        case 6: _t->breakOfferChanged(); break;
        case 7: _t->activeSubjectChanged(); break;
        case 8: _t->mediaSettingsChanged(); break;
        case 9: _t->audioPlaybackStateChanged(); break;
        case 10: _t->focusSessionLogged((*reinterpret_cast<std::add_pointer_t<QString>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<int>>(_a[2]))); break;
        case 11: _t->sessionDiscardedUnassigned((*reinterpret_cast<std::add_pointer_t<int>>(_a[1]))); break;
        case 12: _t->breakFinished(); break;
        case 13: _t->onTick(); break;
        case 14: _t->syncWithSubjectModel(); break;
        case 15: _t->start(); break;
        case 16: _t->pause(); break;
        case 17: _t->toggleStartPause(); break;
        case 18: _t->reset(); break;
        case 19: _t->resetPomodoroCycle(); break;
        case 20: _t->completeAndLogSession(); break;
        case 21: _t->acceptFlowtimeBreak(); break;
        case 22: _t->dismissFlowtimeBreak(); break;
        case 23: _t->skipBreak(); break;
        case 24: _t->selectSubject((*reinterpret_cast<std::add_pointer_t<qint64>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<QString>>(_a[2])),(*reinterpret_cast<std::add_pointer_t<QString>>(_a[3]))); break;
        case 25: _t->clearBackgroundMedia(); break;
        case 26: _t->clearAudioTrack(); break;
        case 27: _t->previewChime(); break;
        default: ;
        }
    }
    if (_c == QMetaObject::IndexOfMethod) {
        if (QtMocHelpers::indexOfMethod<void (FocusTimerViewModel::*)()>(_a, &FocusTimerViewModel::modeChanged, 0))
            return;
        if (QtMocHelpers::indexOfMethod<void (FocusTimerViewModel::*)()>(_a, &FocusTimerViewModel::phaseChanged, 1))
            return;
        if (QtMocHelpers::indexOfMethod<void (FocusTimerViewModel::*)()>(_a, &FocusTimerViewModel::runningChanged, 2))
            return;
        if (QtMocHelpers::indexOfMethod<void (FocusTimerViewModel::*)()>(_a, &FocusTimerViewModel::timeChanged, 3))
            return;
        if (QtMocHelpers::indexOfMethod<void (FocusTimerViewModel::*)()>(_a, &FocusTimerViewModel::configChanged, 4))
            return;
        if (QtMocHelpers::indexOfMethod<void (FocusTimerViewModel::*)()>(_a, &FocusTimerViewModel::cycleChanged, 5))
            return;
        if (QtMocHelpers::indexOfMethod<void (FocusTimerViewModel::*)()>(_a, &FocusTimerViewModel::breakOfferChanged, 6))
            return;
        if (QtMocHelpers::indexOfMethod<void (FocusTimerViewModel::*)()>(_a, &FocusTimerViewModel::activeSubjectChanged, 7))
            return;
        if (QtMocHelpers::indexOfMethod<void (FocusTimerViewModel::*)()>(_a, &FocusTimerViewModel::mediaSettingsChanged, 8))
            return;
        if (QtMocHelpers::indexOfMethod<void (FocusTimerViewModel::*)()>(_a, &FocusTimerViewModel::audioPlaybackStateChanged, 9))
            return;
        if (QtMocHelpers::indexOfMethod<void (FocusTimerViewModel::*)(const QString & , int )>(_a, &FocusTimerViewModel::focusSessionLogged, 10))
            return;
        if (QtMocHelpers::indexOfMethod<void (FocusTimerViewModel::*)(int )>(_a, &FocusTimerViewModel::sessionDiscardedUnassigned, 11))
            return;
        if (QtMocHelpers::indexOfMethod<void (FocusTimerViewModel::*)()>(_a, &FocusTimerViewModel::breakFinished, 12))
            return;
    }
    if (_c == QMetaObject::ReadProperty) {
        void *_v = _a[0];
        switch (_id) {
        case 0: *reinterpret_cast<enum TimerMode*>(_v) = _t->mode(); break;
        case 1: *reinterpret_cast<enum TimerPhase*>(_v) = _t->phase(); break;
        case 2: *reinterpret_cast<bool*>(_v) = _t->isRunning(); break;
        case 3: *reinterpret_cast<bool*>(_v) = _t->isPaused(); break;
        case 4: *reinterpret_cast<int*>(_v) = _t->elapsedSeconds(); break;
        case 5: *reinterpret_cast<int*>(_v) = _t->remainingSeconds(); break;
        case 6: *reinterpret_cast<QString*>(_v) = _t->formattedTime(); break;
        case 7: *reinterpret_cast<double*>(_v) = _t->progress(); break;
        case 8: *reinterpret_cast<int*>(_v) = _t->pomodoroFocusMinutes(); break;
        case 9: *reinterpret_cast<int*>(_v) = _t->pomodoroBreakMinutes(); break;
        case 10: *reinterpret_cast<int*>(_v) = _t->pomodoroLongBreakMinutes(); break;
        case 11: *reinterpret_cast<int*>(_v) = _t->pomodorosUntilLongBreak(); break;
        case 12: *reinterpret_cast<int*>(_v) = _t->flowtimeBreakDivisor(); break;
        case 13: *reinterpret_cast<int*>(_v) = _t->completedPomodorosInCycle(); break;
        case 14: *reinterpret_cast<bool*>(_v) = _t->isLongBreak(); break;
        case 15: *reinterpret_cast<bool*>(_v) = _t->hasPendingBreakOffer(); break;
        case 16: *reinterpret_cast<int*>(_v) = _t->suggestedBreakMinutes(); break;
        case 17: *reinterpret_cast<qint64*>(_v) = _t->activeSubjectId(); break;
        case 18: *reinterpret_cast<QString*>(_v) = _t->activeSubjectName(); break;
        case 19: *reinterpret_cast<QString*>(_v) = _t->activeSubjectColor(); break;
        case 20: *reinterpret_cast<enum BackgroundType*>(_v) = _t->backgroundType(); break;
        case 21: *reinterpret_cast<QString*>(_v) = _t->backgroundColor(); break;
        case 22: *reinterpret_cast<QUrl*>(_v) = _t->backgroundMediaUrl(); break;
        case 23: *reinterpret_cast<QUrl*>(_v) = _t->audioTrackUrl(); break;
        case 24: *reinterpret_cast<QString*>(_v) = _t->audioTrackName(); break;
        case 25: *reinterpret_cast<double*>(_v) = _t->audioVolume(); break;
        case 26: *reinterpret_cast<bool*>(_v) = _t->audioMuted(); break;
        case 27: *reinterpret_cast<bool*>(_v) = _t->chimeEnabled(); break;
        case 28: *reinterpret_cast<bool*>(_v) = _t->shouldPlayFocusAudio(); break;
        default: break;
        }
    }
    if (_c == QMetaObject::WriteProperty) {
        void *_v = _a[0];
        switch (_id) {
        case 0: _t->setMode(*reinterpret_cast<enum TimerMode*>(_v)); break;
        case 8: _t->setPomodoroFocusMinutes(*reinterpret_cast<int*>(_v)); break;
        case 9: _t->setPomodoroBreakMinutes(*reinterpret_cast<int*>(_v)); break;
        case 10: _t->setPomodoroLongBreakMinutes(*reinterpret_cast<int*>(_v)); break;
        case 11: _t->setPomodorosUntilLongBreak(*reinterpret_cast<int*>(_v)); break;
        case 12: _t->setFlowtimeBreakDivisor(*reinterpret_cast<int*>(_v)); break;
        case 20: _t->setBackgroundType(*reinterpret_cast<enum BackgroundType*>(_v)); break;
        case 21: _t->setBackgroundColor(*reinterpret_cast<QString*>(_v)); break;
        case 22: _t->setBackgroundMediaUrl(*reinterpret_cast<QUrl*>(_v)); break;
        case 23: _t->setAudioTrackUrl(*reinterpret_cast<QUrl*>(_v)); break;
        case 25: _t->setAudioVolume(*reinterpret_cast<double*>(_v)); break;
        case 26: _t->setAudioMuted(*reinterpret_cast<bool*>(_v)); break;
        case 27: _t->setChimeEnabled(*reinterpret_cast<bool*>(_v)); break;
        default: break;
        }
    }
}

const QMetaObject *cadence::FocusTimerViewModel::metaObject() const
{
    return QObject::d_ptr->metaObject ? QObject::d_ptr->dynamicMetaObject() : &staticMetaObject;
}

void *cadence::FocusTimerViewModel::qt_metacast(const char *_clname)
{
    if (!_clname) return nullptr;
    if (!strcmp(_clname, qt_staticMetaObjectStaticContent<qt_meta_tag_ZN7cadence19FocusTimerViewModelE_t>.strings))
        return static_cast<void*>(this);
    return QObject::qt_metacast(_clname);
}

int cadence::FocusTimerViewModel::qt_metacall(QMetaObject::Call _c, int _id, void **_a)
{
    _id = QObject::qt_metacall(_c, _id, _a);
    if (_id < 0)
        return _id;
    if (_c == QMetaObject::InvokeMetaMethod) {
        if (_id < 28)
            qt_static_metacall(this, _c, _id, _a);
        _id -= 28;
    }
    if (_c == QMetaObject::RegisterMethodArgumentMetaType) {
        if (_id < 28)
            *reinterpret_cast<QMetaType *>(_a[0]) = QMetaType();
        _id -= 28;
    }
    if (_c == QMetaObject::ReadProperty || _c == QMetaObject::WriteProperty
            || _c == QMetaObject::ResetProperty || _c == QMetaObject::BindableProperty
            || _c == QMetaObject::RegisterPropertyMetaType) {
        qt_static_metacall(this, _c, _id, _a);
        _id -= 29;
    }
    return _id;
}

// SIGNAL 0
void cadence::FocusTimerViewModel::modeChanged()
{
    QMetaObject::activate(this, &staticMetaObject, 0, nullptr);
}

// SIGNAL 1
void cadence::FocusTimerViewModel::phaseChanged()
{
    QMetaObject::activate(this, &staticMetaObject, 1, nullptr);
}

// SIGNAL 2
void cadence::FocusTimerViewModel::runningChanged()
{
    QMetaObject::activate(this, &staticMetaObject, 2, nullptr);
}

// SIGNAL 3
void cadence::FocusTimerViewModel::timeChanged()
{
    QMetaObject::activate(this, &staticMetaObject, 3, nullptr);
}

// SIGNAL 4
void cadence::FocusTimerViewModel::configChanged()
{
    QMetaObject::activate(this, &staticMetaObject, 4, nullptr);
}

// SIGNAL 5
void cadence::FocusTimerViewModel::cycleChanged()
{
    QMetaObject::activate(this, &staticMetaObject, 5, nullptr);
}

// SIGNAL 6
void cadence::FocusTimerViewModel::breakOfferChanged()
{
    QMetaObject::activate(this, &staticMetaObject, 6, nullptr);
}

// SIGNAL 7
void cadence::FocusTimerViewModel::activeSubjectChanged()
{
    QMetaObject::activate(this, &staticMetaObject, 7, nullptr);
}

// SIGNAL 8
void cadence::FocusTimerViewModel::mediaSettingsChanged()
{
    QMetaObject::activate(this, &staticMetaObject, 8, nullptr);
}

// SIGNAL 9
void cadence::FocusTimerViewModel::audioPlaybackStateChanged()
{
    QMetaObject::activate(this, &staticMetaObject, 9, nullptr);
}

// SIGNAL 10
void cadence::FocusTimerViewModel::focusSessionLogged(const QString & _t1, int _t2)
{
    QMetaObject::activate<void>(this, &staticMetaObject, 10, nullptr, _t1, _t2);
}

// SIGNAL 11
void cadence::FocusTimerViewModel::sessionDiscardedUnassigned(int _t1)
{
    QMetaObject::activate<void>(this, &staticMetaObject, 11, nullptr, _t1);
}

// SIGNAL 12
void cadence::FocusTimerViewModel::breakFinished()
{
    QMetaObject::activate(this, &staticMetaObject, 12, nullptr);
}
QT_WARNING_POP
