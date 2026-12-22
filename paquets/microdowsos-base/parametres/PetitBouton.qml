import QtQuick

// Un petit bouton arrondi avec un texte (ex : « Retirer »)
Rectangle {
    id: bouton

    property string texte
    signal clique()

    width: etiquette.width + 24
    height: 28
    radius: 8
    color: survol.containsMouse ? "#c42b1c" : "#3a3d45"

    Text {
        id: etiquette
        anchors.centerIn: parent
        text: bouton.texte
        color: "white"
        font.pixelSize: 12
    }

    MouseArea {
        id: survol
        anchors.fill: parent
        hoverEnabled: true
        onClicked: bouton.clique()
    }
}
