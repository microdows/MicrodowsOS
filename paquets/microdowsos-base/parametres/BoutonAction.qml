import QtQuick

// Un bouton d'action : bleu (principal) ou gris (secondaire)
Rectangle {
    id: bouton

    property string texte
    property bool principal: false
    property bool actif: true
    signal clique()

    width: etiquette.width + 32
    height: 34
    radius: 9
    opacity: bouton.actif ? 1 : 0.4
    color: bouton.principal
        ? (survol.containsMouse ? "#6aa1ff" : "#4C8DFF")
        : (survol.containsMouse ? "#3a3d45" : "#2b2e35")

    Text {
        id: etiquette
        anchors.centerIn: parent
        text: bouton.texte
        color: "white"
        font.pixelSize: 13
        font.bold: bouton.principal
    }

    MouseArea {
        id: survol
        anchors.fill: parent
        hoverEnabled: true
        enabled: bouton.actif
        onClicked: bouton.clique()
    }
}
