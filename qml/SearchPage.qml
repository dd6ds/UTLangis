import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12

// Search: chats whose name matches, then the messages of all chats that
// contain the text, newest first. Tapping a message opens its chat there.
Page {
    id: page
    property var app
    // The text searched for, and what the backend found for it.
    readonly property string query: field.text.trim()
    property var results: []
    property bool searching: false

    background: Rectangle { color: page.app.colorBackground }

    header: AppHeader {
        app: page.app
        title: qsTr("Search")
        onBack: page.app.stack.pop()
    }

    // Asks the backend only once typing pauses.
    Timer {
        id: delay
        interval: 400
        onTriggered: {
            if (page.query.length < 2) {
                page.results = []
                page.searching = false
                return
            }
            page.searching = true
            Signal.search(page.query)
        }
    }

    Connections {
        target: Signal
        onSearchResults: {
            // An answer for text that was changed since is dropped.
            if (query !== page.query)
                return
            page.results = results
            page.searching = false
        }
    }

    function escaped(text) {
        return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    }

    // The message text from shortly before the match on, the match in bold.
    function snippet(text) {
        var flat = text.replace(/\s+/g, " ")
        var at = flat.toLowerCase().indexOf(query.toLowerCase())
        if (at < 0)
            return escaped(flat)
        var start = Math.max(0, at - 25)
        return (start > 0 ? "…" : "") + escaped(flat.substring(start, at))
                + "<b>" + escaped(flat.substr(at, query.length)) + "</b>"
                + escaped(flat.substring(at + query.length))
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        AppField {
            id: field
            Layout.fillWidth: true
            Layout.margins: page.app.gu
            placeholderText: qsTr("Search chats and messages")
            inputMethodHints: Qt.ImhNoPredictiveText
            focus: true
            onTextChanged: delay.restart()
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: page.results

            // Chats whose name contains the text.
            header: Column {
                width: list.width

                Repeater {
                    model: page.query.length > 0 ? Signal.threads : null
                    delegate: ThreadRow {
                        readonly property bool matches:
                            title.toLowerCase().indexOf(page.query.toLowerCase()) >= 0
                        width: list.width
                        height: matches ? implicitHeight : 0
                        visible: matches
                        app: page.app
                        onClicked: page.app.openChat(thread)
                    }
                }

                AppLabel {
                    visible: page.results.length > 0
                    x: page.app.spacingUnit
                    topPadding: page.app.gu
                    bottomPadding: page.app.gu * 0.5
                    text: qsTr("Messages")
                    color: page.app.colorSecondaryText
                    font.pixelSize: page.app.fontSecondary
                    font.weight: Font.DemiBold
                }
            }

            delegate: ItemDelegate {
                id: hit
                width: list.width
                leftPadding: page.app.spacingUnit
                rightPadding: page.app.spacingUnit
                background: Rectangle {
                    color: hit.pressed ? page.app.colorSurfacePressed : "transparent"
                }
                contentItem: RowLayout {
                    spacing: page.app.spacingUnit

                    Avatar {
                        app: page.app
                        size: page.app.gu * 4.5
                        name: modelData.title
                        colorKey: modelData.thread
                        group: modelData.thread.indexOf("c:") !== 0
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: page.app.gu * 0.3

                        RowLayout {
                            Layout.fillWidth: true
                            AppLabel {
                                Layout.fillWidth: true
                                text: modelData.title.length ? modelData.title
                                                             : qsTr("Unknown contact")
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                                wrapMode: Text.NoWrap
                            }
                            AppLabel {
                                text: page.app.timeText(modelData.ts)
                                color: page.app.colorSecondaryText
                                font.pixelSize: page.app.fontSecondary
                            }
                        }
                        AppLabel {
                            Layout.fillWidth: true
                            textFormat: Text.StyledText
                            text: (modelData.outgoing ? qsTr("You: ") : "")
                                  + page.snippet(modelData.text)
                            color: page.app.colorSecondaryText
                            font.pixelSize: page.app.fontSecondary * 1.08
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                        }
                    }
                }
                onClicked: page.app.openChat(modelData.thread, modelData.ts)
            }
        }
    }

    AppLabel {
        anchors.centerIn: parent
        width: parent.width - 4 * page.app.spacingUnit
        visible: page.query.length >= 2 && !page.searching && page.results.length === 0
                 && !delay.running
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        color: page.app.colorSecondaryText
        text: qsTr("No messages found.")
    }

    BusyIndicator {
        anchors.centerIn: parent
        running: page.searching
        visible: running
    }
}
