#ifndef LANIMPORTUICONTROLLER_H
#define LANIMPORTUICONTROLLER_H

#include <QObject>
#include <QString>

class LanConfigReceiver;

class LanImportUiController : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool isRunning READ isRunning NOTIFY stateChanged)
    Q_PROPERTY(QString url READ url NOTIFY stateChanged)
    Q_PROPERTY(QString shortUrl READ shortUrl NOTIFY stateChanged)
    Q_PROPERTY(QString pin READ pin NOTIFY stateChanged)
    Q_PROPERTY(QString qrCodeImage READ qrCodeImage NOTIFY stateChanged)
    Q_PROPERTY(QString errorText READ errorText NOTIFY stateChanged)

public:
    explicit LanImportUiController(LanConfigReceiver *receiver, QObject *parent = nullptr);

    bool isRunning() const;
    QString url() const;
    QString shortUrl() const;
    QString pin() const;
    QString qrCodeImage() const;
    QString errorText() const;

public slots:
    bool startReceiving();
    void stopReceiving();

signals:
    void stateChanged();
    void configReceived(const QString &data, const QString &fileName);
    void timedOut();

private:
    LanConfigReceiver *m_receiver;
    QString m_qrCodeImage;
    QString m_errorText;
};

#endif
