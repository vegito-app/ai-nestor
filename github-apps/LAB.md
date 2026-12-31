# Mise en service sous contrôle de David

Utiliser le moteur DockerSphere de l’hôte de confiance, hors du poste privilégié
Nestor. Aucun socket Docker, service dev, démon imbriqué ou accès au poste
depuis le broker requis pour émettre. Ne pas lancer systemd en parallèle.
Vérifier dans GitHub les deux installations vegito-app et la matrice du README.
L’omission de repositories hérite du périmètre installé, elle ne transforme
pas une sélection en « All repositories ». Confirmer les deux noms AppRole
et les chemins KV existants avant bootstrap. Ne modifier aucune politique.

## Broker

Depuis la racine de la révision validée, sous Bash. Utiliser une image Nestor
déjà construite avec ce commit, épinglée par digest, avec les CA du Lab.
Renseigner BROKER_IMAGE et VAULT_ADDR (origine HTTPS sans slash final).
Les commandes supposent un moteur hôte sans remappage UID. Vérifier le mapping
réel si rootless ou userns, arrêter en cas de doute. Sur chaque hôte concerné
contrôler le swap et /run. tmpfs seul peut être paginé. Cette procédure
conservatrice s’arrête si le swap est actif. Ne pas modifier le swap en prod.

```bash
set -eu
set +x
test "$(stat -f -c %T /run)" = tmpfs
test -z "$(swapon --show=NAME --noheadings)"
for p in ai-nestor metrics-collector; do
  id "github-$p" || sudo useradd --system --user-group --no-create-home --shell /usr/sbin/nologin "github-$p"
done
AI_UID=$(id -u github-ai-nestor)
AI_GID=$(id -g github-ai-nestor)
METRICS_UID=$(id -u github-metrics-collector)
METRICS_GID=$(id -g github-metrics-collector)
test "$AI_UID" != "$METRICS_UID"
test "$AI_UID" != 0 && test "$METRICS_UID" != 0 || exit 1
sudo install -d -m 0700 /etc/nestor-github
sudo tee /etc/nestor-github/broker.env >/dev/null <<CFG
BROKER_IMAGE=${BROKER_IMAGE:?}
VAULT_ADDR=${VAULT_ADDR:?}
AI_UID=$AI_UID
AI_GID=$AI_GID
METRICS_UID=$METRICS_UID
METRICS_GID=$METRICS_GID
CFG
broker() {
  sudo docker compose -p nestor-github --env-file /etc/nestor-github/broker.env -f docker-compose.github-issuers.yml "$@"
}
broker config --quiet
```

Dans une session opérateur habilitée sur cet hôte avec droits root et Vault
déjà établis, depuis la racine du dépôt vérifié, lancer le script ci-dessous.
Il utilise les deux AppRoles homonymes. Il faut une session Vault opérateur
valide sur cet hôte, sans copier de jeton dans sudo ou Compose.

```bash
bash github-apps/bootstrap.sh ai-nestor
bash github-apps/bootstrap.sh metrics-collector
```

Conserver les accessors selon la procédure du Lab. Étape transitoire manuelle,
remplacer avant 24 h (cible 12 h ou avant épuisement des usages), révoquer
le précédent après validation. Refaire après reboot avant de relancer Compose.
Ne jamais transmettre la session opérateur aux conteneurs.

```bash
broker up -d
broker ps
for p in ai-nestor metrics-collector; do
  sudo timeout 90 sh -c 'until test -s "$1"; do sleep 2; done' sh "/run/github-output-$p/installation.json"
  sudo stat -c '%u:%g %a %y' "/run/github-output-$p/installation.json"
done
```

Attendre 0600 et les UID ci-dessus. Vérifier aussi les GID. En cas d’échec
consulter `broker logs --tail 20`. Autoriser les sorties HTTPS vers Vault et
api.github.com avec DNS et horloge fiables.

## Livraison et contrôle de bout en bout

Sur chaque hôte consommateur répéter les contrôles tmpfs et swap. Créer
uniquement son répertoire de réception avec les IDs hôte du processus lecteur
(vérifier avec `docker compose exec -T nestor id` et le mapping du moteur).
Utiliser un canal SSH déjà approuvé avec clé d’hôte vérifiée et compte de
réception dédié limité à cette sortie. Sans canal isolé, suspendre l’activation.

```bash
sudo install -d -m 0700 -o "${READER_UID:?}" -g "${READER_GID:?}" "/run/github-output-${PROFILE:?}"
```

Depuis le broker, pour chaque couple PROFILE et DEST (compte@hôte correspondant
à l’UID lecteur), exécuter à chaque rotation via le planificateur existant,
par exemple toutes les minutes. Le transfert doit réussir avant activation.
Ne pas utiliser de terminal SSH ni de capture des flux. Le fichier temporaire
reste sur le même tmpfs. Ne jamais synchroniser le répertoire parent.

```bash
set -o pipefail
case "$PROFILE" in ai-nestor|metrics-collector) ;; *) exit 1 ;; esac
sudo -n cat "/run/github-output-$PROFILE/installation.json" |
  ssh -T -o BatchMode=yes -o StrictHostKeyChecking=yes "${DEST:?}" \
  "set -eu; umask 077; cd /run/github-output-$PROFILE; f=\$(mktemp .next.XXXXXXXX); cat >\"\$f\"; test -s \"\$f\"; mv -f \"\$f\" installation.json"
```

Sur Nestor, conserver le projet, l’image validée et les overrides habituels.
Vérifier l’absence de conflit GIT_CONFIG_COUNT et de règles URL, traces ou
extraheaders personnels. Utiliser l’URL HTTPS canonique avec suffixe .git.

```bash
export NESTOR_DIR="$PWD"
export NESTOR_GITHUB_DIR=/run/github-output-ai-nestor
export NESTOR_DOCKER_COMPOSE="${NESTOR_DOCKER_COMPOSE:-docker compose -f docker-compose.yml} -f docker-compose.github.yml"
bash docker-compose-up.sh --config --quiet
bash docker-compose-up.sh
$NESTOR_DOCKER_COMPOSE exec -T nestor sh -ec '
  cd /tmp
  test -r /run/ai-nestor-github/installation.json
  test ! -w /run/ai-nestor-github/installation.json
  GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/bin/false git -c http.followRedirects=false ls-remote --exit-code https://github.com/vegito-app/production-lab.git HEAD
  nestor-github gh pr list >/dev/null'
```

Pour metrics, monter exclusivement `/run/github-output-metrics-collector`
en lecture seule au chemin attendu par l’exporter. Valider depuis le compte
lecteur sur l’hôte metrics, sans mettre le jeton dans les arguments.

```bash
python3 - <<'PY'
import datetime, json, pathlib, http.client
data = json.loads(pathlib.Path('/run/github-output-metrics-collector/installation.json').read_text())
assert data['role'] == 'metrics-collector'
assert datetime.datetime.fromisoformat(data['expires_at'].replace('Z','+00:00')) > datetime.datetime.now(datetime.timezone.utc)
conn = http.client.HTTPSConnection('api.github.com', timeout=15)
conn.request('GET', '/installation/repositories?per_page=1', headers={
    'Authorization':'Bearer '+data['token'], 'User-Agent':'lab-lease-check'})
r = conn.getresponse()
assert r.status == 200
print(json.load(r)['total_count'])
PY
```

Comparer au nombre de dépôts de l’organisation, contrôler les tuiles puis
répéter les deux tests après changement de expires_at (environ 55 min).
Pour arrêter, désactiver les transferts, retirer les montages et recréer les
consommateurs, lancer `broker down`, puis suivre le README §5.
