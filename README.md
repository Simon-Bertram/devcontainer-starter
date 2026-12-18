# devcontainer-starter

Template for new projects: a Dev Container (Debian Trixie, Node 24, latest pnpm) plus a one-shot [Ultracite](https://www.ultracite.ai/docs/setup) setup (Oxlint + Oxfmt, Cursor settings, Grok hook).

## Quick start

```bash
gh repo create my-app --template Simon-Bertram/devcontainer-starter --private --clone
cd my-app
```

1. Command Palette → **Dev Containers: Reopen in Container**.
2. In the container, scaffold the app with pnpm (`pnpm create better-t-stack@latest`, `pnpm create astro@latest`, …).
3. Pin `"packageManager": "pnpm@<output of pnpm -v>"` in `package.json`, then `pnpm install`.
4. Run `./bootstrap.sh`. Use `--frameworks "astro vitest"` for presets, `--dir web` if the app is in a subfolder, `--lefthook` to format staged files on commit.
5. In Grok Build, run `/hooks-trust` once.

## Wrangler or Alchemy

This is one template for both. The container is the same either way: Wrangler is installed per project, and the Alchemy pieces (an env var, two volumes) are inert in a Wrangler project. Choose the deploy tool when you scaffold the app, since better-t-stack asks and generates either `wrangler.jsonc` or `alchemy.run.ts`.

Default to **Wrangler**. Choose **Alchemy** for per-PR or per-stage environments, or several Workers, queues and buckets wired together in TypeScript. Details and caveats: [Wrangler or Alchemy](docs/bootstrap-guide.md#wrangler-or-alchemy) and [.devcontainer/README.md](.devcontainer/README.md#wrangler-or-alchemy-in-the-container).

Full walkthrough, monorepo flags and troubleshooting: [docs/bootstrap-guide.md](docs/bootstrap-guide.md).
Container details (secrets, volumes): [.devcontainer/README.md](.devcontainer/README.md).
