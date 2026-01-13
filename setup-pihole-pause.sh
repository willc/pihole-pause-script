# Create a directory for the project
mkdir pihole-pause-script
cd pihole-pause-script

# Create the install script
cat > setup-pihole-pause.sh << 'EOF'
#!/bin/bash

PIHOLE_IP="X.X.X.X"
PIHOLE_USER="USERNAME"
KEY_PATH="$HOME/.ssh/pihole_key"

echo "Setting up passwordless Pi-hole pause command..."
echo

# Generate passwordless SSH key
if [ -f "$KEY_PATH" ]; then
    echo "Key already exists at $KEY_PATH"
    read -p "Overwrite? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Using existing key..."
    else
        ssh-keygen -t ed25519 -f "$KEY_PATH" -C "pihole access" -N "" -q
        echo "New key generated"
    fi
else
    ssh-keygen -t ed25519 -f "$KEY_PATH" -C "pihole access" -N "" -q
    echo "SSH key generated"
fi

# Copy key to Pi-hole
echo
echo "Copying key to Pi-hole (you'll need to enter your Pi-hole password)..."
ssh-copy-id -i "${KEY_PATH}.pub" ${PIHOLE_USER}@${PIHOLE_IP}

# Test the connection
echo
echo "Testing connection..."
if ssh -i "$KEY_PATH" -o BatchMode=yes ${PIHOLE_USER}@${PIHOLE_IP} "echo 'Connection successful'"; then
    echo "✓ Passwordless SSH working!"
else
    echo "✗ Connection failed. Please check your settings."
    exit 1
fi

# Detect shell and add alias
SHELL_RC=""
if [ -n "$ZSH_VERSION" ]; then
    SHELL_RC="$HOME/.zshrc"
elif [ -n "$BASH_VERSION" ]; then
    SHELL_RC="$HOME/.bashrc"
else
    # Default to bash
    SHELL_RC="$HOME/.bashrc"
fi

echo
echo "Adding 'pausepi' alias to $SHELL_RC..."

# Remove old alias if it exists
sed -i.bak '/alias pausepi=/d' "$SHELL_RC" 2>/dev/null

# Add the correct alias with sudo -n
echo 'alias pausepi="ssh -i ~/.ssh/pihole_key ${PIHOLE_USER}@${PIHOLE_IP} \"sudo -n pihole disable 60s\""' >> "$SHELL_RC"

echo
echo "✓ Setup complete!"
echo
echo "To use immediately, run:"
echo "  source $SHELL_RC"
echo
echo "Or just open a new terminal and type: pausepi"
EOF
