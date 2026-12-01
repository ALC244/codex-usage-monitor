<p align="center">
  <img src="windows/assets/codex-status.svg" width="64" height="64" alt="Icône Codex Status">
</p>

<h1 align="center">Codex Status</h1>
<p align="center"><strong>Votre consommation Codex, dans une petite fenêtre Windows.</strong></p>
<p align="center">Interface monochrome · Zone de notification · Données locales</p>

<p align="center">
  <img alt="Windows 10 et 11 x64" src="https://img.shields.io/badge/Windows-10%20%2F%2011%20x64-202020?style=flat-square">
  <img alt="Node.js 18 ou plus" src="https://img.shields.io/badge/Node.js-%E2%89%A5%2018-202020?style=flat-square">
  <a href="LICENSE"><img alt="Licence MIT" src="https://img.shields.io/badge/Licence-MIT-202020?style=flat-square"></a>
</p>

**Codex Status** affiche les quotas utilisés, les pourcentages restants et les prochaines remises à zéro, sans quitter votre bureau Windows. Les barres se remplissent au fil de votre consommation.

Ce fork ajoute une application **Windows native WPF** au projet [codex-usage-monitor de harveyxiacn](https://github.com/harveyxiacn/codex-usage-monitor). Le CLI, les hooks et la version Electron d’origine sont conservés. Il s’agit d’un projet communautaire indépendant, sans affiliation à OpenAI.

<p align="center">
  <img src="docs/images/codex-status-windows.jpg" width="476" alt="Codex Status : interface monochrome avec consommation sur 5 heures et 7 jours">
</p>
<p align="center"><em>Capture réelle de l’application en mode démonstration. Les valeurs sont fictives ; aucune donnée de compte n’est utilisée.</em></p>

## Fonctionnalités

| Fonction | Ce que vous obtenez |
| --- | --- |
| **Consommation visible** | Pourcentage utilisé et barre qui se remplit ; le restant apparaît en second plan. |
| **Fenêtres de quota** | Cartes distinctes pour les fenêtres fournies par Codex, notamment 5 heures et 7 jours lorsqu’elles sont présentes. |
| **Remise à zéro** | Date, heure locale et temps restant jusqu’à l’échéance annoncée. |
| **Zone de notification** | Icône monochrome près de l’horloge, réouverture au clic et menu « Quitter ». |
| **Fermeture discrète** | La croix et le bouton Réduire masquent la fenêtre ; le suivi reste actif. |
| **Toujours visible** | Option pour garder la fenêtre au-dessus des autres applications. |
| **Démarrage Windows** | Lancement réduit à l’ouverture de session, sur activation explicite. |
| **Instance unique** | Relancer l’application rappelle la fenêtre existante au lieu de créer un doublon. |
| **Actualisation** | Relecture automatique toutes les 5 secondes et bouton d’actualisation manuelle. |
| **Plusieurs conversations** | Sélection du relevé de quota le plus récent parmi les sessions locales, sans additionner les pourcentages. |
| **Relevés périmés** | Mention « relevé ancien » après 15 minutes ; attente d’un nouveau relevé après l’échéance. |
| **Sortie JSON** | Commande indépendante pour intégrer les quotas à un autre outil local. |

## Installation rapide

### Prérequis

- Windows 10 ou 11 **x64** avec Windows PowerShell 5.1 et .NET Framework 4.7.2 ou ultérieur.
- **Node.js 18 ou plus**, installé dans le PATH. Le runtime de certaines installations de Codex est également détecté automatiquement.
- Des sessions Codex locales contenant des événements de quota ; les comptes ou modes qui ne fournissent pas ces événements restent en attente.

La fenêtre native ne nécessite **ni Electron ni installation npm**. Le dépôt contient les sources : le petit lanceur `.exe` se compile localement avec le compilateur .NET Framework de Windows.

```powershell
git clone https://github.com/ALC244/codex-usage-monitor.git
cd codex-usage-monitor
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Build-Launcher.ps1
.\windows\CodexStatus.exe
```

Les scripts de lancement `windows/Lancer Codex Status.cmd` et `windows/Lancer Codex Status.vbs` sont aussi disponibles. Aucun droit administrateur n’est requis pour l’usage normal.

Conservez l’exécutable avec les fichiers du projet : il charge l’interface et le lecteur présents dans ce dossier. Le paramètre `ExecutionPolicy Bypass` des commandes ci-dessus s’applique au processus lancé ; il ne modifie pas la stratégie PowerShell globale de Windows.

## Utilisation au quotidien

- **Actualiser** relit immédiatement les relevés locaux.
- **Toujours visible** garde la fenêtre au premier plan.
- **Croix / Réduire** masque la fenêtre en conservant l’icône près de l’horloge.
- **Clic gauche sur l’icône** affiche la fenêtre.
- **Clic droit → Quitter** arrête l’application et le lecteur de journaux.

Windows peut ranger l’icône dans les icônes masquées de la zone de notification.

### Raccourci Bureau et démarrage Windows

Pour créer le raccourci Bureau et activer le démarrage automatique :

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Install-Shortcuts.ps1
```

Pour gérer uniquement le démarrage à l’ouverture de session :

```powershell
# Activer : l’application démarre réduite dans la zone de notification.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Set-Autostart.ps1 -Action Enable

# Vérifier l’état.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Set-Autostart.ps1 -Action Status

# Désactiver.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Set-Autostart.ps1 -Action Disable
```

Ces commandes agissent sur les raccourcis de l’utilisateur courant. Aucun service Windows n’est installé. Si vous déplacez le dossier, recréez les raccourcis depuis son nouvel emplacement.

### Mode démonstration

```powershell
.\windows\CodexStatus.exe --demo
```

Ce mode affiche des valeurs fictives, identifiées « DÉMO », sans lire les sessions ni démarrer le lecteur Node. Il permet de découvrir l’interface et de produire des captures sans exposer de données réelles. Sa fenêtre se ferme complètement avec la croix.

## Comment les quotas sont lus

Le lecteur parcourt les fichiers JSONL de `sessions` et `archived_sessions`, dans `CODEX_HOME` ou, par défaut, `%USERPROFILE%/.codex`. Il extrait les événements `token_count` contenant `rate_limits` et retient le relevé le plus récent selon sa date. Les différentes catégories de quotas sont conservées séparément.

**Ce sont des instantanés locaux, pas une interrogation en direct du compte.** Le bouton Actualiser relit les fichiers ; il ne demande pas de nouvelles données au serveur.

- Les durées de fenêtre viennent des relevés. Un quota journalier distinct n’est pas calculé lorsqu’il n’est pas fourni.
- Une consommation effectuée sur une autre machine n’apparaît que lorsqu’un nouveau relevé local la reflète.
- Après une échéance de remise à zéro, le pourcentage devient « — » jusqu’au prochain relevé. L’application n’invente pas une consommation remise à 0 %.
- Si plusieurs comptes partagent le même dossier Codex, le compte associé à un ancien relevé n’est pas garanti. Utilisez un `CODEX_HOME` distinct par compte.
- Une modification du format des journaux par Codex peut nécessiter une adaptation du lecteur.

## Confidentialité

Le suivi natif fonctionne localement : **aucun appel réseau, aucune télémétrie, aucune clé API à fournir et aucune requête au modèle**. Il ne lit pas `auth.json`.

Les journaux de conversation sont parcourus localement pour en extraire les quotas ; seuls les champs de quota nécessaires sont transmis à l’interface. Les fichiers d’authentification, les sessions réelles, les logs, les chemins locaux du runtime et les raccourcis sont exclus de Git. La capture de ce README utilise exclusivement des données de démonstration.

Les informations affichées et la sortie JSON peuvent toutefois révéler votre consommation : vérifiez vos captures avant de les partager. Plus de détails dans le [guide Windows](README.fr.md).

## Sortie JSON et développement

```powershell
# Un instantané.
node bin/codex-quota.js

# Un objet JSON par ligne, toutes les 5 secondes.
node bin/codex-quota.js --watch

# Un autre dossier de données Codex.
node bin/codex-quota.js --codex-home "C:\chemin\vers\.codex"

# Tests Node, sans dépendance npm.
node --test test/*.test.js

# Test de la fenêtre avec des données de démonstration.
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File windows/Codex-Status.ps1 -SmokeTest -Demo
```

Le JSON distingue `generatedAt` (date de lecture), `observedAt` (date du relevé), `usedPercent`, `remainingPercent`, `expired` et `stale`. En mode `--watch`, une ligne reçue sur stdin déclenche une relecture ; fermer stdin arrête le lecteur.

### Organisation

| Dossier | Rôle |
| --- | --- |
| `windows/` | Fenêtre WPF, lanceur C#, icônes et installation des raccourcis. |
| `lib/quota.js` | Lecteur incrémental des relevés de quota. |
| `bin/codex-quota.js` | Commande JSON utilisée par la fenêtre. |
| `test/` | Tests du lecteur, du CLI et du projet d’origine ; données de test synthétiques. |
| `desktop/` | Application Electron d’origine, optionnelle. |
| `hooks/`, `.codex-plugin/` | Intégration Codex CLI d’origine. |
| `docs/` | Documentation et capture de démonstration. |

## Projet d’origine et licence

Ce fork est basé sur **[harveyxiacn/codex-usage-monitor](https://github.com/harveyxiacn/codex-usage-monitor)**. L’application Windows native, le lecteur dédié aux quotas et les outils de démarrage ont été ajoutés dans ce fork. La documentation du CLI et d’Electron est conservée dans [docs/UPSTREAM.md](docs/UPSTREAM.md).

Distribué sous **[licence MIT](LICENSE)**. Le copyright et les mentions de licence du projet d’origine sont conservés.
