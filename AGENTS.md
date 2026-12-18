# AGENTS.md

Engineering playbook for AI agents working in this repo. Replace this stub with the project's own stack and layout once the app is scaffolded.

Dev Container setup: see [.devcontainer/README.md](.devcontainer/README.md).

## Stack

- Package manager: **pnpm 12** (Corepack, pinned in `.devcontainer/Dockerfile` and `package.json` `packageManager`). Do not use `npm`, `npx`, or `yarn`.
- Runtime: Node 24 in the Dev Container (Debian Trixie)
- Lint and format: Ultracite (Oxlint + Oxfmt), added by `./bootstrap.sh`

## Commands

| Task | Command |
| --- | --- |
| Install | `pnpm install` |
| Lint / format check | `pnpm exec ultracite check` |
| Lint / format fix | `pnpm exec ultracite fix` |
| Diagnose Ultracite | `pnpm exec ultracite doctor` |

## Do not

- Commit `.env`, `.dev.vars`, or secrets (copy the `.example` file locally)
- Set a global `CI=1` in the image
