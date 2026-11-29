
#!/usr/bin/env bash

set -euo pipefail

# Check the operating system
source /etc/os-release

if [[ "$ID" != "ubuntu" && "$ID" != "debian" ]]; then
    echo "Error: Only Ubuntu and Debian are supported."
    exit 1
fi

# Configure the official Docker repository
setup_docker_repo() {
    echo "Configuring Docker repository..."

    sudo apt-get update
    sudo apt-get install -y ca-certificates curl

    sudo install -m 0755 -d /etc/apt/keyrings
    sudo curl -fsSL "https://download.docker.com/linux/$ID/gpg" \
        -o /etc/apt/keyrings/docker.asc
    sudo chmod a+r /etc/apt/keyrings/docker.asc

    local codename="${UBUNTU_CODENAME:-$VERSION_CODENAME}"

    sudo tee /etc/apt/sources.list.d/docker.sources > /dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/$ID
Suites: $codename
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

    sudo apt-get update
}

# Install Docker if missing
if command -v docker > /dev/null 2>&1; then
    echo "Docker is already installed."
else
    echo "Installing Docker..."
    setup_docker_repo
    sudo apt-get install -y \
        docker-ce docker-ce-cli containerd.io \
        docker-buildx-plugin docker-compose-plugin
fi

# Install Docker Compose if missing
if docker compose version > /dev/null 2>&1; then
    echo "Docker Compose is already installed."
else
    echo "Installing Docker Compose..."
    if [[ ! -f /etc/apt/sources.list.d/docker.sources ]]; then
        setup_docker_repo
    fi
    sudo apt-get install -y docker-compose-plugin
fi

# Install Python 3.9+ if missing
if command -v python3 > /dev/null 2>&1 &&
   python3 -c 'import sys; sys.exit(sys.version_info < (3, 9))'; then
    echo "Python 3.9+ is already installed."
else
    echo "Installing Python..."
    sudo apt-get update
    sudo apt-get install -y python3
fi

# Verify Python version
if ! python3 -c 'import sys; sys.exit(sys.version_info < (3, 9))'; then
    echo "Error: Python 3.9+ is required."
    exit 1
fi

# Install Django using pip in a virtual environment
VENV_DIR="$HOME/.venvs/dev-tools"

if python3 -m django --version > /dev/null 2>&1; then
    echo "Django is already installed."
else
    if [[ ! -x "$VENV_DIR/bin/python" ]]; then
        echo "Setting up Python virtual environment..."
        sudo apt-get update
        sudo apt-get install -y python3-pip python3-venv
        mkdir -p "$(dirname "$VENV_DIR")"
        python3 -m venv "$VENV_DIR"
    fi

    if "$VENV_DIR/bin/python" -m django --version > /dev/null 2>&1; then
        echo "Django is already installed."
    else
        echo "Installing Django..."
        "$VENV_DIR/bin/python" -m pip install Django
    fi
fi

echo ""
echo "Installation complete!"
docker --version
docker compose version
python3 --version

if python3 -m django --version > /dev/null 2>&1; then
    python3 -m django --version
else
    "$VENV_DIR/bin/python" -m django --version
fi
