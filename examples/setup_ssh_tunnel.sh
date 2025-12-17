#!/bin/bash

# SSH Tunnel Setup Script
# This script helps set up the SSH tunnel to your local machine

set -e

echo "🔧 SSH Tunnel Setup for MCP SQL Server"
echo "========================================"
echo ""

# Configuration variables - UPDATE THESE
NGROK_HOST="0.tcp.ngrok.io"
NGROK_PORT="12345"
SSH_USER="your-username"
SQL_SERVER="your-server.database.windows.net"
SSH_KEY_PATH="$HOME/.ssh/mcp_to_local"

echo "📝 Current Configuration:"
echo "   ngrok host: $NGROK_HOST"
echo "   ngrok port: $NGROK_PORT"
echo "   SSH user: $SSH_USER"
echo "   SQL Server: $SQL_SERVER"
echo "   SSH key: $SSH_KEY_PATH"
echo ""

# Check if SSH key exists
if [ ! -f "$SSH_KEY_PATH" ]; then
    echo "🔑 SSH key not found. Generating new key pair..."
    ssh-keygen -t ed25519 -f "$SSH_KEY_PATH" -N "" -C "mcp-to-local-tunnel"
    echo ""
    echo "✅ SSH key generated!"
    echo ""
    echo "📋 Public key (add this to your local machine's ~/.ssh/authorized_keys):"
    echo "─────────────────────────────────────────────────────────────────────────"
    cat "${SSH_KEY_PATH}.pub"
    echo "─────────────────────────────────────────────────────────────────────────"
    echo ""
    echo "⚠️  Please add the public key above to your local machine before continuing."
    read -p "Press Enter when you've added the public key..."
fi

# Test SSH connection
echo ""
echo "🔍 Testing SSH connection..."
if ssh -i "$SSH_KEY_PATH" -o ConnectTimeout=5 -o StrictHostKeyChecking=no \
    -p "$NGROK_PORT" "$SSH_USER@$NGROK_HOST" "echo 'SSH connection successful'" 2>/dev/null; then
    echo "✅ SSH connection test passed!"
else
    echo "❌ SSH connection test failed!"
    echo "   Please verify:"
    echo "   1. ngrok is running on your local machine"
    echo "   2. Public key is added to authorized_keys"
    echo "   3. SSH server is running on your local machine"
    exit 1
fi

# Check if tunnel already exists
if ps aux | grep -q "[s]sh.*1433.*$NGROK_HOST"; then
    echo ""
    echo "⚠️  SSH tunnel is already running!"
    read -p "Kill existing tunnel and create new one? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        pkill -f "ssh.*1433.*$NGROK_HOST"
        echo "✅ Existing tunnel killed"
    else
        echo "Keeping existing tunnel"
        exit 0
    fi
fi

# Create SSH tunnel with port forwarding
echo ""
echo "🚀 Creating SSH tunnel with port forwarding..."
ssh -i "$SSH_KEY_PATH" -f -N \
    -L 1433:${SQL_SERVER}:1433 \
    -p "$NGROK_PORT" \
    "$SSH_USER@$NGROK_HOST"

# Verify tunnel is running
sleep 2
if ps aux | grep -q "[s]sh.*1433.*$NGROK_HOST"; then
    echo "✅ SSH tunnel created successfully!"
else
    echo "❌ Failed to create SSH tunnel"
    exit 1
fi

# Check if hosts file entry exists
echo ""
echo "🔍 Checking hosts file..."
if grep -q "$SQL_SERVER" /etc/hosts 2>/dev/null; then
    echo "✅ Hosts file entry exists"
else
    echo "⚠️  Hosts file entry not found"
    echo "   Adding entry to /etc/hosts..."
    echo "127.0.0.1 $SQL_SERVER" | sudo tee -a /etc/hosts > /dev/null
    echo "✅ Hosts file updated"
fi

# Verify port is listening
echo ""
echo "🔍 Verifying port 1433 is listening..."
if netstat -tln 2>/dev/null | grep -q ":1433"; then
    echo "✅ Port 1433 is listening"
else
    echo "⚠️  Port 1433 may not be listening yet (this is sometimes normal)"
fi

echo ""
echo "═══════════════════════════════════════════════════════════════════════════"
echo "✅ SSH Tunnel Setup Complete!"
echo "═══════════════════════════════════════════════════════════════════════════"
echo ""
echo "📊 Tunnel Status:"
ps aux | grep "[s]sh.*1433.*$NGROK_HOST"
echo ""
echo "🎯 Next Steps:"
echo "   1. Configure your MCP environment: ~/.mcp_env"
echo "   2. Test the connection: python3 examples/test_connection.py"
echo "   3. Start the MCP server: source ~/.mcp_env && mssql-mcp-server"
echo ""
