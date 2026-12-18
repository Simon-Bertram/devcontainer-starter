# Dev Container

Debian **Trixie** + **Node 24** + latest **pnpm** (Corepack). Default web port is **4321** (Astro). Port **3000** is for a separate server app (for example better-t-stack).

## New project

```bash
gh repo create my-app --template Simon-Bertram/devcontainer-starter --private --clone
cd my-app
```

1. Install Docker Desktop and the Dev Containers extension (Cursor / VS Code).
2. Command Palette → **Dev Containers: Reopen in Container**.
3. Inside the container, scaffold the app (better-t-stack, `pnpm create`, …).
4. Run `./bootstrap.sh` (see below).

Verify:

```bash
node -v    # v24.x
pnpm -v    # latest stable
```

## bootstrap.sh

Run once after the app exists. It runs `ultracite init` with the project defaults (Oxlint + Oxfmt, Cursor editor settings, Ultracite block in `AGENTS.md`, Grok hook, Ultracite skill).

```bash
./bootstrap.sh                                   # app at the repo root
./bootstrap.sh --dir web                         # app in web/
./bootstrap.sh --frameworks "astro vitest"       # framework presets
./bootstrap.sh --lefthook                        # also format staged files on commit
```

Monorepos with different frameworks per package: call `ultracite init` yourself with `--workspace-framework apps/web=astro apps/web=react apps/docs=astro`. See the `ultracite-setup` skill (`references/chooser.md`).

Then trust the hook once in Grok Build with `/hooks-trust`.

## pnpm version

The image installs the latest stable pnpm (the npm `latest` tag) when it is built. Docker caches that layer, so you get a newer pnpm by rebuilding without cache.

Each project pins the exact version it was created with in `package.json`: `"packageManager": "pnpm@<output of pnpm -v>"`. Corepack uses that field, so a rebuilt image never changes an existing project's pnpm. Bump the field when you want to upgrade the project.

Do **not** set a global `CI=1` in the image. pnpm then refuses an outdated lockfile and Astro/Vite change behavior.

## Secrets

| Secret | Where | Used by |
| --- | --- | --- |
| `CLOUDFLARE_ACCOUNT_ID`, `CLOUDFLARE_API_TOKEN` | Host env → `containerEnv` | Wrangler and Alchemy deploys |
| `ALCHEMY_PASSWORD` | Host env → `containerEnv` | Encrypts `alchemy.secret.env` in `.alchemy` state; same value everywhere you deploy |
| Worker bindings (`.dev.vars`) | `.dev.vars` (gitignored; copy from `.dev.vars.example`) | `astro dev` / Miniflare |

Worker bindings do **not** read `containerEnv`. Put app secrets in `.dev.vars`, not in `containerEnv`, so every shell and agent cannot read them with `printenv`.

Export the Cloudflare variables on the host before reopening, or run `pnpm exec wrangler login` in the container. Step-by-step instructions are in [Cloudflare credentials](../docs/bootstrap-guide.md#cloudflare-credentials-cloudflare-projects-only).

Anything in `containerEnv` is visible to every process in the container, including agents, through `printenv`. It is also empty if the variable was not exported on the host before the container was created. For a Wrangler-only project, `wrangler login` inside the container avoids putting `CLOUDFLARE_API_TOKEN` in the environment at all.

## Wrangler or Alchemy in the container

One container serves both. Wrangler is a per-project dependency, so nothing in the image is Wrangler-specific. The Alchemy-specific parts are small, and unused in a Wrangler project:

| Alchemy-only piece | In a Wrangler project |
| --- | --- |
| `ALCHEMY_PASSWORD` in `containerEnv` | An empty variable |
| `${folder}-alchemy-state` volume on `.alchemy` | An empty, untracked folder |
| `alchemy-home-config` volume on `~/.alchemy` | Unused |
| `.alchemy` and `~/.alchemy` in `post-create.sh` | A no-op chown |

**State.** `.alchemy` only matters if the project uses local state (Alchemy v1, or `State.localState()` in v2). Alchemy v2's documented default is `Cloudflare.state()`, which keeps state in a Durable Object in your Cloudflare account, shared by every stack and stage, so CI and other machines see the same state. With local state, the named volume exists only on this machine: a second machine, CI, or a pruned Docker volume starts with no state. Check which version and state store the scaffolder generated before relying on the volume.

**`ALCHEMY_PASSWORD`** encrypts secrets in the state. Use the same value on every machine and in CI, and keep it in a password manager.

**Shared credentials volume.** `alchemy-home-config` is shared by every project on purpose, so one `alchemy configure` login serves all of them. If you work on several Cloudflare accounts (client or agency work), that shares credentials across projects. Make it per-repo in those projects by changing its mount source in `devcontainer.json` to `${localWorkspaceFolderBasename}-alchemy-home-config`.

**Local Wrangler state.** `.wrangler` is on a named volume so local D1, KV and R2 data survive rebuilds. It lives outside the bind mount, so it never appears on the host and is lost if you delete the volume.

## Volumes

Per-repo named volumes (avoids cross-project store layout clashes):

- `${folder}-node_modules` → `node_modules`
- `${folder}-pnpm-store` → `/home/node/.local/share/pnpm/store`
- `${folder}-wrangler-local-state` → `.wrangler`
- `${folder}-alchemy-state` → `.alchemy`

`alchemy-home-config` → `/home/node/.alchemy` is shared across projects on purpose: `alchemy configure` credentials belong to you, not the repo.

Named volumes start root-owned. `post-create.sh` chowns them, then runs `pnpm install` if a `package.json` exists.

`node_modules` and the pnpm store are separate volumes, so pnpm cannot hard-link between them and copies packages instead. That is correct but uses more disk and is a little slower. To get hard links, put the store inside the `node_modules` volume.

Only the repo-root `node_modules` is a volume. A monorepo's `apps/*/node_modules` live on the bind mount. If installs feel slow, add a volume mount for each app's `node_modules` in `devcontainer.json`.

## HMR on macOS bind mounts

If Vite/Astro file watches miss edits on the bind-mounted source, set `server.watch.usePolling` in the Vite/Astro config. Do not enable polling globally on day one.
