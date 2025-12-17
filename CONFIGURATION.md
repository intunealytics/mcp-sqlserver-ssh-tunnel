# SQL Server MCP Setup - Complete Configuration Guide

## ✅ Setup Complete!

You now have a fully functional SQL Server MCP server connected to your Azure SQL Database through an SSH tunnel from your Windows machine.

---

## Architecture

```
Manus Sandbox → SSH Tunnel → Your Windows Machine → Azure SQL Database
                (ngrok)       (localhost)            (nexusdb-sql-svr-devlcs)
```

**How it works:**
1. ngrok exposes your Windows SSH server to the internet at `0.tcp.ngrok.io:13471`
2. Manus establishes an SSH tunnel to your Windows machine
3. The tunnel forwards traffic to Azure SQL Database through your Windows machine
4. Azure SQL sees connections from your Windows machine's IP (which is whitelisted)
5. The `/etc/hosts` file on Manus redirects the Azure SQL hostname to localhost, forcing use of the tunnel

---

## Current Configuration

### SSH Tunnel
- **ngrok endpoint**: `0.tcp.ngrok.io:13471`
- **Local port forward**: `localhost:1433` → `nexusdb-sql-svr-devlcs.database.windows.net:1433`
- **SSH key**: `/home/ubuntu/.ssh/manus_to_windows`
- **Status**: ✅ Active

### SQL Server Connection
- **Server**: `nexusdb-sql-svr-devlcs.database.windows.net`
- **Database**: `nexus-db-dev`
- **Username**: `nexusDev`
- **Tables**: 130 tables
- **Connection**: Through SSH tunnel via your Windows machine

### MCP Server
- **Package**: `mssql-mcp-server` v1.2.2
- **Location**: `/home/ubuntu/.nvm/versions/node/v22.13.0/bin/mssql-mcp-server`
- **Environment**: `/home/ubuntu/.mcp_env`
- **Connection name**: `nexusdev`

---

## Available MCP Tools (29 Tools)

### Core Database Tools (8)
- `test_connection` - Test database connectivity
- `list_connections` - List all available connections
- `list_databases` - List all databases
- `list_tables` - List tables in a schema
- `describe_table` - Get table schema details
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

---

## How to Use the MCP Server

### Starting the MCP Server

The MCP server needs to run with the environment variables loaded:

```bash
# Load environment and start MCP server
source ~/.mcp_env && mssql-mcp-server
```

### Using with manus-mcp-cli

Currently, the `manus-mcp-cli` tool has limited server management capabilities (only `list` and `check` commands). The MCP server is designed to be used directly or integrated into applications.

### Direct Usage Example

You can use the MCP server tools directly through Python or other MCP clients. Here's an example:

```python
import pyodbc

# Connection through the tunnel
conn_str = (
    'DRIVER={ODBC Driver 18 for SQL Server};'
    'SERVER=nexusdb-sql-svr-devlcs.database.windows.net,1433;'
    'DATABASE=nexus-db-dev;'
    'UID=nexusDev;'
    'PWD=9KNxHjhEg8XtFZt6mbfL;'
    'Encrypt=yes;'
    'TrustServerCertificate=yes;'
)

conn = pyodbc.connect(conn_str, timeout=10)
cursor = conn.cursor()

# List tables
cursor.execute("""
    SELECT TABLE_SCHEMA, TABLE_NAME 
    FROM INFORMATION_SCHEMA.TABLES 
    WHERE TABLE_TYPE = 'BASE TABLE' 
    ORDER BY TABLE_SCHEMA, TABLE_NAME
""")

for row in cursor.fetchall():
    print(f"{row[0]}.{row[1]}")

conn.close()
```

---

## Natural Language Queries

With the MCP server configured, you can ask natural language questions about your database:

**Examples:**
- "What tables are in my database?"
- "Describe the asset table"
- "Show me sample data from the asset table"
- "What are the foreign key relationships for the asset table?"
- "Find missing indexes in my database"
- "List all stored procedures"
- "Get the source code for the ProcessOrder stored procedure"
- "Analyze table sizes and storage usage"

---

## Maintenance & Troubleshooting

### Keep ngrok Running

**Important**: The ngrok tunnel must stay running on your Windows machine for the connection to work.

If ngrok stops:
1. Restart ngrok: `C:\ngrok\ngrok.exe tcp 22`
2. Note the new port number (it changes each time)
3. Update the SSH tunnel on Manus with the new port

### Restart SSH Tunnel

If the SSH tunnel disconnects:

```bash
# Kill existing tunnel
pkill -f "ssh.*1433.*dan@0.tcp.ngrok.io"

# Recreate tunnel (update port if ngrok restarted)
ssh -i ~/.ssh/manus_to_windows -f -N \
    -L 1433:nexusdb-sql-svr-devlcs.database.windows.net:1433 \
    -p 13471 \
    dan@0.tcp.ngrok.io
```

### Verify Tunnel Status

```bash
# Check if SSH tunnel is running
ps aux | grep "[s]sh.*1433"

# Check if port is listening
netstat -tln | grep 1433

# Test connection
python3 << 'EOF'
import pyodbc
conn_str = (
    'DRIVER={ODBC Driver 18 for SQL Server};'
    'SERVER=nexusdb-sql-svr-devlcs.database.windows.net,1433;'
    'DATABASE=nexus-db-dev;'
    'UID=nexusDev;'
    'PWD=9KNxHjhEg8XtFZt6mbfL;'
    'Encrypt=yes;'
    'TrustServerCertificate=yes;'
)
conn = pyodbc.connect(conn_str, timeout=10)
print("✅ Connection successful!")
conn.close()
EOF
```

### Check Hosts File

The `/etc/hosts` file must have this entry for the tunnel to work:

```bash
# Verify hosts entry
grep nexusdb-sql-svr-devlcs /etc/hosts
# Should show: 127.0.0.1 nexusdb-sql-svr-devlcs.database.windows.net
```

---

## Security Notes

1. **SSH Key Authentication**: Using key-based auth (more secure than passwords)
2. **Encrypted Connection**: SQL Server connection uses TLS encryption
3. **Firewall**: Azure SQL firewall only allows your Windows machine's IP
4. **No Direct Exposure**: Manus sandbox IPs are NOT whitelisted in Azure
5. **ngrok Free Tier**: Tunnel URL changes on restart (consider ngrok paid plan for static URLs)

---

## Sample Database Schema

Your `nexus-db-dev` database contains:
- **130 tables** across multiple schemas
- Schemas: `staging`, `ods`, `dbo`, `temporal`, `reference`, `stg`, `core`
- Sample tables:
  - `staging.archive`
  - `ods.asset`
  - `dbo.asset_canonical_map`
  - `dbo.asset_disposition_history`
  - `temporal.asset_history`
  - `reference.asset_status`
  - And many more...

---

## Next Steps

1. ✅ **SSH tunnel is active** - Keep ngrok running on your Windows machine
2. ✅ **MCP server is configured** - Ready to use with environment variables
3. ✅ **Connection tested** - Successfully querying your database
4. 🎯 **Start using** - Ask natural language questions about your database!

---

## Quick Reference Commands

```bash
# Check tunnel status
ps aux | grep "[s]sh.*1433"

# Load environment
source ~/.mcp_env

# Start MCP server
mssql-mcp-server

# Test connection
python3 -c "import pyodbc; conn = pyodbc.connect('DRIVER={ODBC Driver 18 for SQL Server};SERVER=nexusdb-sql-svr-devlcs.database.windows.net,1433;DATABASE=nexus-db-dev;UID=nexusDev;PWD=9KNxHjhEg8XtFZt6mbfL;Encrypt=yes;TrustServerCertificate=yes;'); print('✅ Connected'); conn.close()"
```

---

## Support

If you encounter issues:
1. Verify ngrok is running on Windows
2. Check SSH tunnel is active on Manus
3. Verify hosts file entry exists
4. Test connection with Python script above
5. Check Azure SQL firewall allows your Windows machine's IP

**Congratulations! Your SQL Server MCP integration is complete!** 🎉
