# Shared helpers and configuration for the CloudPC scripts.
# Intended to be sourced, not executed directly.

CLOUDPC_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CLOUDPC_CONFIG_FILE="${CLOUDPC_ROOT}/config/desktop.env"

# Load configuration from config/desktop.env if it exists.
if [[ -f "${CLOUDPC_CONFIG_FILE}" ]]; then
  set -a
  # shellcheck disable=SC1090
  source "${CLOUDPC_CONFIG_FILE}"
  set +a
fi

# Defaults (overridable via config/desktop.env or the environment).
: "${DESKTOP_ENV:=xfce}"
: "${VNC_DISPLAY:=1}"
: "${VNC_PORT:=5901}"
: "${NOVNC_PORT:=6080}"
: "${NOVNC_TLS:=false}"
: "${VNC_RESOLUTION:=1440x900}"
: "${VNC_COL_DEPTH:=24}"
: "${VNC_PASSWORD:=labpass}"

log()  { printf '\033[1;34m[cloudpc]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[cloudpc:warn]\033[0m %s\n' "$*" >&2; }
err()  { printf '\033[1;31m[cloudpc:error]\033[0m %s\n' "$*" >&2; }
die()  { err "$*"; exit 1; }

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "Required command not found: $1"
}
