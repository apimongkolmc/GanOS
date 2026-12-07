// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QObject>
#include <QProcess>
#include <QString>
#include <QStringList>
#include <qqmlintegration.h>

class GanosAppsUtil : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(bool cpuHasSse41 READ cpuHasSse41 CONSTANT)
    Q_PROPERTY(bool isArm64 READ isArm64 CONSTANT)
    Q_PROPERTY(QString cpuModelName READ cpuModelName CONSTANT)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(bool installCompleted READ installCompleted NOTIFY installCompletedChanged)
    Q_PROPERTY(bool lastInstallSucceeded READ lastInstallSucceeded NOTIFY lastInstallSucceededChanged)
    Q_PROPERTY(double progress READ progress NOTIFY progressChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusTextChanged)
    Q_PROPERTY(QString logOutput READ logOutput NOTIFY logOutputChanged)

public:
    explicit GanosAppsUtil(QObject *parent = nullptr);

    [[nodiscard]] bool cpuHasSse41() const;
    [[nodiscard]] bool isArm64() const;
    [[nodiscard]] QString cpuModelName() const;
    [[nodiscard]] bool busy() const;
    [[nodiscard]] bool installCompleted() const;
    [[nodiscard]] bool lastInstallSucceeded() const;
    [[nodiscard]] double progress() const;
    [[nodiscard]] QString statusText() const;
    [[nodiscard]] QString logOutput() const;

    Q_INVOKABLE void startInstall(const QStringList &appSpecs);
    Q_INVOKABLE void resetInstallState();

Q_SIGNALS:
    void busyChanged();
    void installCompletedChanged();
    void lastInstallSucceededChanged();
    void progressChanged();
    void statusTextChanged();
    void logOutputChanged();

private:
    void detectCpuCapabilities();
    void handleProcessOutput(const QString &chunk);

    bool m_cpuHasSse41{false};
    bool m_isArm64{false};
    QString m_cpuModelName;
    bool m_busy{false};
    bool m_installCompleted{false};
    bool m_lastInstallSucceeded{false};
    double m_progress{0.0};
    QString m_statusText;
    QString m_logOutput;
    QProcess *m_process{nullptr};
};
