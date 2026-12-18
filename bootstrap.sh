#!/usr/bin/env bash
# Run once inside the Dev Container, after the app is scaffolded.
# Installs Ultracite (Oxlint + Oxfmt) with the project defaults.
#
#   ./bootstrap.sh [--dir <app>] [--frameworks "<list>"] [--lefthook]
#
#   --dir <app>           App directory relative to the repo root (default: .)
#   --frameworks "<list>" Space-separated presets, e.g. "astro vitest"
#   --lefthook            Also format staged files on commit (app at repo root only)
#
# Monorepos with different frameworks per package: run `ultracite init` by hand
# with --workspace-framework (see ~/.cursor/skills/ultracite-setup).
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="."
FRAMEWORKS=""
USE_LEFTHOOK=0

usage() {
	sed -n '2,11p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

while [[ $# -gt 0 ]]; do
	case "$1" in
		--dir)
			APP_DIR="${2:?--dir needs a value}"
			shift 2
			;;
		--frameworks)
			FRAMEWORKS="${2:?--frameworks needs a value}"
			shift 2
			;;
		--lefthook)
			USE_LEFTHOOK=1
			shift
			;;
		-h | --help)
			usage
			exit 0
			;;
		*)
			echo "Unknown option: $1" >&2
			usage >&2
			exit 1
			;;
	esac
done

if [[ "${APP_DIR}" != "." && "${USE_LEFTHOOK}" -eq 1 ]]; then
	echo "--lefthook needs the app at the repo root (git hooks live there)." >&2
	exit 1
fi

TARGET="${REPO_ROOT}/${APP_DIR}"
if [[ ! -f "${TARGET}/package.json" ]]; then
	echo "No package.json in ${TARGET}. Scaffold the app first." >&2
	exit 1
fi

PNPM_MAJOR="$(pnpm --version | cut -d. -f1)"
if [[ "${PNPM_MAJOR}" != "12" ]]; then
	echo "Warning: pnpm ${PNPM_MAJOR}.x is active; new projects use pnpm 12." >&2
fi

# Passing any setup flag skips every init prompt, so list every choice here.
# `universal` writes .vscode/settings.json; the cursor CLI is not on PATH in the container.
args=(--pm pnpm --linter oxlint --editors cursor universal --agents cursor-cli --install-skill)

if [[ -n "${FRAMEWORKS}" ]]; then
	# Intentional word splitting: "astro vitest" becomes two arguments.
	# shellcheck disable=SC2206
	args+=(--frameworks ${FRAMEWORKS})
fi

if [[ "${APP_DIR}" == "." ]]; then
	args+=(--hooks grok)
fi

if [[ "${USE_LEFTHOOK}" -eq 1 ]]; then
	args+=(--integrations lefthook)
fi

echo "Running: pnpm dlx ultracite init ${args[*]}"
(cd "${TARGET}" && pnpm dlx ultracite init "${args[@]}")

# init writes .grok/ next to package.json, but Grok reads hooks from the repo root.
if [[ "${APP_DIR}" != "." ]]; then
	mkdir -p "${REPO_ROOT}/.grok/hooks"
	cat >"${REPO_ROOT}/.grok/hooks/ultracite.json" <<EOF
{
	"hooks": {
		"PostToolUse": [
			{
				"matcher": "Write|Edit",
				"hooks": [
					{
						"type": "command",
						"command": "pnpm --dir ${APP_DIR} exec ultracite fix --hook",
						"timeout": 30
					}
				]
			}
		]
	}
}
EOF
	echo "Wrote .grok/hooks/ultracite.json for ${APP_DIR}/"
fi

cat <<EOF

Ultracite is set up. Next:
  1. In Grok Build, run /hooks-trust once for this project.
  2. Pin pnpm in ${APP_DIR}/package.json: "packageManager": "pnpm@<Dockerfile PNPM_VERSION>".
  3. pnpm exec ultracite doctor && pnpm exec ultracite check   (do not mass-run fix on day one)
  4. Astro: confirm astro: true in oxfmt.config.* and @astrojs/compiler-rs is installed.
  5. Copy .env.example / .dev.vars.example files; create Wrangler KV or Alchemy resources if the app needs them.
EOF
