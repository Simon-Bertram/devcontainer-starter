# syntax=docker/dockerfile:1
# Requires BuildKit (DOCKER_BUILDKIT=1). Apt cache mounts fail if BuildKit is off.
# Node 24 = Maintenance LTS as of late 2026; stay here unless Astro/workerd need newer.
# Debian Trixie (13) is current stable; MCR default for :24. Prefer over Bookworm.

# --- STAGE 1: BASE ---
FROM mcr.microsoft.com/devcontainers/javascript-node:24-trixie AS base

# python3/make/g++ are node-gyp's build toolchain for native npm addons, not a
# Python runtime for the project.
# Add libvips-dev later only if sharp is a real dependency.
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
	--mount=type=cache,target=/var/lib/apt,sharing=locked \
	apt-get update && export DEBIAN_FRONTEND=noninteractive \
	&& apt-get install -y --no-install-recommends \
		git curl ca-certificates openssl bash-completion \
		python3 make g++ \
	&& apt-get clean

# New projects use the latest stable pnpm: the image tracks the npm `latest` tag
# at build time (cached until you rebuild without cache). Each project pins its
# own exact version in package.json "packageManager"; Corepack honors that.
# Do NOT set global CI=1: pnpm refuses outdated lockfiles and Astro/Vite change
# behavior under CI. Keep Corepack non-interactive instead.
ENV COREPACK_ENABLE_DOWNLOAD_PROMPT=0
# Prepare into node's cache: under root's default home, remoteUser node never
# sees the prepared version and downloads it again on first use.
ENV COREPACK_HOME="/home/node/.cache/node/corepack"

RUN npm uninstall -g pnpm || true \
	&& corepack enable \
	&& corepack prepare pnpm@latest --activate

ENV PNPM_HOME="/home/node/.local/share/pnpm"
ENV PNPM_STORE_DIR="/home/node/.local/share/pnpm/store"
ENV PATH="${PNPM_HOME}:${PNPM_HOME}/bin:${PATH}"

# XDG dirs created during root RUN steps stay root:root otherwise, so the node
# user cannot mkdir under ~/.local/share (e.g. better-t-stack history).
RUN mkdir -p /home/node/.local/share/pnpm/store \
	&& chown -R node:node /home/node/.local /home/node/.cache

# --- STAGE 2: DEV (Dev Container target) ---
FROM base AS dev
WORKDIR /workspaces

# Named volumes (node_modules, .wrangler, .alchemy, pnpm store) are mounted at
# runtime and owned via postCreateCommand — image chown cannot fix those paths.
# Microsoft image grants node NOPASSWD sudo for that chown step.
USER node
