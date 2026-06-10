# ccminer-soteria — HiveOS Custom Miner Wrapper

> **HiveOS integration for [Soteria-Network/ccminer-soterg](https://github.com/Soteria-Network/ccminer-soterg)**  
> Algorithm: `soterg` | CUDA 11.8 / 12.8 / 13+ | NVIDIA GPUs only

---

## 📦 Repository Contents

| File | Purpose |
|---|---|
| `h-manifest.conf` | HiveOS custom miner metadata (name, version, algo) |
| `h-config.sh` | Translates Flight Sheet values into miner arguments |
| `h-run.sh` | Launches the miner (native binary → Docker fallback) |
| `h-stats.sh` | Parses log output and reports hashrate/stats to HiveOS |
| `h-update.sh` | Auto-updater — checks GitHub and replaces the binary |
| `install.sh` | One-command setup script for use directly on the rig |
| `.github/workflows/auto-release.yml` | GitHub Actions: monitors upstream & rebuilds package nightly |

---

## 🚀 Quick Setup (HiveOS Dashboard)

### Step 1 — Get the Installation URL

Go to the [Releases](../../releases) page of this repo and copy the `.tar.gz` download URL for the latest release.  
It will look like:
```
https://github.com/Firsttime13/ccminer-soteria-hiveos/releases/download/hiveos-v1.0.0/ccminer-soteria-hiveos-1.0.0.tar.gz
```

### Step 2 — Create a Flight Sheet

1. Log in to [HiveOS](https://hiveos.farm) and go to **Flight Sheets**.
2. Click **Add Flight Sheet**.
3. Fill in:
   - **Coin**: `SOTER` (or type manually)
   - **Wallet**: your Soteria wallet address
   - **Pool**: Custom — `stratum+tcp://pool.soteria-network.site:8323`
   - **Miner**: `Custom`

4. In the **Custom miner** section:

   | Field | Value |
   |---|---|
   | Installation URL | *(paste the `.tar.gz` URL from Step 1)* |
   | Miner name | `ccminer-soteria` |
   | Algo | `soterg` |
   | Wallet template | `%WAL%.%WORKER_NAME%` |
   | Pool URL | `stratum+tcp://pool.soteria-network.site:8323` |
   | Pass | `x` |
   | Extra config | *(leave blank or add extra ccminer flags)* |

5. **Save** and apply the Flight Sheet to your rig.

---

## 🔄 Automatic Updates

### How it works
A **GitHub Actions workflow** runs every night at 04:00 UTC. It queries the  
[Soteria-Network upstream releases](https://github.com/Soteria-Network/ccminer-soterg/releases)  
and, when a new version is found, automatically:

1. Patches the version number in `h-manifest.conf`
2. Packages a fresh `ccminer-soteria-hiveos-X.Y.Z.tar.gz`
3. Creates a new GitHub Release with install instructions

You will always find the latest wrapper on the [Releases](../../releases) page.

### Manual trigger
You can also trigger it yourself:  
→ GitHub repo → **Actions** → **Build & Release HiveOS Wrapper** → **Run workflow**

### Updating a rig that's already running
SSH into your rig (or use the HiveOS shell) and run:

```bash
/hive/miners/custom/ccminer-soteria/h-update.sh
```

This checks GitHub, downloads the latest binary, reloads the Docker image if needed, and updates the manifest version.  
Then restart the miner from the dashboard.

To force a re-download even when already on the latest version:

```bash
/hive/miners/custom/ccminer-soteria/h-update.sh --force
```

To just check what version is available without changing anything:

```bash
/hive/miners/custom/ccminer-soteria/h-update.sh --check-only
```

---

## 🛠️ Manual Install on Rig (Alternative)

If you prefer to set things up by hand from the rig shell:

```bash
# 1. Clone this wrapper repo
git clone https://github.com/Firsttime13/ccminer-soteria-hiveos.git /tmp/hiveos-wrapper
cd /tmp/hiveos-wrapper

# 2. Run the installer (downloads binary from GitHub automatically)
chmod +x install.sh
./install.sh
```

---

## ⚙️ Requirements

- HiveOS (any recent version)
- NVIDIA GPU
- NVIDIA drivers with CUDA 11.8+ (CUDA 13 recommended)
- Docker installed on the rig (only needed if native binary is absent)

---

## 🐛 Troubleshooting

| Problem | Fix |
|---|---|
| `No h-manifest.conf` error | Re-install — the tar.gz may not have extracted correctly |
| `ccminer: Permission denied` | Run `chmod +x /hive/miners/custom/ccminer-soteria/ccminer` |
| Zero hashrate in dashboard | Check log: `tail -f /var/log/miner/ccminer-soteria/ccminer-soteria.log` |
| Docker image load fails | Confirm Docker is running: `systemctl status docker` |
| GPU not detected | Verify `nvidia-smi` works and NVIDIA runtime is enabled in Docker |

---

## 🔗 Links

- **Upstream miner**: https://github.com/Soteria-Network/ccminer-soterg
- **Soteria pool**: `stratum+tcp://pool.soteria-network.site:8323`
- **HiveOS custom miner docs**: https://github.com/minershive/hiveos-linux/tree/master/hive/miners/custom

---

## 📄 License

This wrapper is released under the MIT License.  
The ccminer binary is the property of [Soteria-Network](https://github.com/Soteria-Network) — see their repository for license details.
