#!/usr/bin/env bash
# Optional: install common applications used in remote labs.
# Safe to re-run; each step is skipped when the tool is already present.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

SUDO=""
if [[ "${EUID}" -ne 0 ]]; then
  require_cmd sudo
  SUDO="sudo"
fi
export DEBIAN_FRONTEND=noninteractive

log "Installing lab utilities (file manager, editors, git)..."
${SUDO} apt-get update -y
${SUDO} apt-get install -y --no-install-recommends \
  thunar mousepad ristretto git curl wget nano gnupg

# Firefox from Mozilla's APT repo (avoids the snap package, which does not run
# inside containers).
if ! command -v firefox >/dev/null 2>&1; then
  log "Installing Firefox from the Mozilla APT repository..."
  ${SUDO} install -d -m 0755 /etc/apt/keyrings
  wget -qO- https://packages.mozilla.org/apt/repo-signing-key.gpg \
    | ${SUDO} tee /etc/apt/keyrings/packages.mozilla.org.asc >/dev/null
  echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main" \
    | ${SUDO} tee /etc/apt/sources.list.d/mozilla.list >/dev/null
  ${SUDO} apt-get update -y
  ${SUDO} apt-get install -y firefox
fi

# VS Code (desktop) from the official Microsoft repository.
if ! command -v code >/dev/null 2>&1; then
  log "Installing VS Code from the Microsoft APT repository..."
  wget -qO- https://packages.microsoft.com/keys/microsoft.asc \
    | gpg --dearmor | ${SUDO} tee /usr/share/keyrings/packages.microsoft.gpg >/dev/null
  echo "deb [arch=amd64,arm64,armhf signed-by=/usr/share/keyrings/packages.microsoft.gpg] https://packages.microsoft.com/repos/code stable main" \
    | ${SUDO} tee /etc/apt/sources.list.d/vscode.list >/dev/null
  ${SUDO} apt-get update -y
  ${SUDO} apt-get install -y code
fi

log "Lab tools installed."
