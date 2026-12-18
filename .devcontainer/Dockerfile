# syntax=docker/dockerfile:1
# Requires BuildKit (DOCKER_BUILDKIT=1). Apt cache mounts fail if BuildKit is off.
# Node 24 = Maintenance LTS as of late 2026; stay here unless Astro/workerd need newer.
# Debian Trixie (13) is current stable; MCR default for :24. Prefer over Bookworm.

# --- STAGE 1: BASE ---
FROM mcr.microsoft.com/devcontainers/javascript-node:24-trixie AS base

# Keep python3/make/g++ for node-gyp only (image python3 is not a project runtime).
# Add libvips-dev later only if sharp is a real dependency.
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
	--mount=type=cache,target=/var/lib/apt,sharing=locked \
	apt-get update && export DEBIAN_FRONTEND=noninteractive \
	&& apt-get install -y --no-install-recommends \
		git curl ca-certificates openssl bash-completion \
		python3 make g++ \
	&& apt-get clean

# uv for Python projects (downloads CPython per project .python-version)
RUN curl -LsSf https://astral.sh/uv/install.sh | sh \
	&& mv /root/.local/bin/uv /usr/local/bin/uv \
	&& mv /root/.local/bin/uvx /usr/local/bin/uvx

# New projects use pnpm 12. Pin an exact release here and in package.json
# "packageManager" (Corepack must stay in sync).
# Do NOT set global CI=1: pnpm refuses outdated lockfiles and Astro/Vite change
# behavior under CI. Keep Corepack non-interactive instead.
ENV COREPACK_ENABLE_DOWNLOAD_PROMPT=0
ENV PNPM_VERSION=12.29.0

RUN npm uninstall -g pnpm || true \
	&& corepack enable \
	&& corepack prepare "pnpm@${PNPM_VERSION}" --activate

ENV PNPM_HOME="/home/node/.local/share/pnpm"
ENV PNPM_STORE_DIR="/home/node/.local/share/pnpm/store"
ENV PATH="${PNPM_HOME}:${PNPM_HOME}/bin:${PATH}"
# uv installs project Python here (writable by remoteUser node)
ENV UV_PYTHON_INSTALL_DIR="/home/node/.local/share/uv/python"

# XDG dirs created during root RUN steps stay root:root otherwise, so the node
# user cannot mkdir under ~/.local/share (e.g. better-t-stack history).
RUN mkdir -p /home/node/.local/share/pnpm/store \
	/home/node/.local/share/uv/python \
	&& chown -R node:node /home/node/.local

# --- STAGE 2: DEV (Dev Container target) ---
FROM base AS dev
WORKDIR /workspaces

# Named volumes (node_modules, .wrangler, .alchemy, pnpm store) are mounted at
# runtime and owned via postCreateCommand — image chown cannot fix those paths.
# Microsoft image grants node NOPASSWD sudo for that chown step.
USER node
