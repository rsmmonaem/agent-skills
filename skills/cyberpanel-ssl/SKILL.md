---
name: cyberpanel-ssl
description: >-
  Use this skill whenever the user mentions "ssl issu", "issue ssl", "fix ssl", "cyber panel ssl",
  or asks to issue, renew, or manage SSL certificates or domains for their VPS servers (npms.pro or rsmmonaem.me).
---

# CyberPanel SSL Management & VPS Runbook

This skill manages automated Let's Encrypt SSL issuance and server maintenance for your two VPS environments: **npms.pro** and **rsmmonaem.me**.

---

## 1. Saved VPS Profiles & Credentials

| VPS Hostname | IPv4 Address | User | Password | SSH Config Alias | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`npms.pro`** | `147.93.31.214` | `root` | `[REDACTED]` | `ssh npms.pro` | Active (SSH Key Authorized) |
| **`rsmmonaem.me`** | `31.97.207.190` | `root` | `[REDACTED]` | `ssh rsmmonaem.me` | Active (SSH Key Authorized) |

- **Local SSH Key**: `~/.ssh/id_ed25519`
- **SSH Config**: Configured in `~/.ssh/config` for passwordless instant access.

---

## 2. Instant SSL Issuance Workflow

When the user requests SSL issuance (e.g. *"ssl issu <domain>"* or provides a domain link):

1. **Auto-Detect Target Server**:
   - Check which server the domain's DNS points to (`147.93.31.214` -> `npms.pro`, `31.97.207.190` -> `rsmmonaem.me`).
   - If DNS is not yet pointing or if ambiguous, default to `npms.pro` or ask / check user intent.

2. **Execute Automation Script**:
   ```bash
   ~/.agents/skills/cyberpanel-ssl/scripts/issue-cyberpanel-ssl.sh "<domain>" "<vps>"
   ```

3. **What the Script Does**:
   - Tests and cleans `/root/.acme.sh/account.conf` if corrupted.
   - Ensures ACME challenge webroot `/usr/local/lsws/Example/html/.well-known/acme-challenge` exists with `755` permissions.
   - Resolves both `@` and `www` records.
   - Issues Let's Encrypt ECC production certificate (`ec-256`) using `acme.sh`.
   - Deploys certificates directly to `/etc/letsencrypt/live/<domain>/`.
   - Restarts OpenLiteSpeed (`/usr/local/lsws/bin/lswsctrl restart`).
   - Verifies the live HTTPS connection and certificate validity.
