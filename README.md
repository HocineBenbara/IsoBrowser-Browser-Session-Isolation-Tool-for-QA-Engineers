# IsoBrowser

Ouvrez en un double-clic une session navigateur **vierge et isolée** (Chrome, Edge ou Firefox), à la manière d'un contexte Playwright, pour vos tests manuels.

## Fonctionnalités

- Choix du navigateur parmi ceux installés
- Profil temporaire neuf à chaque session : aucun cookie, cache, historique ni extension personnelle
- Plusieurs sessions en parallèle (ex. : un admin et un client connectés en même temps)
- Option de navigation privée
- Suppression automatique du profil après la fermeture du navigateur
- Aucune installation, aucun droit administrateur

## Utilisation

1. Téléchargez `IsoBrowser.cmd` et placez-le dans un dossier permanent.
2. Double-cliquez dessus (une console peut apparaître un très court instant).
3. Choisissez le navigateur et l'adresse, puis cliquez sur **Open session**.
4. Facultatif : cliquez sur **Create desktop shortcut** pour obtenir un raccourci avec icône. Si vous déplacez le `.cmd`, recréez le raccourci.

L'interface de l'outil est en anglais.

## Cas d'usage QA

- Reproduire un bogue avec un état propre
- Vérifier un parcours « premier visiteur » (bannière de cookies, connexion)
- Comparer le comportement entre navigateurs
- Tester plusieurs rôles utilisateurs côte à côte

## Sécurité et limites

- Isole les **données de navigation**. Ce n'est **pas** un bac à sable de sécurité : n'y ouvrez pas de sites malveillants.
- Les stratégies d'entreprise (GPO) s'appliquent toujours. Sur un poste professionnel, Edge peut se connecter automatiquement au compte Windows.
- Si vous fermez la fenêtre IsoBrowser avant le navigateur, le profil est nettoyé au prochain lancement.
- Les profils se trouvent dans `%TEMP%\iso-browser`.
- `IsoBrowser.cmd` utilise `-ExecutionPolicy Bypass` pour ce seul processus. Lisez le fichier avant de l'exécuter.
- Outil de test manuel : il n'automatise pas le navigateur.

## Prérequis

Windows 10 ou 11, PowerShell 5.1, et au moins un des trois navigateurs.
