#!/usr/bin/env bash
# Runs once after the container is created. Configures the current user's VNC.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${REPO_ROOT}"

# Packages are installed in the image (Dockerfile); this only sets up ~/.vnc.
bash scripts/setup-desktop.sh --config-only

if ! grep -Fqx 'source /usr/local/share/oh-my-bash/oh-my-bash.sh' "${HOME}/.bashrc"; then
	cat >> "${HOME}/.bashrc" <<'EOF'

export OSH=/usr/local/share/oh-my-bash
OSH_THEME=agnoster
source /usr/local/share/oh-my-bash/oh-my-bash.sh
eval "$(oh-my-posh init bash)"
EOF
fi

echo "CloudPC desktop configured. It starts automatically when the container starts."
