# devcontainer-starter

Template for new projects: a Dev Container (Debian Trixie, Node 24, pnpm 12, uv) plus a one-shot [Ultracite](https://www.ultracite.ai/docs/setup) setup (Oxlint + Oxfmt, Cursor settings, Grok hook).

## Quick start

```bash
gh repo create my-app --template Simon-Bertram/devcontainer-starter --private --clone
cd my-app
```

1. Command Palette → **Dev Containers: Reopen in Container**.
2. In the container, scaffold the app with pnpm (`pnpm create better-t-stack@latest`, `pnpm create astro@latest`, …).
3. Pin `"packageManager": "pnpm@12.29.0"` (same version as `PNPM_VERSION` in `.devcontainer/Dockerfile`), then `pnpm install`.
4. Run `./bootstrap.sh`. Use `--frameworks "astro vitest"` for presets, `--dir web` if the app is in a subfolder, `--lefthook` to format staged files on commit.
5. In Grok Build, run `/hooks-trust` once.

Full walkthrough, monorepo flags and troubleshooting: [docs/bootstrap-guide.md](docs/bootstrap-guide.md).
Container details (secrets, volumes): [.devcontainer/README.md](.devcontainer/README.md).
