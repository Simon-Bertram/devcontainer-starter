#!/usr/bin/env bash
# Runs once after the container is created. Named volumes start root-owned, so
# chown them before anything writes to them. Do not use updateContentCommand
# for installs: it runs before postCreateCommand, so volumes are not owned yet.
set -euo pipefail

ROOT="${containerWorkspaceFolder:-$(pwd)}"
cd "${ROOT}"

# Mounted volumes; mkdir is a no-op when the mount already created them.
mkdir -p node_modules .wrangler .alchemy \
	/home/node/.local/share/pnpm/store \
	/home/node/.local/share/uv/python \
	/home/node/.alchemy

# Microsoft javascript-node image: node has NOPASSWD sudo
sudo chown -R node:node \
	"${ROOT}/node_modules" \
	"${ROOT}/.wrangler" \
	"${ROOT}/.alchemy" \
	/home/node/.local \
	/home/node/.alchemy

if [[ -f package.json ]]; then
	echo "Installing dependencies with pnpm…"
	pnpm install
else
	echo "No package.json yet. Scaffold the app, then run ./bootstrap.sh"
fi

echo "postCreate finished."
