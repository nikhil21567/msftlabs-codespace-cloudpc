FROM mcr.microsoft.com/devcontainers/base:ubuntu-24.04

ARG TERRAFORM_VERSION=1.16.3
ARG BICEP_VERSION=0.47.16
ARG ANSIBLE_VERSION=14.4.0
ARG OH_MY_POSH_VERSION=31.3.0

USER root

# Install the desktop stack at build time so Codespaces prebuilds cache it.
COPY scripts/ /opt/cloudpc/scripts/
COPY config/ /opt/cloudpc/config/
RUN bash /opt/cloudpc/scripts/setup-desktop.sh --packages-only \
    && rm -rf /var/lib/apt/lists/*

RUN set -eux; \
        export DEBIAN_FRONTEND=noninteractive; \
        apt-get update; \
        apt-get install -y --no-install-recommends ca-certificates curl gpg python3-pip unzip; \
        install -d -m 0755 /etc/apt/keyrings; \
        curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor -o /etc/apt/keyrings/microsoft.gpg; \
        chmod a+r /etc/apt/keyrings/microsoft.gpg; \
        . /etc/os-release; \
        printf '%s\n' \
            'Types: deb' \
            'URIs: https://packages.microsoft.com/repos/azure-cli/' \
            "Suites: ${VERSION_CODENAME}" \
            'Components: main' \
            'Architectures: amd64 arm64' \
            'Signed-By: /etc/apt/keyrings/microsoft.gpg' \
            > /etc/apt/sources.list.d/azure-cli.sources; \
        printf '%s\n' \
            'deb [arch=amd64,arm64 signed-by=/etc/apt/keyrings/microsoft.gpg] https://packages.microsoft.com/repos/code stable main' \
            > /etc/apt/sources.list.d/vscode.list; \
        printf '%s\n' \
            'deb [arch=amd64 signed-by=/etc/apt/keyrings/microsoft.gpg] https://packages.microsoft.com/repos/edge stable main' \
            > /etc/apt/sources.list.d/microsoft-edge.list; \
        curl -fsSLo /tmp/packages-microsoft-prod.deb "https://packages.microsoft.com/config/ubuntu/${VERSION_ID}/packages-microsoft-prod.deb"; \
        dpkg -i /tmp/packages-microsoft-prod.deb; \
        rm /tmp/packages-microsoft-prod.deb; \
        apt-get update; \
        apt-get install -y --no-install-recommends azure-cli powershell code microsoft-edge-stable; \
        rm -rf /var/lib/apt/lists/*

RUN set -eux; \
        architecture="$(dpkg --print-architecture)"; \
    case "${architecture}" in amd64) release_arch=amd64; bicep_arch=x64 ;; arm64) release_arch=arm64; bicep_arch=arm64 ;; *) exit 1 ;; esac; \
        curl -fsSLo /tmp/terraform.zip "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_${release_arch}.zip"; \
        unzip -q /tmp/terraform.zip -d /usr/local/bin; \
        rm /tmp/terraform.zip; \
    curl -fsSL "https://github.com/Azure/bicep/releases/download/v${BICEP_VERSION}/bicep-linux-${bicep_arch}" -o /usr/local/bin/bicep; \
        chmod 0755 /usr/local/bin/bicep; \
        curl -fsSL "https://github.com/JanDeDobbeleer/oh-my-posh/releases/download/v${OH_MY_POSH_VERSION}/posh-linux-${release_arch}" -o /usr/local/bin/oh-my-posh; \
        chmod 0755 /usr/local/bin/oh-my-posh; \
        python3 -m pip install --no-cache-dir --break-system-packages "ansible==${ANSIBLE_VERSION}"; \
        git clone --depth 1 https://github.com/ohmybash/oh-my-bash.git /usr/local/share/oh-my-bash; \
        pwsh -NoLogo -NoProfile -Command "Install-Module -Name Az -Scope AllUsers -Repository PSGallery -Force -AllowClobber"

RUN set -eux; \
        runuser -u vscode -- env HOME=/home/vscode code --install-extension ms-azuretools.vscode-bicep@0.46.1 --force; \
        runuser -u vscode -- env HOME=/home/vscode code --install-extension ms-vscode.vscode-node-azure-pack@1.8.2 --force; \
        runuser -u vscode -- env HOME=/home/vscode code --install-extension cweijan.vscode-office@4.2.0 --force; \
        runuser -u vscode -- env HOME=/home/vscode code --install-extension ms-azuretools.vscode-azureterraform@0.10.4 --force; \
        runuser -u vscode -- env HOME=/home/vscode code --install-extension hashicorp.terraform@2.40.0 --force; \
        runuser -u vscode -- env HOME=/home/vscode code --install-extension redhat.ansible@26.8.2 --force; \
        runuser -u vscode -- env HOME=/home/vscode code --install-extension ms-vscode.powershell@2025.4.0 --force

USER vscode
