// MicrodowsOS : disposition du bureau au premier démarrage
// Aucun panneau : la barre MicrodowsOS (Quickshell) les remplace.

var bureaux = desktops();

for (var i = 0; i < bureaux.length; i++) {
    bureaux[i].wallpaperPlugin = "org.kde.image";
    bureaux[i].currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    bureaux[i].writeConfig("Image", "file:///usr/share/wallpapers/MicrodowsOS/Weed.jpg");
}
