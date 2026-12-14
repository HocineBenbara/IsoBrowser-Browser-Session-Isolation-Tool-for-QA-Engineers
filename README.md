# IsoBrowser — Browser Session Isolation Tool for QA Engineers

[English](#english) | [Français](#français) | [Screenshots / Captures d’écran](#screenshots--captures-décran)

![Platform](https://img.shields.io/badge/Platform-Windows%2010%20%2F%2011-blue) ![PowerShell](https://img.shields.io/badge/PowerShell-5.1-5391FE) ![QA](https://img.shields.io/badge/QA-Manual%20Testing-0D9488)

## English

Launch a **fresh, isolated browser session** (Chrome, Edge or Firefox) with a double-click, similar to a Playwright browser context, for manual testing.

### Features

- Select from installed browsers
- Fresh temporary profile for every session: no personal cookies, cache, history or extensions
- Multiple parallel sessions (e.g., an administrator and a customer signed in simultaneously)
- Private browsing option
- Automatic profile cleanup after the browser closes
- No installation or administrator privileges required

### Getting started

1. Download `IsoBrowser.cmd` and place it in a permanent folder.
2. Double-click it (a console window may appear briefly).
3. Select the browser and enter the address, then click **Open session**.
4. Optional: click **Create desktop shortcut** to create a shortcut with an icon. If you move the `.cmd` file, recreate the shortcut.

The application interface is in English.

### QA use cases

- Reproduce a bug from a clean state
- Verify a first-time visitor journey (cookie banner, sign-in)
- Compare behavior across browsers
- Test multiple user roles side by side

### Security and limitations

- Isolates **browser data**. It is **not** a security sandbox: do not open malicious websites with it.
- Enterprise policies (GPOs) still apply. On a corporate computer, Edge may automatically sign in to the Windows account.
- If you close IsoBrowser before the browser, the profile is cleaned up on the next launch.
- Profiles are stored in `%TEMP%\iso-browser`.
- `IsoBrowser.cmd` uses `-ExecutionPolicy Bypass` for this process only. Review the file before running it.
- This is a manual testing tool: it does not automate the browser.

### Requirements

Windows 10 or 11, PowerShell 5.1, and at least one of the three supported browsers.

---

## Français

Ouvrez en un double-clic une session navigateur **vierge et isolée** (Chrome, Edge ou Firefox), à la manière d'un contexte Playwright, pour vos tests manuels.

### Fonctionnalités

- Choix du navigateur parmi ceux installés
- Profil temporaire neuf à chaque session : aucun cookie, cache, historique ni extension personnelle
- Plusieurs sessions en parallèle (ex. : un admin et un client connectés en même temps)
- Option de navigation privée
- Suppression automatique du profil après la fermeture du navigateur
- Aucune installation, aucun droit administrateur

### Utilisation

1. Téléchargez `IsoBrowser.cmd` et placez-le dans un dossier permanent.
2. Double-cliquez dessus (une console peut apparaître un très court instant).
3. Choisissez le navigateur et l'adresse, puis cliquez sur **Open session**.
4. Facultatif : cliquez sur **Create desktop shortcut** pour obtenir un raccourci avec icône. Si vous déplacez le `.cmd`, recréez le raccourci.

L'interface de l'outil est en anglais.

### Cas d'usage QA

- Reproduire un bogue avec un état propre
- Vérifier un parcours « premier visiteur » (bannière de cookies, connexion)
- Comparer le comportement entre navigateurs
- Tester plusieurs rôles utilisateurs côte à côte

### Sécurité et limites

- Isole les **données de navigation**. Ce n'est **pas** un bac à sable de sécurité : n'y ouvrez pas de sites malveillants.
- Les stratégies d'entreprise (GPO) s'appliquent toujours. Sur un poste professionnel, Edge peut se connecter automatiquement au compte Windows.
- Si vous fermez la fenêtre IsoBrowser avant le navigateur, le profil est nettoyé au prochain lancement.
- Les profils se trouvent dans `%TEMP%\iso-browser`.
- `IsoBrowser.cmd` utilise `-ExecutionPolicy Bypass` pour ce seul processus. Lisez le fichier avant de l'exécuter.
- Outil de test manuel : il n'automatise pas le navigateur.

### Prérequis

Windows 10 ou 11, PowerShell 5.1, et au moins un des trois navigateurs.

---

## Screenshots / Captures d’écran

<!-- Add the PNG files to screenshots/ before uncommenting the image references below. -->
<!--
### Main interface / Interface principale
![Main interface / Interface principale](screenshots/main-interface.png)

### Browser selection / Sélection du navigateur
![Browser selection / Sélection du navigateur](screenshots/browser-selection.png)

### Active sessions / Sessions actives
![Active sessions / Sessions actives](screenshots/active-sessions.png)

### Browser management / Gestion des navigateurs
![Browser management / Gestion des navigateurs](screenshots/browser-management.png)
-->

## Author / Auteur

Hocine Benbara — QA & Test Automation

Portfolio: https://hocine.ca/
