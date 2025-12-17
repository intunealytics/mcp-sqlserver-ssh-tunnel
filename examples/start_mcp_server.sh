#!/bin/bash

# MCP SQL Server Startup Script
# This script checks prerequisites and starts the MCP server

set -e

echo "🔍 Checking prerequisites..."

# Check if SSH tunnel is active
if ps aux | grep -q "[s]sh.*1433"; then
    echo "✅ SSH tunnel is active"
else
    echo "❌ SSH tunnel is NOT active!"
    echo "   Please start the SSH tunnel first:"
    echo "   ssh -i ~/.ssh/mcp_to_local -f -N -L 1433:your-server:1433 -p PORT user@host"
    exit 1
fi

# Check if hosts file is configured
if grep -q "your-server.database.windows.net" /etc/hosts 2>/dev/null; then
    echo "✅ Hosts file configured"
else
    echo "⚠️  Hosts file entry not found"
    echo "   You may need to add: 127.0.0.1 your-server.database.windows.net"
fi

# Check if environment file exists
if [ -f ~/.mcp_env ]; then
    echo "✅ Environment file found"
    source ~/.mcp_env
else
    echo "❌ Environment file not found!"
    echo "   Please create ~/.mcp_env with your connection strings"
    echo "   See examples/.env.example for template"
    exit 1
fi

# Check if mssql-mcp-server is installed
if command -v mssql-mcp-server &> /dev/null; then
    echo "✅ mssql-mcp-server installed"
else
    echo "❌ mssql-mcp-server not found!"
    echo "   Install with: npm install -g mssql-mcp-server"
    exit 1
fi

echo ""
echo "🚀 Starting MSSQL MCP Server..."
echo "   Press Ctrl+C to stop"
echo ""

# Start the MCP server
mssql-mcp-server
