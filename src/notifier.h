// Notifications for new messages ("Notifications" in QML): notification
// cards through Lomiri's Postal service (AppArmor policy group
// "push-notification-client"), the phone's message sound, and muting - for
// all conversations or for single ones. Settings are stored in QSettings.
//
// Postal plays the sound and leaves it out in silent mode, but it drops
// notifications of the app in front. While UT Langis is in front it plays
// the sound itself if the user wants that; apps cannot read silent mode, so
// that sound also plays in silent mode. Lomiri suspends apps in the
// background, so notifications only appear while the app is allowed to run -
// see the README.

#ifndef NOTIFIER_H
#define NOTIFIER_H

#include <QObject>
#include <QStringList>
#include <QTimer>

typedef struct _GstElement GstElement;

class Notifier : public QObject
{
    Q_OBJECT
    // false = no notifications at all.
    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY settingsChanged)
    // The phone's message sound (not in silent mode); false = none.
    Q_PROPERTY(bool sound READ sound WRITE setSound NOTIFY settingsChanged)
    // The sound also while the app is in front (then also in silent mode).
    Q_PROPERTY(bool soundWhenOpen READ soundWhenOpen WRITE setSoundWhenOpen
               NOTIFY settingsChanged)
    // Thread keys of muted conversations.
    Q_PROPERTY(QStringList mutedThreads READ mutedThreads NOTIFY settingsChanged)

public:
    explicit Notifier(QObject *parent = nullptr);
    ~Notifier() override;

    bool enabled() const { return m_enabled; }
    void setEnabled(bool enabled);
    bool sound() const { return m_sound; }
    void setSound(bool sound);
    bool soundWhenOpen() const { return m_soundWhenOpen; }
    void setSoundWhenOpen(bool sound);
    QStringList mutedThreads() const { return m_muted; }

    Q_INVOKABLE void setMuted(const QString &thread, bool muted);

    // title: the conversation; sender: who wrote it in a group ("" in a
    // one-to-one chat); text: "" for messages with only attachments.
    void notify(const QString &thread, const QString &title, const QString &sender,
                const QString &text);

signals:
    void settingsChanged();

private:
    static QString appId();
    static QString systemSound();
    void post(const QString &title, const QString &body) const;
    void playFile(const QString &path);
    void save() const;

    bool m_enabled = true;
    bool m_sound = true;
    bool m_soundWhenOpen = true;
    QStringList m_muted;
    GstElement *m_player = nullptr;
    QTimer m_releasePlayer;
};

#endif
