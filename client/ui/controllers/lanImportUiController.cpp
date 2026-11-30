#include "lanImportUiController.h"

#include "core/controllers/lanConfigReceiver.h"
#include "core/utils/qrCodeUtils.h"

LanImportUiController::LanImportUiController(LanConfigReceiver *receiver, QObject *parent)
    : QObject(parent), m_receiver(receiver)
{
    connect(m_receiver, &LanConfigReceiver::runningChanged, this, [this]() {
        if (m_receiver->isRunning()) {
            m_qrCodeImage = qrCodeUtils::generatePlainQrCodeImage(m_receiver->url().toUtf8());
        } else {
            m_qrCodeImage.clear();
        }
        emit stateChanged();
    });

    connect(m_receiver, &LanConfigReceiver::errorOccurred, this, [this](const QString &message) {
        m_errorText = message;
        emit stateChanged();
    });

    connect(m_receiver, &LanConfigReceiver::configReceived, this, &LanImportUiController::configReceived);
    connect(m_receiver, &LanConfigReceiver::timedOut, this, &LanImportUiController::timedOut);
}

bool LanImportUiController::isRunning() const
{
    return m_receiver->isRunning();
}

QString LanImportUiController::url() const
{
    return m_receiver->url();
}

QString LanImportUiController::shortUrl() const
{
    return m_receiver->shortUrl();
}

QString LanImportUiController::pin() const
{
    return m_receiver->pin();
}

QString LanImportUiController::qrCodeImage() const
{
    return m_qrCodeImage;
}

QString LanImportUiController::errorText() const
{
    return m_errorText;
}

bool LanImportUiController::startReceiving()
{
    m_errorText.clear();
    const bool started = m_receiver->start();
    emit stateChanged();
    return started;
}

void LanImportUiController::stopReceiving()
{
    m_receiver->stop();
}
