# MCP SQL Server with SSH Tunnel

A complete setup guide for connecting to SQL Server (including Azure SQL Database) using the Model Context Protocol (MCP) through an SSH tunnel. This approach allows you to access your database without whitelisting cloud IPs in your firewall.

## 🎯 Overview

This repository documents how to set up a secure connection from Manus (or any MCP client) to SQL Server through an SSH tunnel. This is particularly useful when:

- You want to avoid whitelisting multiple cloud IPs in your database firewall
- Your SQL Server is behind a corporate firewall
- You need to route database traffic through a specific machine
- You want an extra layer of security for database access

## 🏗️ Architecture

```
MCP Client (Manus) → SSH Tunnel → Your Local Machine → SQL Server
                     (ngrok)      (Port Forward)       (Azure/On-Prem)
```

**How it works:**

1. **ngrok** exposes your local machine's SSH server to the internet
2. **SSH tunnel** is established from the MCP client to your machine
3. **Port forwarding** routes database traffic through the tunnel
4. **Hosts file** override forces the SQL Server hostname to use the tunnel
5. **SQL Server** sees connections from your local machine's IP (which you control)

## ✨ Features

- ✅ Secure SSH tunnel with key-based authentication
- ✅ Works with Azure SQL Database, SQL Server, and other MSSQL variants
- ✅ No need to whitelist cloud IPs in your firewall
- ✅ Full MCP integration with 29 database tools
- ✅ Natural language database queries
- ✅ Read-only safety by default
- ✅ Comprehensive schema exploration and analysis

## 📋 Prerequisites

### On Your Local Machine (Windows/Mac/Linux)

- **SSH Server** installed and running
  - Windows: OpenSSH Server (built-in Windows 10/11)
  - Mac: Remote Login enabled (built-in)
  - Linux: openssh-server package
- **ngrok** account and client (free tier works)
- **Network access** to your SQL Server

### On the MCP Client (Manus Sandbox)

- SSH client (pre-installed)
- Python 3.11+ with pyodbc
- Microsoft ODBC Driver 18 for SQL Server
- mssql-mcp-server npm package

## 🚀 Quick Start

### 1. Enable SSH Server on Your Local Machine

**Windows:**
```powershell
# Install OpenSSH Server
Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0

# Start SSH service
Start-Service sshd
Set-Service -Name sshd -StartupType 'Automatic'
```

**Mac:**
```bash
# Enable Remote Login
sudo systemsetup -setremotelogin on
```

**Linux:**
```bash
# Install and start SSH server
sudo apt install openssh-server
sudo systemctl start ssh
sudo systemctl enable ssh
```

### 2. Set Up ngrok

1. Download ngrok: https://ngrok.com/download
2. Sign up for free account: https://dashboard.ngrok.com/signup
3. Authenticate: `ngrok config add-authtoken YOUR_TOKEN`
4. Start tunnel: `ngrok tcp 22`
5. Note the forwarding address (e.g., `tcp://0.tcp.ngrok.io:12345`)

### 3. Configure SSH Tunnel on MCP Client

```bash
# Generate SSH key pair
ssh-keygen -t ed25519 -f ~/.ssh/mcp_to_local -N ""

# Display public key (add this to your local machine's authorized_keys)
cat ~/.ssh/mcp_to_local.pub
```

On your local machine, add the public key:

**Windows:**
```powershell
Add-Content -Path "$env:USERPROFILE\.ssh\authorized_keys" -Value "PASTE_PUBLIC_KEY_HERE"
icacls C:\Users\YOUR_USERNAME\.ssh\authorized_keys /inheritance:r /grant "YOUR_USERNAME:R"
```

**Mac/Linux:**
```bash
echo "PASTE_PUBLIC_KEY_HERE" >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

### 4. Create SSH Tunnel with Port Forwarding

```bash
# Replace with your ngrok host, port, username, and SQL Server address
ssh -i ~/.ssh/mcp_to_local -f -N \
    -L 1433:your-sqlserver.database.windows.net:1433 \
    -p NGROK_PORT \
    your-username@NGROK_HOST
```

### 5. Configure Hosts File

Add this entry to `/etc/hosts` to force the SQL Server hostname to use the tunnel:

```bash
echo "127.0.0.1 your-sqlserver.database.windows.net" | sudo tee -a /etc/hosts
```

### 6. Install and Configure MCP Server

```bash
# Install mssql-mcp-server
npm install -g mssql-mcp-server

# Create environment configuration
cat > ~/.mcp_env << 'EOF'
export CONNECTION_MYDB="Server=your-sqlserver.database.windows.net,1433;Database=your-database;User Id=your-username;Password=your-password;Encrypt=true;TrustServerCertificate=true;"
EOF

# Start MCP server
source ~/.mcp_env && mssql-mcp-server
```

## 📚 Available MCP Tools

The mssql-mcp-server provides 29 comprehensive database tools:

### Core Database Tools (8)
- `test_connection` - Test database connectivity
- `list_connections` - List all available connections
- `list_databases` - List all databases
- `list_tables` - List tables in a schema
- `describe_table` - Get detailed table schema
- `sample_data` - Retrieve sample data
- `execute_query` - Execute SELECT queries (read-only)
- `get_relationships` - Get foreign key relationships

### Schema Discovery Tools (7)
- `list_stored_procedures` - List stored procedures
- `describe_stored_procedure` - Get procedure details
- `list_views` - List views
- `describe_view` - Get view definition
- `list_triggers` - List triggers
- `describe_trigger` - Get trigger details
- `list_functions` - List user-defined functions

### Index & Performance Tools (5)
- `list_indexes` - Get index statistics
- `find_missing_indexes` - Identify missing indexes
- `analyze_table_stats` - Analyze table sizes
- `analyze_database_size` - Database storage analysis
- `analyze_index_usage` - Find unused indexes

### Constraint Analysis Tools (5)
- `list_constraints` - List all constraints
- `analyze_check_constraints` - Extract business rules
- `list_default_constraints` - Analyze defaults
- `list_user_defined_types` - List custom types
- `find_computed_columns` - Find calculated fields

### Data Pattern Tools (4)
- `analyze_data_distribution` - Analyze data patterns
- `find_lookup_tables` - Identify reference tables
- `analyze_null_patterns` - Find null patterns
- `detect_audit_columns` - Identify audit columns

### Enhanced Stored Procedure Tools (4)
- `get_stored_procedure_definition` - Get SP source code
- `get_multiple_stored_procedure_definitions` - Get multiple SPs
- `get_all_stored_procedure_definitions` - Get all SPs in schema
- `search_stored_procedures_by_content` - Search SP content

## 💬 Natural Language Queries

Once configured, you can ask questions in natural language:

- "What tables are in my database?"
- "Describe the customers table"
- "Show me sample data from the orders table"
- "What are the foreign key relationships?"
- "Find missing indexes"
- "List all stored procedures"
- "Get the source code for the ProcessOrder procedure"
- "Analyze table sizes and storage usage"

## 🔧 Troubleshooting

### SSH Tunnel Disconnected

```bash
# Check if tunnel is running
ps aux | grep ssh | grep 1433

# Restart tunnel
pkill -f "ssh.*1433"
ssh -i ~/.ssh/mcp_to_local -f -N -L 1433:your-server:1433 -p PORT user@host
```

### ngrok Tunnel Expired

Free ngrok tunnels expire and get new URLs. When this happens:

1. Restart ngrok: `ngrok tcp 22`
2. Note the new host and port
3. Update and restart the SSH tunnel with new details

### Connection Fails

```bash
# Verify hosts file entry
grep your-sqlserver /etc/hosts

# Test SQL connection
python3 << 'EOF'
import pyodbc
conn = pyodbc.connect('DRIVER={ODBC Driver 18 for SQL Server};SERVER=your-server;DATABASE=your-db;UID=user;PWD=pass;Encrypt=yes;TrustServerCertificate=yes;')
print("✅ Connected!")
conn.close()
EOF
```

### Authentication Issues

- Verify SQL Server username and password
- Check if user has access to the specified database
- For Azure SQL, ensure username format is correct (may need `user@server`)

## 🔒 Security Considerations

- **SSH Key Authentication**: More secure than password-based SSH
- **Encrypted SQL Connection**: Uses TLS encryption
- **Firewall Control**: Only your local machine's IP needs SQL Server access
- **No Direct Exposure**: Cloud IPs don't need to be whitelisted
- **Read-Only by Default**: MCP server validates queries for safety
- **ngrok Security**: Free tier tunnels are public URLs (consider paid tier for production)

## 📖 Documentation Files

- `README.md` - This file
- `SETUP_GUIDE.md` - Detailed step-by-step setup instructions
- `CONFIGURATION.md` - Complete configuration reference
- `examples/` - Example scripts and configurations

## 🤝 Contributing

Contributions are welcome! Please feel free to submit issues or pull requests.

## 📄 License

MIT License - See LICENSE file for details

## 🙏 Acknowledgments

- [mssql-mcp-server](https://github.com/vicagbasi/mssql-mcp) by vic0790
- [Model Context Protocol](https://modelcontextprotocol.io/)
- [ngrok](https://ngrok.com/)
- [Microsoft ODBC Driver for SQL Server](https://learn.microsoft.com/en-us/sql/connect/odbc/)

## 📞 Support

For issues and questions:
- Open an issue in this repository
- Check the troubleshooting section
- Review the detailed setup guide

---

**Happy querying!** 🎉
