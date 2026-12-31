# Outils GitHub de Nestor

Le builder installe les modules publics github-app et vault-issuer en
version v0.0.1 sans identifiants GitHub. Depuis la racine du dépôt, avec
accès aux images de base Vegito, lancer la construction locale.

```sh
make images VEGITO_DOCKER_IMAGES_RELEASE_TARGET=vegito-nestor
```

L’image fournit nestor-github et nestor-vault. Elle ne démarre aucun émetteur.
Pour activer le helper Git, ajouter docker-compose.github.yml aux fichiers
Compose habituels et définir NESTOR_GITHUB_DIR sur le répertoire de sortie
privé de Nestor sur tmpfs. Monter uniquement ce répertoire en lecture seule.
Le compte Nestor doit pouvoir lire installation.json (0600) après mapping UID.
Ne jamais monter de clé privée ni de fichiers AppRole.

Le helper cible https://github.com/vegito-app/production-lab.git et requiert
le chemin HTTPS complet. Contrôler les règles Git locales et éviter les conflits
avec GIT_CONFIG_COUNT. Tout processus pouvant lire le fichier peut utiliser
le jeton jusqu’à expiration.
