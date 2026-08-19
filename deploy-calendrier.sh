#!/usr/bin/env bash
#
#  Calendrier stratégique 2026-2027 — déploiement VPS
#  Docker + Nginx + Caddy (HTTPS Let's Encrypt automatique)
#
#  Usage :  sudo bash deploy-calendrier.sh
#
set -euo pipefail

# ============================================================
#   À RENSEIGNER AVANT DE LANCER
# ============================================================
DOMAINE="calendrier.mondomaine.ma"      # doit déjà pointer (enregistrement A) sur l'IP de ce VPS
EMAIL_ACME="ghassane@integr-it.com"     # Let's Encrypt : alertes d'expiration uniquement
# ============================================================

DEPOT="https://github.com/Ghassane91/calendrier-strategique-2026-2027.git"
RACINE="/opt/calendrier"

msg(){ printf '\n\033[1m==> %s\033[0m\n' "$*"; }
err(){ printf '\n\033[31mErreur : %s\033[0m\n' "$*" >&2; exit 1; }

# ---------- Contrôles préalables ----------
[ "$(id -u)" -eq 0 ] || err "à lancer en root :  sudo bash $0"
case "$DOMAINE" in
  ""|*mondomaine*) err "renseigne la variable DOMAINE en haut du script" ;;
esac

msg "Vérification DNS"
IP_DOMAINE="$(getent hosts "$DOMAINE" 2>/dev/null | awk '{print $1; exit}' || true)"
if [ -n "$IP_DOMAINE" ]; then
  echo "    $DOMAINE résout vers $IP_DOMAINE"
  echo "    (si ce n'est pas l'IP publique de ce VPS, le certificat HTTPS échouera)"
else
  echo "    Aucune réponse DNS pour $DOMAINE."
  echo "    Crée l'enregistrement A avant de continuer, sinon Let's Encrypt refusera le certificat."
  read -r -p "    Continuer quand même ? [o/N] " REP
  case "${REP:-N}" in o|O|y|Y) ;; *) err "interrompu" ;; esac
fi

# ---------- Docker ----------
if command -v docker >/dev/null 2>&1; then
  msg "Docker déjà présent : $(docker --version)"
  MANQUANTS=""
  for OUTIL in git curl; do
    command -v "$OUTIL" >/dev/null 2>&1 || MANQUANTS="$MANQUANTS $OUTIL"
  done
  if [ -n "$MANQUANTS" ]; then
    echo "    Installation de :$MANQUANTS"
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq
    # shellcheck disable=SC2086
    apt-get install -y -qq $MANQUANTS
  fi
else
  msg "Installation de Docker depuis le dépôt officiel Docker"
  . /etc/os-release
  case "${ID:-}" in
    ubuntu|debian) ;;
    *) err "distribution ${ID:-inconnue} non gérée par ce script — installe Docker à la main puis relance" ;;
  esac
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  apt-get install -y -qq ca-certificates curl git
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL "https://download.docker.com/linux/${ID}/gpg" -o /etc/apt/keyrings/docker.asc
  chmod a+r /etc/apt/keyrings/docker.asc
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/${ID} ${VERSION_CODENAME} stable" \
    > /etc/apt/sources.list.d/docker.list
  apt-get update -qq
  apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  systemctl enable --now docker
fi

# ---------- DNS des conteneurs ----------
# Sur Ubuntu, /etc/resolv.conf pointe vers le stub systemd-resolved (127.0.0.53).
# Cette adresse est recopiée telle quelle dans les conteneurs, où rien n'écoute
# dessus : toute résolution DNS y échoue (« connection refused »). On impose donc
# des résolveurs publics au démon Docker, sauf si une configuration existe déjà.
if grep -q '127\.0\.0\.53' /etc/resolv.conf 2>/dev/null; then
  if [ -f /etc/docker/daemon.json ]; then
    if grep -q '"dns"' /etc/docker/daemon.json; then
      msg "DNS des conteneurs déjà configuré dans /etc/docker/daemon.json"
    else
      msg "ATTENTION : /etc/docker/daemon.json existe sans clé \"dns\""
      echo "    Le stub systemd-resolved (127.0.0.53) va casser la résolution DNS"
      echo "    dans les conteneurs. Ajoute manuellement :  \"dns\": [\"1.1.1.1\", \"8.8.8.8\"]"
      echo "    puis :  systemctl restart docker"
    fi
  else
    msg "Correction du DNS des conteneurs (stub systemd-resolved détecté)"
    mkdir -p /etc/docker
    printf '{\n  "dns": ["1.1.1.1", "8.8.8.8"]\n}\n' > /etc/docker/daemon.json
    systemctl restart docker
    sleep 5
  fi
fi

# Compose v2 (plugin) ou v1 (binaire séparé)
if docker compose version >/dev/null 2>&1; then
  DC="docker compose"
elif command -v docker-compose >/dev/null 2>&1; then
  DC="docker-compose"
else
  err "docker compose introuvable"
fi

# ---------- Récupération du site ----------
mkdir -p "$RACINE"
if [ -d "$RACINE/site/.git" ]; then
  msg "Mise à jour du dépôt local"
  git -C "$RACINE/site" pull --ff-only
else
  msg "Clonage du dépôt"
  git clone --depth 1 "$DEPOT" "$RACINE/site"
fi

# ---------- Caddy ----------
msg "Génération du Caddyfile"
cat > "$RACINE/Caddyfile" <<EOF
{
    email ${EMAIL_ACME}
}

${DOMAINE} {
    encode zstd gzip
    reverse_proxy calendrier:80

    header {
        X-Content-Type-Options "nosniff"
        X-Frame-Options "SAMEORIGIN"
        Referrer-Policy "no-referrer-when-downgrade"
        -Server
    }

    log {
        output file /var/log/caddy/acces.log
    }
}
EOF

msg "Génération du docker-compose.yml"
cat > "$RACINE/docker-compose.yml" <<'EOF'
services:
  calendrier:
    build: ./site
    image: calendrier-strategique:latest
    container_name: calendrier-strategique
    restart: unless-stopped
    expose:
      - "80"
    networks:
      - web

  caddy:
    image: caddy:2-alpine
    container_name: calendrier-caddy
    restart: unless-stopped
    # Caddy doit joindre Let's Encrypt : résolveurs publics explicites, pour ne
    # pas dépendre du /etc/resolv.conf de l'hôte (stub systemd-resolved).
    dns:
      - 1.1.1.1
      - 8.8.8.8
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile:ro
      - caddy_data:/data
      - caddy_config:/config
      - caddy_logs:/var/log/caddy
    depends_on:
      - calendrier
    networks:
      - web

volumes:
  caddy_data:
  caddy_config:
  caddy_logs:

networks:
  web:
EOF

# ---------- Pare-feu ----------
if command -v ufw >/dev/null 2>&1 && ufw status 2>/dev/null | grep -q "Status: active"; then
  msg "Ouverture des ports 80 et 443 dans ufw"
  ufw allow 80/tcp  >/dev/null
  ufw allow 443/tcp >/dev/null
fi

# ---------- Lancement ----------
msg "Construction et démarrage des conteneurs"
cd "$RACINE"
$DC up -d --build

# ---------- Script de mise à jour ----------
cat > "$RACINE/maj.sh" <<EOF
#!/usr/bin/env bash
set -euo pipefail
cd "$RACINE"
git -C site pull --ff-only
$DC up -d --build
echo "Calendrier mis à jour."
EOF
chmod +x "$RACINE/maj.sh"

# ---------- Vérification ----------
msg "Attente de l'émission du certificat (jusqu'à 90 s)"
CODE=""
for _ in $(seq 1 18); do
  sleep 5
  CODE="$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "https://${DOMAINE}/" || true)"
  [ "$CODE" = "200" ] && break
done

echo
echo "============================================================"
if [ "$CODE" = "200" ]; then
  echo "  En ligne : https://${DOMAINE}"
else
  echo "  Conteneurs démarrés, mais https://${DOMAINE} ne répond pas encore"
  echo "  (code HTTP : ${CODE:-aucun})."
  echo "  Causes les plus fréquentes : DNS pas encore propagé, ou port 80"
  echo "  bloqué par le pare-feu de l'hébergeur — Let's Encrypt en a besoin."
  echo "  Journaux :  cd $RACINE && $DC logs -f caddy"
fi
echo
echo "  Mise à jour du contenu :  $RACINE/maj.sh"
echo "  Arrêt                 :  cd $RACINE && $DC down"
echo "  État                  :  cd $RACINE && $DC ps"
echo "============================================================"
