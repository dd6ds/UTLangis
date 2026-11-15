import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12

// Forwards a message's images, videos and audio files (with its text) to
// a chat the user picks.
Dialog {
    id: dialog
    property var app
    // The message, as MessageActionsDialog gets it; forwarded are its
    // `attachments` ([{path, type}]) and its `text`.
    property var message: null

    function openFor(target) {
        message = target
        open()
    }

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: parent.width * 0.9
    height: Math.min(parent.height * 0.8, implicitHeight)
    modal: true
    title: qsTr("Forward to")
    standardButtons: Dialog.Cancel

    ListView {
        id: list
        anchors.fill: parent
        implicitHeight: contentHeight
        clip: true
        model: Signal.threads

        delegate: ItemDelegate {
            width: list.width
            contentItem: RowLayout {
                spacing: dialog.app.spacingUnit
                Avatar {
                    app: dialog.app
                    size: dialog.app.gu * 4
                    name: title
                    colorKey: thread
                }
                AppLabel {
                    Layout.fillWidth: true
                    text: title.length ? title : qsTr("Unknown contact")
                    elide: Text.ElideRight
                    wrapMode: Text.NoWrap
                }
            }
            onClicked: {
                Signal.forward(thread, dialog.message.text || "", dialog.message.attachments)
                dialog.app.showNote(qsTr("Forwarding to %1 …")
                                    .arg(title.length ? title : qsTr("Unknown contact")))
                dialog.close()
            }
        }
    }
}
