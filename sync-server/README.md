# Serveur de synchronisation — Lemur Tsena

API Node.js qui relie plusieurs appareils au même espace de travail.
Voir le guide complet : `../GUIDE_SYNCHRONISATION_CLOUD.md`.

## Démarrage local

```bash
npm install
JWT_SECRET=dev-secret DATA_DIR=./data PORT=8080 npm start
```

Vérification : <http://localhost:8080/api/health>

## Déploiement

- **Fly.io** (recommandé) : configuration fournie (`fly.toml` + `Dockerfile`).
  Voir `DEPLOIEMENT_FLY.txt` pour les 4 commandes, ou
  `../GUIDE_DEPLOIEMENT_FLY.md` pour le détail.

  ```bash
  flyctl launch --no-deploy --copy-config --name lemur-tsena
  flyctl volumes create lemur_data --region cdg --size 1
  flyctl secrets set JWT_SECRET="$(openssl rand -hex 32)"
  flyctl deploy
  ```

- **Render** : importer `render.yaml`, ou créer un Web Service avec
  `Root Directory = sync-server`, `Build = npm install`, `Start = npm start`,
  et les variables `JWT_SECRET` + `DATA_DIR=/var/data` (disque monté sur `/var/data`).
- **Docker** : `docker build -t lemur-sync . && docker run -p 8080:8080 -v lemurdata:/data -e JWT_SECRET=... lemur-sync`
- **VPS** : voir le guide, section 4, option 2.

⚠️ Sans disque persistant monté sur `DATA_DIR`, les données sont perdues à chaque
redéploiement.
