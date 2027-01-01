// Wi-Fi calling could not be repaired: proposes a restart of the phone. The answer is read by the wifi-calling service.
import QtQuick 2.6
import Sailfish.Silica 1.0
import Nemo.Configuration 1.0

ApplicationWindow {
    id: app

    readonly property bool french: Qt.locale().name.substring(0, 2) === "fr"

    function choose(choice) {
        answer.value = choice
        answer.sync()
        closing.start()
    }

    allowedOrientations: Orientation.All
    _defaultPageOrientations: Orientation.All
    cover: Component { CoverBackground { CoverPlaceholder { text: app.french ? "Appels Wi-Fi" : "Wi-Fi calling" } } }

    ConfigurationValue {
        id: answer
        key: "/apps/sailfish-wifi-calling/answer"
    }

    Timer {
        id: closing
        interval: 300
        onTriggered: Qt.quit()
    }

    initialPage: Component {
        Page {
            SilicaFlickable {
                anchors.fill: parent
                contentHeight: column.height + Theme.paddingLarge

                Column {
                    id: column
                    width: parent.width
                    spacing: Theme.paddingLarge * 2

                    PageHeader { title: app.french ? "Appels Wi-Fi" : "Wi-Fi calling" }
                    Label {
                        x: Theme.horizontalPageMargin
                        width: parent.width - 2 * x
                        wrapMode: Text.Wrap
                        font.pixelSize: Theme.fontSizeLarge
                        text: app.french ? "Les appels Wi-Fi ne fonctionnent plus et la réparation automatique n'a pas suffi."
                                         : "Wi-Fi calling no longer works, and the automatic repair was not enough."
                    }
                    Label {
                        x: Theme.horizontalPageMargin
                        width: parent.width - 2 * x
                        wrapMode: Text.Wrap
                        color: Theme.secondaryColor
                        text: app.french ? "Redémarrer le téléphone devrait les rétablir. Si vous restez en l'état, seuls les appels Wi-Fi manquent jusqu'au prochain redémarrage : vos appels passent par le réseau mobile."
                                         : "Restarting the phone should bring it back. If you stay as is, only Wi-Fi calling is missing until the next restart: your calls use the mobile network."
                    }
                    Button {
                        anchors.horizontalCenter: parent.horizontalCenter
                        preferredWidth: Theme.buttonWidthLarge
                        text: app.french ? "Redémarrer maintenant" : "Restart now"
                        onClicked: app.choose("restart")
                    }
                    Button {
                        anchors.horizontalCenter: parent.horizontalCenter
                        preferredWidth: Theme.buttonWidthLarge
                        text: app.french ? "Rester en l'état" : "Stay as is"
                        onClicked: app.choose("stay")
                    }
                }
            }
        }
    }
}
