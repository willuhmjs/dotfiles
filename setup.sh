#!/usr/bin/env bash
set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Helper functions
info() { echo -e "${BLUE}==>${NC} $*"; }
success() { echo -e "${GREEN}✓${NC} $*"; }
warn() { echo -e "${YELLOW}⚠${NC} $*"; }
error() { echo -e "${RED}✗${NC} $*"; }

# Dotfiles git command helper
dotfiles() {
    git --git-dir="$HOME/.dotfiles/" --work-tree="$HOME" "$@"
}

info "Starting dotfiles setup..."

# Step 1: Clone the bare repo if not already done
if [ ! -d "$HOME/.dotfiles" ]; then
    info "Cloning dotfiles repo as bare repo..."
    git clone --bare https://github.com/willuhmjs/dotfiles.git "$HOME/.dotfiles"
    success "Bare repo cloned to ~/.dotfiles"
else
    success "Bare repo already exists at ~/.dotfiles"
fi

# Step 2: Checkout files into home directory
info "Checking out dotfiles into home directory..."
if dotfiles checkout 2>/dev/null; then
    success "Files checked out successfully"
else
    warn "Checkout failed - backing up conflicting files..."

    # Create backup directory
    BACKUP_DIR="$HOME/.dotfiles-backup"
    mkdir -p "$BACKUP_DIR"

    # Get list of conflicting files and back them up
    CONFLICTS=$(dotfiles checkout 2>&1 | grep -E '^\s+\.' | awk '{print $1}' || true)

    if [ -n "$CONFLICTS" ]; then
        while IFS= read -r file; do
            if [ -f "$HOME/$file" ] || [ -d "$HOME/$file" ]; then
                info "Backing up: $file"
                mkdir -p "$BACKUP_DIR/$(dirname "$file")"
                mv "$HOME/$file" "$BACKUP_DIR/$file"
            fi
        done <<< "$CONFLICTS"

        # Try checkout again
        if dotfiles checkout; then
            success "Files checked out after backup"
            info "Conflicting files backed up to: $BACKUP_DIR"
        else
            error "Checkout still failed - manual intervention needed"
            exit 1
        fi
    fi
fi

# Step 3: Hide untracked files
info "Configuring git to hide untracked files..."
dotfiles config --local status.showUntrackedFiles no
success "Untracked files hidden in dotfiles status"

# Step 4: Configure SSH to load config.d
info "Configuring SSH to load config.d..."
SSH_CONFIG="$HOME/.ssh/config"
SSH_CONFIG_D="$HOME/.ssh/config.d"

# Create .ssh directory if it doesn't exist
mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"

# Create config.d directory if it doesn't exist
mkdir -p "$SSH_CONFIG_D"

# Check if Include directive is already present
if [ -f "$SSH_CONFIG" ] && grep -qxF "Include ~/.ssh/config.d/*.conf" "$SSH_CONFIG" 2>/dev/null; then
    success "SSH config already includes config.d"
else
    info "Adding Include directive to SSH config..."

    # Read existing config if it exists
    EXISTING_CONFIG=""
    if [ -f "$SSH_CONFIG" ]; then
        EXISTING_CONFIG=$(cat "$SSH_CONFIG")
    fi

    # Write new config with Include directive at the top
    {
        echo "Include ~/.ssh/config.d/*.conf"
        echo ""
        echo "$EXISTING_CONFIG"
    } > "$SSH_CONFIG.tmp"

    mv "$SSH_CONFIG.tmp" "$SSH_CONFIG"
    chmod 600 "$SSH_CONFIG"
    success "SSH config updated with Include directive"
fi

# Step 5: Check for private key
info "Checking for SSH private key..."
HOMELAB_KEY="$HOME/.ssh/homelab"

if [ -f "$HOMELAB_KEY" ]; then
    success "Private key exists at ~/.ssh/homelab"

    # Ensure correct permissions
    chmod 600 "$HOMELAB_KEY"
    success "Private key permissions set to 600"

    # Test SSH connection
    info "Testing SSH connection to homelab..."
    if ssh -o ConnectTimeout=5 -o StrictHostKeyChecking=no homelab "echo 'Connection successful'" 2>/dev/null; then
        success "SSH connection to homelab works!"
    else
        warn "Could not connect to homelab (this is ok if host is unreachable)"
    fi
else
    warn "Private key not found at ~/.ssh/homelab"
    echo ""
    echo "To complete setup, add your private key from your password manager:"
    echo "  1. Paste the key into: $HOMELAB_KEY"
    echo "  2. Run: chmod 600 $HOMELAB_KEY"
    echo "  3. Test with: ssh homelab"
fi

echo ""
success "Setup complete!"
echo ""
info "The 'dotfiles' alias is available in new shells (from .zshrc)"
info "In this shell, you can use it by running:"
echo "  alias dotfiles='git --git-dir=\$HOME/.dotfiles/ --work-tree=\$HOME'"
echo ""
info "Day-to-day usage:"
echo "  dotfiles status"
echo "  dotfiles add ~/.somefile"
echo "  dotfiles commit -m \"...\""
echo "  dotfiles push"
