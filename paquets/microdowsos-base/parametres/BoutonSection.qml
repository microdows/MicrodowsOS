import Quickshell
import Quickshell.Widgets
import QtQuick

// Un bouton de la liste de gauche : une icône + un texte
Rectangle {
    id: bouton

    property string texte
    property string icone
    property bool choisi: false
    // true = ouvre une page de KDE dans une autre fenêtre (petite flèche à droite)
    property bool externe: false

    signal clique()

    width: parent ? parent.width : 200
    height: 40
    radius: 10
    color: bouton.choisi ? "#4C8DFF" : survol.containsMouse ? "#2b2e35" : "transparent"

    Row {
        anchors.verticalCenter: parent.verticalCenter
        x: 12
        spacing: 10

        IconImage {
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: 20
            source: Quickshell.iconPath(bouton.icone, "preferences-system")
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: bouton.texte
            color: "white"
            font.pixelSize: 14
        }
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: bouton.externe
        text: "↗"
        color: "#8a8d96"
        font.pixelSize: 13
    }

    MouseArea {
        id: survol
        anchors.fill: parent
        hoverEnabled: true
        onClicked: bouton.clique()
    }
}
