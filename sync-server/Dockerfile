# ============================================================================
# MÉLAMINE & MÉTALLIQUE by Lemur Tsena — serveur de synchronisation
# Image de production pour Fly.io (et tout hôte Docker).
#
# Construit par fly deploy depuis le dossier sync-server/.
# ============================================================================
FROM node:20-alpine

# Dumb-init : transmet correctement SIGTERM au processus Node, ce qui permet
# au serveur d'écrire db.json avant l'arrêt de la machine Fly.
RUN apk add --no-cache dumb-init

WORKDIR /app
ENV NODE_ENV=production

# Dépendances d'abord : cette couche reste en cache tant que package.json
# ne change pas.
COPY package*.json ./
RUN npm ci --omit=dev && npm cache clean --force

# Code applicatif (server.js, store.js, public/)
COPY . .

# Volume persistant monté ici par fly.toml
ENV DATA_DIR=/data
RUN mkdir -p /data && chown -R node:node /data

# Exécution sans privilèges
USER node

EXPOSE 8080
ENTRYPOINT ["dumb-init", "--"]
CMD ["node", "server.js"]
