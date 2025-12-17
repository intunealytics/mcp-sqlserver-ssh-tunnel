# SSH Tunnel Setup Guide: Manus to Local SQL Server

## Overview

This guide will help you set up an SSH tunnel from the Manus sandbox to your local machine, allowing secure access to your SQL Server database.

## Architecture

```
Manus Sandbox → SSH Tunnel → Your Local Machine → SQL Server
(Cloud)           (Secure)    (Your Network)      (Database)
```

---

## Part 1: Setup SSH Server on Your Local Machine

### For Windows Users

#### Option A: OpenSSH (Built-in Windows 10/11)

**1. Install OpenSSH Server**

Open PowerShell as Administrator and run:

```powershell
# Check if OpenSSH Server is installed
Get-WindowsCapability -Online | Where-Object Name -like 'OpenSSH.Server*'

# Install OpenSSH Server if not installed
Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0

# Start the SSH service
Start-Service sshd

# Set SSH service to start automatically
Set-Service -Name sshd -StartupType 'Automatic'

# Confirm the firewall rule is configured (should be created automatically)
Get-NetFirewallRule -Name *ssh*
```

**2. Configure SSH for Key-Based Authentication**

```powershell
# Create .ssh directory in your user profile
New-Item -Path "$env:USERPROFILE\.ssh" -ItemType Directory -Force

# Set proper permissions (important for security)
icacls "$env:USERPROFILE\.ssh" /inheritance:r /grant:r "$env:USERNAME:(OI)(CI)F"
```

**3. Test SSH Server**

From another terminal or machine:
```bash
ssh your-windows-username@localhost
```

#### Option B: Use WSL2 (Windows Subsystem for Linux)

If you have WSL2 installed:

```bash
# In WSL2 terminal
sudo apt update
sudo apt install openssh-server

# Start SSH service
sudo service ssh start

# Make it start automatically
sudo systemctl enable ssh
```

### For Mac Users

**SSH Server is built-in!**

**1. Enable Remote Login**

```bash
# Enable SSH (Remote Login)
sudo systemsetup -setremotelogin on

# Verify it's running
sudo systemsetup -getremotelogin
```

Or via System Preferences:
- Go to **System Preferences** → **Sharing**
- Check **Remote Login**
- Note your computer's address (e.g., `username@192.168.1.100`)

**2. Configure Firewall (if enabled)**

- System Preferences → Security & Privacy → Firewall → Firewall Options
- Ensure "Remote Login" is allowed

### For Linux Users

**1. Install OpenSSH Server**

```bash
# Ubuntu/Debian
sudo apt update
sudo apt install openssh-server

# CentOS/RHEL
sudo yum install openssh-server

# Start and enable SSH
sudo systemctl start ssh
sudo systemctl enable ssh

# Check status
sudo systemctl status ssh
```

---

## Part 2: Expose Your Local SSH Server to the Internet

Since the Manus sandbox is in the cloud, it needs to reach your local machine. You have two options:

### Option A: Using ngrok (Recommended - Easiest)

**1. Install ngrok**

- Download from: https://ngrok.com/download
- Sign up for a free account
- Install and authenticate

**2. Create TCP Tunnel for SSH**

```bash
# Start ngrok tunnel on port 22 (SSH)
ngrok tcp 22
```

**3. Note the Connection Details**

ngrok will display something like:
```
Forwarding: tcp://0.tcp.ngrok.io:12345 -> localhost:22
```

**Important:** Save these details:
- **Host**: `0.tcp.ngrok.io`
- **Port**: `12345` (example, yours will be different)

### Option B: Port Forwarding on Your Router (More Permanent)

**1. Find Your Local IP Address**

```bash
# Windows
ipconfig

# Mac/Linux
ifconfig
# or
ip addr show
```

**2. Configure Router Port Forwarding**

- Log into your router's admin panel
- Find "Port Forwarding" or "Virtual Server" settings
- Add a new rule:
  - **External Port**: 22 (or a custom port like 2222 for security)
  - **Internal IP**: Your local machine's IP (e.g., 192.168.1.100)
  - **Internal Port**: 22
  - **Protocol**: TCP

**3. Find Your Public IP**

```bash
curl ifconfig.me
```

**Security Note:** Using a non-standard port (like 2222) is more secure than port 22.

---

## Part 3: Generate SSH Key Pair for Manus

We'll generate an SSH key pair that Manus will use to connect to your machine.

**On the Manus sandbox (I'll do this):**

```bash
# Generate SSH key pair
ssh-keygen -t ed25519 -f ~/.ssh/manus_to_local -N ""

# Display the public key (you'll need to add this to your machine)
cat ~/.ssh/manus_to_local.pub
```

**On your local machine:**

Add the Manus public key to your authorized_keys file:

**Windows (OpenSSH):**
```powershell
# Add the public key to authorized_keys
Add-Content -Path "$env:USERPROFILE\.ssh\authorized_keys" -Value "PASTE_PUBLIC_KEY_HERE"

# Set proper permissions
icacls "$env:USERPROFILE\.ssh\authorized_keys" /inheritance:r /grant:r "$env:USERNAME:R"
```

**Mac/Linux:**
```bash
# Add the public key to authorized_keys
echo "PASTE_PUBLIC_KEY_HERE" >> ~/.ssh/authorized_keys

# Set proper permissions
chmod 600 ~/.ssh/authorized_keys
chmod 700 ~/.ssh
```

---

## Part 4: Create SSH Tunnel from Manus

Once your SSH server is accessible, I'll create a tunnel from Manus:

```bash
# Create SSH tunnel with port forwarding
# This forwards local port 1433 on Manus to your SQL Server through your machine
ssh -i ~/.ssh/manus_to_local \
    -L 1433:localhost:1433 \
    -N -f \
    your-username@your-host:port
```

**Explanation:**
- `-L 1433:localhost:1433` - Forward Manus port 1433 to your SQL Server port 1433
- `-N` - Don't execute remote commands
- `-f` - Run in background
- `your-username@your-host:port` - Your SSH connection details

---

## Part 5: Configure SQL Server Connection

After the tunnel is established, the MCP server will connect to `localhost:1433` on the Manus sandbox, which will be tunneled to your SQL Server.

**Connection String:**
```
Server=localhost,1433;Database=YourDatabase;User Id=sa;Password=YourPassword;Encrypt=true;TrustServerCertificate=true;
```

---

## Summary of Steps

### You Need To Do:

1. ✅ Enable SSH server on your local machine
2. ✅ Expose SSH to internet (ngrok or port forwarding)
3. ✅ Provide me with:
   - SSH connection details (host and port)
   - Your SSH username
   - SQL Server connection details (database name, SQL auth credentials)

### I Will Do:

1. ✅ Generate SSH key pair on Manus
2. ✅ Give you the public key to add to your machine
3. ✅ Create SSH tunnel from Manus to your machine
4. ✅ Configure MCP server to use the tunnel
5. ✅ Test the connection

---

## Security Considerations

- **SSH Key Authentication**: More secure than password authentication
- **ngrok**: Free tier has limitations; tunnels expire and URLs change
- **Port Forwarding**: More permanent but requires router access
- **Firewall**: Ensure your local firewall allows SSH connections
- **SQL Server**: Use strong passwords and restrict database permissions

---

## Next Steps

Please let me know:
1. Which OS are you using? (Windows/Mac/Linux)
2. Which method do you prefer? (ngrok or port forwarding)
3. Once you have SSH set up, provide the connection details

I'll then generate the SSH key and help you complete the setup!
