#!/usr/bin/env python3
"""
Test SQL Server connection through SSH tunnel

This script tests the connection to SQL Server and displays basic information.
Update the connection string with your actual credentials.
"""

import pyodbc
import sys

# Connection string - update with your actual values
CONNECTION_STRING = (
    'DRIVER={ODBC Driver 18 for SQL Server};'
    'SERVER=your-server.database.windows.net,1433;'
    'DATABASE=your-database;'
    'UID=your-username;'
    'PWD=your-password;'
    'Encrypt=yes;'
    'TrustServerCertificate=yes;'
)

def test_connection():
    """Test the SQL Server connection and display basic information."""
    try:
        print("🔍 Attempting to connect to SQL Server...")
        conn = pyodbc.connect(CONNECTION_STRING, timeout=10)
        print("✅ Connection successful!\n")
        
        cursor = conn.cursor()
        
        # Get SQL Server version
        print("📊 SQL Server Information:")
        cursor.execute("SELECT @@VERSION")
        version = cursor.fetchone()[0]
        print(f"Version: {version[:100]}...\n")
        
        # Get current database
        cursor.execute("SELECT DB_NAME()")
        database = cursor.fetchone()[0]
        print(f"✅ Connected to database: {database}\n")
        
        # Count tables
        cursor.execute("""
            SELECT COUNT(*) 
            FROM INFORMATION_SCHEMA.TABLES 
            WHERE TABLE_TYPE = 'BASE TABLE'
        """)
        table_count = cursor.fetchone()[0]
        print(f"📋 Number of tables: {table_count}\n")
        
        # List schemas
        print("📁 Schemas in database:")
        cursor.execute("""
            SELECT DISTINCT TABLE_SCHEMA, COUNT(*) as table_count
            FROM INFORMATION_SCHEMA.TABLES 
            WHERE TABLE_TYPE = 'BASE TABLE'
            GROUP BY TABLE_SCHEMA
            ORDER BY table_count DESC
        """)
        for row in cursor.fetchall():
            print(f"   - {row[0]}: {row[1]} tables")
        
        print("\n✅ Connection test completed successfully!")
        
        conn.close()
        return 0
        
    except pyodbc.Error as e:
        print(f"\n❌ Connection failed!")
        print(f"Error: {e}")
        print("\nTroubleshooting:")
        print("1. Verify SSH tunnel is running: ps aux | grep ssh | grep 1433")
        print("2. Check hosts file: grep your-server /etc/hosts")
        print("3. Verify credentials are correct")
        print("4. Ensure SQL Server is accessible from your local machine")
        return 1
    except Exception as e:
        print(f"\n❌ Unexpected error: {e}")
        return 1

if __name__ == "__main__":
    sys.exit(test_connection())
