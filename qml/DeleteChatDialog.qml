import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12

// Asks before deleting a whole chat (pressing and holding it in the list).
Dialog {
    id: dialog
    property var app
    property string thread: ""
    property string chatTitle: ""

    function openFor(key, name) {
        thread = key
        chatTitle = name
        open()
    }

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: parent.width * 0.9
    modal: true
    title: qsTr("Delete chat")

    ColumnLayout {
        width: dialog.availableWidth
        spacing: dialog.app.spacingUnit

        AppLabel {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: qsTr("Delete the chat with %1? All its messages, photos and files are "
                       + "deleted on this phone. The other people keep theirs.")
                  .arg(dialog.chatTitle)
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: dialog.app.spacingUnit

            Button {
                Layout.fillWidth: true
                text: qsTr("Cancel")
                onClicked: dialog.close()
            }
            Button {
                Layout.fillWidth: true
                text: qsTr("Delete")
                palette.button: dialog.app.colorError
                palette.buttonText: "#ffffff"
                onClicked: {
                    Signal.deleteChat(dialog.thread)
                    dialog.close()
                }
            }
        }
    }
}
