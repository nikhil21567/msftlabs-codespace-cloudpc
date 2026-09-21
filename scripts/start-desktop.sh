#!/usr/bin/env bash
# Start (or restart) the VNC server and the noVNC web client.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

require_cmd vncserver
require_cmd websockify

# Ensure per-user config exists (e.g. first run in a plain Codespace).
if [[ ! -f "${HOME}/.vnc/passwd" ]]; then
  warn "VNC is not configured yet; running the config step..."
  bash "${SCRIPT_DIR}/setup-desktop.sh" --config-only
fi

log "Restarting VNC server on :${VNC_DISPLAY} (${VNC_RESOLUTION}, ${VNC_COL_DEPTH}-bit)..."
vncserver -kill ":${VNC_DISPLAY}" >/dev/null 2>&1 || true
rm -f "/tmp/.X${VNC_DISPLAY}-lock" "/tmp/.X11-unix/X${VNC_DISPLAY}" 2>/dev/null || true
vncserver ":${VNC_DISPLAY}" \
  -geometry "${VNC_RESOLUTION}" \
  -depth "${VNC_COL_DEPTH}" \
  -localhost yes >/dev/null

log "Starting noVNC on port ${NOVNC_PORT} -> localhost:${VNC_PORT}..."
pkill -f "websockify.*${NOVNC_PORT}" >/dev/null 2>&1 || true

NOVNC_WEB_ROOT="${HOME}/.local/share/cloudpc/novnc"
if [[ ! -d "${NOVNC_WEB_ROOT}" ]]; then
  mkdir -p "$(dirname "${NOVNC_WEB_ROOT}")"
  cp -a /usr/share/novnc "${NOVNC_WEB_ROOT}"
fi
if [[ ! -e "${NOVNC_WEB_ROOT}/index.html" ]]; then
  ln -s "vnc.html" "${NOVNC_WEB_ROOT}/index.html"
fi

websockify_args=(-D --web="${NOVNC_WEB_ROOT}")
scheme="http"
if [[ "${NOVNC_TLS}" == "true" && -f "${HOME}/novnc.pem" ]]; then
  websockify_args+=(--cert="${HOME}/novnc.pem")
  scheme="https"
fi
websockify "${websockify_args[@]}" "${NOVNC_PORT}" "localhost:${VNC_PORT}"

log "CloudPC desktop is running."
log "  Browser (noVNC): ${scheme}://localhost:${NOVNC_PORT}/vnc.html"
log "  In Codespaces:   open the forwarded port ${NOVNC_PORT} and append /vnc.html"
