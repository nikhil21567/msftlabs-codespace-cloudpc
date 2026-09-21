#!/usr/bin/env bash
# Install and/or configure the CloudPC desktop (XFCE + TigerVNC + noVNC).
#
# Usage:
#   setup-desktop.sh                 install packages and configure (default)
#   setup-desktop.sh --packages-only install system packages only (build time)
#   setup-desktop.sh --config-only   configure the current user's VNC only
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

DO_PACKAGES=true
DO_CONFIG=true
case "${1:-}" in
  --packages-only) DO_CONFIG=false ;;
  --config-only)   DO_PACKAGES=false ;;
  "")              ;;
  *)               die "Unknown option: $1" ;;
esac

install_packages() {
  local sudo=""
  if [[ "${EUID}" -ne 0 ]]; then
    require_cmd sudo
    sudo="sudo"
  fi

  log "Installing desktop packages (XFCE, TigerVNC, noVNC)..."
  export DEBIAN_FRONTEND=noninteractive
  ${sudo} apt-get update -y
  ${sudo} apt-get install -y --no-install-recommends \
    xfce4 xfce4-goodies xfce4-terminal \
    tigervnc-standalone-server tigervnc-common tigervnc-tools \
    novnc websockify \
    dbus-x11 x11-xserver-utils xauth xfonts-base \
    openssl ca-certificates fonts-dejavu
}

configure_vnc() {
  require_cmd tigervncpasswd
  log "Configuring VNC for user ${USER:-$(whoami)}..."
  mkdir -p "${HOME}/.vnc"
  install -m 0755 "${CLOUDPC_ROOT}/config/xstartup" "${HOME}/.vnc/xstartup"

  log "Writing VNC password file..."
  printf '%s\n' "${VNC_PASSWORD}" | tigervncpasswd -f > "${HOME}/.vnc/passwd"
  chmod 600 "${HOME}/.vnc/passwd"

  if [[ "${NOVNC_TLS}" == "true" && ! -f "${HOME}/novnc.pem" ]]; then
    log "Generating self-signed TLS certificate for noVNC..."
    openssl req -x509 -nodes -newkey rsa:3072 \
      -keyout "${HOME}/novnc.pem" -out "${HOME}/novnc.pem" \
      -days 3650 -subj "/CN=localhost" >/dev/null 2>&1
    chmod 600 "${HOME}/novnc.pem"
  fi
}

if [[ "${DO_PACKAGES}" == true ]]; then install_packages; fi
if [[ "${DO_CONFIG}"   == true ]]; then configure_vnc; fi

log "Desktop setup finished."
