# Vigie

Application mobile de pilotage d'un homelab (Flutter, Android). Tableau de bord,
actions sur les conteneurs Docker, et pense-bête de commandes.

Le dépôt ne contient **aucun secret** : ni adresse de serveur, ni jeton. Ces
valeurs sont saisies au premier lancement et stockées dans le coffre chiffré du
téléphone, déverrouillé par empreinte.

## Écrans
- **Tableau de bord** — hôte, uptime, charge, RAM, conteneurs, stockage.
- **Actions** — démarrer / arrêter / redémarrer chaque conteneur.
- **Pense-bête** — liste de commandes éditable, copie en un tap.

## Mise à jour automatique (OTA)
L'appli consulte la dernière *Release* GitHub ; si une version plus récente
existe, elle propose de la télécharger. L'APK n'est installé que si son
empreinte SHA-256 correspond au fichier `SHA256SUMS` publié, et Android exige
la même signature que l'appli déjà installée.

## Publier une version
1. Incrémenter `version:` dans `pubspec.yaml` (ex. `1.0.1+2`).
2. Pousser un tag `vX.Y.Z` (ou lancer le workflow manuellement).
3. La CI build, signe et publie la Release.

### Signature (recommandée avant de compter sur l'OTA)
Ajouter ces *secrets* au dépôt (Settings → Secrets → Actions) :
`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`,
`ANDROID_KEY_PASSWORD`. Sans eux, l'APK est signé en debug (installable pour
tester, mais la clé doit rester stable d'une version à l'autre pour l'OTA).
