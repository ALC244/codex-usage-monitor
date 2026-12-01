# Codex Status — fenêtre Windows

Cette adaptation de [codex-usage-monitor](https://github.com/harveyxiacn/codex-usage-monitor)
affiche les **pourcentages utilisés**, une **barre qui se remplit** et les **dates de remise à zéro** dans une petite fenêtre Windows native.
L’interface utilise uniquement le noir, le blanc et le gris. Le restant figure en information secondaire.
Elle utilise PowerShell/WPF et Node.js, sans Electron, serveur, clé API ni dépendance npm à installer.
Le code et la licence MIT du projet d’origine sont conservés ; sa dernière révision lors de cette adaptation est
[`cdca9e5`, du 8 octobre 2026](https://github.com/harveyxiacn/codex-usage-monitor/commit/cdca9e5540052157e4456cfdba358cceefc1400d).

## Ouvrir la fenêtre

Double-cliquer sur **`windows/CodexStatus.exe`** (lanceur compilé localement). La fenêtre s’ouvre sans console.
Les raccourcis **`windows/Lancer Codex Status.vbs`** et **`windows/Lancer Codex Status.cmd`** sont également disponibles.
Depuis un clone du dépôt où l’exécutable n’est pas encore compilé :

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Build-Launcher.ps1
```

Le compilateur .NET Framework intégré à Windows suffit ; aucune installation de SDK n’est nécessaire.

Prérequis : Windows avec Windows PowerShell 5.1 (inclus dans Windows) et Node.js 18 ou plus.
Le lanceur recherche d’abord Node dans le PATH, puis le chemin local mémorisé lors de la compilation,
puis le runtime fourni par l’application Codex installée.
Si une mise à jour supprime le runtime mémorisé, recompiler le lanceur depuis Codex ou installer Node.js.
Les installations Codex qui ne fournissent pas ce runtime nécessitent une installation séparée de Node.js.

- **Toujours visible** garde la fenêtre au-dessus des autres applications.
- **Réduire** masque la fenêtre ; cliquer sur son icône près de l’horloge pour la retrouver.
- **La croix** masque la fenêtre et laisse le suivi actif dans la zone de notification.
- **Quitter**, dans le menu de l’icône près de l’horloge, arrête complètement l’application et son lecteur.
- Relancer le lanceur affiche la fenêtre existante ; aucune seconde instance n’est créée.
- **Actualiser** relit immédiatement les journaux. La relecture automatique a lieu toutes les cinq secondes.

Les dates utilisent l’heure locale de Windows. L’application n’installe aucun service.

## Au démarrage de Windows

Pour créer également un raccourci sur le Bureau et activer le démarrage réduit :

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Install-Shortcuts.ps1
```

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Set-Autostart.ps1 -Action Enable
```

Cette commande crée un raccourci **Codex Status** dans le dossier Démarrage de l’utilisateur courant.
Il lance l’application avec `--start-minimized` : l’icône apparaît près de l’horloge, sans ouvrir la fenêtre.
Selon les réglages Windows, elle peut être rangée dans les icônes masquées.
Cliquer dessus ou relancer `CodexStatus.exe` pour afficher la fenêtre.
Le dossier du projet doit rester accessible au même emplacement.

Pour vérifier ou désactiver :

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Set-Autostart.ps1 -Action Status
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Set-Autostart.ps1 -Action Disable
```

## Ce que les chiffres signifient

Le lecteur consulte uniquement les fichiers JSONL de `CODEX_HOME/sessions` et `CODEX_HOME/archived_sessions`,
ou ceux de `%USERPROFILE%/.codex` si `CODEX_HOME` n’est pas défini.
Il retient le dernier événement de quota **selon sa date**, parmi toutes les conversations locales,
et conserve séparément chaque identifiant de quota fourni par Codex.
Les pourcentages de plusieurs conversations ne sont jamais additionnés.

Les fenêtres viennent des données : sur la machine vérifiée le 29 novembre 2026, elles sont de **5 heures** et **7 jours**.
Ce ne sont pas des compteurs de messages ou des budgets en euros. Les journaux examinés ne fournissent pas de quota distinct par jour.

**Le relevé est un instantané, pas une interrogation en direct du compte.** L’application montre sa date sur chaque carte.
Un relevé de plus de quinze minutes porte la mention « relevé ancien ».
Après l’échéance de remise à zéro, le pourcentage passe à « — », avec la dernière consommation en rappel,
jusqu’à ce que Codex écrive un nouveau relevé. Aucune nouvelle consommation à 0 % n’est inventée.
La consommation faite depuis une autre machine reste invisible tant qu’un relevé local ne l’a pas reflétée.

Le premier chargement parcourt les journaux existants ; les relectures suivantes lisent seulement les ajouts.
Le lecteur ignore les longues lignes de plus de 1 Mio et ne publie que les champs de quota.
Il ne lit pas `auth.json`, n’envoie aucune conversation et n’effectue aucun appel réseau ou modèle.
En cas de changement de compte dans le même `CODEX_HOME`, les journaux ne permettent pas de garantir
l’identité du compte du relevé : attendre une nouvelle activité Codex ou utiliser un dossier `CODEX_HOME` distinct par compte.

## JSON pour une autre intégration

```powershell
node bin/codex-quota.js
node bin/codex-quota.js --watch
node bin/codex-quota.js --codex-home "C:\chemin\vers\.codex"
```

`--watch` produit un objet JSON par ligne toutes les cinq secondes. Une ligne reçue sur stdin déclenche une relecture.
Fermer stdin arrête le processus. Le JSON distingue `generatedAt` (lecture du moniteur), `observedAt` (relevé Codex),
`remainingPercent` (inconnu après échéance), `lastRemainingPercent`, `expired` et `stale`.

## Intégration Codex et suite possible

Dans le **CLI**, la commande officielle [`/statusline`](https://developers.openai.com/codex/cli/slash-commands)
permet déjà d’afficher les limites dans le pied du terminal. Cela ne configure pas la fenêtre de l’application Codex.

Pour une évolution interrogeant le compte au lieu de lire un instantané local, le protocole officiel
[Codex App Server](https://developers.openai.com/codex/app-server) documente `account/rateLimits/read`
et `account/usage/read` (activité en tokens et éventuels totaux journaliers).
Cette version utilise uniquement les journaux. Elle ne modifie pas la configuration de Codex.

Une version Docker demanderait de monter ces journaux depuis la machine qui exécute Codex et de fournir une interface
consultable dans un navigateur. La fenêtre native évite ce service intermédiaire pour cet usage Windows.

## Vérifier le projet

```powershell
node --test test/*.test.js
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File windows/Codex-Status.ps1 -SmokeTest
```

Le test WPF ouvre brièvement la vraie fenêtre, reçoit et affiche un relevé, puis ferme la fenêtre et son lecteur.
Les commandes CLI et la version Electron du projet d’origine restent disponibles ; voir [README.md](README.md).
