# Testing Guide

## Recommended Testing Order

### 1. Local Syntax Check
```bash
bash -n server_setup.sh
```

### 2. Dry-run connectivity test (one server)
```bash
./server_setup.sh ubuntu@YOUR_TEST_SERVER
```

### 3. Verify remote state
```bash
ssh ubuntu@YOUR_TEST_SERVER "
  echo '=== OS ==='
  lsb_release -a
  echo
  echo '=== Nginx ==='
  systemctl status nginx --no-pager
  echo
  echo '=== Apache2 ==='
  systemctl status apache2 --no-pager
  echo
  echo '=== Listening ports ==='
  ss -tlnp | grep -E ':80|:443'
"
```

### 4. Multi-server test
Run against 2–3 virtual machines first before using production servers.

### 5. Failure scenarios to test
- Wrong IP / unreachable host
- Missing SSH key
- User without sudo privileges
- Server that is not Ubuntu/Debian

Observe that the script continues with remaining servers and reports a clear summary at the end.
