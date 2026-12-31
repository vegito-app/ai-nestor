# Outils GitHub de Nestor

Depuis la racine du dépôt, sur un builder de confiance avec accès aux images
de base Vegito, fournir le chemin absolu d’un fichier netrc dédié à github.com,
hors du contexte Docker, mode 0600. Utiliser un accès en lecture aux deux
dépôts privés github-app et vault-issuer. Le chemin ci-dessous est un exemple.

```sh
export NESTOR_GITHUB_NETRC=/run/user/$(id -u)/nestor-build.netrc
make images VEGITO_DOCKER_IMAGES_RELEASE_TARGET=vegito-nestor
```

Bake monte ce fichier comme secret BuildKit uniquement pour les deux
installations Go épinglées dans le Dockerfile. Le cache Go du builder
contient du code privé. En CI, fournir le même secret avec accès inter-dépôts
avant le build. Ne pas placer les identifiants dans le dépôt ou les arguments.

L’image fournit nestor-github et nestor-vault. Elle ne démarre aucun émetteur.
Pour activer le helper Git, ajouter docker-compose.github.yml aux fichiers
Compose habituels et définir NESTOR_GITHUB_DIR sur le répertoire de sortie
privé de Nestor sur tmpfs. Monter uniquement ce répertoire en lecture seule.
Le compte Nestor doit pouvoir lire installation.json (0600) après mapping UID.
Ne jamais monter de clé privée, de fichiers AppRole ou le secret de build.

Le helper cible https://github.com/vegito-app/production-lab.git et requiert
le chemin HTTPS complet. Contrôler les règles Git locales et éviter les conflits
avec GIT_CONFIG_COUNT. Tout processus pouvant lire le fichier peut utiliser
le jeton jusqu’à expiration.
