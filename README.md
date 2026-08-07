# Automated Server Update and Web Server Installation

A robust Bash script that remotely updates Ubuntu/Debian servers and installs both **Nginx** and **Apache2** using SSH key-based authentication.

This project automates routine system administration tasks, reduces human error, and ensures consistent configuration across multiple servers.

---

## Project Goals

| Goal | How it is achieved |
|------|--------------------|
| **Efficiency** | Single SSH session per server + parallel-friendly design |
| **Automation** | Fully non-interactive once keys and sudo are configured |
| **Uniformity** | Both Apache2 and Nginx installed on every server |
| **Ease of Use** | Simple command-line interface + clear logging |
| **Error Handling** | Connectivity tests, per-server failure tracking, detailed logs |

---

## Step-by-Step Process to Complete This Project

### Phase 1: Preparation (Local Machine)

1. **Install required tools**
   ```bash
   # On Ubuntu/Debian
   sudo apt update
   sudo apt install -y openssh-client git
   ```

2. **Generate an SSH key pair** (if you don't already have one)
   ```bash
   ssh-keygen -t ed25519 -C "server-automation" -f ~/.ssh/id_ed25519 -N ""
   ```

3. **Clone or create this repository**
   ```bash
   git clone https://github.com/hayzeddev123/automated-server-setup.git
   cd automated-server-setup
   chmod +x server_setup.sh
   ```

### Phase 2: Prepare the Remote Servers (do this on each of the 5 servers)

4. **Copy your public key to each server**
   ```bash
   ssh-copy-id ubuntu@SERVER_IP   # or root@SERVER_IP
   ```

5. **Enable passwordless sudo** for the remote user
   ```bash
   # On the remote server
   echo "ubuntu ALL=(ALL) NOPASSWD:ALL" | sudo tee /etc/sudoers.d/ubuntu
   sudo chmod 440 /etc/sudoers.d/ubuntu
   ```

6. **Verify connectivity**
   ```bash
   ssh ubuntu@SERVER_IP "echo 'SSH and sudo work'"
   ```

### Phase 3: Test the Script

7. **Test on a single non-production server first**
   ```bash
   ./server_setup.sh ubuntu@192.168.1.10
   ```

8. **Check the generated log file**
   ```bash
   ls -l server_setup_*.log
   cat server_setup_*.log
   ```

9. **Verify services on the remote server**
   ```bash
   ssh ubuntu@192.168.1.10 "systemctl status nginx apache2 --no-pager"
   ```

### Phase 4: Run Against All Servers

10. **Execute against all five servers**
    ```bash
    ./server_setup.sh \\
        ubuntu@192.168.1.10 \\
        ubuntu@192.168.1.11 \\
        ubuntu@192.168.1.12 \\
        ubuntu@192.168.1.13 \\
        ubuntu@192.168.1.14
    ```

11. **Review the final summary** in the terminal and the log file.

### Phase 5: Documentation & Repository

12. **Update this README** with your actual server hostnames/IPs (optional).

13. **Commit and push** any final changes.

---

## Usage

```bash
./server_setup.sh [user@]host1 [[user@]host2 ...]
```

### Examples

```bash
# Using IP addresses (default user = ubuntu)
./server_setup.sh 192.168.1.10 192.168.1.11 192.168.1.12

# Explicit usernames
./server_setup.sh ubuntu@web1 root@web2

# Mix of both
./server_setup.sh 10.0.0.5 ubuntu@10.0.0.6
```

---

## Important Notes

- **Port conflict**: Both Nginx and Apache2 listen on port 80 by default. After installation one of them will usually fail to bind. This is expected because the project requires installing **both**.
- The script assumes **Ubuntu/Debian** (uses `apt-get`).
- All activity is logged to a timestamped file: `server_setup_YYYYMMDD_HHMMSS.log`.

---

## Project Structure

```
automated-server-setup/
├── server_setup.sh      # Main automation script
├── README.md            # This documentation
├── LICENSE              # MIT License
├── .gitignore           # Ignore log files and temporary files
└── docs/
    └── TESTING.md       # Detailed testing guide
```

---

## Troubleshooting

| Problem | Solution |
|---------|----------|
| `Permission denied (publickey)` | Run `ssh-copy-id` again and verify the key is in `~/.ssh/authorized_keys` on the remote host |
| `sudo: a password is required` | Add passwordless sudo rule (see Phase 2) |
| One web server fails to start | Expected – both fight for port 80. Choose only one in production |
| Script hangs | Make sure you used `BatchMode=yes` (already included) and keys are set up |

---

## License

This project is released under the MIT License. See [LICENSE](LICENSE) for details.
