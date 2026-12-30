# GitHub Apps de Nestor et de Mission Control

Ce guide décrit une activation future par les administrateurs. Les tests
locaux n'ont besoin ni de Vault ni de compte GitHub. Les deux émetteurs
doivent tourner dans des contextes de confiance distincts, hors du poste
de développement et hors de l'exporter. Aucun PAT.

## 1. Créer deux Apps privées sous vegito-app

Dans les paramètres de l'organisation, ouvrir Developer settings, GitHub Apps,
New GitHub App. Choisir deux noms disponibles, la page d'accueil du projet,
l'installation sur ce compte uniquement, sans webhook, événement, OAuth
utilisateur ni device flow. Ne créer aucun client secret. Laisser tous les
droits organisation et compte à None. Sous Repository permissions, appliquer
la matrice suivante. Metadata read est automatique.

| Permission | AI-Nestor | Metrics collector |
|---|---|---|
| Contents | Read and write | Read-only |
| Pull requests | Read and write | None |
| Checks | Read-only | None |
| Actions | Read-only | Read-only |
| Metadata | Read-only | Read-only |
| Issues, Workflows et tout le reste | None | None |

Dans chaque App, relever **App ID** dans General. Dans Install App choisir
vegito-app puis **Only select repositories**. Relever **Installation ID**
dans l'URL de configuration de cette installation, après `/installations/`.
Ne pas intervertir ces deux nombres ni les deux Apps.

- Développeur, seulement `production-lab` pour la branche staging, les PR et
  la lecture des checks. Ne pas contourner les protections de branches.
  L'intégration ne permet pas de publier des modifications de workflows GitHub.
  Aucun besoin identifié pour Issues ou Workflows write. Une telle évolution
  exigerait une revue distincte du code, des permissions et de l'installation.
- Collecteur, seulement les dépôts dont les tuiles sont voulues. Pilote proposé
  sur `metrics` qui a un workflow nommé Vegito Release. Faire approuver la liste
  finale. Reprendre les mêmes noms courts dans REPOSITORIES. Ne pas déduire
  de la présence du subtree que tous les dépôts doivent être suivis.

Références GitHub sur [l'enregistrement](https://docs.github.com/en/apps/creating-github-apps/registering-a-github-app/registering-a-github-app),
[la signature](https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/generating-a-json-web-token-jwt-for-a-github-app)
et [les jetons d'installation](https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/generating-an-installation-access-token-for-a-github-app).

## 2. Vérifier la propriété Vault et provisionner hors Terraform

Suivre d'abord `modules/github_apps/README.md` de lab-infra. Confirmer les
montages, les droits hérités, l'état de référence et l'absence de doublon.
Le cas nominal utilise les AppRoles `ai-nestor` et `metrics-collector`.
Si un rôle existant est retenu, son identité doit correspondre à la politique
du profil et ses fichiers de connexion sont ceux du rôle existant. Ne pas
activer l'instance Terraform correspondante sans revue de propriété.

Sur un poste d'administration de confiance, session Vault courte, TLS vérifié,
sans capture d'écran, trace shell, journal HTTP, presse-papiers synchronisé ni
historique de commandes sensibles, préparer un répertoire privé tmpfs pour
le téléchargement. Dans General de chaque App, Generate a private key.
Enregistrer le PEM directement en RAM, mode 0600, sans copie dans Git, le
chat, Terraform, une image ou un volume de profil. Répéter ce bloc séparément
pour chaque App, avec PROFILE valant ai-nestor ou metrics-collector, APP_ID et
INSTALLATION_ID les identifiants numériques et PEM le chemin local privé.
Ces variables sont locales au shell. Aucune ne contient le PEM.

```sh
set +x
umask 077
case "$PROFILE" in ai-nestor|metrics-collector) ;; *) exit 1 ;; esac
vault kv put -mount=secret -cas=0 "lab/github-apps/$PROFILE" \
  app_id="${APP_ID:?}" installation_id="${INSTALLATION_ID:?}" private_key=- \
  < "${PEM:?}" >/dev/null
```

Le contrôle CAS refuse d'écraser une entrée existante. Vérifier le succès puis
supprimer le téléchargement temporaire. Ne jamais relire le contenu pour
valider. Pour une rotation, générer une deuxième clé, utiliser le numéro
courant de version obtenu par l'administrateur via les métadonnées pour CAS,
forcer un renouvellement, vérifier le service puis révoquer l'ancienne clé.
Traiter les anciennes versions KV selon les règles de rétention.
Voir [Vault KV put](https://developer.hashicorp.com/vault/docs/commands/kv/put).

## 3. Amorcer et superviser chaque émetteur

Compiler sur Linux avec `make nestor-github-test nestor-github-build`.
Installer le binaire vérifié dans `/usr/local/bin/nestor-github` et le modèle
`nestor-github@.service` dans le répertoire systemd de l'hôte émetteur. Utiliser
un compte non privilégié dédié `github-<profil>` par service. Synchroniser les
horloges, rendre les certificats de confiance disponibles au système et
autoriser seulement le Vault HTTPS attendu et api.github.com. L'émetteur
n'utilise ni proxy implicite ni redirection. VAULT_ADDR est l'origine HTTPS
sans barre finale ni chemin. Ce code cible la racine Vault.

Créer deux répertoires frères par profil, sur tmpfs privé sans swap non chiffré,
mode 0700, appartenant au compte émetteur, avec parents protégés. Les recréer
avant démarrage après chaque redémarrage hôte. Uniquement les sorties sont
montées dans les consommateurs, **jamais** les entrées. Tenir compte du mapping
d'UID du moteur de conteneurs. Si les UID ne peuvent pas être isolés, ne pas
assouplir les droits. Prévoir un canal privé de livraison adapté avant activation.

Fichiers de configuration systemd réservés à l'administrateur, sans secrets,
dans `/etc/nestor-github/<profil>.conf`. Remplacer l'origine d'exemple.

```ini
VAULT_ADDR=https://vault.example.invalid
REPOSITORIES=production-lab
```

Pour metrics-collector utiliser `REPOSITORIES=metrics` pour le pilote ou une
liste approuvée séparée par des espaces. Aucun joker. Le profil développeur
ne prend que production-lab.

Exemple de bootstrap local **à exécuter manuellement** avec l'identité
d'administration habilitée sur l'hôte de confiance. Préparer PROFILE et ROLE
au préalable. ROLE vaut normalement PROFILE. Le compte du service doit pouvoir
lire les fichiers. Utiliser un canal d'injection protégé (par exemple réponse
Vault enveloppée à usage unique) si l'administrateur est sur un autre hôte.
Ne jamais envoyer le SecretID sur une messagerie. Exécuter dans un sous-shell
protégé, redirections déjà en place, sans journalisation des sorties.

```sh
(
  set +x
  set -eu
  umask 077
  case "$PROFILE" in ai-nestor|metrics-collector) ;; *) exit 1 ;; esac
  case "$ROLE" in ''|*[!a-zA-Z0-9_-]*) exit 1 ;; esac
  input="/run/github-input-$PROFILE"
  output="/run/github-output-$PROFILE"
  account="github-$PROFILE"
  test "$(stat -f -c %T /run)" = tmpfs
  install -d -m 0700 -o "$account" "$input" "$output"
  tmp=$(mktemp -d "$input/.rotate.XXXXXXXX")
  trap 'rm -f "$tmp/role_id" "$tmp/secret_id"; rmdir "$tmp"' EXIT
  vault read -field=role_id "auth/approle/role/$ROLE/role-id" > "$tmp/role_id"
  vault write -field=secret_id -f "auth/approle/role/$ROLE/secret-id" > "$tmp/secret_id"
  for name in role_id secret_id; do
    test -s "$tmp/$name"
    chown "$account" "$tmp/$name"
    mv -f "$tmp/$name" "$input/$name"
  done
)
```

Conserver les accessors de révocation côté administrateur par la procédure
Vault du lab. Démarrer chaque instance après bootstrap. Un émetteur relit
ses deux fichiers à chaque renouvellement. **Remplacer le SecretID avant
24 h**, par exemple toutes les 12 h, puis révoquer l'ancien par accessor.
C'est une tâche opérateur indépendante. Pour une exploitation autonome,
prévoir un distributeur de SecretIDs approuvé ou une identité machine gérée.
Ne jamais déléguer l'émission de SecretIDs au développeur ou au collecteur.
Voir [AppRole](https://developer.hashicorp.com/vault/docs/auth/approle).

L'émetteur lit son unique entrée KV avec un jeton Vault valable pour une
requête. Il signe en mémoire un JWT RS256 (iat −60 s, exp +540 s), demande
explicitement la liste des dépôts et les permissions, vérifie les droits
retournés et remplace atomiquement `installation.json` en 0600 dans
`/run/github-output-<profil>`. Le fichier contient uniquement le profil,
le jeton court et expires_at. Renouvellement cinq minutes avant expiration,
nouvelle tentative après une minute en cas d'échec distant. Les lecteurs
refusent les jetons à moins de 30 secondes de l'échéance. Surveiller les
erreurs génériques et la fraîcheur du fichier sans imprimer son contenu.
Une panne persistante ferme les accès à expiration. Une révocation anticipée
peut nécessiter le redémarrage immédiat de l'émetteur. Aucun repli personnel.

## 4. Activer les consommateurs

Nestor est privilégié et monte les workspaces. Limiter l'activation à un poste
de confiance, isoler les émetteurs du domaine de privilèges du poste. Un
processus capable de lire le fichier peut utiliser le jeton jusqu'à expiration.
Un montage en lecture seule n'empêche pas sa lecture par le même UID.
Ajouter l'overlay `docker-compose.github.yml` aux fichiers habituels avec
`NESTOR_GITHUB_DIR=/run/github-output-ai-nestor` sur l'hôte. Distribuer
uniquement ce répertoire si l'émetteur est distant. L'image desktop fournit
gh dans /usr/bin. Le helper est construit dans l'image commune.

Dans un dépôt de confiance, contrôler les hooks, remotes, extraheaders,
réécritures URL et paramètres locaux. Désactiver les traces et les helpers
précédents pour chaque commande. Exemple de validation ultérieure en lecture
seule, sans changer la configuration globale.

```sh
env -i PATH=/usr/local/bin:/usr/bin:/bin HOME=/nonexistent \
  GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_TERMINAL_PROMPT=0 \
  GIT_ASKPASS=/bin/false git -c credential.helper= \
  -c 'credential.helper=/usr/local/bin/nestor-github credential' \
  -c credential.useHttpPath=true -c http.followRedirects=false \
  -c http.extraHeader= ls-remote https://github.com/vegito-app/production-lab.git HEAD
nestor-github gh pr list
nestor-github gh run list
```

Pour un push autorisé ultérieurement, conserver le même préfixe et remplacer
ls-remote et ses arguments par push, l'URL HTTPS exacte et le refspec approuvé.
Le helper répond uniquement au protocole Git via pipe. Ne pas appeler get
ou git credential fill manuellement. store et erase ne conservent rien.
Le wrapper [gh](https://cli.github.com/manual/gh_help_environment) donne
GH_TOKEN seulement au processus enfant, dans un environnement filtré et
une configuration temporaire vide. Il accepte aussi `pr view NUMERO`,
`run view NUMERO` et `pr create --base main --head BRANCHE --title TITRE --body TEXTE`
dans cet ordre, après publication de la branche. Aucune commande auth, aucun
hôte de substitution. Des requêtes GraphQL de certaines versions de gh
peuvent échouer selon les permissions. Ne pas élargir les droits implicitement.

Pour le collecteur, suivre le README metrics avant la fusion déclenchant la
release. Vérifier la découverte et les tuiles après au moins une rotation.
Ne pas activer automatiquement la copie staging. Elle requiert une mise à
jour du subtree, un montage dédié et une décision sur la sortie réseau.

## 5. Arrêt et incident

Retirer les montages et arrêter les émetteurs. Supprimer les fichiers volatils,
révoquer les SecretIDs par accessor, suspendre l'installation concernée en
cas de compromission et révoquer ses clés. Considérer tout jeton déjà émis
comme utilisable jusqu'à révocation effective ou expiration. Ne pas supprimer
les ressources de l'état ni relâcher les protections Terraform pour un rollback.
