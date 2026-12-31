![Total Download](https://img.shields.io/github/downloads/DantSu/Telmi-story-teller/total.svg) [![v1.10.4 download](https://img.shields.io/github/downloads/DantSu/Telmi-story-teller/1.10.4/total.svg)](https://github.com/DantSu/Telmi-story-teller/releases/tag/1.10.4)

<p align="center"><img src="https://dantsu.com/files/Telmi_1280.png" alt="Telmi OS splash screen" /></p>

# Telmi - An open source story teller and MP3 player for Miyoo Mini

Telmi OS is an open source story teller and lite MP3 player for Miyoo Mini and Miyoo Mini Plus.
Telmi OS is for children 3~4 years old and older.

The story teller is compatible with stories exported from [STUdio](https://github.com/DantSu/studio).

[Learn more about Telmi](https://telmi.fr)

## Installation

Download the latest version of [Telmi Sync](https://telmi.fr/#download) and install Telmi OS on your SD card from Telmi Sync.

# Add stories and music on Telmi OS

<p align="center"><img src="https://dantsu.com/files/Telmi_MiyooPC.jpg" alt="Telmi OS - Telmi Sync" /></p>

Download the latest version of [Telmi Sync](https://telmi.fr/#download) and install it (Supported OS : Windows, MacOS, Linux).
Then plug SD card of Telmi OS on your computer, it will be reconized by Telmi Sync. You can now transfer stories and music to Telmi OS.

# Buttons roles

<p align="center"><img src="https://telmi.fr/img/miyoo-screen-stories-en.png" alt="Telmi OS - buttons roles selecting story" /><img src="https://telmi.fr/img/miyoo-screen-story-en.png" alt="Telmi OS - buttons roles reading story" /><img src="https://telmi.fr/img/miyoo-screen-music-en.png" alt="Telmi OS - buttons roles playing music" /><img src="https://telmi.fr/img/miyoo-screen-album-en.png" alt="Telmi OS - buttons roles selecting music album" /></p>

# Dossiers de catégories (Category folders)

Telmi OS supporte le regroupement des histoires en **dossiers virtuels par catégorie**, configurables individuellement depuis Telmi Sync :

- **Stockage sûr et rétro-compatible** : toutes les histoires restent **à plat** dans `/mnt/SDCARD/Stories/` (les sauvegardes FAH `/Saves/Stories/` et FLAM `/Saves/Flam/` sont intactes, et aucune donnée n'est supprimée par une version officielle de Telmi Sync).
- **Configuration** :
  - `/mnt/SDCARD/Categories/config.json` : définit quelles catégories apparaissent en dossier (`"grouped": true`), leur sous-dossier de médias (`"dir"`) et leur libellé audio personnalisé éventuel (`"label"`).
  - `/mnt/SDCARD/Categories/<dir>/title.png` *(optionnel, 640×480)* : image du dossier (repli automatique sur la couverture de la 1re histoire si absente).
  - `/mnt/SDCARD/Categories/<dir>/title.mp3` *(optionnel)* : annonce vocale du dossier.
  - Paramètre global `"storyGroupByCategory"` dans `/mnt/SDCARD/Saves/.parameters` (activé par défaut).
- **Commandes sur la console** :
  - Les dossiers activés apparaissent **en premier à la racine** avec un badge indiquant le nombre d'histoires (en vue simple comme en vue mosaïque 3×3).
  - **`A` / `B`** : ouvrir le dossier sélectionné.
  - **`X` / `Y`** : revenir à la racine depuis un dossier.

# Youtube videos

### Visitez notre chaîne Youtube pour découvrir et tout apprendre sur les fonctionnalités de Telmi

<p align="center"><a href="https://www.youtube.com/@Telmi-x2w" target="_blank"><img src="https://dantsu.com/files/Telmi_Youtube.png" alt="Vidéo d'installation et d'utilisation de Telmi OS et Telmi Sync" width="340" /></a></p>

# Discord

Tu parles français et tu veux discuter avec moi ? Demander de l'aide ? Poser des questions ?
Rendez vous sur le discord de [Telmi](https://discord.gg/ZTA5FyERbg).
