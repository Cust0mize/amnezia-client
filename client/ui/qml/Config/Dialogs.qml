pragma Singleton

import QtQuick

QtObject {
    signal questionRequested(string headerText, string descriptionText, string yesButtonText, string noButtonText,
                             var yesButtonFunction, var noButtonFunction)

    signal textInputRequested(string title, string text, bool secret, var acceptFunction)

    function editText(title, text, secret, acceptFunction) {
        textInputRequested(title, text, secret, acceptFunction)
    }

    function askQuestion(headerText, descriptionText, yesButtonText, noButtonText, yesButtonFunction, noButtonFunction) {
        questionRequested(headerText, descriptionText, yesButtonText, noButtonText, yesButtonFunction, noButtonFunction)
    }
}
