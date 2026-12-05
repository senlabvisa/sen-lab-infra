# sen-lab-infra

Orchestration et infrastructure de la plateforme **Sen Lab Visa** — laboratoires virtuels STEM pour les élèves du Sénégal.

Ce repo contient le `docker-compose.yml`, les scripts de démarrage et la documentation produit. C'est le **point d'entrée recommandé** pour découvrir et lancer l'écosystème complet.

---

## Sommaire

1. [Le problème](#le-probleme)
2. [La solution](#la-solution)
3. [Architecture](#architecture)
4. [Pré-requis](#pre-requis)
5. [Démarrage en 1 commande](#demarrage-en-1-commande)
6. [Comprendre ce qui tourne](#comprendre-ce-qui-tourne)
7. [Comptes de test](#comptes-de-test)
8. [Commandes du `up.sh`](#commandes-du-upsh)
9. [Variables d'environnement](#variables-denvironnement)
10. [Développement (sans Docker)](#developpement-sans-docker)
11. [Dépannage](#depannage)
12. [Roadmap](#roadmap)

---

## Le problème

Au Sénégal, la majorité des collèges et lycées n'ont pas de laboratoire de sciences fonctionnel. Les élèves apprennent les concepts STEM (Mathématiques, Physique-Chimie, SVT) de manière purement théorique, sans manipuler. Cela crée :

- Un désintérêt pour les filières scientifiques
- Une mauvaise compréhension des concepts abstraits
- Une fracture matérielle entre les écoles bien équipées et les autres

## La solution

Sen Lab Visa est une plateforme web (PWA) de laboratoires virtuels qui permet à tout élève sénégalais de :

- Manipuler virtuellement des expériences (circuits électriques, photosynthèse, géométrie)
- Travailler hors-ligne sur smartphone bas de gamme avec connectivité intermittente
- Apprendre dans un contexte sénégalais (compteur Woyofal, corde du maçon de Thiès, élodée du Saloum)
- Être suivi par son enseignant via un tableau de bord et un système de tutorat

---

## Architecture

L'écosystème est composé de **11 repos** organisés en microservices :

```
                  Browser (élève / professeur / admin)
                              |
                              v   http://localhost:13050
                +-----------------------------+
                |  sen-lab-web (Next.js PWA)  |
                +-----------------------------+
                              |
                              v   http://localhost:3010
                +-----------------------------+
                |  sen-lab-gateway (NestJS)   |
                +-----------------------------+
                              |
        +---------+-----------+-----------+---------+----------+
        v         v           v           v         v          v
     [auth]   [users]    [schools]   [classes] [simulations] [attempts]
      3001     3002        3003        3004        3006         3007
        |         |           |           |          |           |
        +---------+-----------+-----------+----------+-----------+
                              |
                              v
                    +------------------+
                    |  PostgreSQL 16   |
                    |  (5 schemas)     |
                    +------------------+

      [analytics] (3008)  <--- stateless, agrege via HTTP
```

### Les 11 repos

| Repo | Rôle | Port | Stack |
|---|---|---|---|
| [`sen-lab-shared-types`](https://github.com/senlabvisa/sen-lab-shared-types) | DTOs et enums TypeScript partagés | — | TypeScript |
| [`sen-lab-auth-service`](https://github.com/senlabvisa/sen-lab-auth-service) | Authentification JWT (argon2id) | 3001 | NestJS + Prisma |
| [`sen-lab-users-service`](https://github.com/senlabvisa/sen-lab-users-service) | Utilisateurs (CRUD + import CSV) | 3002 | NestJS + Prisma |
| [`sen-lab-schools-service`](https://github.com/senlabvisa/sen-lab-schools-service) | Établissements scolaires | 3003 | NestJS + Prisma |
| [`sen-lab-classes-service`](https://github.com/senlabvisa/sen-lab-classes-service) | Classes et assignations TP | 3004 | NestJS + Prisma |
| [`sen-lab-simulations-service`](https://github.com/senlabvisa/sen-lab-simulations-service) | Catalogue des TP | 3006 | NestJS + Prisma |
| [`sen-lab-attempts-service`](https://github.com/senlabvisa/sen-lab-attempts-service) | Tentatives élèves et scores | 3007 | NestJS + Prisma |
| [`sen-lab-analytics-service`](https://github.com/senlabvisa/sen-lab-analytics-service) | XP, badges, dashboards | 3008 | NestJS (stateless) |
| [`sen-lab-gateway`](https://github.com/senlabvisa/sen-lab-gateway) | API Gateway (HTTP proxy) | 3010 | NestJS |
| [`sen-lab-web`](https://github.com/senlabvisa/sen-lab-web) | Frontend PWA | 13050 | Next.js 14 + Tailwind + Framer Motion |
| [`sen-lab-infra`](https://github.com/senlabvisa/sen-lab-infra) | **Orchestration Docker, scripts, docs** | — | Docker Compose + Bash |

---

## Pré-requis

- **macOS** ou **Linux** (Windows via WSL2 fonctionne aussi)
- **[Docker Desktop](https://www.docker.com/products/docker-desktop/)** installé et lancé
- **[Git](https://git-scm.com/)**
- Environ **4 Go de RAM libre** et **3 Go d'espace disque**

Pour vérifier que Docker tourne :

```bash
docker info | grep "Server Version"
```

Si la commande répond avec un numéro de version, c'est bon.

---

## Démarrage en 1 commande

Quatre commandes, à lancer dans un dossier **vide** :

```bash
mkdir senlabvisa && cd senlabvisa
```

```bash
git clone https://github.com/senlabvisa/sen-lab-infra.git
```

```bash
./sen-lab-infra/scripts/bootstrap.sh
```

```bash
./up.sh
```

- `bootstrap.sh` clone les 10 autres dépôts **côte à côte** dans le dossier courant et crée le raccourci `./up.sh`.
- `./up.sh` crée le fichier `sen-lab-infra/.env` s'il n'existe pas (valeurs de développement), vérifie que Docker tourne, que les dépôts sont là et que les ports sont libres, puis construit et lance tout.

Quand le script affiche `Tout est lance.`, ouvre **http://localhost:13050** et connecte-toi avec un [compte de test](#comptes-de-test).

> **Un script échoue chez toi (Windows sans bash, par exemple) ?** Tout se fait aussi à la main avec Git et Docker : voir [la méthode manuelle](#si-les-scripts-ne-marchent-pas--la-méthode-manuelle).

L'arborescence obtenue — **c'est elle qui compte**, les images Docker se construisent à partir de ce dossier parent :

```
senlabvisa/
├── up.sh                     ← raccourci vers sen-lab-infra/scripts/up.sh
├── sen-lab-infra/            ← docker-compose, scripts, documentation
├── sen-lab-shared-types/     ← DTO TypeScript partagés
├── sen-lab-gateway/
├── sen-lab-auth-service/
├── sen-lab-users-service/
├── sen-lab-schools-service/
├── sen-lab-classes-service/
├── sen-lab-simulations-service/
├── sen-lab-attempts-service/
├── sen-lab-analytics-service/
└── sen-lab-web/              ← le site (Next.js)
```

> Ne clone pas un seul dépôt isolé : aucun ne se lance seul. Le site et les services dépendent de `sen-lab-shared-types` et sont orchestrés par `sen-lab-infra`.

**Ce qui se passe au premier lancement :**

1. Docker télécharge les images de base (`node:20-alpine`, `postgres:16-alpine`)
2. Construction des **9 images** (7 microservices NestJS + gateway + web)
3. Démarrage de **10 conteneurs** dans l'ordre des dépendances
4. PostgreSQL devient `healthy`
5. Chaque service Prisma exécute au démarrage `prisma generate` puis `prisma db push` (création ou mise à jour de son schéma) ; `users-service` et `simulations-service` lancent leur seed (idempotent : 6 comptes de démo, 87 TP)
6. `up.sh` vérifie la base et relance le seed si elle est vide

**Durée :** 5 à 15 minutes la première fois selon la machine et la connexion ; environ 30 secondes ensuite grâce au cache Docker.

### Si les scripts ne marchent pas : la méthode manuelle

Les scripts ne font que gagner du temps : tout peut se faire **à la main, avec Git et Docker seulement**, sur macOS, Linux comme Windows. C'est la méthode de secours si `bootstrap.sh` ou `up.sh` échoue chez toi (Windows sans bash, droits, antivirus…).

**macOS / Linux (Terminal)** — dans un dossier vide :

```bash
mkdir senlabvisa && cd senlabvisa
```

```bash
for r in infra shared-types gateway auth-service users-service schools-service classes-service simulations-service attempts-service analytics-service web; do git clone https://github.com/senlabvisa/sen-lab-$r.git; done
```

```bash
cp sen-lab-infra/docker/build-context.dockerignore .dockerignore
```

```bash
docker compose -f sen-lab-infra/docker/docker-compose.yml up -d --build
```

**Windows (PowerShell)** — Docker Desktop installé et lancé, puis dans un dossier vide :

```powershell
mkdir senlabvisa; cd senlabvisa
```

```powershell
"infra","shared-types","gateway","auth-service","users-service","schools-service","classes-service","simulations-service","attempts-service","analytics-service","web" | ForEach-Object { git clone "https://github.com/senlabvisa/sen-lab-$_.git" }
```

```powershell
Copy-Item sen-lab-infra\docker\build-context.dockerignore .dockerignore
```

```powershell
docker compose -f sen-lab-infra/docker/docker-compose.yml up -d --build
```

Patiente environ une minute après la fin de la construction, puis ouvre **http://localhost:13050**. Aucun fichier `.env` n'est nécessaire : les valeurs de développement sont intégrées au `docker-compose.yml`.

Commandes utiles, à lancer depuis le dossier `senlabvisa` (identiques sous Windows) :

| But | Commande |
|---|---|
| Voir l'état des conteneurs | `docker compose -f sen-lab-infra/docker/docker-compose.yml ps` |
| Suivre les journaux | `docker compose -f sen-lab-infra/docker/docker-compose.yml logs -f gateway` |
| Recréer les comptes si la connexion échoue | `docker compose -f sen-lab-infra/docker/docker-compose.yml restart users-service simulations-service` |
| Tout arrêter (données conservées) | `docker compose -f sen-lab-infra/docker/docker-compose.yml down` |
| Utiliser ton propre `.env` | ajoute `--env-file sen-lab-infra/.env` après le nom du fichier compose |

Pour mettre à jour à la main : dans chacun des 11 dossiers `sen-lab-*`, lance `git pull`, puis relance la commande `docker compose … up -d --build` ci-dessus.

> Sous Windows, clone les dépôts **après** le 2026-12-05 : avant, Git pour Windows convertissait les scripts de démarrage des services en fins de ligne Windows et les six services plantaient au lancement (`exec /docker-entrypoint.sh: no such file or directory`). C'est corrigé dans tous les dépôts.

### Mettre à jour son poste

Pour récupérer les dernières modifications de **tous** les dépôts, puis reconstruire :

```bash
./sen-lab-infra/scripts/bootstrap.sh
```

```bash
./up.sh
```

`bootstrap.sh` met à jour `sen-lab-infra` puis les 10 autres dépôts (`git pull --ff-only`). Le schéma de la base est mis à jour automatiquement au redémarrage des services ; tes données sont conservées.

---

## Comprendre ce qui tourne

Une fois `./up.sh` exécuté, tu peux vérifier l'état des conteneurs :

```bash
./up.sh status
# ou directement :
docker compose -f sen-lab-infra/docker/docker-compose.yml ps
```

Tu devrais voir 10 conteneurs `Up` :

| Conteneur | Service | Port hôte | Port interne |
|---|---|---|---|
| `senlab-postgres` | PostgreSQL 16 | 5432 | 5432 |
| `senlab-auth` | auth-service | — | 3001 |
| `senlab-users` | users-service | — | 3002 |
| `senlab-schools` | schools-service | — | 3003 |
| `senlab-classes` | classes-service | — | 3004 |
| `senlab-simulations` | simulations-service | — | 3006 |
| `senlab-attempts` | attempts-service | — | 3007 |
| `senlab-analytics` | analytics-service | — | 3008 |
| `senlab-gateway` | API Gateway | **3010** | 3010 |
| `senlab-web` | Frontend Next.js | **13050** | 3005 |

Seuls **3 ports sont exposés sur l'hôte** (modifiables, voir [Dépannage](#port-already-in-use)) :

- `5432` (PostgreSQL — pour pouvoir y accéder avec un client comme DBeaver ou TablePlus)
- `3010` (API Gateway — appelé par le navigateur)
- `13050` (Frontend — l'URL que tu visites)

Les autres services communiquent entre eux par le réseau Docker `senlab-net` (résolution DNS par nom de service).

### URL d'accès

| URL | Cible |
|---|---|
| http://localhost:13050 | Frontend Sen Lab Visa (interface utilisateur) |
| http://localhost:3010 | API Gateway (endpoints REST) |
| http://localhost:3010/health | Statut du gateway et des services downstream |
| postgres://senlab@localhost:5432/senlab | Base de données |

---

## Comptes de test

Le service `users-service` exécute automatiquement un script de seed au premier démarrage. Les comptes ci-dessous sont créés dans le **Lycée Limamou Laye** (école de démo, région Dakar) :

| Rôle | Identifiant | Mot de passe |
|---|---|---|
| Élève | `lycee-limamou/moussa` | `moussa123` |
| Élève | `lycee-limamou/fatou` | `fatou123` |
| Enseignant Physique-Chimie | `lycee-limamou/diallo` | `diallo123` |
| Admin école (proviseur) | `lycee-limamou/proviseur` | `proviseur123` |
| Sysadmin global | `sysadmin/root` | `sysadmin123` |
| Admin legacy | `admin/root` | `admin123` |

Connecte-toi sur **http://localhost:13050/login** avec un de ces couples identifiant / mot de passe.

> Le seed est **idempotent** : il vérifie l'existence du compte avant de créer. Tu peux donc relancer le service sans craindre les doublons.

---

## Commandes du `up.sh`

```bash
./up.sh                   # Build + démarre tout (mode détaché)
./up.sh logs              # Logs en live de tous les conteneurs
./up.sh logs auth-service # Logs d'un seul service
./up.sh status            # Liste des conteneurs et leur état
./up.sh stop              # Arrête (préserve la BDD)
./up.sh down              # Arrête + supprime les conteneurs (préserve la BDD)
./up.sh nuke              # Tout effacer y compris la BDD (demande confirmation)
./up.sh rebuild web       # Rebuild un service après modification du code
./up.sh seed              # Re-exécute le seed (utile si la BDD est vide après clonage)
./up.sh users             # Liste les comptes présents dans la BDD
```

### Cas d'usage courants

**Tu modifies du code dans `sen-lab-web` et veux voir le résultat :**

```bash
./up.sh rebuild web
```

**Tu veux voir les logs en live d'un service qui crash :**

```bash
./up.sh logs gateway
```

**Tu veux remettre la BDD à zéro pour repartir propre :**

```bash
./up.sh nuke
./up.sh
```

---

## Variables d'environnement

Toutes les variables sont définies dans `sen-lab-infra/.env` :

```env
# Base de données partagée
POSTGRES_USER=senlab
POSTGRES_PASSWORD=change-me-in-prod
POSTGRES_DB=senlab
POSTGRES_HOST=postgres
POSTGRES_PORT=5432

# JWT — au moins 32 caractères pour la prod
JWT_SECRET=change-me-at-least-32-characters-long
JWT_REFRESH_SECRET=change-me-too-at-least-32-characters-long
JWT_ACCESS_TTL=900           # access token : 15 minutes
JWT_REFRESH_TTL=604800       # refresh token : 7 jours

# Ports exposés sur ta machine (change-les si l'un est déjà pris)
SENLAB_WEB_PORT=13050
SENLAB_API_PORT=3010
SENLAB_DB_PORT=5432

# URL gateway côté navigateur (bakée au build du frontend) — même port que SENLAB_API_PORT
NEXT_PUBLIC_GATEWAY_URL=http://localhost:3010

# Compte admin créé au premier seed
SEED_ADMIN_IDENTIFIER=admin/root
SEED_ADMIN_PASSWORD=admin123
SEED_ADMIN_FULLNAME=Super Admin

# Traefik (uniquement utile en prod avec un nom de domaine)
TRAEFIK_DOMAIN=senlab.local
TRAEFIK_ACME_EMAIL=admin@example.com
```

> **Important** : `NEXT_PUBLIC_GATEWAY_URL` est lu **au moment du build** du conteneur `web` (Next.js intègre les variables `NEXT_PUBLIC_*` dans le bundle JavaScript final). Si tu changes cette URL, lance `./up.sh rebuild web` pour reconstruire le frontend.

---

## Développement (sans Docker)

Si tu préfères lancer chaque service en mode hot-reload Node, tu peux te passer de Docker pour les services applicatifs (mais garde Postgres en Docker pour simplifier) :

```bash
# 1. Lance uniquement Postgres
docker compose -f sen-lab-infra/docker/docker-compose.yml --env-file sen-lab-infra/.env up -d postgres

# 2. Configure le .env de chaque service pour pointer vers localhost:5432
#    (chaque service a son propre .env basé sur .env.example)

# 3. Lance chaque service en mode dev
cd sen-lab-shared-types && pnpm install && pnpm build && cd ..
cd sen-lab-auth-service && pnpm install && pnpm prisma:generate && pnpm start:dev &
cd sen-lab-users-service && pnpm install && pnpm prisma:generate && pnpm start:dev &
# ... etc pour les 7 microservices

# 4. Lance le gateway
cd sen-lab-gateway && pnpm install && pnpm start:dev &

# 5. Lance le frontend
cd sen-lab-web && pnpm install && pnpm dev
```

Le mode hot-reload est plus rapide pour itérer sur le code, mais demande de gérer manuellement les ports et les `.env`. Pour une démo ou un déploiement, utilise `./up.sh`.

---

## Dépannage

### La BDD est vide après le premier `./up.sh` (impossible de se connecter)

Au premier démarrage, le `users-service` exécute un script de seed qui crée les comptes de démo (`lycee-limamou/moussa`, etc.). Ce seed peut échouer silencieusement si le `schools-service` n'a pas encore créé ses tables au moment où le seed s'exécute (race condition Docker).

**Vérifie que la BDD est bien vide :**

```bash
./up.sh users
```

S'il n'y a aucune ligne, relance le seed manuellement :

```bash
./up.sh seed
```

Cette commande exécute le seed dans le conteneur `senlab-users` et `senlab-simulations`, puis affiche les comptes créés. Tu devrais maintenant pouvoir te connecter sur http://localhost:13050/login avec `lycee-limamou/moussa` / `moussa123`.

> **Note** : depuis la version récente, l'entrypoint attend automatiquement que `schools_svc.schools` soit créé avant de seeder. Le problème devrait donc être résolu pour les nouveaux clonages. Si tu as cloné avant le fix, lance `./up.sh rebuild users-service` pour récupérer le nouvel entrypoint.

### "no space left on device" pendant le build

Docker accumule du cache de build. Nettoie-le sans toucher aux volumes (la BDD reste préservée) :

```bash
docker builder prune -af
docker image prune -af
```

### Un conteneur reste en `Restarting`

Vérifie les logs :

```bash
docker logs senlab-<service>
```

Le plus souvent, c'est un problème de connexion à Postgres ou de variable d'env manquante.

### "port already in use"

`./up.sh` le détecte avant de lancer et indique quel programme occupe le port. Soit tu l'arrêtes, soit tu choisis un autre port dans `sen-lab-infra/.env` :

```env
SENLAB_WEB_PORT=13051   # au lieu de 13050
SENLAB_API_PORT=3011    # au lieu de 3010 ; mets alors aussi :
NEXT_PUBLIC_GATEWAY_URL=http://localhost:3011
SENLAB_DB_PORT=5433     # au lieu de 5432 (fréquent si tu as déjà un Postgres local)
```

Relance ensuite `./up.sh` (le site est reconstruit si `NEXT_PUBLIC_GATEWAY_URL` change).

### Le build échoue alors que ça marche chez un collègue

Les images se construisent depuis le dossier parent `senlabvisa/`. Son fichier `.dockerignore` empêche d'y embarquer les `node_modules`, `.next` et `.env` de ta machine (binaires macOS/Windows incompatibles avec Linux). Il est recopié automatiquement depuis `sen-lab-infra/docker/build-context.dockerignore` par `bootstrap.sh` et `up.sh`. Si tu lances `docker compose` à la main, passe d'abord une fois par `./up.sh`.

### `exec /docker-entrypoint.sh: no such file or directory` (Windows)

Les scripts de démarrage des services ont été extraits avec des fins de ligne Windows. Mets à jour les dépôts (`git pull`) : un `.gitattributes` impose désormais les fins de ligne Linux, et les images retirent elles-mêmes d'éventuels CR à la construction. Reconstruis ensuite avec `--build`.

### Le tableau de bord Traefik

Il ne sert à rien en développement (aucun service n'y est routé) et n'est plus lancé par défaut. Pour l'ouvrir quand même :

```bash
docker compose -f sen-lab-infra/docker/docker-compose.yml --env-file sen-lab-infra/.env --profile proxy up -d traefik
```

### Mot de passe oublié

Lance `./up.sh nuke` puis `./up.sh` — le seed recrée les comptes par défaut.

---

## Structure du repo `sen-lab-infra`

```
sen-lab-infra/
├── docker/
│   ├── docker-compose.yml         # 11 services orchestrés
│   ├── docker-compose.prod.yml    # override prod (TLS, restart always)
│   └── build-context.dockerignore # .dockerignore du dossier parent (recopié par les scripts)
├── docs/
│   ├── ARCHITECTURE.md            # vue d'ensemble stack + 11 repos
│   ├── PRD_SenLabVisa.md          # produit
│   ├── Vision_Strategique.md      # vision et PMF
│   ├── Curriculum_Referentiel.md  # matrice curriculum Sénégal
│   ├── Database_Schema.md         # schéma DB
│   ├── Design_System.md           # couleurs, typo, UX
│   ├── Glossaire_Local.md         # contextualisation culturelle
│   └── TP_Scenarios_Master.md     # manuel de scénarisation TP
├── scripts/
│   ├── bootstrap.sh               # clone/met à jour tous les dépôts + crée ./up.sh
│   ├── up.sh                      # lance et pilote la stack (voir plus haut)
│   └── env-init.sh                # génère .env avec secrets aléatoires
├── .env.example
└── README.md                      # ce fichier
```

---

## Roadmap

- **Phase 0 (terminée)** — Architecture microservices, 87 TP de la 6ème à la Terminale en 3D (kit lab3d), atlas anatomique 3D, Docker Compose
- **Phase 1** — Déploiement pilote dans 3 lycées dakarois, ajout de 10 TP supplémentaires
- **Phase 2** — Builder permettant aux enseignants de créer leurs propres TP
- **Phase 3** — Tests pilotes en zone rurale (mode 100 % offline)
- **Phase 4** — Scaling national (200+ écoles)

---

## Ancrage Sénégal

Chaque TP est conçu autour d'un contexte local concret pour rendre la science palpable :

| TP | Niveau | Contexte sénégalais |
|---|---|---|
| Loi d'Ohm | 3ème | Compteur Woyofal de la maison et résistance d'une LED |
| Photosynthèse | 4ème | Élodée des mares du Saloum |
| Théorème de Pythagore | 4ème | La corde 3-4-5 du maçon de Thiès |

87 TP alignés sur le programme officiel sont disponibles, de la 6ème à la Terminale (voir `docs/Curriculum_Referentiel.md`).

---

## Contribution

Sen Lab Visa est open source (MIT). Pour contribuer :

1. Identifie le repo concerné dans la liste ci-dessus
2. Fork puis crée une branche `feat/...` ou `fix/...`
3. Ouvre une Pull Request vers `main` avec une description claire

Pour les enseignants STEM sénégalais : contactez-nous pour proposer des scénarios de TP ancrés dans votre quotidien de classe.

---

## Licence

MIT — voir le fichier `LICENSE` dans chaque repo.

## Contact

**Sérigne Saliou Faye** — sesaf1998@gmail.com — UADB (Université Alioune Diop de Bambey)
