#!/usr/bin/env bash
# Génère un .env local à partir de .env.example avec des secrets aléatoires.

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
ROOT="$( cd "${SCRIPT_DIR}/.." && pwd )"

if [ -f "${ROOT}/.env" ]; then
  echo ".env existe déjà. Supprime-le d'abord si tu veux regénérer."
  exit 1
fi

gen_secret() {
  openssl rand -hex 32
}

cp "${ROOT}/.env.example" "${ROOT}/.env"

# `sed -i.bak` fonctionne avec le sed GNU (Linux) comme avec celui de macOS.
set_var() { sed -i.bak "s|^$1=.*|$1=$2|" "${ROOT}/.env" && rm -f "${ROOT}/.env.bak"; }

set_var JWT_SECRET "$(gen_secret)"
set_var JWT_REFRESH_SECRET "$(gen_secret)"
set_var POSTGRES_PASSWORD "$(gen_secret)"

echo ".env généré dans ${ROOT}/.env"
echo "Modifie les valeurs marquées 'change-me' avant déploiement prod."
