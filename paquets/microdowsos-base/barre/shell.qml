//@ pragma IconTheme breeze-dark
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.Notifications
import Quickshell.Io
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager
import org.kde.pipewire as PipeWire

Scope {
    id: racine

    // ===================== L'état de la barre =====================

    // Le menu Démarrer est-il ouvert ?
    property bool menuOuvert: false

    // Le petit menu d'alimentation est-il ouvert ?
    property bool alimOuverte: false

    // Ce qui est tapé dans la barre de recherche
    property string recherche: ""

    // Les fenêtres à montrer dans l'aperçu (vide = pas d'aperçu)
    property var apercuListe: []
    property real apercuCentre: 0
    property var tacheSurvolee: null

    // Le menu du clic droit (null = fermé)
    property var menuContexte: null

    // Les épinglages ont-ils été lus depuis le fichier ?
    property bool epinglesCharges: false

    // Quand le menu Démarrer se ferme : on ferme l'alimentation et on vide la recherche
    // Change à chaque ouverture du menu, pour relire la photo de profil
    property int versionPhoto: 0

    onMenuOuvertChanged: {
        if (!menuOuvert) {
            alimOuverte = false
            champRecherche.text = ""
        } else {
            versionPhoto++
        }
    }

    // Toutes les applis installées (sauf les cachées), triées par nom
    property var applis: Array.from(DesktopEntries.applications.values)
        .filter(a => !a.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))

    // Les applis qui correspondent à la recherche
    property var applisFiltrees: recherche === "" ? applis
        : applis.filter(a => (a.name + " " + (a.genericName ?? "")).toLowerCase().includes(recherche.toLowerCase()))

    // Construit la liste des fenêtres d'une appli pour l'aperçu
    function construireApercu(tache) {
        const liste = []
        if (tache.model.IsGroupParent) {
            for (let i = 0; i < tache.model.ChildCount; i++) {
                const ici = taches.makeModelIndex(tache.index, i)
                liste.push({
                    ligne: tache.index,
                    enfant: i,
                    titre: taches.data(ici, Qt.DisplayRole),
                    uuid: taches.data(ici, TaskManager.AbstractTasksModel.WinIdList)[0]
                })
            }
        } else {
            liste.push({
                ligne: tache.index,
                enfant: -1,
                titre: tache.model.display,
                uuid: tache.model.WinIdList[0]
            })
        }
        return liste
    }

    // Calcule la position (au centre de l'icône) sur l'écran
    function centreSurEcran(tache) {
        const point = tache.mapToItem(null, tache.width / 2, 0)
        return (ilot1.screen.width - ilot1.implicitWidth) / 2 + point.x
    }

    // ===================== Les épinglages (sauvegardés dans un fichier) =====================
    FileView {
        id: fichierEpingles
        path: Quickshell.env("HOME") + "/.config/microdowsos/epingles.json"
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: epingles
            property list<string> applis: [
                "applications:org.kde.dolphin.desktop",
                "applications:org.kde.discover.desktop",
                "applications:org.kde.konsole.desktop"
            ]
        }

        // Fichier lu : on donne la liste à la barre
        onLoaded: {
            taches.launcherList = epingles.applis
            racine.epinglesCharges = true
        }

        // Pas encore de fichier : on le crée avec la liste par défaut
        onLoadFailed: (erreur) => {
            if (erreur === FileViewError.FileNotFound) writeAdapter()
            taches.launcherList = epingles.applis
            racine.epinglesCharges = true
        }
    }

    // ===================== Le « cerveau » : applis épinglées + fenêtres ouvertes =====================
    TaskManager.TasksModel {
        id: taches

        // Les fenêtres d'une même appli sont regroupées sous une seule icône
        groupMode: TaskManager.TasksModel.GroupApplications
        sortMode: TaskManager.TasksModel.SortManual
        launchInPlace: true
        separateLaunchers: false

        // Quand on épingle / désépingle : on sauvegarde dans le fichier
        onLauncherListChanged: {
            if (racine.epinglesCharges) {
                epingles.applis = launcherList
                fichierEpingles.writeAdapter()
            }
        }
    }

    // Petits chronomètres pour l'aperçu (ouvrir après une pause, fermer avec un délai)
    Timer {
        id: chronoOuvrir
        interval: 400
        onTriggered: {
            if (racine.tacheSurvolee && !racine.menuOuvert && !racine.menuContexte) {
                racine.apercuCentre = racine.centreSurEcran(racine.tacheSurvolee)
                racine.apercuListe = racine.construireApercu(racine.tacheSurvolee)
            }
        }
    }

    Timer {
        id: chronoFermer
        interval: 250
        onTriggered: racine.apercuListe = []
    }

    // ===================== Les notifications (la barre est le serveur) =====================
    NotificationServer {
        id: serveurNotifs
        actionsSupported: true
        bodySupported: true
        imageSupported: true
        keepOnReload: false

        // Chaque nouvelle notification : on la garde pour l'afficher
        onNotification: (notif) => notif.tracked = true
    }

    // ===================== Îlot 1 : Démarrer + recherche + applis (au centre) =====================
    PanelWindow {
        id: ilot1

        anchors.bottom: true
        margins.bottom: 8
        implicitWidth: contenu1.width + 32
        implicitHeight: 46
        color: "transparent"

        // Permet de taper au clavier dans la recherche quand on clique dessus
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "#202227"

            Row {
                id: contenu1
                anchors.centerIn: parent
                spacing: 10

                // Bouton Démarrer : ouvre / ferme le menu
                IconImage {
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 28
                    source: "file:///usr/share/microdowsos/silhouette.svg?v=2"

                    MouseArea {
                        anchors.fill: parent
                        onClicked: racine.menuOuvert = !racine.menuOuvert
                    }
                }

                // La barre de recherche
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 180
                    height: 30
                    radius: 15
                    color: "#2b2e35"

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 10
                        spacing: 6

                        IconImage {
                            anchors.verticalCenter: parent.verticalCenter
                            implicitSize: 16
                            source: Quickshell.iconPath("search")
                        }

                        Item {
                            width: 140
                            height: 20
                            anchors.verticalCenter: parent.verticalCenter

                            // Le texte gris quand la recherche est vide
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: champRecherche.text === ""
                                text: "Rechercher"
                                color: "#8a8d96"
                                font.pixelSize: 13
                            }

                            // La zone où on tape
                            TextInput {
                                id: champRecherche
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                clip: true
                                color: "white"
                                font.pixelSize: 13

                                // Dès qu'on tape : on ouvre le menu avec les résultats
                                onTextChanged: {
                                    racine.recherche = text
                                    if (text !== "") racine.menuOuvert = true
                                }

                                // Entrée : lance le 1er résultat
                                Keys.onReturnPressed: {
                                    if (racine.applisFiltrees.length > 0) {
                                        racine.applisFiltrees[0].execute()
                                        racine.menuOuvert = false
                                    }
                                }

                                // Échap : efface et ferme
                                Keys.onEscapePressed: racine.menuOuvert = false
                            }
                        }
                    }
                }

                // Une icône par appli (épinglée ou ouverte)
                Repeater {
                    model: taches

                    Item {
                        id: tache
                        required property var model
                        required property int index

                        // Pour passer d'une fenêtre à l'autre quand il y en a plusieurs
                        property int suivante: 0

                        implicitWidth: 34
                        implicitHeight: 46

                        // Fond quand la souris passe dessus
                        Rectangle {
                            anchors.centerIn: parent
                            width: 34
                            height: 34
                            radius: 8
                            color: survolTache.containsMouse ? "#2b2e35" : "transparent"
                        }

                        // L'icône de l'appli
                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 28
                            height: 28
                            source: tache.model.decoration
                        }

                        // Le petit trait : appli ouverte (gris) ou active (bleu)
                        Rectangle {
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 3
                            anchors.horizontalCenter: parent.horizontalCenter
                            visible: !tache.model.IsLauncher
                            height: 3
                            radius: 2
                            width: tache.model.IsActive ? 16 : 6
                            color: tache.model.IsActive ? "#4C8DFF" : "#8a8d96"

                            Behavior on width { NumberAnimation { duration: 150 } }
                        }

                        MouseArea {
                            id: survolTache
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

                            // Souris dessus : on prépare l'aperçu (seulement si l'appli est ouverte)
                            onContainsMouseChanged: {
                                if (containsMouse && !tache.model.IsLauncher) {
                                    chronoFermer.stop()
                                    racine.tacheSurvolee = tache
                                    if (racine.apercuListe.length > 0) {
                                        // Un aperçu est déjà ouvert : on passe direct à cette appli
                                        racine.apercuCentre = racine.centreSurEcran(tache)
                                        racine.apercuListe = racine.construireApercu(tache)
                                    } else {
                                        chronoOuvrir.restart()
                                    }
                                } else {
                                    chronoOuvrir.stop()
                                    chronoFermer.restart()
                                }
                            }

                            onClicked: (souris) => {
                                const ici = taches.makeModelIndex(tache.index)
                                chronoOuvrir.stop()
                                racine.apercuListe = []

                                // Clic droit : le petit menu (épingler / quitter)
                                if (souris.button === Qt.RightButton) {
                                    const url = tache.model.LauncherUrlWithoutIcon
                                    racine.menuContexte = {
                                        ligne: tache.index,
                                        url: url,
                                        epingle: taches.launcherPosition(url) !== -1,
                                        ouverte: !tache.model.IsLauncher,
                                        centre: racine.centreSurEcran(tache)
                                    }
                                    return
                                }

                                // Clic molette : ouvre une nouvelle fenêtre de l'appli
                                if (souris.button === Qt.MiddleButton) {
                                    taches.requestNewInstance(ici)
                                    return
                                }

                                // Appli épinglée mais fermée : on la lance
                                if (tache.model.IsLauncher) {
                                    taches.requestActivate(ici)
                                    return
                                }

                                // Plusieurs fenêtres : on passe à la suivante
                                if (tache.model.IsGroupParent) {
                                    tache.suivante = (tache.suivante + 1) % tache.model.ChildCount
                                    taches.requestActivate(taches.makeModelIndex(tache.index, tache.suivante))
                                    return
                                }

                                // Une seule fenêtre : active → on la réduit, sinon → on l'affiche
                                if (tache.model.IsActive) {
                                    taches.requestToggleMinimized(ici)
                                } else {
                                    taches.requestActivate(ici)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ===================== Îlot 2 : les icônes (à droite, collé à l'horloge) =====================
    PanelWindow {
        id: ilot2

        // La sortie son par défaut (les haut-parleurs)
        property var sortie: Pipewire.defaultAudioSink

        // Connecté à Internet ou pas ? (vérifié toutes les 5 secondes)
        property bool connecte: false

        anchors.bottom: true
        anchors.right: true
        margins.bottom: 8
        margins.right: 8 + ilot3.implicitWidth + 8
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: contenu2.width + 32
        implicitHeight: 46
        color: "transparent"

        // Demande à PipeWire de nous tenir au courant du volume
        PwObjectTracker {
            objects: [ Pipewire.defaultAudioSink ]
        }

        // Demande à NetworkManager si on est connecté
        Process {
            id: verifReseau
            command: ["nmcli", "-t", "networking", "connectivity"]
            stdout: StdioCollector {
                onStreamFinished: ilot2.connecte = (text.trim() === "full")
            }
        }

        // Relance la vérification toutes les 5 secondes
        Timer {
            interval: 5000
            running: true
            repeat: true
            triggeredOnStart: true
            onTriggered: verifReseau.running = true
        }

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "#202227"

            Row {
                id: contenu2
                anchors.centerIn: parent
                spacing: 10

                // System tray : une icône par appli (Discord, Steam...)
                Repeater {
                    model: SystemTray.items

                    IconImage {
                        id: elementTray
                        required property SystemTrayItem modelData

                        implicitSize: 22
                        anchors.verticalCenter: parent.verticalCenter
                        source: elementTray.modelData.icon

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: (souris) => {
                                if (souris.button === Qt.LeftButton) {
                                    elementTray.modelData.activate()
                                } else if (elementTray.modelData.hasMenu) {
                                    const point = mapToItem(null, souris.x, souris.y)
                                    elementTray.modelData.display(ilot2, point.x, point.y)
                                }
                            }
                        }
                    }
                }

                // Réseau : un clic ouvre les paramètres réseau de KDE
                IconImage {
                    implicitSize: 22
                    anchors.verticalCenter: parent.verticalCenter
                    source: Quickshell.iconPath(ilot2.connecte ? "network-connect" : "network-disconnect")

                    MouseArea {
                        anchors.fill: parent
                        onClicked: Quickshell.execDetached(["systemsettings", "kcm_networkmanagement"])
                    }
                }

                // Icône du son : un clic coupe / remet le son
                IconImage {
                    implicitSize: 22
                    anchors.verticalCenter: parent.verticalCenter
                    source: Quickshell.iconPath(ilot2.sortie?.audio.muted ? "audio-volume-muted" : "audio-volume-high")

                    MouseArea {
                        anchors.fill: parent
                        onClicked: ilot2.sortie.audio.muted = !ilot2.sortie.audio.muted
                    }
                }

                // Le volume en pourcentage
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Math.round((ilot2.sortie?.audio.volume ?? 0) * 100) + " %"
                    color: "white"
                }
            }
        }
    }

    // ===================== Îlot 3 : l'horloge (tout au bout à droite) =====================
    PanelWindow {
        id: ilot3

        anchors.bottom: true
        anchors.right: true
        margins.bottom: 8
        margins.right: 8
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: 120
        implicitHeight: 46
        color: "transparent"

        SystemClock {
            id: horloge
            precision: SystemClock.Minutes
        }

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "#202227"

            Text {
                anchors.centerIn: parent
                text: Qt.formatDateTime(horloge.date, "HH:mm")
                color: "white"
                font.pixelSize: 16
            }
        }
    }

    // ===================== Les bulles de notification (au-dessus de l'îlot 2) =====================
    PanelWindow {
        visible: serveurNotifs.trackedNotifications.values.length > 0
        WlrLayershell.layer: WlrLayer.Overlay
        anchors.bottom: true
        anchors.right: true
        margins.bottom: 8 + 46 + 8
        margins.right: 8
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: 360
        implicitHeight: pileNotifs.height
        color: "transparent"

        Column {
            id: pileNotifs
            width: parent.width
            spacing: 8

            Repeater {
                model: serveurNotifs.trackedNotifications

                Rectangle {
                    id: bulle
                    required property var modelData

                    width: pileNotifs.width
                    height: contenuBulle.height + 24
                    radius: 14
                    color: "#202227"
                    border.color: "#3a3d45"

                    // Disparaît toute seule (10 s s'il y a des boutons, sinon 6 s)
                    Timer {
                        running: true
                        interval: bulle.modelData.actions.length > 0 ? 10000 : 6000
                        onTriggered: bulle.modelData.expire()
                    }

                    Column {
                        id: contenuBulle
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12
                        spacing: 6

                        // L'appli : icône + nom
                        Row {
                            spacing: 8

                            IconImage {
                                anchors.verticalCenter: parent.verticalCenter
                                implicitSize: 18
                                source: bulle.modelData.appIcon !== ""
                                    ? Quickshell.iconPath(bulle.modelData.appIcon, "dialog-information")
                                    : Quickshell.iconPath("dialog-information")
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: bulle.modelData.appName
                                color: "#8a8d96"
                                font.pixelSize: 12
                            }
                        }

                        // Le titre
                        Text {
                            width: parent.width - 20
                            text: bulle.modelData.summary
                            color: "white"
                            font.pixelSize: 14
                            font.bold: true
                            elide: Text.ElideRight
                        }

                        // Le texte
                        Text {
                            width: parent.width
                            visible: text !== ""
                            text: bulle.modelData.body
                            color: "#c8cad0"
                            font.pixelSize: 13
                            wrapMode: Text.WordWrap
                            maximumLineCount: 4
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }

                        // Les boutons (ex : « Voir »)
                        Row {
                            visible: bulle.modelData.actions.length > 0
                            spacing: 8
                            topPadding: 4

                            Repeater {
                                model: bulle.modelData.actions

                                Rectangle {
                                    id: boutonNotif
                                    required property var modelData

                                    width: texteBouton.width + 28
                                    height: 30
                                    radius: 8
                                    color: survolBoutonNotif.containsMouse ? "#6aa1ff" : "#4C8DFF"

                                    Text {
                                        id: texteBouton
                                        anchors.centerIn: parent
                                        text: boutonNotif.modelData.text
                                        color: "white"
                                        font.pixelSize: 13
                                        font.bold: true
                                    }

                                    MouseArea {
                                        id: survolBoutonNotif
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: boutonNotif.modelData.invoke()
                                    }
                                }
                            }
                        }
                    }

                    // Le petit ✕ pour fermer
                    Text {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 10
                        text: "✕"
                        color: survolFermerNotif.containsMouse ? "white" : "#8a8d96"
                        font.pixelSize: 13

                        MouseArea {
                            id: survolFermerNotif
                            anchors.fill: parent
                            anchors.margins: -6
                            hoverEnabled: true
                            onClicked: bulle.modelData.dismiss()
                        }
                    }
                }
            }
        }
    }

    // ===================== Aperçu des fenêtres (comme Windows 11) =====================
    PanelWindow {
        id: apercu

        visible: racine.apercuListe.length > 0
        WlrLayershell.layer: WlrLayer.Overlay
        anchors.bottom: true
        anchors.left: true
        margins.bottom: 8 + 46 + 8
        margins.left: Math.max(8, racine.apercuCentre - implicitWidth / 2)
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: rangeeApercu.width + 20
        implicitHeight: 170
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "#202227"

            // Garde l'aperçu ouvert tant que la souris est dessus
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onContainsMouseChanged: containsMouse ? chronoFermer.stop() : chronoFermer.restart()
            }

            Row {
                id: rangeeApercu
                anchors.centerIn: parent
                spacing: 10

                Repeater {
                    model: racine.apercuListe

                    Rectangle {
                        id: miniature
                        required property var modelData

                        width: 220
                        height: 150
                        radius: 10
                        color: survolMiniature.containsMouse ? "#2b2e35" : "transparent"

                        // Le titre de la fenêtre
                        Text {
                            id: titreMiniature
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: boutonFermer.left
                            anchors.margins: 8
                            text: miniature.modelData.titre
                            elide: Text.ElideRight
                            color: "white"
                            font.pixelSize: 12
                        }

                        // L'image en direct de la fenêtre
                        PipeWire.PipeWireSourceItem {
                            anchors.top: titreMiniature.bottom
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: 8
                            visible: demandeImage.nodeId > 0
                            nodeId: demandeImage.nodeId

                            TaskManager.ScreencastingRequest {
                                id: demandeImage
                                uuid: miniature.modelData.uuid
                            }
                        }

                        // Clic sur la miniature : affiche cette fenêtre
                        MouseArea {
                            id: survolMiniature
                            anchors.fill: parent
                            hoverEnabled: true
                            onContainsMouseChanged: if (containsMouse) chronoFermer.stop()
                            onClicked: {
                                taches.requestActivate(taches.makeModelIndex(miniature.modelData.ligne, miniature.modelData.enfant))
                                racine.apercuListe = []
                            }
                        }

                        // Le petit X pour fermer cette fenêtre
                        Rectangle {
                            id: boutonFermer
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 4
                            width: 22
                            height: 22
                            radius: 6
                            visible: survolMiniature.containsMouse || survolFermer.containsMouse
                            color: survolFermer.containsMouse ? "#c42b1c" : "#3a3d45"

                            Text {
                                anchors.centerIn: parent
                                text: "✕"
                                color: "white"
                                font.pixelSize: 12
                            }

                            MouseArea {
                                id: survolFermer
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    taches.requestClose(taches.makeModelIndex(miniature.modelData.ligne, miniature.modelData.enfant))
                                    racine.apercuListe = []
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ===================== Zone invisible : un clic en dehors ferme les menus =====================
    PanelWindow {
        visible: racine.menuOuvert || racine.menuContexte !== null
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: {
                racine.menuOuvert = false
                racine.menuContexte = null
            }
        }
    }

    // ===================== Menu du clic droit (épingler / quitter) =====================
    PanelWindow {
        visible: racine.menuContexte !== null
        WlrLayershell.layer: WlrLayer.Overlay
        anchors.bottom: true
        anchors.left: true
        margins.bottom: 8 + 46 + 8
        margins.left: Math.max(8, (racine.menuContexte?.centre ?? 0) - implicitWidth / 2)
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: 200
        implicitHeight: choixContexte.height + 12
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: 12
            color: "#282A31"
            border.color: "#3a3d45"

            Column {
                id: choixContexte
                anchors.centerIn: parent
                spacing: 2

                // Épingler / Désépingler
                Rectangle {
                    width: 188
                    height: 36
                    radius: 8
                    color: survolEpingler.containsMouse ? "#2b2e35" : "transparent"

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 10
                        spacing: 10

                        IconImage {
                            anchors.verticalCenter: parent.verticalCenter
                            implicitSize: 18
                            source: Quickshell.iconPath(racine.menuContexte?.epingle ? "window-unpin" : "window-pin")
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: racine.menuContexte?.epingle ? "Désépingler" : "Épingler"
                            color: "white"
                            font.pixelSize: 14
                        }
                    }

                    MouseArea {
                        id: survolEpingler
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            const choix = racine.menuContexte
                            if (choix.epingle) {
                                taches.requestRemoveLauncher(choix.url)
                            } else {
                                taches.requestAddLauncher(choix.url)
                            }
                            racine.menuContexte = null
                        }
                    }
                }

                // Quitter (seulement si l'appli est ouverte)
                Rectangle {
                    visible: racine.menuContexte?.ouverte ?? false
                    width: 188
                    height: 36
                    radius: 8
                    color: survolQuitter.containsMouse ? "#2b2e35" : "transparent"

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 10
                        spacing: 10

                        IconImage {
                            anchors.verticalCenter: parent.verticalCenter
                            implicitSize: 18
                            source: Quickshell.iconPath("window-close")
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Quitter"
                            color: "white"
                            font.pixelSize: 14
                        }
                    }

                    MouseArea {
                        id: survolQuitter
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            taches.requestClose(taches.makeModelIndex(racine.menuContexte.ligne))
                            racine.menuContexte = null
                        }
                    }
                }
            }
        }
    }

    // ===================== Menu Démarrer (au-dessus de l'îlot 1) =====================
    PanelWindow {
        visible: racine.menuOuvert
        WlrLayershell.layer: WlrLayer.Overlay
        anchors.bottom: true
        margins.bottom: 8 + 46 + 8
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: 500
        implicitHeight: 450
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "#202227"

            // Le nom de l'OS
            Text {
                id: titreMenu
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.topMargin: 12
                text: "MicrodowsOS"
                color: "white"
                font.pixelSize: 30
                font.bold: true
            }

            // La ligne sous le nom de l'OS
            Rectangle {
                id: ligneMenu
                anchors.top: titreMenu.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.topMargin: 12
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                height: 1
                color: "#3a3d45"
            }

            // La grille des applis (toutes, ou les résultats de la recherche)
            GridView {
                id: grille
                anchors.top: ligneMenu.bottom
                anchors.bottom: boutonAlim.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.topMargin: 10
                anchors.bottomMargin: 10
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                clip: true
                cellWidth: width / 5
                cellHeight: 92
                model: racine.applisFiltrees

                delegate: Item {
                    id: appli
                    required property var modelData

                    width: grille.cellWidth
                    height: grille.cellHeight

                    // Fond quand la souris passe dessus
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 4
                        radius: 10
                        color: survolAppli.containsMouse ? "#2b2e35" : "transparent"
                    }

                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 12
                        spacing: 6

                        IconImage {
                            anchors.horizontalCenter: parent.horizontalCenter
                            implicitSize: 40
                            source: Quickshell.iconPath(appli.modelData.icon, "application-x-executable")
                        }

                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: appli.modelData.name
                            color: "white"
                            font.pixelSize: 12
                        }
                    }

                    MouseArea {
                        id: survolAppli
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            appli.modelData.execute()
                            racine.menuOuvert = false
                        }
                    }
                }
            }

            // Aucun résultat
            Text {
                anchors.centerIn: grille
                visible: racine.applisFiltrees.length === 0
                text: "Aucune appli trouvée"
                color: "#8a8d96"
                font.pixelSize: 14
            }

            // En bas à gauche : le bouton d'alimentation
            IconImage {
                id: boutonAlim
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.bottomMargin: 16
                anchors.leftMargin: 20
                implicitSize: 26
                source: Quickshell.iconPath("system-shutdown")

                MouseArea {
                    anchors.fill: parent
                    onClicked: racine.alimOuverte = !racine.alimOuverte
                }
            }

            // En bas à droite : la photo de profil + le nom du compte
            Row {
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                anchors.bottomMargin: 12
                anchors.rightMargin: 20
                spacing: 10

                // La photo de profil, découpée en rond
                ClippingRectangle {
                    width: 32
                    height: 32
                    radius: 16
                    color: "#3a3d45"

                    Image {
                        anchors.fill: parent
                        cache: false
                        source: "file:///var/lib/AccountsService/icons/" + Quickshell.env("USER") + "?v=" + racine.versionPhoto
                        fillMode: Image.PreserveAspectCrop
                    }
                }

                // Le nom du compte
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Quickshell.env("USER")
                    color: "white"
                    font.pixelSize: 16
                }
            }

            // Le petit menu d'alimentation (au-dessus du bouton)
            Rectangle {
                visible: racine.alimOuverte
                z: 10
                anchors.bottom: boutonAlim.top
                anchors.left: parent.left
                anchors.bottomMargin: 10
                anchors.leftMargin: 12
                width: 200
                height: choixAlim.height + 12
                radius: 12
                color: "#282A31"
                border.color: "#3a3d45"

                Column {
                    id: choixAlim
                    anchors.centerIn: parent
                    spacing: 2

                    Repeater {
                        model: [
                            { texte: "Veille", icone: "system-suspend",
                              commande: ["systemctl", "suspend"] },
                            { texte: "Se déconnecter", icone: "system-log-out",
                              commande: ["dbus-send", "--session", "--type=method_call", "--dest=org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown.logout"] },
                            { texte: "Redémarrer", icone: "system-reboot",
                              commande: ["dbus-send", "--session", "--type=method_call", "--dest=org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown.logoutAndReboot"] },
                            { texte: "Éteindre", icone: "system-shutdown",
                              commande: ["dbus-send", "--session", "--type=method_call", "--dest=org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown.logoutAndShutdown"] }
                        ]

                        Rectangle {
                            id: option
                            required property var modelData

                            width: 188
                            height: 36
                            radius: 8
                            color: survolOption.containsMouse ? "#2b2e35" : "transparent"

                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                x: 10
                                spacing: 10

                                IconImage {
                                    anchors.verticalCenter: parent.verticalCenter
                                    implicitSize: 20
                                    source: Quickshell.iconPath(option.modelData.icone)
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: option.modelData.texte
                                    color: "white"
                                    font.pixelSize: 14
                                }
                            }

                            MouseArea {
                                id: survolOption
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    racine.menuOuvert = false
                                    Quickshell.execDetached(option.modelData.commande)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
