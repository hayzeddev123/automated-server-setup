#!/bin/bash
# =============================================================================
# Automated Server Update and Web Server Installation Script
# Project: Streamline server maintenance by updating systems and installing
#          both Apache2 and Nginx on remote Ubuntu/Debian servers via SSH.
# =============================================================================

set -euo pipefail
IFS=$'\n\t'

readonly SCRIPT_NAME=$(basename "$0")
readonly LOG_FILE="server_setup_$(date +%Y%m%d_%H%M%S).log"
readonly SSH_OPTS="-o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new"
REMOTE_USER_DEFAULT="ubuntu"

log() {
    local level="$1"
    shift
    local message="$*"
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] [$level] $message" | tee -a "$LOG_FILE"
}

die() {
    log "ERROR" "$*"
    exit 1
}

usage() {
    cat <<EOF
Usage: $SCRIPT_NAME [user@]host1 [[user@]host2 ...]

Examples:
  $SCRIPT_NAME 192.168.1.10 192.168.1.11
  $SCRIPT_NAME ubuntu@web1.example.com root@db1.example.com
  $SCRIPT_NAME server1 server2 server3 server4 server5

Requirements:
  - SSH key-based authentication already configured
  - Remote user must have passwordless sudo privileges
  - Target servers should be Ubuntu/Debian based
EOF
    exit 1
}

check_prerequisites() {
    command -v ssh >/dev/null 2>&1 || die "ssh is not installed on this machine"
}

validate_args() {
    if [[ $# -eq 0 ]]; then
        log "ERROR" "No servers specified"
        usage
    fi
}

normalize_host() {
    local host="$1"
    if [[ "$host" != *"@"* ]]; then
        echo "${REMOTE_USER_DEFAULT}@${host}"
    else
        echo "$host"
    fi
}

test_ssh() {
    local target="$1"
    log "INFO" "Testing SSH connectivity to $target ..."
    if ! ssh $SSH_OPTS "$target" "echo 'SSH OK'" >/dev/null 2>&1; then
        log "ERROR" "Cannot connect to $target. Check SSH keys, network, and username."
        return 1
    fi
    log "INFO" "SSH connection to $target successful"
    return 0
}

remote_setup() {
    local target="$1"

    log "INFO" "Starting update and installation on $target"

    ssh $SSH_OPTS "$target" 'bash -s' << 'REMOTE_SCRIPT'
set -euo pipefail

echo ">>> Running as: $(whoami) on $(hostname)"
echo ">>> OS: $(lsb_release -ds 2>/dev/null || head -1 /etc/os-release)"

if ! sudo -n true 2>/dev/null; then
    echo "ERROR: Passwordless sudo is required"
    exit 1
fi

export DEBIAN_FRONTEND=noninteractive

echo ">>> Updating package lists..."
sudo apt-get update -y

echo ">>> Upgrading packages (this may take several minutes)..."
sudo apt-get upgrade -y

echo ">>> Installing Nginx and Apache2..."
sudo apt-get install -y nginx apache2

echo ">>> Enabling and starting services..."
sudo systemctl enable nginx
sudo systemctl enable apache2

# Note: Both services try to bind to port 80.
# One may fail to start – this is expected when installing both.
sudo systemctl restart nginx || true
sudo systemctl restart apache2 || true

echo ">>> Checking service status..."
systemctl is-active --quiet nginx && echo "Nginx is running" || echo "Nginx is NOT running"
systemctl is-active --quiet apache2 && echo "Apache2 is running" || echo "Apache2 is NOT running"

echo ">>> Installation completed successfully on $(hostname)"
REMOTE_SCRIPT

    local rc=$?
    if [[ $rc -eq 0 ]]; then
        log "SUCCESS" "Server $target completed successfully"
    else
        log "ERROR" "Server $target failed (exit code $rc)"
        return $rc
    fi
}

main() {
    check_prerequisites
    validate_args "$@"

    log "INFO" "===== Starting Automated Server Setup ====="
    log "INFO" "Log file: $LOG_FILE"
    log "INFO" "Servers to process: $#"

    local success_count=0
    local fail_count=0
    local failed_hosts=()

    for raw_host in "$@"; do
        local target
        target=$(normalize_host "$raw_host")

        echo
        log "INFO" "--------------------------------------------------"
        log "INFO" "Processing: $target"

        if ! test_ssh "$target"; then
            ((fail_count++)) || true
            failed_hosts+=("$target")
            continue
        fi

        if remote_setup "$target"; then
            ((success_count++)) || true
        else
            ((fail_count++)) || true
            failed_hosts+=("$target")
        fi
    done

    echo
    log "INFO" "===== Execution Summary ====="
    log "INFO" "Successful : $success_count"
    log "INFO" "Failed     : $fail_count"

    if [[ $fail_count -gt 0 ]]; then
        log "ERROR" "Failed hosts: ${failed_hosts[*]}"
        exit 1
    fi

    log "INFO" "All servers processed successfully"
    exit 0
}

main "$@"
