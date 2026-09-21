# msftlabs-codespace-cloudpc

Turn a GitHub Codespace into a full graphical "Cloud PC" for running remote labs.

This project provisions a lightweight XFCE desktop inside a Codespace and exposes it in the browser through VNC and noVNC, so lab users get a real GUI without installing anything locally. It is inspired by [nslaunch/CloudPC](https://github.com/nslaunch/CloudPC) but rebuilt around a reproducible dev container so the desktop comes up automatically instead of requiring a manual, interactive script.

## What you get

- XFCE desktop environment served over TigerVNC.
- Browser access via noVNC on a forwarded Codespaces port — no local VNC client needed.
- A dev container that installs the desktop at build time (prebuild-friendly) and starts it automatically.
- Microsoft Edge and VS Code available from the XFCE applications menu.
- Azure, infrastructure-as-code, PowerShell, and automation tools available from the XFCE terminal.

## Lab workstation software

The dev container image includes the following GUI applications:

- Microsoft Edge Browser.
- Visual Studio Code.
- XFCE Terminal, Thunar file manager, Mousepad text editor, and Ristretto image viewer.

The following command-line tools are ready to use from the GUI terminal and VS Code integrated terminal:

| Tool | Pinned version |
| --- | --- |
| Terraform | `1.16.3` |
| Bicep CLI | `0.47.16` |
| Ansible | `14.4.0` |
| Oh My Posh | `31.3.0` |
| Azure CLI | Latest package release when the image is built. |
| PowerShell | Latest stable 7.x package when the image is built. |
| Azure PowerShell (`Az`) | Latest PowerShell Gallery release when the image is built. |
| Oh My Bash | Latest `main` revision when the image is built. |

Oh My Bash and Oh My Posh are initialized automatically for the `vscode` user's Bash sessions.

VS Code is installed with these pinned extensions:

| Extension | Version |
| --- | --- |
| `ms-azuretools.vscode-bicep` | `0.46.1` |
| `ms-vscode.vscode-node-azure-pack` | `1.8.2` |
| `cweijan.vscode-office` | `4.2.0` |
| `ms-azuretools.vscode-azureterraform` | `0.10.4` |
| `hashicorp.terraform` | `2.40.0` |
| `redhat.ansible` | `26.8.2` |
| `ms-vscode.powershell` | `2025.4.0` |

## Repository layout

| Path | Purpose |
| --- | --- |
| `.devcontainer/devcontainer.json` | Codespace definition; forwards the noVNC port and wires the lifecycle scripts. |
| `.devcontainer/Dockerfile` | Builds the Cloud PC image; installs the desktop packages so prebuilds cache them. |
| `.devcontainer/post-create.sh` | Configures the user's VNC (password, xstartup) after the container is created. |
| `scripts/setup-desktop.sh` | Installs and/or configures the desktop (XFCE + TigerVNC + noVNC). |
| `scripts/start-desktop.sh` | Starts (or restarts) the VNC server and the noVNC web client. |
| `scripts/stop-desktop.sh` | Stops the desktop and noVNC. |
| `scripts/install-tools.sh` | Optional supplemental desktop applications. |
| `scripts/lib/common.sh` | Shared logging helpers and configuration loading. |
| `config/desktop.env` | All tunables: ports, resolution, colour depth, password, TLS. |
| `config/xstartup` | The XFCE session started by the VNC server. |
| `labs/` | Where remote-lab content lives, one subfolder per lab. |

## Quick start (dev container / Codespaces)

1. Open this repository in a Codespace (`Code` → `Create codespace on main`).
2. Wait for the container to build; the desktop starts automatically.
3. Open the forwarded port `6080` and append `/vnc.html` to the URL.
4. Enter the VNC password (`labpass` by default; change it in `config/desktop.env`).

## Manual setup (plain Codespace or VM)

If you are not using the dev container, run the scripts directly from the repo root:

```bash
bash scripts/setup-desktop.sh      # install packages and configure VNC
bash scripts/start-desktop.sh      # launch the VNC server and noVNC
```

Then open the forwarded `6080` port at `/vnc.html`. Stop the desktop with `bash scripts/stop-desktop.sh`.

To add supplemental desktop applications, run `bash scripts/install-tools.sh`.

## Configuration

All tunables live in `config/desktop.env` and can also be overridden with environment variables. Key settings:

- `VNC_RESOLUTION` / `VNC_COL_DEPTH` — desktop geometry and colour depth.
- `NOVNC_PORT` — the browser port forwarded by Codespaces (default `6080`).
- `NOVNC_TLS` — leave `false` in Codespaces; the forwarded URL already provides HTTPS.
- `VNC_PASSWORD` — the password prompted by noVNC.

## Security notes

- Change `VNC_PASSWORD` before using this for anything beyond a throwaway lab.
- Codespaces port forwarding is private to your account by default; keep port `6080` private unless a lab explicitly requires sharing it.
- VNC binds to localhost inside the container; only the noVNC web port is forwarded.

## License

MIT. See [LICENSE](LICENSE).