# MicrodowsOS

**Un OS universel, gratuit, léger, simple et joli.**

MicrodowsOS est un système d'exploitation fait maison par **Microdows**. Il est basé sur Arch Linux et KDE Plasma, avec sa propre barre des tâches, ses propres Paramètres, son installateur et son système de mises à jour.

> **Version actuelle : MicrodowsOS 0.1 Weed (Bêta)**, build `microdowsOS0,1`.
> C'est la toute première bêta publique. Elle sert à vérifier que tout marche, sur le plus de PC possible. Il reste des bugs, et vos retours aideront à les corriger.

---

## Télécharger

L'ISO se télécharge sur **[os.microdows.fr](https://os.microdows.fr)**. Toutes les versions, anciennes comprises, restent disponibles sur **[os.microdows.fr/build](https://os.microdows.fr/build/)**.

Elle n'est pas sur GitHub : elle fait 2,5 Go, et GitHub limite les fichiers à 2 Go.

---

## Ce que MicrodowsOS promet

| Promesse | État |
|---|---|
| Un OS **gratuit**, **léger** (environ 5,6 Go installé) et **simple** | Disponible (0.1) |
| Marche sur les **anciens PC**, sans **TPM 2.0** | Disponible (0.1) |
| S'installe **seul ou à côté de Windows** | Disponible (0.1) |
| **Ultra personnalisable** : fonds d'écran, applis épinglées, thèmes KDE (couleurs, icônes, polices) | Disponible (0.1) |
| **Personnalisation de la barre et des îlots** (couleurs, taille, position…) | Prévu : bêtas suivantes |
| **Glassmorphism** et nouveau style partout | Prévu : Beta 2 |
| **Traductions** (anglais en premier) | Prévu : bêtas suivantes |
| **Paramètres MicrodowsOS** qui remplacent ceux de KDE | Prévu : bêtas suivantes |
| **Applis et jeux Windows** (Wine / Proton) | Prévu : 1.0 |
| **Applis Android** (Waydroid) | Prévu : 1.x |
| **Applis Mac**, en aperçu (Darling) | Prévu : 2.0 |
| Jeux avec anti-triche | **Non promis** : ça dépend de chaque jeu et de son éditeur |

---

## Configuration conseillée

| | Minimum | Conseillé |
|---|---|---|
| Processeur | 64 bits (x86_64) | 2 cœurs ou plus |
| Mémoire (RAM) | 4 Go | 8 Go |
| Disque | 15 Go | 30 Go ou plus |
| Démarrage | UEFI ou BIOS | UEFI |

Avec 2 Go de RAM, le live démarre, mais l'installation peut se figer.

**Langue :** la Beta 1 est **en français uniquement** (clavier AZERTY par défaut). L'installateur propose déjà les autres langues et claviers, mais la barre et les Paramètres sont encore en français.

**Mac :** MicrodowsOS n'est pas prévu pour les Mac. Le Wi-Fi des anciens iMac ne fonctionne pas, par exemple.

---

## Installer

1. Télécharge l'ISO sur [os.microdows.fr](https://os.microdows.fr).
2. Mets-la sur une clé USB (8 Go ou plus) :
   - sur Windows avec **[Rufus](https://rufus.ie)** : choisis l'ISO, puis **« Écrire en mode Image DD »** quand Rufus le demande ;
   - Ventoy ne démarre pas cette ISO pour le moment.
3. Dans le BIOS/UEFI du PC, **désactive le Secure Boot**.
4. Démarre sur la clé USB. Le bureau MicrodowsOS s'ouvre, et l'installateur se lance tout seul.
5. Choisis **« Effacer le disque »** (MicrodowsOS seul) ou **« Installer à côté »** (à côté de Windows), puis suis les étapes.
6. Redémarre et retire la clé. Si tu as gardé Windows, un menu te laisse choisir le système au démarrage.

⚠️ **Fais une sauvegarde de tes fichiers avant d'installer.** C'est une bêta.

---

## Mises à jour

Les mises à jour arrivent par **Paramètres → Mises à jour**, et une notification prévient quand il y en a une. Pas besoin de réinstaller pour passer d'une bêta à la suivante.

Les paquets MicrodowsOS sont signés avec cette clé :

```
5E2E 3B76 89B8 FEF5 6B9A  073B BA19 F593 4340 051F
```

Dépôt de paquets : `https://os.microdows.fr/repo`

---

## Problèmes connus (0.1)

- **Heure avec Windows** : en double démarrage, l'heure peut être fausse au démarrage. MicrodowsOS la corrige dès qu'il est connecté à Internet ; celle de Windows peut rester décalée.
- **Notes de version** : on ne peut pas encore les faire défiler, donc la fin du texte est coupée.
- **Version dans les Paramètres** : après une mise à jour, l'ancien numéro reste affiché jusqu'au prochain redémarrage.
- **Menus de démarrage de la clé USB** : ils affichent encore « Arch Linux ».
- **Très vieux PC** : sur certaines cartes graphiques anciennes, MicrodowsOS peut être lent.
- **Fuseau horaire** : l'installateur propose New York par défaut. Clique sur ta région sur la carte.

Tu as trouvé un bug ? Ouvre une **Issue** sur ce dépôt, avec ton modèle de PC et ce qui s'est passé.

---

## Contenu de ce dépôt

| Dossier | Contenu |
|---|---|
| `paquets/microdowsos-base/` | Tout MicrodowsOS : la barre, les Paramètres, l'identité (nom, logos, fonds d'écran), les réglages système |
| `paquets/microdowsos-keyring/` | La clé qui sert à vérifier les mises à jour |
| `iso/` | La recette de l'ISO (archiso) et la configuration de l'installateur (Calamares) |

---

## Fait avec l'aide de l'IA

Pour être transparent :
- **Le projet, les idées, le design, les choix et tous les tests sur de vraies machines** sont de Microdows.
- **Le code** (barre, Paramètres, paquets, ISO) a été écrit avec un petit peu avec l'aide de **Claude**.

---

## Basé sur

MicrodowsOS n'existerait pas sans ces projets libres :
[Arch Linux](https://archlinux.org) · [KDE Plasma](https://kde.org/plasma-desktop) · [Quickshell](https://quickshell.org) · [Calamares](https://calamares.io) · [archiso](https://gitlab.archlinux.org/archlinux/archiso)

MicrodowsOS est un projet indépendant. Ce n'est pas un projet officiel d'Arch Linux ni de KDE.

---

## Licence

MicrodowsOS est sous licence **[GNU GPL v3.0](LICENSE)**. Tu peux l'utiliser, le modifier et le partager, à condition de **citer MicrodowsOS**, de **publier ton code** et de garder **la même licence**.

Les fichiers repris d'archiso et de Calamares restent sous leur licence d'origine (GPL v3.0).

Le **nom « MicrodowsOS »** et ses **logos** ne sont pas couverts par la licence : ils ne peuvent pas être utilisés pour un autre projet.

---

*MicrodowsOS 0.1 Weed par Microdows.*
