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

# --- Windows 11 look, Wine 8.0 and LibreOffice defaults ---------------------
# Applied by scripts/windows-theme.sh. Deliberately non-fatal: if any step
# fails the Codespace is still created and the desktop still starts. Skipped
# on a re-run once it has finished successfully.
THEME_STAMP="${HOME}/.config/cloudpc-windows-theme.done"
if [ -f "${THEME_STAMP}" ]; then
  echo "windows-theme: already applied, skipping."
else
  if bash scripts/windows-theme.sh; then
    mkdir -p "$(dirname "${THEME_STAMP}")" && touch "${THEME_STAMP}"
    echo "windows-theme: applied."
  else
    echo "windows-theme: failed; re-run scripts/windows-theme.sh by hand." >&2
  fi
fi
