#!/usr/bin/env bash
# =============================================================================
# VÉRIFICATION AVANT DÉPLOIEMENT — MÉLAMINE & MÉTALLIQUE by Lemur Tsena
# -----------------------------------------------------------------------------
# Lance ce script depuis le dossier sync-server/ AVANT `flyctl deploy`.
# Il vérifie que rien ne manque, sans consommer de crédit Fly.
#
#   chmod +x verifier-avant-deploiement.sh
#   ./verifier-avant-deploiement.sh
# =============================================================================
set -u

APP="${1:-lemur-tsena}"
REGION="${2:-cdg}"
OK=0
KO=0

green() { printf '\033[32m✓\033[0m %s\n' "$1"; OK=$((OK+1)); }
red()   { printf '\033[31m✗\033[0m %s\n' "$1"; KO=$((KO+1)); }
warn()  { printf '\033[33m!\033[0m %s\n' "$1"; }
step()  { printf '\n\033[1m%s\033[0m\n' "$1"; }

step "1. Fichiers du projet"
for f in fly.toml Dockerfile package.json server.js store.js public/index.html public/pair.html; do
  if [ -f "$f" ]; then green "$f"; else red "$f MANQUANT"; fi
done

step "2. flyctl"
if command -v flyctl >/dev/null 2>&1; then
  green "flyctl $(flyctl version 2>/dev/null | head -1 | awk '{print $2}')"
else
  red "flyctl absent — installer : curl -L https://fly.io/install.sh | sh"
fi

step "3. Authentification"
if [ -n "${FLY_API_TOKEN:-}" ] || flyctl auth whoami >/dev/null 2>&1; then
  green "connecté : $(flyctl auth whoami 2>/dev/null | head -1)"
else
  red "non connecté — lancer : flyctl auth login"
fi

step "4. Configuration fly.toml"
if flyctl config validate -a "$APP" >/dev/null 2>&1; then
  green "configuration valide (flyctl officiel)"
else
  red "configuration refusée par flyctl"
fi

APP_IN_FILE=$(grep -E '^\s*app\s*=' fly.toml | sed 's/.*"\(.*\)".*/\1/')
if [ "$APP_IN_FILE" = "$APP" ]; then
  green "nom d'app cohérent : $APP"
else
  warn "fly.toml déclare « $APP_IN_FILE » mais vous utilisez « $APP »"
fi

REGION_IN_FILE=$(grep -E '^\s*primary_region\s*=' fly.toml | sed 's/.*"\(.*\)".*/\1/')
DATA_DIR=$(grep -E '^\s*DATA_DIR\s*=' fly.toml | sed 's/.*"\(.*\)".*/\1/')
MOUNT=$(grep -A2 '^\[\[mounts\]\]' fly.toml | grep destination | sed 's/.*"\(.*\)".*/\1/')
if [ "$DATA_DIR" = "$MOUNT" ]; then
  green "volume cohérent : $MOUNT = DATA_DIR"
else
  red "INCOHÉRENCE : DATA_DIR=$DATA_DIR mais volume monté sur $MOUNT"
fi
[ "$REGION_IN_FILE" = "$REGION" ] && green "région : $REGION" \
  || warn "fly.toml déclare $REGION_IN_FILE, commande utilise $REGION"

step "5. Secret de session"
if [ -n "${JWT_SECRET:-}" ]; then
  green "JWT_SECRET présent dans l'environnement"
else
  warn "JWT_SECRET local absent — normal si défini via 'flyctl secrets set'"
fi
if flyctl secrets list -a "$APP" 2>/dev/null | grep -q JWT_SECRET; then
  green "JWT_SECRET enregistré côté Fly"
else
  red "JWT_SECRET non défini sur Fly — lancer : flyctl secrets set JWT_SECRET=\"\$(openssl rand -hex 32)\""
fi

step "6. Volume persistant"
if flyctl volumes list -a "$APP" 2>/dev/null | grep -qE 'lemur_data|data'; then
  green "volume trouvé"
else
  red "aucun volume — lancer : flyctl volumes create lemur_data --region $REGION --size 1"
fi

step "7. Contenu de l'ERP"
if [ -f public/index.html ]; then
  SIZE=$(wc -c < public/index.html)
  if [ "$SIZE" -gt 600000 ]; then green "index.html : $SIZE octets"
  else red "index.html suspect ($SIZE octets) — rebuild nécessaire"; fi
  grep -q "target-apk" public/index.html && green "cible APK détectée" || warn "marqueur APK absent"
  if grep -qE 'src="https?://|href="https?://' public/index.html; then
    red "ressources externes détectées — le fichier doit être autonome"
  else
    green "aucune ressource externe (100 % autonome)"
  fi
fi

step "RÉSULTAT"
printf '  %d vérifications OK, %d à corriger\n\n' "$OK" "$KO"
if [ "$KO" -eq 0 ]; then
  printf '\033[32mPRÊT À DÉPLOYER :\033[0m\n'
  printf '  flyctl deploy\n\n'
else
  printf '\033[31mCORRIGER LES POINTS ROUGES AVANT DE DÉPLOYER.\033[0m\n\n'
  exit 1
fi
