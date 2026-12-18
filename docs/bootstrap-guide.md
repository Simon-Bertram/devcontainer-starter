# Bootstrap a new project

Start a new project from `devcontainer-starter` in five steps: create the repo, reopen in the container, scaffold the app, run `bootstrap.sh`, trust the hook.

## Before you start (once per machine)

- Docker Desktop is running.
- The Dev Containers extension is installed in Cursor or VS Code.
- `gh auth status` shows you are signed in to GitHub.
- For Cloudflare projects, set up the credentials described in [Cloudflare credentials](#cloudflare-credentials-cloudflare-projects-only) **before** you reopen in the container.

### Cloudflare credentials (Cloudflare projects only)

Skip this for projects that do not deploy to Cloudflare. You can also skip it and run `pnpm exec wrangler login` inside the container instead.

**What this does.** The "host" is your Mac, not the container's terminal. When the container is created, it copies three variables from your Mac's environment into itself (`.devcontainer/devcontainer.json` maps each one with `${localEnv:NAME}`). That lets Wrangler and Alchemy deploy without a separate login in the container. If a variable is not set on your Mac at that moment, it is empty in the container.

**1. Get the values.**

| Variable | Where it comes from |
| --- | --- |
| `CLOUDFLARE_ACCOUNT_ID` | Cloudflare dashboard → **Workers & Pages** → Overview, in the right sidebar. It is also the hex string in the dashboard URL after `dash.cloudflare.com/`. |
| `CLOUDFLARE_API_TOKEN` | Dashboard → **My Profile** → **API Tokens** → **Create Token**. Use the **Edit Cloudflare Workers** template and limit it to your account. The token is shown once, so copy it now. |
| `ALCHEMY_PASSWORD` | Alchemy projects only. You choose it: generate one with `openssl rand -base64 32`. It encrypts secrets in the `.alchemy` state, so use the same value on every machine and in CI. Keep it in a password manager: without it you cannot decrypt existing state. |

**2. Export them on your Mac.** Add the lines to `~/.zshrc` (macOS default shell), then reload it:

```bash
# ~/.zshrc
export CLOUDFLARE_ACCOUNT_ID=your-account-id
export CLOUDFLARE_API_TOKEN=your-api-token
export ALCHEMY_PASSWORD=your-password   # Alchemy projects only
```

```bash
source ~/.zshrc
echo $CLOUDFLARE_ACCOUNT_ID   # should print your account ID
```

This stores the secrets as plain text in `~/.zshrc`, so keep that file out of any public dotfiles repo.

**3. Make the editor see them.** Cursor and VS Code only inherit the environment they were started with. Fully quit the editor (Cmd+Q, not just close the window) and reopen it. Alternatively, launch it from a terminal where you ran `source ~/.zshrc`, with `cursor .` or `code .`.

**4. Reopen in the container.** Run **Dev Containers: Reopen in Container**. If the container already exists, run **Dev Containers: Rebuild Container** instead: the variables are only read when the container is created, so changing a value later also needs a rebuild.

**5. Check inside the container.**

```bash
printenv | grep -E 'CLOUDFLARE|ALCHEMY'   # the variables are listed with values
pnpm exec wrangler whoami                 # after wrangler is installed in the project
```

If a variable is missing or empty, it was not exported before the container was created. Fix steps 2 and 3, then rebuild.

These variables are for deploy tooling only. Worker runtime secrets go in `.dev.vars` (see [After bootstrap](#5-after-bootstrap)), not here.

## 1. Create the repo from the template

```bash
gh repo create my-app --template Simon-Bertram/devcontainer-starter --private --clone
cd my-app
```

A template repo gives you the files with no starter history and no `origin` pointing back at the starter. Do not `git clone` the starter itself.

You can also use **Use this template** on the GitHub page.

## 2. Reopen in the container

Open `my-app` in Cursor, then Command Palette → **Dev Containers: Reopen in Container**.

The first build takes a few minutes. `post-create.sh` then chowns the named volumes. It skips `pnpm install` because there is no `package.json` yet.

Check the toolchain in the container terminal:

```bash
node -v    # v24.x
pnpm -v    # latest stable pnpm
```

## 3. Scaffold the app

### Wrangler or Alchemy

There is one template, not one per tool. The container is identical for both, and the deploy tool is chosen when you scaffold: better-t-stack asks and generates either a `wrangler.jsonc` or an `alchemy.run.ts`. Two templates would only duplicate the Dockerfile, pnpm, Ultracite and `bootstrap.sh`, and drift apart.

**Default to Wrangler.** It is Cloudflare's own CLI, gets new Cloudflare features first, and any Cloudflare developer already knows `wrangler.jsonc`. It fits a single Worker or a small Astro or Hono app with a handful of bindings (D1, R2, KV, AI), and it needs no extra abstraction.

**Choose Alchemy** when you need:

- preview environments per PR or stage that are created and torn down automatically
- several Workers, queues, buckets and routes wired together, where config, dashboard and code keep drifting
- infrastructure reviewed like application code, in TypeScript

What Alchemy costs:

- **Effect in the infra file.** Alchemy v2's `alchemy.run.ts` uses Effect generators (`Alchemy.Stack`, `yield*`). Worker code can stay a plain `async fetch` handler typed with `Cloudflare.InferEnv`. Alchemy v1 used `async/await`, and v1 state is not compatible with v2, so check which version the scaffolder generates.
- **State.** v2 defaults to `Cloudflare.state()`, kept in your Cloudflare account. Local state (`State.localState()`, and v1) lives in `.alchemy` on a Docker volume that exists only on this machine. See [Wrangler or Alchemy in the container](../.devcontainer/README.md#wrangler-or-alchemy-in-the-container).
- **Younger ecosystem.** Docs and versions drift more often than Wrangler's.

Either way, database migrations and Durable Object migrations need an explicit rollout plan. No tool does that for you. Keep app code separate from deploy scripts, so moving from Wrangler to Alchemy later is a cutover, not a rewrite.

### Run the scaffolder

Do this inside the container. The prompts change per project, so the template leaves them to you:

```bash
pnpm create better-t-stack@latest
# or: pnpm create astro@latest, pnpm create cloudflare@latest, ...
```

Use pnpm. Do not use `npm create` or `npx`: they leave a `package-lock.json`.

If the tool needs an empty directory, scaffold into a subfolder (for example `web/`) and use `--dir web` in step 4.

Then pin pnpm in the root `package.json` (or the app's, if it is in a subfolder) to the version the container has. Run `pnpm -v` and use that exact value, for example:

```json
"packageManager": "pnpm@12.30.1"
```

The scaffolder may have set this already. Run `pnpm install`.

## 4. Run `bootstrap.sh`

`bootstrap.sh` runs `ultracite init` once with the project defaults:

| Choice | Value |
| --- | --- |
| Linter and formatter | Oxlint + Oxfmt |
| Editors | `cursor` and `universal` (writes `.vscode/settings.json`) |
| Agent rules | Ultracite block merged into `AGENTS.md` |
| Agent hook | Grok Build (`.grok/hooks/ultracite.json`) |
| Skill | Ultracite day-to-day skill installed |
| Type-aware linting | Off |
| Git hooks | Off unless you pass `--lefthook` |

Pick the form that matches your layout:

```bash
./bootstrap.sh                               # app at the repo root
./bootstrap.sh --frameworks "astro vitest"   # add framework presets
./bootstrap.sh --dir web --frameworks astro  # app in web/
./bootstrap.sh --lefthook                    # also format staged files on commit
```

- `--frameworks` takes the whole repo's presets: `astro`, `react`, `vitest`, `playwright`, `drizzle`, and so on. Preact islands in an Astro app use `astro` only. A Sanity Studio package uses `react` only.
- `--lefthook` only works with the app at the repo root. Add it when people commit from this clone and nothing else owns pre-commit. Skip it for spikes.
- With `--dir`, init would put `.grok/` inside the app folder, where Grok Build does not read it. The script leaves `--hooks` off and writes the hook at the repo root instead: `pnpm --dir <app> exec ultracite fix --hook`.

### Monorepo with different frameworks per package

`bootstrap.sh` does not map frameworks to workspaces. Run init yourself, from the repo root:

```bash
pnpm dlx ultracite init \
  --pm pnpm \
  --linter oxlint \
  --frameworks vitest \
  --workspace-framework apps/web=astro apps/web=react apps/docs=astro \
  --editors cursor universal \
  --agents cursor-cli \
  --hooks grok \
  --install-skill
```

Repeat a path to give one package two presets. Any setup flag skips every prompt, and anything you leave out is not installed, so list every choice in the one command. Add `--hooks grok cursor` only if Cursor Agent should auto-fix too: Grok also reads `.cursor/hooks.json`, so it then runs the fix twice per edit.

Do not use this for a root `package.json` that is only a script runner. That is not a workspace.

## 5. After bootstrap

1. **Trust the hook.** In Grok Build, run `/hooks-trust` once for the project. Project hooks do not run until you do.
2. **Check, do not mass-fix.**

   ```bash
   pnpm exec ultracite doctor
   pnpm exec ultracite check
   ```

   Failures on existing code are normal on day one. Do not run a full-tree `ultracite fix` unless you want one dedicated format commit.
3. **Astro apps.** Confirm `astro: true` in `oxfmt.config.*` and that `@astrojs/compiler-rs` is installed. Format one `.astro` file to see it work.
4. **Generated paths.** Add `.astro/**`, `.wrangler/**`, `**/worker-configuration.d.ts` and similar to the Oxlint and Oxfmt `ignorePatterns`. Oxlint workspace configs do not inherit them via `extends`, so restate them there.
5. **Replace the `AGENTS.md` stub.** Add your stack, layout and commands above the Ultracite block. Keep your changes outside that block: re-running `init` replaces it.
6. **Secrets.** Copy `.env.example` and `.dev.vars.example` locally. App secrets go in `.dev.vars` (gitignored), not in `containerEnv`. Worker bindings never read `containerEnv`.
7. **Cloudflare resources.** Create KV namespaces, D1 databases, and so on after the Wrangler config exists. The container does not create them.
8. Commit.

## What the template gives you

| File | Purpose |
| --- | --- |
| `.devcontainer/Dockerfile` | Debian Trixie, Node 24, latest stable pnpm via Corepack |
| `.devcontainer/devcontainer.json` | Per-repo named volumes, Cloudflare env, ports 4321 and 3000, Oxc and Astro extensions |
| `.devcontainer/scripts/post-create.sh` | Chowns the volumes, then runs `pnpm install` if there is a `package.json` |
| `.devcontainer/README.md` | Container details: secrets, volumes, HMR |
| `.dockerignore` | Keeps `node_modules`, secrets and caches out of the image context |
| `.cursorignore`, `.cursorindexingignore` | Keep secrets, caches and lockfiles away from the model and out of the index |
| `AGENTS.md` | Stub for you to fill in; Ultracite merges its block into it |
| `bootstrap.sh` | One-shot Ultracite setup (step 4) |

## Troubleshooting

| Symptom | Likely cause and fix |
| --- | --- |
| `EACCES` on `node_modules`, `.wrangler`, `.alchemy` or the pnpm store | A named volume is still root-owned. Run `bash .devcontainer/scripts/post-create.sh`. |
| `pnpm -v` is not 12 | Image out of date. Rebuild: **Dev Containers: Rebuild Container**. |
| Corepack or pnpm complains about the `packageManager` field | The value is not an exact version (`pnpm@12` or `pnpm@latest`). Use a full `pnpm@x.y.z`. |
| pnpm refuses an outdated lockfile | A global `CI=1` is set. Unset it. Do not set it in the image. |
| Editing with Grok does not format | The hook is not trusted (`/hooks-trust`), or `.grok/hooks/ultracite.json` is gitignored away. |
| Cloudflare variables are empty in the container | They were not exported on the host before the container was created. Export them, fully restart the editor, then run **Dev Containers: Rebuild Container**. See [Cloudflare credentials](#cloudflare-credentials-cloudflare-projects-only). |
| Alchemy has no state on another machine or in CI, or cannot decrypt it | The project uses local state (`.alchemy` is a volume on one machine), or `ALCHEMY_PASSWORD` differs between machines. Use the same password everywhere, or switch to `Cloudflare.state()`. |
| Alchemy uses the wrong Cloudflare account | `alchemy-home-config` is shared by every project. Make it per-repo in `devcontainer.json`. See the [container README](../.devcontainer/README.md#wrangler-or-alchemy-in-the-container). |
| Vite or Astro misses file edits | Set `server.watch.usePolling` in the config. Not on day one. |
| Installs are slow in a monorepo | Only the root `node_modules` is a volume. Add a volume mount per `apps/*/node_modules` in `devcontainer.json`. |

## Changing the template

- **Get a newer pnpm in the container:** rebuild without cache (**Dev Containers: Rebuild Container Without Cache**). The Dockerfile tracks the npm `latest` tag, so no edit is needed.
- **Upgrade a project's pnpm:** change `packageManager` in that project's `package.json`. A rebuilt image never changes it.
- **Rebuild an existing project's container:** Rebuild Container, or pull the changed `.devcontainer/` files across by hand. A template copy does not stay linked to the starter.
- **Change the Ultracite defaults:** edit `bootstrap.sh`, and the `ultracite-setup` skill (`references/chooser.md`) so the two agree.
