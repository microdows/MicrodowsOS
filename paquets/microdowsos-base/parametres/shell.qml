//@ pragma IconTheme breeze-dark
import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick
import Qt.labs.folderlistmodel

ShellRoot {
    FloatingWindow {
        id: fenetre
        title: "Paramètres"
        implicitWidth: 900
        implicitHeight: 600
        color: "#17181C"

        // Quand on ferme la fenêtre, l'appli s'arrête vraiment
        onVisibleChanged: if (!visible) Qt.quit()

        // La section affichée à droite
        // (on peut l'ouvrir directement sur une section : MICRODOWSOS_SECTION=maj)
        property string section: Quickshell.env("MICRODOWSOS_SECTION") || "barre"

        // Ouverte depuis la notification : on cherche tout de suite
        Component.onCompleted: if (section === "maj") rechercherMaj()

        // ===================== Les données =====================

        // Les infos de /etc/os-release
        property var infos: ({})

        FileView {
            path: "/etc/os-release"
            onLoaded: {
                const resultat = {}
                for (const ligne of text().split("\n")) {
                    const egal = ligne.indexOf("=")
                    if (egal > 0) {
                        resultat[ligne.slice(0, egal)] = ligne.slice(egal + 1).replace(/"/g, "")
                    }
                }
                fenetre.infos = resultat
            }
        }

        // Les applis épinglées (le même fichier que la barre)
        FileView {
            id: fichierEpingles
            path: Quickshell.env("HOME") + "/.config/microdowsos/epingles.json"
            watchChanges: true
            onFileChanged: reload()

            JsonAdapter {
                id: epingles
                property list<string> applis: []
            }
        }

        // Toutes les applis installées (sauf les cachées), triées par nom
        property var applis: Array.from(DesktopEntries.applications.values)
            .filter(a => !a.noDisplay)
            .sort((a, b) => a.name.localeCompare(b.name))

        // Retrouve une appli à partir de son épinglage ("applications:xxx.desktop")
        function appliDepuisEpingle(epingle) {
            const id = epingle.replace("applications:", "").replace(".desktop", "")
            return DesktopEntries.byId(id)
        }

        // Le son
        property var sortie: Pipewire.defaultAudioSink

        PwObjectTracker {
            objects: [ Pipewire.defaultAudioSink ]
        }

        // ===== Mises à jour =====
        property var listeMaj: []          // les paquets à mettre à jour
        property string etatMaj: "Appuie sur « Rechercher » pour vérifier."
        property string iconeMaj: "system-software-update"   // l'icône à côté du message
        property bool rechercheEnCours: false
        property bool majEnCours: false
        property string derniereLigne: ""  // ce que pacman est en train de faire

        // Rechercher les mises à jour (sans droits administrateur)
        Process {
            id: verifMaj
            command: ["checkupdates"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const lignes = text.trim() === "" ? [] : text.trim().split("\n")
                    fenetre.listeMaj = lignes
                    fenetre.etatMaj = lignes.length === 0
                        ? "Ton système est à jour."
                        : lignes.length + " mise(s) à jour disponible(s)."
                    fenetre.iconeMaj = lignes.length === 0 ? "update-none" : "update-high"
                    fenetre.rechercheEnCours = false
                }
            }
        }

        function rechercherMaj() {
            fenetre.rechercheEnCours = true
            fenetre.etatMaj = "Recherche en cours…"
            fenetre.iconeMaj = "view-refresh"
            verifMaj.running = true
        }

        // Installer les mises à jour (pkexec affiche la fenêtre de mot de passe)
        Process {
            id: installMaj
            command: ["pkexec", "pacman", "-Syu", "--noconfirm"]
            stdout: SplitParser {
                onRead: (ligne) => fenetre.derniereLigne = ligne
            }
            onExited: (code) => {
                fenetre.majEnCours = false
                fenetre.derniereLigne = ""
                if (code === 0) {
                    fenetre.etatMaj = "Mise à jour terminée."
                    fenetre.iconeMaj = "update-none"
                    fenetre.listeMaj = []
                } else {
                    fenetre.etatMaj = "La mise à jour a été annulée ou a échoué."
                    fenetre.iconeMaj = "dialog-error"
                }
            }
        }

        function installerMaj() {
            fenetre.majEnCours = true
            fenetre.etatMaj = "Mise à jour en cours… Ne pas éteindre l'ordinateur."
            fenetre.iconeMaj = "download"
            installMaj.running = true
        }

        // Les notes de version (le fichier livré par le paquet microdowsos-base)
        FileView {
            id: notesVersion
            path: "/usr/share/microdowsos/maj.txt"
            watchChanges: true
            onFileChanged: reload()
            onLoaded: fenetre.notes = text()
        }
        property string notes: ""

        // Le fond d'écran choisi (pour l'afficher en bleu)
        property string fondChoisi: ""

        // ===================== La liste des sections (à gauche) =====================
        Rectangle {
            id: menuGauche
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            width: 230
            color: "#202227"

            Flickable {
                anchors.fill: parent
                anchors.margins: 12
                contentHeight: listeSections.height
                clip: true

                Column {
                    id: listeSections
                    width: parent.width
                    spacing: 4

                    // Un petit titre de groupe
                    Text {
                        text: "MICRODOWSOS"
                        color: "#8a8d96"
                        font.pixelSize: 11
                        font.bold: true
                        leftPadding: 12
                        bottomPadding: 4
                    }

          			// Les Section
                    Repeater {
                        model: [
                            { cle: "barre", texte: "Barre des tâches", icone: "preferences-system-windows" },
                            { cle: "fond", texte: "Fond d'écran", icone: "preferences-desktop-wallpaper" },
                            { cle: "son", texte: "Son et musique", icone: "preferences-desktop-sound" },
                            { cle: "maj", texte: "Mises à jour", icone: "system-software-update" },
                            { cle: "apropos", texte: "À propos", icone: "help-about" }
                        ]

                        BoutonSection {
                            required property var modelData
                            texte: modelData.texte
                            icone: modelData.icone
                            choisi: fenetre.section === modelData.cle
                            onClique: fenetre.section = modelData.cle
                        }
                    }

                    Item { width: 1; height: 12 }

                    Text {
                        text: "SYSTÈME"
                        color: "#8a8d96"
                        font.pixelSize: 11
                        font.bold: true
                        leftPadding: 12
                        bottomPadding: 4
                    }

                    // Les sections système : elles ouvrent la page de KDE correspondante
                    Repeater {
                        model: [
                            { texte: "Wi-Fi et réseau", icone: "network-wireless", page: "kcm_networkmanagement" },
                            { texte: "Bluetooth", icone: "preferences-system-bluetooth", page: "kcm_bluetooth" },
                            { texte: "Écrans", icone: "preferences-desktop-display", page: "kcm_kscreen" },
                            { texte: "Énergie", icone: "preferences-system-power-management", page: "kcm_powerdevilprofilesconfig" },
                            { texte: "Clavier", icone: "preferences-desktop-keyboard", page: "kcm_keyboard" },
                            { texte: "Souris", icone: "preferences-desktop-mouse", page: "kcm_mouse" },
                            { texte: "Utilisateurs", icone: "system-users", page: "kcm_users" },
                            { texte: "Date et heure", icone: "preferences-system-time", page: "kcm_clock" },
                            { texte: "Langue et région", icone: "preferences-desktop-locale", page: "kcm_regionandlang" }
                        ]

                        BoutonSection {
                            required property var modelData
                            texte: modelData.texte
                            icone: modelData.icone
                            choisi: false
                            externe: true
                            onClique: Quickshell.execDetached(["kcmshell6", modelData.page])
                        }
                    }
                }
            }
        }

        // ===================== Le contenu (à droite) =====================
        Item {
            id: contenu
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: menuGauche.right
            anchors.right: parent.right

            // ===== Barre des tâches =====
            Item {
                anchors.fill: parent
                anchors.margins: 30
                visible: fenetre.section === "barre"

                Text {
                    id: titreBarre
                    text: "Barre des tâches"
                    color: "white"
                    font.pixelSize: 24
                    font.bold: true
                }

                Text {
                    id: sousTitreBarre
                    anchors.top: titreBarre.bottom
                    anchors.topMargin: 6
                    text: "Les applis épinglées dans l'îlot 1. Les changements s'appliquent tout de suite."
                    color: "#8a8d96"
                    font.pixelSize: 13
                }

                // Les applis épinglées
                Column {
                    id: listeEpingles
                    anchors.top: sousTitreBarre.bottom
                    anchors.topMargin: 20
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: epingles.applis

                        Rectangle {
                            id: ligneEpingle
                            required property string modelData
                            required property int index
                            property var appli: fenetre.appliDepuisEpingle(modelData)

                            width: listeEpingles.width
                            height: 44
                            radius: 10
                            color: "#202227"

                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                x: 12
                                spacing: 12

                                IconImage {
                                    anchors.verticalCenter: parent.verticalCenter
                                    implicitSize: 24
                                    source: Quickshell.iconPath(ligneEpingle.appli?.icon ?? "", "application-x-executable")
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: ligneEpingle.appli?.name ?? ligneEpingle.modelData
                                    color: "white"
                                    font.pixelSize: 14
                                }
                            }

                            // Bouton « Retirer »
                            PetitBouton {
                                anchors.right: parent.right
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                texte: "Retirer"
                                onClique: {
                                    const liste = Array.from(epingles.applis)
                                    liste.splice(ligneEpingle.index, 1)
                                    epingles.applis = liste
                                    fichierEpingles.writeAdapter()
                                }
                            }
                        }
                    }
                }

                // Ajouter une appli
                Text {
                    id: titreAjouter
                    anchors.top: listeEpingles.bottom
                    anchors.topMargin: 24
                    text: "Ajouter une appli"
                    color: "white"
                    font.pixelSize: 16
                    font.bold: true
                }

                ListView {
                    anchors.top: titreAjouter.bottom
                    anchors.topMargin: 10
                    anchors.bottom: parent.bottom
                    width: parent.width
                    clip: true
                    spacing: 4
                    model: fenetre.applis.filter(a => !epingles.applis.includes("applications:" + a.id + ".desktop"))

                    delegate: Rectangle {
                        id: ligneAjout
                        required property var modelData

                        width: ListView.view.width
                        height: 38
                        radius: 8
                        color: survolAjout.containsMouse ? "#2b2e35" : "transparent"

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            x: 12
                            spacing: 12

                            IconImage {
                                anchors.verticalCenter: parent.verticalCenter
                                implicitSize: 20
                                source: Quickshell.iconPath(ligneAjout.modelData.icon, "application-x-executable")
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: ligneAjout.modelData.name
                                color: "white"
                                font.pixelSize: 13
                            }
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: "+ Épingler"
                            color: "#4C8DFF"
                            font.pixelSize: 13
                            visible: survolAjout.containsMouse
                        }

                        MouseArea {
                            id: survolAjout
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                const liste = Array.from(epingles.applis)
                                liste.push("applications:" + ligneAjout.modelData.id + ".desktop")
                                epingles.applis = liste
                                fichierEpingles.writeAdapter()
                            }
                        }
                    }
                }
            }

            // ===== Fond d'écran =====
            Item {
                anchors.fill: parent
                anchors.margins: 30
                visible: fenetre.section === "fond"

                Text {
                    id: titreFond
                    text: "Fond d'écran"
                    color: "white"
                    font.pixelSize: 24
                    font.bold: true
                }

                Text {
                    id: sousTitreFond
                    anchors.top: titreFond.bottom
                    anchors.topMargin: 6
                    text: "La collection MicrodowsOS. Le fond choisi s'applique au bureau et à l'écran de verrouillage."
                    color: "#8a8d96"
                    font.pixelSize: 13
                }

                // Les images du dossier de la collection
                FolderListModel {
                    id: collection
                    folder: "file:///usr/share/wallpapers/MicrodowsOS"
                    nameFilters: ["*.jpg", "*.jpeg", "*.png"]
                    showDirs: false
                }

                GridView {
                    id: grilleFonds
                    anchors.top: sousTitreFond.bottom
                    anchors.topMargin: 20
                    anchors.bottom: parent.bottom
                    width: parent.width
                    clip: true
                    cellWidth: width / 3
                    cellHeight: cellWidth * 0.66
                    model: collection

                    delegate: Item {
                        id: vignette
                        required property string fileName
                        required property string filePath

                        width: grilleFonds.cellWidth
                        height: grilleFonds.cellHeight

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 6
                            radius: 12
                            color: fenetre.fondChoisi === vignette.filePath ? "#4C8DFF"
                                 : survolFond.containsMouse ? "#3a3d45" : "transparent"

                            ClippingRectangle {
                                anchors.fill: parent
                                anchors.margins: 3
                                radius: 10
                                color: "#202227"

                                Image {
                                    anchors.fill: parent
                                    source: "file://" + vignette.filePath
                                    fillMode: Image.PreserveAspectCrop
                                    sourceSize.width: 400
                                    asynchronous: true
                                }

                                // Le nom du fond, en bas de la vignette
                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: 26
                                    color: "#99000000"

                                    Text {
                                        anchors.centerIn: parent
                                        text: vignette.fileName.replace(/\.[^.]+$/, "")
                                        color: "white"
                                        font.pixelSize: 12
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: survolFond
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                fenetre.fondChoisi = vignette.filePath
                                // Le bureau
                                Quickshell.execDetached(["plasma-apply-wallpaperimage", vignette.filePath])
                                // L'écran de verrouillage
                                Quickshell.execDetached(["kwriteconfig6", "--file", "kscreenlockerrc",
                                    "--group", "Greeter", "--group", "Wallpaper", "--group", "org.kde.image",
                                    "--group", "General", "--key", "Image", "file://" + vignette.filePath])
                            }
                        }
                    }
                }
            }

            // ===== Son et musique =====
            Item {
                anchors.fill: parent
                anchors.margins: 30
                visible: fenetre.section === "son"

                Text {
                    id: titreSon
                    text: "Son et musique"
                    color: "white"
                    font.pixelSize: 24
                    font.bold: true
                }

                // Le volume
                Rectangle {
                    id: carteVolume
                    anchors.top: titreSon.bottom
                    anchors.topMargin: 20
                    width: parent.width
                    height: 90
                    radius: 12
                    color: "#202227"

                    Text {
                        x: 16
                        y: 14
                        text: "Volume"
                        color: "white"
                        font.pixelSize: 14
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        y: 14
                        text: Math.round((fenetre.sortie?.audio.volume ?? 0) * 100) + " %"
                        color: "#8a8d96"
                        font.pixelSize: 14
                    }

                    // Bouton muet
                    IconImage {
                        id: boutonMuet
                        x: 16
                        y: 48
                        implicitSize: 24
                        source: Quickshell.iconPath(fenetre.sortie?.audio.muted ? "audio-volume-muted" : "audio-volume-high")

                        MouseArea {
                            anchors.fill: parent
                            onClicked: fenetre.sortie.audio.muted = !fenetre.sortie.audio.muted
                        }
                    }

                    // Le curseur de volume (fait maison, aux couleurs de MicrodowsOS)
                    Item {
                        id: curseur
                        anchors.left: boutonMuet.right
                        anchors.leftMargin: 14
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: boutonMuet.verticalCenter
                        height: 24

                        property real valeur: fenetre.sortie?.audio.volume ?? 0

                        // Le rail gris
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            height: 6
                            radius: 3
                            color: "#3a3d45"
                        }

                        // La partie bleue (le volume actuel)
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width * Math.min(curseur.valeur, 1)
                            height: 6
                            radius: 3
                            color: "#4C8DFF"
                        }

                        // Le rond qu'on attrape
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            x: parent.width * Math.min(curseur.valeur, 1) - width / 2
                            width: 18
                            height: 18
                            radius: 9
                            color: "white"
                        }

                        MouseArea {
                            anchors.fill: parent
                            function regler(souris) {
                                if (!fenetre.sortie) return
                                fenetre.sortie.audio.volume = Math.max(0, Math.min(1, souris.x / width))
                            }
                            onPressed: (souris) => regler(souris)
                            onPositionChanged: (souris) => regler(souris)
                        }
                    }
                }

                // La sortie son utilisée
                Rectangle {
                    id: carteSortie
                    anchors.top: carteVolume.bottom
                    anchors.topMargin: 12
                    width: parent.width
                    height: 56
                    radius: 12
                    color: "#202227"

                    Text {
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Sortie"
                        color: "white"
                        font.pixelSize: 14
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: fenetre.sortie?.description ?? "Aucune"
                        color: "#8a8d96"
                        font.pixelSize: 13
                        elide: Text.ElideRight
                        width: parent.width * 0.6
                        horizontalAlignment: Text.AlignRight
                    }
                }

                // La musique des Paramètres (à venir)
                Rectangle {
                    anchors.top: carteSortie.bottom
                    anchors.topMargin: 12
                    width: parent.width
                    height: 70
                    radius: 12
                    color: "#202227"

                    Text {
                        x: 16
                        y: 14
                        text: "Musique des Paramètres"
                        color: "white"
                        font.pixelSize: 14
                    }

                    Text {
                        x: 16
                        y: 40
                        text: "Bientôt : une musique d'ambiance pendant que tu règles ton OS."
                        color: "#8a8d96"
                        font.pixelSize: 12
                    }
                }
            }

            // ===== Mises à jour =====
            Item {
                anchors.fill: parent
                anchors.margins: 30
                visible: fenetre.section === "maj"

                Text {
                    id: titreMaj
                    text: "Mises à jour"
                    color: "white"
                    font.pixelSize: 24
                    font.bold: true
                }

                Text {
                    id: sousTitreMaj
                    anchors.top: titreMaj.bottom
                    anchors.topMargin: 6
                    text: (fenetre.infos.NAME ?? "") + " " + (fenetre.infos.VERSION ?? "")
                        + " · Version " + (fenetre.infos.VERSION_ID ?? "") + " Bêta"
                    color: "#8a8d96"
                    font.pixelSize: 13
                }

                // La carte d'état + les boutons
                Rectangle {
                    id: carteEtat
                    anchors.top: sousTitreMaj.bottom
                    anchors.topMargin: 20
                    width: parent.width
                    height: 76
                    radius: 12
                    color: "#202227"

                    // L'icône de l'état (à jour, recherche, erreur…)
                    IconImage {
                        id: iconeEtat
                        anchors.left: parent.left
                        anchors.leftMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        implicitSize: 32
                        source: Quickshell.iconPath(fenetre.iconeMaj, "system-software-update")
                    }

                    Column {
                        anchors.left: iconeEtat.right
                        anchors.leftMargin: 12
                        anchors.right: boutonsMaj.left
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4

                        Text {
                            width: parent.width
                            text: fenetre.etatMaj
                            color: "white"
                            font.pixelSize: 14
                            elide: Text.ElideRight
                        }

                        // Ce que pacman fait en ce moment (pendant la mise à jour)
                        Text {
                            width: parent.width
                            visible: fenetre.majEnCours
                            text: fenetre.derniereLigne
                            color: "#8a8d96"
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }

                    Row {
                        id: boutonsMaj
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        BoutonAction {
                            texte: "Rechercher"
                            principal: false
                            actif: !fenetre.rechercheEnCours && !fenetre.majEnCours
                            onClique: fenetre.rechercherMaj()
                        }

                        BoutonAction {
                            texte: "Mettre à jour"
                            principal: true
                            visible: fenetre.listeMaj.length > 0
                            actif: !fenetre.majEnCours
                            onClique: fenetre.installerMaj()
                        }
                    }
                }

                // La liste des paquets à mettre à jour
                Column {
                    id: listeMajAffichee
                    anchors.top: carteEtat.bottom
                    anchors.topMargin: 12
                    width: parent.width
                    spacing: 4

                    Repeater {
                        model: fenetre.listeMaj

                        Rectangle {
                            id: lignePaquet
                            required property string modelData
                            // "microdowsos-base 0.0-3 -> 0.0-4"  →  nom + versions
                            property var morceaux: modelData.split(" ")

                            width: listeMajAffichee.width
                            height: 34
                            radius: 8
                            color: lignePaquet.morceaux[0].startsWith("microdowsos") ? "#1e2a44" : "#202227"

                            Text {
                                x: 14
                                anchors.verticalCenter: parent.verticalCenter
                                text: lignePaquet.morceaux[0]
                                color: "white"
                                font.pixelSize: 13
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.rightMargin: 14
                                anchors.verticalCenter: parent.verticalCenter
                                text: (lignePaquet.morceaux[1] ?? "") + "  →  " + (lignePaquet.morceaux[3] ?? "")
                                color: "#8a8d96"
                                font.pixelSize: 12
                            }
                        }
                    }
                }

                // Les notes de version
                Text {
                    id: titreNotes
                    anchors.top: listeMajAffichee.bottom
                    anchors.topMargin: 20
                    text: "Notes de version"
                    color: "white"
                    font.pixelSize: 16
                    font.bold: true
                }

                Rectangle {
                    anchors.top: titreNotes.bottom
                    anchors.topMargin: 10
                    width: parent.width
                    height: notesTexte.height + 28
                    radius: 12
                    color: "#202227"

                    Text {
                        id: notesTexte
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 14
                        text: fenetre.notes.trim() || "Aucune note de version."
                        color: "#c8cad0"
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                }
            }

            // ===== À propos =====
            Column {
                anchors.centerIn: parent
                visible: fenetre.section === "apropos"
                spacing: 8

                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    source: "file:///usr/share/microdowsos/logo.png"
                    width: 180
                    height: 180
                    mipmap: true
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: (fenetre.infos.NAME ?? "") + " " + (fenetre.infos.VERSION ?? "")
                    color: "white"
                    font.pixelSize: 28
                    font.bold: true
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Version " + (fenetre.infos.VERSION_ID ?? "") + " Bêta"
                    color: "#8a8d96"
                    font.pixelSize: 16
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "microdowsOS " + (fenetre.infos.BUILD_ID ?? "")
                    color: "#8a8d96"
                    font.pixelSize: 14
                }
            }
        }
    }
}
