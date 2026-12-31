#!/bin/bash

# Exit on command failure
set -e

# Validate Operating System
. /etc/os-release
if [[ "${ID:-}" != "ubuntu" || "${VERSION_CODENAME:-}" != "noble" ]]; then
    echo "Unsupported operating system: ${PRETTY_NAME:-unknown}"
    exit 1
fi

# Update package metadata
apt-get update

# Install primary packages
apt-get install -y \
    ca-certificates \
    curl \
    gnupg

# Create trusted APT key directory
install -m 0755 -d /etc/apt/keyrings

# Download Docker's official signing key
curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    -o /etc/apt/keyrings/docker.asc

# Set Docker key perms
chmod 644 /etc/apt/keyrings/docker.asc

# Configure Docker's official APT repository
cat <<EOF > /etc/apt/sources.list.d/docker.sources
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: ${UBUNTU_CODENAME:-$VERSION_CODENAME}
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

# Refresh package metadata with Docker's repository
apt-get update

# Install Docker Engine and supporting components
apt-get install -y \
    docker-ce \
    docker-ce-cli \
    containerd.io \
    docker-buildx-plugin \
    docker-compose-plugin

# Enable, start, validate Docker
systemctl enable docker
systemctl start docker
systemctl is-active --quiet docker

# Download and Validate kubectl
curl -fsSLo /tmp/kubectl \
    https://dl.k8s.io/release/v1.37.4/bin/linux/amd64/kubectl
curl -fsSLo /tmp/kubectl.sha256 \
    https://dl.k8s.io/release/v1.37.4/bin/linux/amd64/kubectl.sha256
echo "$(cat /tmp/kubectl.sha256)  /tmp/kubectl" | sha256sum --check
install -m 0755 /tmp/kubectl /usr/local/bin/kubectl
kubectl version --client >/dev/null

# Download and Validate kind
curl -fsSLo /tmp/kind-linux-amd64 \
    https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-amd64
curl -fsSLo /tmp/kind-linux-amd64.sha256sum \
    https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-amd64.sha256sum
(cd /tmp && sha256sum --check kind-linux-amd64.sha256sum)
install -m 0755 /tmp/kind-linux-amd64 /usr/local/bin/kind
kind version >/dev/null

# Remove temporary installation artifacts
rm -f \
    /tmp/kubectl \
    /tmp/kubectl.sha256 \
    /tmp/kind-linux-amd64 \
    /tmp/kind-linux-amd64.sha256sum

# Add ubuntu to docker group
usermod -aG docker ubuntu