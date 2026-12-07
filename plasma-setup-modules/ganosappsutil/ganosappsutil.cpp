// SPDX-License-Identifier: GPL-3.0-or-later

#include "ganosappsutil.h"

#include <QFile>
#include <QRegularExpression>
#include <QSysInfo>
#include <QTextStream>

using namespace Qt::StringLiterals;

GanosAppsUtil::GanosAppsUtil(QObject *parent)
    : QObject(parent)
{
    detectCpuCapabilities();
}

bool GanosAppsUtil::cpuHasSse41() const
{
    return m_cpuHasSse41;
}

bool GanosAppsUtil::isArm64() const
{
    return m_isArm64;
}

QString GanosAppsUtil::cpuModelName() const
{
    return m_cpuModelName;
}

bool GanosAppsUtil::busy() const
{
    return m_busy;
}

bool GanosAppsUtil::installCompleted() const
{
    return m_installCompleted;
}

bool GanosAppsUtil::lastInstallSucceeded() const
{
    return m_lastInstallSucceeded;
}

double GanosAppsUtil::progress() const
{
    return m_progress;
}

QString GanosAppsUtil::statusText() const
{
    return m_statusText;
}

QString GanosAppsUtil::logOutput() const
{
    return m_logOutput;
}

void GanosAppsUtil::detectCpuCapabilities()
{
    const QString arch = QSysInfo::currentCpuArchitecture().toLower();
    m_isArm64 = (arch == u"arm64"_s || arch == u"aarch64"_s);
    const QByteArray archOverride = qgetenv("GANOS_TEST_ARCH");
    if (archOverride == "arm64" || archOverride == "aarch64") {
        m_isArm64 = true;
    } else if (archOverride == "amd64" || archOverride == "x86_64") {
        m_isArm64 = false;
    }

    m_cpuModelName = m_isArm64 ? u"ARM64 / AArch64 Processor"_s : u"x86_64 Processor"_s;
    m_cpuHasSse41 = false;

    QFile cpuInfo(u"/proc/cpuinfo"_s);
    if (cpuInfo.open(QIODevice::ReadOnly | QIODevice::Text)) {
        const QString content = QString::fromUtf8(cpuInfo.readAll());
        const QStringList lines = content.split(u'\n');
        static const QRegularExpression wsRe(u"\\s+"_s);

        for (const QString &line : lines) {
            if (line.startsWith(u"model name"_s) || line.startsWith(u"Model"_s)) {
                const qsizetype colonIdx = line.indexOf(u':');
                if (colonIdx >= 0) {
                    const QString model = line.mid(colonIdx + 1).trimmed();
                    if (!model.isEmpty()) {
                        m_cpuModelName = model;
                    }
                }
            } else if (!m_isArm64 && line.startsWith(u"flags"_s)) {
                const qsizetype colonIdx = line.indexOf(u':');
                if (colonIdx >= 0) {
                    const QStringList flags = line.mid(colonIdx + 1).split(wsRe, Qt::SkipEmptyParts);
                    if (flags.contains(u"sse4_1"_s)) {
                        m_cpuHasSse41 = true;
                        break;
                    }
                }
            }
        }
    }

    const QByteArray overrideEnv = qgetenv("GANOS_TEST_SSE41");
    if (!m_isArm64 && overrideEnv == "1") {
        m_cpuHasSse41 = true;
    } else if (overrideEnv == "0") {
        m_cpuHasSse41 = false;
    }
}

void GanosAppsUtil::resetInstallState()
{
    if (m_busy) {
        return;
    }
    if (m_installCompleted) {
        m_installCompleted = false;
        Q_EMIT installCompletedChanged();
    }
}

void GanosAppsUtil::startInstall(const QStringList &appSpecs)
{
    if (m_busy) {
        return;
    }

    if (appSpecs.isEmpty()) {
        m_installCompleted = true;
        m_lastInstallSucceeded = true;
        m_progress = 1.0;
        m_statusText = u"No optional applications selected."_s;
        Q_EMIT installCompletedChanged();
        Q_EMIT lastInstallSucceededChanged();
        Q_EMIT progressChanged();
        Q_EMIT statusTextChanged();
        return;
    }

    m_busy = true;
    m_installCompleted = false;
    m_lastInstallSucceeded = false;
    m_progress = 0.02;
    m_statusText = u"Starting optional application installation..."_s;
    m_logOutput.clear();
    Q_EMIT busyChanged();
    Q_EMIT installCompletedChanged();
    Q_EMIT lastInstallSucceededChanged();
    Q_EMIT progressChanged();
    Q_EMIT statusTextChanged();
    Q_EMIT logOutputChanged();

    if (m_process) {
        m_process->deleteLater();
    }
    m_process = new QProcess(this);
    m_process->setProcessChannelMode(QProcess::MergedChannels);

    connect(m_process, &QProcess::readyReadStandardOutput, this, [this]() {
        const QString chunk = QString::fromUtf8(m_process->readAllStandardOutput());
        handleProcessOutput(chunk);
    });

    connect(m_process, &QProcess::finished, this, [this](int exitCode, QProcess::ExitStatus exitStatus) {
        const bool ok = (exitStatus == QProcess::NormalExit && exitCode == 0);
        m_busy = false;
        m_installCompleted = true;
        m_lastInstallSucceeded = ok;
        m_progress = ok ? 1.0 : m_progress;
        m_statusText = ok
            ? u"Selected applications installed! Click Next to finish setup."_s
            : u"Some applications could not be installed. Check network connection and retry, or continue anyway."_s;
        Q_EMIT busyChanged();
        Q_EMIT installCompletedChanged();
        Q_EMIT lastInstallSucceededChanged();
        Q_EMIT progressChanged();
        Q_EMIT statusTextChanged();
    });

    connect(m_process, &QProcess::errorOccurred, this, [this](QProcess::ProcessError) {
        if (m_busy) {
            m_busy = false;
            m_installCompleted = true;
            m_lastInstallSucceeded = false;
            m_statusText = u"Failed to launch privileged application installer."_s;
            Q_EMIT busyChanged();
            Q_EMIT installCompletedChanged();
            Q_EMIT lastInstallSucceededChanged();
            Q_EMIT statusTextChanged();
        }
    });

    QString program = u"/usr/bin/pkexec"_s;
    QStringList args;
    if (qgetenv("GANOS_OOBE_DRY_RUN") == "1") {
        program = u"/usr/libexec/ganos-oobe-app-installer"_s;
        args << u"--dry-run"_s << appSpecs;
    } else {
        args << u"/usr/libexec/ganos-oobe-app-installer"_s << appSpecs;
    }

    m_process->start(program, args);
}

void GanosAppsUtil::handleProcessOutput(const QString &chunk)
{
    if (chunk.isEmpty()) {
        return;
    }

    m_logOutput.append(chunk);
    Q_EMIT logOutputChanged();

    static const QRegularExpression progressRe(u"^\\[PROGRESS\\]\\s+(\\d+)/(\\d+)\\s+(.*)$"_s);
    const QStringList lines = chunk.split(u'\n', Qt::SkipEmptyParts);
    for (const QString &rawLine : lines) {
        const QString line = rawLine.trimmed();
        const QRegularExpressionMatch match = progressRe.match(line);
        if (match.hasMatch()) {
            const int step = match.captured(1).toInt();
            const int total = qMax(1, match.captured(2).toInt());
            // Show beginning of step as (step - 0.5) / total until final message
            m_progress = qBound(0.05, (static_cast<double>(step) - 0.35) / static_cast<double>(total), 0.98);
            m_statusText = match.captured(3);
            Q_EMIT progressChanged();
            Q_EMIT statusTextChanged();
        }
    }
}

#include "moc_ganosappsutil.cpp"
