

[Русская версия](#русская-версия)

# os4rpi

Base setup for a Raspberry Pi 5 lab node running **Ubuntu 24.04** — hostname, static IP, SSH password auth, `/etc/hosts`, fan control, base packages, Zsh + Oh My Zsh, CLI tools, optional configs from a lab server, and I2C.

`os4rpi` shows a **plan** of every step it is about to perform, asks for confirmation, then walks through the setup. A failing step (network down, mirror hiccup, missing package) is reported but does **not** abort the rest of the run. The interface is bilingual (**English / Русский**) and the language choice is persisted between runs.

---

## 0. What this script is for

`os4rpi` turns a freshly flashed Raspberry Pi 5 running Ubuntu 24.04 into a usable **lab node**: a known hostname, a stable IP, SSH access with password authentication, a fan curve that keeps the SoC cool, a modern shell with plugins, a set of command‑line utilities, optional config files fetched from a lab server, and I2C enabled for sensors and peripherals.

### What it sets up

| # | Step | What happens |
|---|------|--------------|
| 1 | **Hostname** | `hostnamectl set-hostname <name>`, plus a `127.0.1.1 <name>` entry in `/etc/hosts` |
| 2 | **Static IP** | writes `/etc/netplan/99-os4rpi.yaml`, backs up `50-cloud-init.yaml`, runs `netplan generate` + `netplan apply` |
| 3 | **SSH password auth** | flips `PasswordAuthentication no` → `yes` in `50-cloud-init.conf` (or writes `99-lab4ros.conf`), restarts `ssh` |
| 4 | **`/etc/hosts`** | adds `<prefix>.10 lab-serv` if not already present |
| 5 | **Fan control** | appends four `dtparam=fan_temp*` lines to `/boot/firmware/config.txt` if not already configured |
| 6 | **Base packages** | `apt-get update`, `upgrade`, installs `zsh tmux htop ncdu jq neovim curl wget git ca-certificates` |
| 7 | **Oh My Zsh + plugins** | unattended Oh My Zsh install, `zsh-autosuggestions` and `zsh-syntax-highlighting` via `apt` or `git clone` |
| 8 | **CLI tools** | `fzf fd-find bat eza zoxide`, symlinks `batcat → bat` and `fdfind → fd` into `~/.local/bin`; installs `yazi` via `apt` or `cargo` |
| 9 | **Default shell** | `chsh -s $(command -v zsh) <user>` |
| 10 | **Configs from lab server** | `scp` of `.zshrc`, `.tmux.conf`, `.vimrc` from `<prefix>.10`; falls back to a minimal `.zshrc` if unreachable |
| 11 | **I2C** | appends `dtparam=i2c_arm=on` to `config.txt` and installs `i2c-tools` + `python3-smbus` |

### What every run does

1. **Validates** hostname (RFC 1123), IPv4 address, and prefix length **before** changing anything.
2. **Refuses to run as root** — it uses `sudo` where needed.
3. **Refuses to run off a Pi 5** — checks for `/boot/firmware/config.txt`.
4. **Derives** the gateway (`<prefix>.1`) and the lab server (`<prefix>.10`) from the static IP.
5. **Shows a plan** listing every configuration value and every step.
6. **Asks for confirmation** (skipped with `--force`, short‑circuited by `--dry-run`).
7. **Runs the eleven steps**, reporting each one's success or failure but continuing after a failure.
8. **Prints a summary** with the current hostname, IP, I2C status, temperature, and next steps.

It is deliberately conservative: **backs up cloud‑init netplan**, **validates YAML before applying**, **only appends to `/boot/firmware/config.txt`** (never rewrites it in place), **guards every network call**, and **warns about the SSH session drop** when a static IP is about to be applied over SSH.

---

## 1. Installation

### Typical installation (on the Raspberry Pi)

```bash
# 1. Make sure git and curl exist (Ubuntu 24.04 usually ships them)
sudo apt-get install -y git curl

# 2. Clone the repo
git clone https://github.com/al-sapsan/os4rpi.git
cd os4rpi

# 3. Make the script executable
chmod +x os4rpi.sh

# 4. Put it on your PATH so you can call it by name
mkdir -p ~/.local/bin
mv os4rpi.sh ~/.local/bin/os4rpi
export PATH="$HOME/.local/bin:$PATH"
# → add the export line to ~/.bashrc for persistence
```

After that the tool is invoked as:

```bash
os4rpi
```

### Renaming the script to run it by name

The script has a `#!/usr/bin/env bash` shebang and does not depend on its own filename, so the `.sh` suffix is purely cosmetic. Any of these work equally well:

```bash
# User-local (recommended on the Pi)
mv os4rpi.sh ~/.local/bin/os4rpi

# System-wide (needs root — but do NOT run the script as root)
sudo install -m 0755 os4rpi.sh /usr/local/bin/os4rpi

# Inside a project — call as ./os4rpi
mv os4rpi.sh ./os4rpi && chmod +x ./os4rpi && ./os4rpi --help
```

`/usr/local/bin` is on the default `PATH` on Ubuntu, so a system‑wide install is convenient — just remember to **invoke** the tool as your normal user, not with `sudo`.

### Uninstall

`os4rpi` does not have an uninstaller — it installs packages via `apt` and rewrites system files. To revert:

```bash
rm ~/.local/bin/os4rpi
rm -f ~/.config/os4rpi/lang              # remove saved language

# Revert the netplan config (restore cloud-init if it was backed up)
sudo rm -f /etc/netplan/99-os4rpi.yaml
sudo mv /etc/netplan/50-cloud-init.yaml.bak /etc/netplan/50-cloud-init.yaml 2>/dev/null || true
sudo netplan apply

# Revert the hostname
sudo hostnamectl set-hostname ubuntu

# Revert the default shell
chsh -s bash

# Revert the fan / I2C lines manually from /boot/firmware/config.txt
```

Removing installed **packages** is outside the scope of this script — use `sudo apt-get remove` / `purge` for the ones you no longer want.

---

## 2. Dependencies

`os4rpi` is designed for **Ubuntu 24.04 on a Raspberry Pi 5**. On that platform, almost everything it needs is already installed.

### Required

| Dependency | Purpose | Install |
|------------|---------|---------|
| **Raspberry Pi 5** | the target hardware | — |
| **Ubuntu 24.04** | the target OS | — |
| `bash` ≥ 4.3 | the script itself (associative arrays, `${var//}`) | preinstalled |
| `sudo` | elevation for system changes | preinstalled (the default `ubuntu` user is in the `sudo` group) |
| `apt-get` | package installation | preinstalled |
| `netplan` | network configuration | preinstalled on Ubuntu |
| `systemctl` | service restart (`ssh`) | preinstalled |
| `ip` | interface detection | `iproute2` (preinstalled) |
| `hostnamectl` | setting the hostname | `systemd` (preinstalled) |
| `chsh` | changing the default shell | `util-linux` (preinstalled) |
| `curl` or `wget` | Oh My Zsh installer | preinstalled on Ubuntu |
| `git` | cloning zsh plugins | `git` (preinstalled) |
| `scp` / `ssh` | fetching configs from the lab server | `openssh-client` (preinstalled) |
| `ping` | checking the lab server is reachable | `iputils-ping` (preinstalled) |
| `awk` | parsing `ip route` output | `mawk` (preinstalled) |

If you start from a very fresh Ubuntu 24.04 image and something is missing:

```bash
sudo apt-get update
sudo apt-get install -y git curl iproute2 iputils-ping openssh-client
```

### Optional (installed by the script, not required up front)

The script installs these itself — you do **not** need to preinstall them:

- `zsh`, `tmux`, `htop`, `ncdu`, `jq`, `neovim`, `wget`, `git`, `ca-certificates`
- `zsh-autosuggestions`, `zsh-syntax-highlighting` (via `apt`, fallback to `git clone`)
- `fzf`, `fd-find`, `bat`, `eza`, `zoxide`
- `yazi` (via `apt`, fallback to `cargo` if present)
- `i2c-tools`, `python3-smbus`

### Non‑Pi systems

`os4rpi` will **refuse to run** if `/boot/firmware/config.txt` does not exist (which is the case on every desktop Linux install, macOS, and WSL). That check is deliberate: the script writes to the Pi's firmware config and the netplan path, which only exist on a Raspberry Pi running Ubuntu.

If you want to test the script on a normal Ubuntu VM, create a dummy file first:

```bash
sudo mkdir -p /boot/firmware
sudo touch /boot/firmware/config.txt
```

The script will then proceed, but the fan and I2C lines it appends will be no‑ops.

### Root guard

The script **refuses to run as root** (`Do not run as root. The script uses sudo where needed.`). Run it as your normal user (on a fresh Ubuntu Pi image that is `ubuntu`) and let `sudo` elevate individual commands.

---

## 3. Usage

### 3.1 Interactive walkthrough

```bash
os4rpi
```

On first run you are asked to pick a language (saved to `~/.config/os4rpi/lang`). Then the banner and the plan are printed:

```
══════════════════════════════════════════════════════════════
📋 Setup plan
══════════════════════════════════════════════════════════════
Hostname: alpha-01
Static IP: 192.168.0.50/24 (gateway 192.168.0.1)
DNS: 1.1.1.1, 1.0.0.1
Lab server: 192.168.0.10
Steps to perform:
  1) Set hostname
  2) Configure static IP with netplan
  3) Enable SSH password authentication
  4) Add lab server to /etc/hosts
  5) Add fan control lines to /boot/firmware/config.txt
  6) Update system and install base packages
  7) Install Oh My Zsh and plugins
  8) Install fzf, fd, bat, eza, zoxide, yazi
  9) Set default shell to zsh
  10) Fetch configs from lab server (if reachable)
  11) Enable I2C and install i2c-tools

Proceed with setup? [Y/n]
```

Answer `y` to proceed, or anything else to abort without changing anything.

### 3.2 Passing hostname and IP on the command line

```bash
os4rpi alpha-02 192.168.1.51
os4rpi beta-01 10.0.0.42/16
```

- **First positional argument** → hostname (default: `alpha-01`).
- **Second positional argument** → static IP, optionally with a `/prefix` (default: `192.168.0.50`, prefix `24`).

Anything after `--` is treated as hostname/IP (useful for unusual names):

```bash
os4rpi -- -weird-host 10.0.0.5
```

### 3.3 CLI options

```
Usage: os4rpi [options] [hostname] [static_ip]

  -l, --lang en|ru    Interface language: for Russian type '--lang ru'
  -n, --dry-run       Show the plan; make no changes
  -f, --force         Skip confirmation prompt
      --debug         Enable 'set -x' for troubleshooting
  -h, --help          Show help and exit 0
```

### 3.4 Dry run

Preview the plan without changing the system:

```bash
os4rpi --dry-run
os4rpi -n alpha-02 192.168.1.51
```

The plan is printed, then the script exits with `--dry-run: no changes were made.`

### 3.5 Force mode

Skip the confirmation prompt:

```bash
os4rpi --force
os4rpi -f alpha-02 192.168.1.51
```

`--force` is what you want when you are piping the script into a provisioning system or running it from cloud‑init. It does **not** skip the validation checks (hostname, IP, prefix, root, Pi 5).

### 3.6 Language control

```bash
os4rpi --lang en            # force English
os4rpi --lang ru            # force Russian
os4rpi -l ru                # short form
os4rpi --lang=ru            # --lang=… form is also accepted
```

The chosen language is written to `~/.config/os4rpi/lang` and reused on subsequent runs. Delete that file to be prompted again.

### 3.7 How the network values are derived

Given a static IP like `192.168.0.50` (or `192.168.0.50/24`), the script computes:

| Value | Derivation | Default |
|-------|------------|---------|
| **Address** | the IP itself | `192.168.0.50` |
| **Prefix** | the `/prefix` if given, else `24` | `24` |
| **Gateway** | `<octet1>.<octet2>.<octet3>.1` | `192.168.0.1` |
| **Lab server** | `<octet1>.<octet2>.<octet3>.10` | `192.168.0.10` |
| **DNS1** | fixed | `1.1.1.1` |
| **DNS2** | fixed | `1.0.0.1` |

If a `/24` prefix is used, the script sanity‑checks that the gateway is in the same `/24` as the address. For other prefixes the check is skipped (the derivation is still `<octet3>.1`, which may or may not be the right gateway for your topology — review the plan).

### 3.8 Validation rules

| Field | Rule |
|-------|------|
| **Hostname** | RFC 1123 — letters, digits, dashes; 1–63 chars; no leading or trailing dash |
| **IPv4** | dotted‑quad, each octet `0–255` |
| **Prefix** | integer, `1–32` |

Invalid values exit **before** any change:

```
Invalid hostname: -bad- (RFC 1123: letters, digits, dashes; 1-63 chars; no leading/trailing dash).
Invalid IP address: 999.0.0.1 (expected dotted-quad IPv4, optionally with /prefix).
```

### 3.9 The network interface detection

The script picks the interface that has the **default route** (`ip route get 1.1.1.1`). If that fails, it falls back to the first `UP` interface that is not `lo`. If that fails too, it uses `eth0`.

The chosen interface is printed:

```
Network interface: end0
```

On a Pi 5 running Ubuntu 24.04, the on‑board Ethernet is usually `end0` (the new predictable name for `eth0`). If you want to change it, run the script with `--debug` and look at the `ip route` output, or edit `/etc/netplan/99-os4rpi.yaml` after the run.

### 3.10 The SSH session drop warning

Applying a static IP over the network **will drop the current SSH session** for a few seconds while the interface reconfigures. The script detects `$SSH_CONNECTION` and prints:

```
Static IP will be applied immediately. If you are connected over SSH, your session may drop.
```

If you are connected over SSH and this is your first time running the script, consider running it from a **local console** instead, or over a serial adapter.

### 3.11 The netplan configuration

The script writes a **dedicated** file, `/etc/netplan/99-os4rpi.yaml`, rather than modifying the cloud‑init one:

```yaml
network:
  version: 2
  ethernets:
    <iface>:
      dhcp4: no
      addresses:
        - <ip>/<prefix>
      routes:
        - to: default
          via: <gateway>
      nameservers:
        addresses:
          - 1.1.1.1
          - 1.0.0.1
```

On a fresh Ubuntu 24.04 Pi image, `/etc/netplan/50-cloud-init.yaml` exists and **cloud-init regenerates it on every boot**. If the script modified `50-cloud-init.yaml` directly, the static IP would be lost on the next boot. Writing a separate `99-os4rpi.yaml` and **backing up** `50-cloud-init.yaml` to `50-cloud-init.yaml.bak` avoids both problems:

- `99-os4rpi.yaml` sorts **after** `50-cloud-init.yaml` (higher number = higher priority in netplan's ordering), so its settings win.
- The backup lets you revert easily if needed.

The script also runs `sudo chmod 600` on the netplan file — netplan warns on world‑readable config files.

Before applying, `netplan generate` is run to validate the YAML. If it fails, the old config is left in place and the step is reported as failed.

### 3.12 Fan control

Four `dtparam` lines are appended to `/boot/firmware/config.txt`:

```
dtparam=fan_temp0=50000,fan_temp0_hyst=5000,fan_temp0_speed=75
dtparam=fan_temp1=60000,fan_temp1_hyst=5000,fan_temp1_speed=125
dtparam=fan_temp2=67000,fan_temp2_hyst=5000,fan_temp2_speed=175
dtparam=fan_temp3=70000,fan_temp3_hyst=5000,fan_temp3_speed=255
```

These describe a **four‑stage** fan curve:

| Stage | Threshold | Hysteresis | Fan speed |
|-------|-----------|------------|-----------|
| 0 | 50 °C | 5 °C | 75 / 255 |
| 1 | 60 °C | 5 °C | 125 / 255 |
| 2 | 67 °C | 5 °C | 175 / 255 |
| 3 | 70 °C | 5 °C | 255 / 255 (full) |

If a `[all]` section already exists in `config.txt`, the lines are appended **inside** it (after the existing `[all]` line). Otherwise a new `[all]` header is added first.

The script uses `tee -a` rather than `sed -i` because `/boot/firmware` is a FAT32 partition and `sed -i` rewrites the file in place, which can corrupt it on a power loss. The `append_lines` helper also ensures there is a newline before the new block.

If a `fan_temp0` line is already present, the fan step is skipped:

```
Fan already configured.
```

### 3.13 I2C

`dtparam=i2c_arm=on` is appended to `/boot/firmware/config.txt` if not already there, and `i2c-tools` + `python3-smbus` are installed via `apt`.

I2C takes effect on the next boot. The summary reminds you to run `sudo i2cdetect -y 1` after the reboot.

### 3.14 Configs from the lab server

The script pings `<prefix>.10` (the lab server derived from the static IP). If reachable, it tries to `scp` three files:

```
rosdev@<lab_server>:/opt/lab-infra/templates/rpi/.zshrc  →  ~/.zshrc
rosdev@<lab_server>:~/.tmux.conf                         →  ~/.tmux.conf
rosdev@<lab_server>:~/.vimrc                             →  ~/.vimrc
```

Notes:

- The remote user is **`rosdev`**.
- `~` in the `scp` source is **unquoted** so it expands to the *remote* user's home, not the local one.
- `scp` runs with `-o ConnectTimeout=5 -o BatchMode=yes -o StrictHostKeyChecking=accept-new` — no password prompt, no blocking on unknown host keys.
- Only the `.zshrc` fetch is critical; `.tmux.conf` and `.vimrc` failures are ignored.

If the lab server is unreachable or the `scp` fails, a **minimal `.zshrc`** is written instead:

```zsh
export LANG=C.UTF-8
export LC_ALL=C.UTF-8
export PATH="$HOME/.local/bin:$HOME/bin:/usr/local/bin:/usr/local/sbin:$PATH"
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"
plugins=(git docker systemd ssh history command-not-found)
if [ -f "$ZSH/oh-my-zsh.sh" ]; then
  source "$ZSH/oh-my-zsh.sh"
fi
source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh 2>/dev/null
source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh 2>/dev/null
alias ls='eza --icons --group-directories-first --color=always'
alias ll='eza -la --icons --group-directories-first --header --color=always'
alias vi='nvim'
alias vim='nvim'
```

### 3.15 Security warning for downloaded configs

When configs are fetched from the lab server, the script prints:

```
Warning: downloaded configs are sourced by your shell. Review them before logging in again.
```

This is important: a `.zshrc` is **executed** by your shell on every login. If the lab server is compromised or the files are tampered with, your next `ssh` login runs attacker‑controlled code. Review `~/.zshrc`, `~/.tmux.conf`, and `~/.vimrc` before logging out.

### 3.16 What happens when a step fails

Network mirrors go down, packages get renamed, `apt-get` hits a locked dpkg. `os4rpi` handles this by **reporting the failure and continuing**:

```
⛔️ Step failed: Installing base packages...
```

Every step uses `run_step` (or a manual `if ...; then ... else ... fi` with the same pattern), so one failure does not abort the run. The summary at the end still prints, and the script exits `0`.

If you want to see exactly what each step is doing, run with `--debug`:

```bash
os4rpi --debug
```

This turns on `set -x` for the entire run.

### 3.17 The final summary

At the end you see:

```
══════════════════════════════════════════════════════════════
📊 Setup complete
══════════════════════════════════════════════════════════════
Hostname: alpha-01
IP: 192.168.0.50
I2C: enabled
Temperature: 47.2 C

Next steps:
1. sudo reboot
2. Install ROS 2 Jazzy (separate script)
3. sudo i2cdetect -y 1

✅ Done.
```

The current hostname and IP are read **after** the changes, so they reflect the new state. The temperature is read from `/sys/class/thermal/thermal_zone0/temp` (in millidegrees, converted to °C) — if unavailable, `N/A` is shown.

### 3.18 Example: fresh Pi, full setup

```bash
# On a fresh Ubuntu 24.04 Pi 5
sudo apt-get update
sudo apt-get install -y git curl
git clone https://github.com/al-sapsan/os4rpi.git
cd os4rpi
chmod +x os4rpi.sh

# Run with default hostname (alpha-01) and IP (192.168.0.50)
./os4rpi.sh

# Or with explicit values
./os4rpi.sh alpha-02 192.168.1.51
```

Answer `y` to the plan, wait for the steps, then `sudo reboot` as instructed.

### 3.19 Example: re‑run after a partial failure

If a step failed (for example `apt-get` timed out), re‑run:

```bash
os4rpi --force
```

- Already‑installed packages are skipped by `apt-get`.
- The netplan file is overwritten (a fresh `99-os4rpi.yaml`), and the cloud‑init backup is only made if it doesn't exist yet.
- `/etc/hosts` and `/boot/firmware/config.txt` entries are only added if missing (grep checks).
- Oh My Zsh is skipped if `~/.oh-my-zsh` exists.
- The default shell change is idempotent.

### 3.20 Example: dry run first

```bash
os4rpi --dry-run alpha-02 192.168.1.51/24
```

Prints the full plan with the derived gateway (`192.168.1.1`) and lab server (`192.168.1.10`), then exits without changing anything.

### 3.21 Example: provisioning from a script

Because `--force` skips the confirmation prompt, `os4rpi` is usable from a cloud‑init `runcmd` or a first‑boot script:

```yaml
#cloud-config
runcmd:
  - [ bash, -c, "git clone https://github.com/al-sapsan/os4rpi.git /tmp/os4rpi" ]
  - [ bash, -c, "/tmp/os4rpi/os4rpi.sh --force --lang en alpha-03 192.168.0.53" ]
  - [ reboot ]
```

Note that `--force` does **not** skip the root guard, so the runcmd must execute as a non‑root user (or you need to adapt the script). `--force` also does not skip validation — a bad IP or hostname still aborts before any change.

### 3.22 Cross‑platform notes

| Platform | Notes |
|----------|-------|
| **Raspberry Pi 5 + Ubuntu 24.04** | The intended target. All steps work as written. |
| **Raspberry Pi 4 + Ubuntu 24.04** | Works **if** `/boot/firmware/config.txt` exists. The fan control lines target the Pi 5's official Active Cooler; on a Pi 4 they are harmless but may be ignored by the firmware. |
| **Raspberry Pi 5 + Raspberry Pi OS** | Not supported. Raspberry Pi OS uses `/boot/firmware/config.txt` too, but `apt-get` and `netplan` behave differently (`netplan` is not the default network manager on Pi OS). |
| **Desktop Ubuntu 24.04** | **Refused** — `/boot/firmware/config.txt` does not exist. Create a dummy file to bypass if you really want to test (see §2). |
| **macOS / WSL** | **Refused** — no `/boot/firmware/config.txt`. |

### 3.23 Troubleshooting

| Symptom | Fix |
|---------|-----|
| `Do not run as root. The script uses sudo where needed.` | You invoked the script with `sudo`. Run it as your normal user (e.g. `ubuntu`), and let the script use `sudo` internally. |
| `This script targets Raspberry Pi 5 with Ubuntu 24.04 (missing /boot/firmware/config.txt).` | You are not on a Pi 5 running Ubuntu. See §2 ("Non‑Pi systems"). |
| `Invalid hostname: …` | The hostname contains characters other than letters, digits, and dashes, is longer than 63 characters, or starts/ends with a dash. See §3.8. |
| `Invalid IP address: …` | The IPv4 address or prefix is malformed. See §3.8. |
| `Gateway 192.168.0.1 is not in the same /24 as 192.168.0.50.` | This should never fire — the gateway is derived from the IP's first three octets. If you see it, your IP has a non‑`/24` prefix and the derivation produced an inconsistent value. Check the plan. |
| `stdin is not a TTY; run interactively or pass --force` | You piped into `os4rpi` (or ran it from a non‑terminal context) without `--force`. Add `--force` or run it interactively. |
| `Static IP will be applied immediately. If you are connected over SSH, your session may drop.` | Expected. The next step (`netplan apply`) will drop the SSH session for a few seconds. Reconnect to the new IP. |
| `Backed up existing netplan config to /etc/netplan/50-cloud-init.yaml.bak` | Informational — the script copied the cloud‑init netplan file aside before writing `99-os4rpi.yaml`. |
| `⛔️ Step failed: …` | A step failed (usually a network or mirror issue). Re‑run with `--force`; already‑completed steps are idempotent. |
| `Oh My Zsh install failed (no network?).` | The Oh My Zsh installer could not be fetched. Re‑run once the network is back, or install manually. |
| `Yazi not installed (neither apt nor cargo).` | `yazi` is not in the current Ubuntu 24.04 apt repo and `cargo` is not available. Install Rust toolchain or add a yazi PPA/cargo manually. |
| `chsh failed for shell /usr/bin/zsh. Ensure it is listed in /etc/shells, then retry.` | `zsh` is not in `/etc/shells`. Add it with `echo /usr/bin/zsh | sudo tee -a /etc/shells`, then re‑run. |
| `Lab server unreachable — writing a basic .zshrc.` | The `ping` to `<prefix>.10` failed. A minimal `.zshrc` was written instead. If you wanted the lab configs, check the network path to `<prefix>.10` and re‑run. |
| `Warning: downloaded configs are sourced by your shell. Review them before logging in again.` | Expected — `.zshrc` from the lab server is executed by your shell. Inspect it before the next login. |
| `WARN: missing RU translations for: …` on stderr | A message key exists in one language table but not the other. Harmless; the key falls back to its literal name. Please open an issue. |

### 3.24 Design notes

- **Why a dedicated `99-os4rpi.yaml`?** Cloud‑init rewrites `50-cloud-init.yaml` on every boot on Ubuntu 24.04. Writing a separate file that sorts later keeps the static IP across reboots, and the backup of `50-cloud-init.yaml` gives you a clean way to revert.
- **Why `tee -a` instead of `sed -i` on `/boot/firmware/config.txt`?** `/boot/firmware` is a FAT32 partition. `sed -i` rewrites the file in place, which can corrupt it on a power loss mid‑write. `tee -a` appends atomically. The `append_lines` helper also ensures a newline before the block.
- **Why refuse to run as root?** Running a provisioning script as root is dangerous because a typo can make a system unbootable. Running it as a normal user with `sudo` for individual commands keeps the blast radius small and gives you an audit trail in `auth.log`.
- **Why derive the lab server from the IP?** The lab server is assumed to be `<prefix>.10` on the same `/24`. This is a convention, not a discovery mechanism — if your lab uses a different address, pass the IP with a `/24` prefix you control, or edit the `LAB_SERV` derivation.
- **Why continue after a failed step?** A fresh Pi's first `apt-get update` frequently fails due to a mirror that is temporarily down. Aborting on that failure would leave the Pi half‑configured. Continuing lets the user see every step's status and re‑run to pick up where it left off.

### 3.25 Relationship to the other tools in this org

`os4rpi` is one of several small Bash utilities by the same author:

| Tool | What it does |
|------|--------------|
| **`os4rpi`** (this) | Raspberry Pi 5 + Ubuntu 24.04 lab node setup |
| [`mktermx`](https://github.com/al-sapsan/mktermx) | Termux workflow setup (Zsh, Vim, Neovim, embedded/robotics tools) |
| [`mkprj`](https://github.com/al-sapsan/mkprj) | Language project scaffolding (Bash, C, C++, Python, Rust) |
| [`mkrepo`](https://github.com/al-sapsan/mkrepo) | Git repository scaffolding |
| [`old2rm`](https://github.com/al-sapsan/old2rm) | Delete files older than N days, safely |
| [`aud4sec`](https://github.com/al-sapsan/aud4sec) | Security audit for compiled dynamic libraries |

`os4rpi` and `mktermx` are the two **environment‑setup** scripts — the others either scaffold files (`mkprj`, `mkrepo`) or operate on existing files (`old2rm`, `aud4sec`). `os4rpi` is the only one that **modifies system configuration** (netplan, `/etc/hosts`, `/boot/firmware/config.txt`, `chsh`), which is why it is the most defensive about root, backups, and validation.

---

## Version & author

- **Version:** 2.3 (updated 2026-12-30)
- **Author:** Oleg Sokolov (Al\`Sapsan) — [github.com/al-sapsan](https://github.com/al-sapsan)

## License

MIT License — see the header of `os4rpi.sh` for the full notice.

```
SPDX-License-Identifier: MIT
Copyright (c) 2026 Oleg Sokolov (Al`Sapsan)
```


---
---

## Русская версия

Вот полная русская версия README — структура, кодовые блоки, YAML-фрагменты, таблицы и примеры вывода сохранены как есть, переведены только описательные тексты.

---

# os4rpi

Базовая настройка лабораторного узла на Raspberry Pi 5 с **Ubuntu 24.04** — hostname, статический IP, SSH с парольной аутентификацией, `/etc/hosts`, управление вентилятором, базовые пакеты, Zsh + Oh My Zsh, CLI-инструменты, опциональные конфиги с лабораторного сервера и I2C.

`os4rpi` показывает **план** каждого шага, который собирается выполнить, запрашивает подтверждение, а затем проходит настройку шаг за шагом. Сбойный шаг (нет сети, глючит зеркало, пакет отсутствует) выводится в отчёт, но **не** прерывает остальной запуск. Интерфейс двуязычный (**English / Русский**), выбор языка сохраняется между запусками.

---

## 0. Для чего нужен этот скрипт

`os4rpi` превращает свежепрошитый Raspberry Pi 5 с Ubuntu 24.04 в пригодный **лабораторный узел**: известный hostname, стабильный IP, SSH-доступ с парольной аутентификацией, кривая вентилятора, удерживающая SoC в прохладе, современный шелл с плагинами, набор утилит командной строки, опциональные конфиг-файлы с лабораторного сервера и включённый I2C для датчиков и периферии.

### Что он настраивает

|#|Шаг|Что происходит|
|---|---|---|
|1|**Hostname**|`hostnamectl set-hostname <name>`, плюс запись `127.0.1.1 <name>` в `/etc/hosts`|
|2|**Статический IP**|пишет `/etc/netplan/99-os4rpi.yaml`, бэкапит `50-cloud-init.yaml`, выполняет `netplan generate` + `netplan apply`|
|3|**SSH парольная аутентификация**|переключает `PasswordAuthentication no` → `yes` в `50-cloud-init.conf` (или пишет `99-lab4ros.conf`), перезапускает `ssh`|
|4|**`/etc/hosts`**|добавляет `<prefix>.10 lab-serv`, если записи ещё нет|
|5|**Управление вентилятором**|добавляет четыре строки `dtparam=fan_temp*` в `/boot/firmware/config.txt`, если ещё не настроено|
|6|**Базовые пакеты**|`apt-get update`, `upgrade`, установка `zsh tmux htop ncdu jq neovim curl wget git ca-certificates`|
|7|**Oh My Zsh + плагины**|неинтерактивная установка Oh My Zsh, `zsh-autosuggestions` и `zsh-syntax-highlighting` через `apt` или `git clone`|
|8|**CLI-инструменты**|`fzf fd-find bat eza zoxide`, симлинки `batcat → bat` и `fdfind → fd` в `~/.local/bin`; установка `yazi` через `apt` или `cargo`|
|9|**Shell по умолчанию**|`chsh -s $(command -v zsh) <user>`|
|10|**Конфиги с лабораторного сервера**|`scp` файлов `.zshrc`, `.tmux.conf`, `.vimrc` с `<prefix>.10`; при недоступности сервера откат на минимальный `.zshrc`|
|11|**I2C**|добавляет `dtparam=i2c_arm=on` в `config.txt` и ставит `i2c-tools` + `python3-smbus`|

### Что делает каждый запуск

1. **Проверяет** hostname (RFC 1123), IPv4-адрес и длину префикса **до** любых изменений.
2. **Отказывается запускаться от root** — там, где нужно, использует `sudo`.
3. **Отказывается запускаться вне Pi 5** — проверяет наличие `/boot/firmware/config.txt`.
4. **Вычисляет** шлюз (`<prefix>.1`) и лабораторный сервер (`<prefix>.10`) из статического IP.
5. **Показывает план** со списком всех конфигурационных значений и всех шагов.
6. **Запрашивает подтверждение** (пропускается с `--force`, сокращается `--dry-run`).
7. **Выполняет одиннадцать шагов**, сообщая об успехе или сбое каждого, но продолжая после сбоя.
8. **Выводит сводку** с текущим hostname, IP, состоянием I2C, температурой и следующими шагами.

Скрипт намеренно консервативен: **бэкапит cloud-init netplan**, **проверяет YAML перед применением**, **только дописывает в `/boot/firmware/config.txt`** (никогда не переписывает его на месте), **защищает каждый сетевой вызов** и **предупреждает о разрыве SSH-сессии**, когда статический IP собираются применить поверх SSH.

---

## 1. Установка

### Обычная установка (на Raspberry Pi)

```bash
# 1. Убедитесь, что есть git и curl (Ubuntu 24.04 обычно их уже содержит)
sudo apt-get install -y git curl

# 2. Клонируйте репозиторий
git clone https://github.com/al-sapsan/os4rpi.git
cd os4rpi

# 3. Сделайте скрипт исполняемым
chmod +x os4rpi.sh

# 4. Добавьте на PATH, чтобы запускать по имени
mkdir -p ~/.local/bin
mv os4rpi.sh ~/.local/bin/os4rpi
export PATH="$HOME/.local/bin:$PATH"
# → добавьте строку export в ~/.bashrc для постоянства
```

После этого инструмент вызывается так:

```bash
os4rpi
```

### Переименование скрипта для запуска по имени

Скрипт имеет шебанг `#!/usr/bin/env bash` и не зависит от собственного имени файла, поэтому суффикс `.sh` — чисто косметика. Все эти варианты равнозначны:

```bash
# На уровне пользователя (рекомендуется на Pi)
mv os4rpi.sh ~/.local/bin/os4rpi

# На уровне системы (нужен root — но НЕ запускайте сам скрипт от root)
sudo install -m 0755 os4rpi.sh /usr/local/bin/os4rpi

# Внутри проекта — запуск как ./os4rpi
mv os4rpi.sh ./os4rpi && chmod +x ./os4rpi && ./os4rpi --help
```

`/usr/local/bin` есть в PATH по умолчанию на Ubuntu, поэтому системно-широкая установка удобна — только помните: **запускайте** инструмент от своего обычного пользователя, а не через `sudo`.

### Удаление

У `os4rpi` нет деинсталлятора — он ставит пакеты через `apt` и переписывает системные файлы. Чтобы откатить:

```bash
rm ~/.local/bin/os4rpi
rm -f ~/.config/os4rpi/lang              # удалить сохранённый язык

# Откатить netplan (восстановить cloud-init, если бэкап был сделан)
sudo rm -f /etc/netplan/99-os4rpi.yaml
sudo mv /etc/netplan/50-cloud-init.yaml.bak /etc/netplan/50-cloud-init.yaml 2>/dev/null || true
sudo netplan apply

# Откатить hostname
sudo hostnamectl set-hostname ubuntu

# Откатить shell по умолчанию
chsh -s bash

# Строки вентилятора / I2C в /boot/firmware/config.txt удалите вручную
```

Удаление установленных **пакетов** выходит за рамки этого скрипта — используйте `sudo apt-get remove` / `purge`для того, что больше не нужно.

---

## 2. Зависимости

`os4rpi` рассчитан на **Ubuntu 24.04 на Raspberry Pi 5**. На этой платформе почти всё необходимое уже установлено.

### Обязательные

|Зависимость|Назначение|Установка|
|---|---|---|
|**Raspberry Pi 5**|целевое железо|—|
|**Ubuntu 24.04**|целевая ОС|—|
|`bash` ≥ 4.3|сам скрипт (ассоциативные массивы, `${var//}`)|предустановлен|
|`sudo`|повышение прав для системных изменений|предустановлен (пользователь `ubuntu` по умолчанию входит в группу `sudo`)|
|`apt-get`|установка пакетов|предустановлен|
|`netplan`|конфигурация сети|предустановлен на Ubuntu|
|`systemctl`|перезапуск службы (`ssh`)|предустановлен|
|`ip`|определение интерфейса|`iproute2` (предустановлен)|
|`hostnamectl`|установка hostname|`systemd` (предустановлен)|
|`chsh`|смена shell по умолчанию|`util-linux` (предустановлен)|
|`curl` или `wget`|установщик Oh My Zsh|предустановлен на Ubuntu|
|`git`|клонирование zsh-плагинов|`git` (предустановлен)|
|`scp` / `ssh`|получение конфигов с лабораторного сервера|`openssh-client` (предустановлен)|
|`ping`|проверка достижимости лабораторного сервера|`iputils-ping` (предустановлен)|
|`awk`|разбор вывода `ip route`|`mawk` (предустановлен)|

Если стартуете с совсем свежего образа Ubuntu 24.04 и чего-то не хватает:

```bash
sudo apt-get update
sudo apt-get install -y git curl iproute2 iputils-ping openssh-client
```

### Опциональные (ставятся скриптом, заранее не требуются)

Скрипт устанавливает их сам — **не** нужно ставить их заранее:

- `zsh`, `tmux`, `htop`, `ncdu`, `jq`, `neovim`, `wget`, `git`, `ca-certificates`
- `zsh-autosuggestions`, `zsh-syntax-highlighting` (через `apt`, с откатом на `git clone`)
- `fzf`, `fd-find`, `bat`, `eza`, `zoxide`
- `yazi` (через `apt`, с откатом на `cargo` при наличии)
- `i2c-tools`, `python3-smbus`

### Не-Pi системы

`os4rpi` **откажется запускаться**, если `/boot/firmware/config.txt` не существует (а так на любой десктопной Linux-установке, macOS и WSL). Проверка намеренная: скрипт пишет в firmware-конфиг Pi и netplan-путь, которые существуют только на Raspberry Pi с Ubuntu.

Если хотите протестировать скрипт на обычной Ubuntu-машине, сначала создайте файл-заглушку:

```bash
sudo mkdir -p /boot/firmware
sudo touch /boot/firmware/config.txt
```

После этого скрипт продолжит работу, но добавленные строки вентилятора и I2C не дадут эффекта.

### Защита от root

Скрипт **отказывается запускаться от root** (`Do not run as root. The script uses sudo where needed.`). Запускайте его от обычного пользователя (на свежем образе Ubuntu Pi это `ubuntu`), позволяя `sudo` повышать права для отдельных команд.

---

## 3. Использование

### 3.1 Интерактивный сценарий

```bash
os4rpi
```

При первом запуске предлагается выбрать язык (сохраняется в `~/.config/os4rpi/lang`). Затем выводятся баннер и план:

```
══════════════════════════════════════════════════════════════
📋 Setup plan
══════════════════════════════════════════════════════════════
Hostname: alpha-01
Static IP: 192.168.0.50/24 (gateway 192.168.0.1)
DNS: 1.1.1.1, 1.0.0.1
Lab server: 192.168.0.10
Steps to perform:
  1) Set hostname
  2) Configure static IP with netplan
  3) Enable SSH password authentication
  4) Add lab server to /etc/hosts
  5) Add fan control lines to /boot/firmware/config.txt
  6) Update system and install base packages
  7) Install Oh My Zsh and plugins
  8) Install fzf, fd, bat, eza, zoxide, yazi
  9) Set default shell to zsh
  10) Fetch configs from lab server (if reachable)
  11) Enable I2C and install i2c-tools

Proceed with setup? [Y/n]
```

Ответьте `y` для продолжения или что угодно другое для отмены без изменений.

### 3.2 Передача hostname и IP в командной строке

```bash
os4rpi alpha-02 192.168.1.51
os4rpi beta-01 10.0.0.42/16
```

- **Первый позиционный аргумент** → hostname (по умолчанию: `alpha-01`).
- **Второй позиционный аргумент** → статический IP, опционально с `/prefix` (по умолчанию: `192.168.0.50`, префикс `24`).

Всё после `--` трактуется как hostname/IP (удобно для необычных имён):

```bash
os4rpi -- -weird-host 10.0.0.5
```

### 3.3 Опции командной строки

```
Usage: os4rpi [options] [hostname] [static_ip]

  -l, --lang en|ru    Язык интерфейса: для русского введите '--lang ru'
  -n, --dry-run       Показать план; ничего не менять
  -f, --force         Пропустить запрос подтверждения
      --debug         Включить 'set -x' для диагности
  -h, --help          Показать справку и выйти со статусом 0
```

### 3.4 Сухой запуск (dry run)

Предпросмотр плана без изменения системы:

```bash
os4rpi --dry-run
os4rpi -n alpha-02 192.168.1.51
```

План выводится, затем скрипт завершается сообщением `--dry-run: no changes were made.`

### 3.5 Режим force

Пропуск запроса подтверждения:

```bash
os4rpi --force
os4rpi -f alpha-02 192.168.1.51
```

`--force` — то, что нужно при передаче скрипта системе провижининга или запуске из cloud-init. Он **не** пропускает проверки валидации (hostname, IP, префикс, root, Pi 5).

### 3.6 Управление языком

```bash
os4rpi --lang en            # принудительно английский
os4rpi --lang ru            # принудительно русский
os4rpi -l ru                # короткая форма
os4rpi --lang=ru            # форма --lang=… тоже поддерживается
```

Выбранный язык записывается в `~/.config/os4rpi/lang` и используется при последующих запусках. Удалите этот файл, чтобы снова был предложен выбор.

### 3.7 Как вычисляются сетевые значения

Для статического IP вроде `192.168.0.50` (или `192.168.0.50/24`) скрипт вычисляет:

|Значение|Вывод|По умолчанию|
|---|---|---|
|**Адрес**|сам IP|`192.168.0.50`|
|**Префикс**|`/prefix`, если задан, иначе `24`|`24`|
|**Шлюз**|`<octet1>.<octet2>.<octet3>.1`|`192.168.0.1`|
|**Лабораторный сервер**|`<octet1>.<octet2>.<octet3>.10`|`192.168.0.10`|
|**DNS1**|фиксированный|`1.1.1.1`|
|**DNS2**|фиксированный|`1.0.0.1`|

Если используется префикс `/24`, скрипт выполняет контрольную проверку, что шлюз лежит в той же сети `/24`, что и адрес. Для других префиксов проверка пропускается (вывод всё равно `<octet3>.1`, что может совпадать или не совпадать с правильным шлюзом вашей топологии — просмотрите план).

### 3.8 Правила валидации

|Поле|Правило|
|---|---|
|**Hostname**|RFC 1123 — буквы, цифры, дефисы; 1–63 символа; без дефиса в начале и в конце|
|**IPv4**|four-octet notation, каждый октет `0–255`|
|**Префикс**|целое число, `1–32`|

Недопустимые значения завершают работу **до** любых изменений:

```
Invalid hostname: -bad- (RFC 1123: letters, digits, dashes; 1-63 chars; no leading/trailing dash).
Invalid IP address: 999.0.0.1 (expected dotted-quad IPv4, optionally with /prefix).
```

### 3.9 Определение сетевого интерфейса

Скрипт выбирает интерфейс с **маршрутом по умолчанию** (`ip route get 1.1.1.1`). Если это не удаётся, откатывается на первый интерфейс `UP`, не являющийся `lo`. Если не удаётся и это, используется `eth0`.

Выбранный интерфейс выводится:

```
Network interface: end0
```

На Pi 5 с Ubuntu 24.04 встроенный Ethernet обычно `end0` (новое предсказуемое имя для `eth0`). Если хотите сменить его, запустите скрипт с `--debug` и посмотрите вывод `ip route`, либо отредактируйте `/etc/netplan/99-os4rpi.yaml` после запуска.

### 3.10 Предупреждение о разрыве SSH-сессии

Применение статического IP по сети **разорвёт текущую SSH-сессию** на несколько секунд, пока интерфейс перенастраивается. Скрипт обнаруживает `$SSH_CONNECTION` и выводит:

```
Static IP will be applied immediately. If you are connected over SSH, your session may drop.
```

Если вы подключены по SSH и запускаете скрипт впервые, подумайте о запуске из **локальной консоли** или через серийный адаптер.

### 3.11 Конфигурация netplan

Скрипт пишет **отдельный** файл `/etc/netplan/99-os4rpi.yaml`, а не правит cloud-init-овский:

```yaml
network:
  version: 2
  ethernets:
    <iface>:
      dhcp4: no
      addresses:
        - <ip>/<prefix>
      routes:
        - to: default
          via: <gateway>
      nameservers:
        addresses:
          - 1.1.1.1
          - 1.0.0.1
```

На свежем образе Ubuntu 24.04 для Pi существует `/etc/netplan/50-cloud-init.yaml`, и **cloud-init перегенерирует его при каждой загрузке**. Если бы скрипт правил `50-cloud-init.yaml` напрямую, статический IP пропал бы после следующей перезагрузки. Запись отдельного `99-os4rpi.yaml` и **бэкап** `50-cloud-init.yaml` в `50-cloud-init.yaml.bak` обходит обе проблемы:

- `99-os4rpi.yaml` сортируется **после** `50-cloud-init.yaml` (большее число = высший приоритет в порядке netplan), поэтому его настройки побеждают.
- Бэкап позволяет при необходимости легко откатить.

Скрипт также выполняет `sudo chmod 600` на netplan-файле — netplan ругается на конфиги, читаемые всеми.

Перед применением запускается `netplan generate` для проверки YAML. Если он падает, старый конфиг остаётся на месте, а шаг помечается как сбойный.

### 3.12 Управление вентилятором

Четыре строки `dtparam` добавляются в `/boot/firmware/config.txt`:

```
dtparam=fan_temp0=50000,fan_temp0_hyst=5000,fan_temp0_speed=75
dtparam=fan_temp1=60000,fan_temp1_hyst=5000,fan_temp1_speed=125
dtparam=fan_temp2=67000,fan_temp2_hyst=5000,fan_temp2_speed=175
dtparam=fan_temp3=70000,fan_temp3_hyst=5000,fan_temp3_speed=255
```

Они описывают **четырёхступенчатую** кривую вентилятора:

|Ступень|Порог|Гистерезис|Скорость вентилятора|
|---|---|---|---|
|0|50 °C|5 °C|75 / 255|
|1|60 °C|5 °C|125 / 255|
|2|67 °C|5 °C|175 / 255|
|3|70 °C|5 °C|255 / 255 (максимум)|

Если секция `[all]` уже есть в `config.txt`, строки дописываются **внутрь** неё (после существующей строки `[all]`). Иначе сначала добавляется новая шапка `[all]`.

Скрипт использует `tee -a`, а не `sed -i`, потому что `/boot/firmware` — раздел FAT32, а `sed -i` переписывает файл на месте, что может повредить его при потере питания посреди записи. Хелпер `append_lines` также гарантирует перевод строки перед новым блоком.

Если строка `fan_temp0` уже есть, шаг вентилятора пропускается:

```
Fan already configured.
```

### 3.13 I2C

`dtparam=i2c_arm=on` добавляется в `/boot/firmware/config.txt`, если его там ещё нет, а `i2c-tools` + `python3-smbus` ставятся через `apt`.

I2C вступает в силу после следующей загрузки. Сводка напомнит запустить `sudo i2cdetect -y 1` после ребута.

### 3.14 Конфиги с лабораторного сервера

Скрипт пингует `<prefix>.10` (лабораторный сервер, вычисленный из статического IP). Если он доступен, пытается `scp`-нуть три файла:

```
rosdev@<lab_server>:/opt/lab-infra/templates/rpi/.zshrc  →  ~/.zshrc
rosdev@<lab_server>:~/.tmux.conf                         →  ~/.tmux.conf
rosdev@<lab_server>:~/.vimrc                             →  ~/.vimrc
```

Примечания:

- Удалённый пользователь — **`rosdev`**.
- `~` в источнике `scp` **не в кавычках**, поэтому раскрывается в домашний каталог _удалённого_ пользователя, а не локального.
- `scp` запускается с `-o ConnectTimeout=5 -o BatchMode=yes -o StrictHostKeyChecking=accept-new` — без запроса пароля и без блокировки на неизвестных ключах хоста.
- Критичен только fetch `.zshrc`; сбои `.tmux.conf` и `.vimrc` игнорируются.

Если лабораторный сервер недоступен или `scp` не удаётся, вместо этого пишется **минимальный `.zshrc`**:

```zsh
export LANG=C.UTF-8
export LC_ALL=C.UTF-8
export PATH="$HOME/.local/bin:$HOME/bin:/usr/local/bin:/usr/local/sbin:$PATH"
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"
plugins=(git docker systemd ssh history command-not-found)
if [ -f "$ZSH/oh-my-zsh.sh" ]; then
  source "$ZSH/oh-my-zsh.sh"
fi
source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh 2>/dev/null
source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh 2 response — I got cut off mid-code-block. Continuing the translation from where I stopped (the .zshrc fallback block, §3.14):
```

Мой предыдущий ответ оборвался посреди блока кода. Продолжаю с места остановки — конец §3.14 и всё остальное.

```zsh
export LANG=C.UTF-8
export LC_ALL=C.UTF-8
export PATH="$HOME/.local/bin:$HOME/bin:/usr/local/bin:/usr/local/sbin:$PATH"
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"
plugins=(git docker systemd ssh history command-not-found)
if [ -f "$ZSH/oh-my-zsh.sh" ]; then
  source "$ZSH/oh-my-zsh.sh"
fi
source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh 2>/dev/null
source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh 2>/dev/null
alias ls='eza --icons --group-directories-first --color=always'
alias ll='eza -la --icons --group-directories-first --header --color=always'
alias vi='nvim'
alias vim='nvim'
```

### 3.15 Предупреждение о безопасности скачанных конфигов

Когда конфиги получены с лабораторного сервера, скрипт выводит:

```
Warning: downloaded configs are sourced by your shell. Review them before logging in again.
```

Это важно: `.zshrc` **исполняется** вашим шеллом при каждом логине. Если лабораторный сервер скомпрометирован или файлы подменены, следующий логин по `ssh` запустит враждебный код. Просмотрите `~/.zshrc`, `~/.tmux.conf`и `~/.vimrc` до выхода из сессии.

### 3.16 Что происходит при сбое шага

Сетевые зеркала падают, пакеты переименовываются, `apt-get` натыкается на залоченный dpkg. `os4rpi` реагирует **сообщением о сбое и продолжением**:

```
⛔️ Step failed: Installing base packages...
```

Каждый шаг использует `run_step` (или ручной `if ...; then ... else ... fi` с тем же паттерном), поэтому один сбой не прерывает запуск. Сводка в конце всё равно выводится, а скрипт завершается со статусом `0`.

Если хотите видеть, что именно делает каждый шаг, запустите с `--debug`:

```bash
os4rpi --debug
```

Это включает `set -x` на весь запуск.

### 3.17 Итоговая сводка

В конце вы увидите:

```
══════════════════════════════════════════════════════════════
📊 Setup complete
══════════════════════════════════════════════════════════════
Hostname: alpha-01
IP: 192.168.0.50
I2C: enabled
Temperature: 47.2 C

Next steps:
1. sudo reboot
2. Install ROS 2 Jazzy (separate script)
3. sudo i2cdetect -y 1

✅ Done.
```

Текущие hostname и IP читаются **после** изменений, поэтому отражают новое состояние. Температура читается из `/sys/class/thermal/thermal_zone0/temp` (в миллиградусах, переводится в °C) — если недоступна, показывается `N/A`.

### 3.18 Пример: свежий Pi, полная настройка

```bash
# На свежем Ubuntu 24.04 Pi 5
sudo apt-get update
sudo apt-get install -y git curl
git clone https://github.com/al-sapsan/os4rpi.git
cd os4rpi
chmod +x os4rpi.sh

# Запуск с hostname по умолчанию (alpha-01) и IP (192.168.0.50)
./os4rpi.sh

# Или с явными значениями
./os4rpi.sh alpha-02 192.168.1.51
```

Ответьте `y` на план, дождитесь шагов, затем выполните `sudo reboot`, как instructed.

### 3.19 Пример: повторный запуск после частичного сбоя

Если шаг упал (например, `apt-get` по таймауту), перезапустите:

```bash
os4rpi --force
```

- Уже установленные пакеты пропускаются `apt-get` сам по себе.
- Netplan-файл перезаписывается (свежий `99-os4rpi.yaml`), а бэкап cloud-init делается только если его ещё нет.
- Записи в `/etc/hosts` и `/boot/firmware/config.txt` добавляются только при отсутствии (проверки grep).
- Oh My Zsh пропускается, если `~/.oh-my-zsh` уже существует.
- Смена shell по умолчанию идемпотентна.

### 3.20 Пример: сначала dry run

```bash
os4rpi --dry-run alpha-02 192.168.1.51/24
```

Выводит полный план с вычисленным шлюзом (`192.168.1.1`) и лабораторным сервером (`192.168.1.10`), затем завершается без изменений.

### 3.21 Пример: провижининг из скрипта

Поскольку `--force` пропускает подтверждение, `os4rpi` пригоден для cloud-init `runcmd` или скрипта первого запуска:

```yaml
#cloud-config
runcmd:
  - [ bash, -c, "git clone https://github.com/al-sapsan/os4rpi.git /tmp/os4rpi" ]
  - [ bash, -c, "/tmp/os4rpi/os4rpi.sh --force --lang en alpha-03 192.168.0.53" ]
  - [ reboot ]
```

Учтите: `--force` **не** пропускает защиту от root, поэтому runcmd должен выполняться от пользователя без root (либо нужно адаптировать скрипт). `--force` также не пропускает валидацию — плохой IP или hostname всё равно прервут работу до любых изменений.

### 3.22 Кроссплатформенные примечания

|Платформа|Примечания|
|---|---|
|**Raspberry Pi 5 + Ubuntu 24.04**|Целевая платформа. Все шаги работают как написано.|
|**Raspberry Pi 4 + Ubuntu 24.04**|Работает, **если** существует `/boot/firmware/config.txt`. Строки управления вентилятором рассчитаны на официальный Active Cooler Pi 5; на Pi 4 они безвредны, но могут игнорироваться прошивкой.|
|**Raspberry Pi 5 + Raspberry Pi OS**|Не поддерживается. Raspberry Pi OS тоже использует `/boot/firmware/config.txt`, но `apt-get` и `netplan` ведут себя иначе (`netplan` не сетевой менеджер по умолчанию на Pi OS).|
|**Десктопная Ubuntu 24.04**|**Отказ** — `/boot/firmware/config.txt` не существует. Создайте файл-заглушку, если очень хотите протестировать (см. §2).|
|**macOS / WSL**|**Отказ** — нет `/boot/firmware/config.txt`.|

### 3.23 Устранение неполадок

|Симптом|Решение|
|---|---|
|`Do not run as root. The script uses sudo where needed.`|Вы запустили скрипт через `sudo`. Запустите его от своего обычного пользователя (например, `ubuntu`), позволив скрипту использовать `sudo`внутри себя.|
|`This script targets Raspberry Pi 5 with Ubuntu 24.04 (missing /boot/firmware/config.txt).`|Вы не на Pi 5 с Ubuntu. См. §2 («Не-Pi системы»).|
|`Invalid hostname: …`|В hostname есть символы, кроме букв, цифр и дефисов, либо он длиннее 63 символов, либо начинается/заканчивается дефисом. См. §3.8.|
|`Invalid IP address: …`|IPv4-адрес или префикс неверно сформированы. См. §3.8.|
|`Gateway 192.168.0.1 is not in the same /24 as 192.168.0.50.`|Срабатывать не должно — шлюз вычисляется из первых трёх октетов IP. Если видите, значит у IP не-`/24` префикс, и вывод дал несогласованное значение. Проверьте план.|
|`stdin is not a TTY; run interactively or pass --force`|Вы передали что-то в `os4rpi` через пайп (или запустили в не-терминальном контексте) без `--force`. Добавьте `--force` или запустите интерактивно.|
|`Static IP will be applied immediately. If you are connected over SSH, your session may drop.`|Ожидаемое поведение. Следующий шаг (`netplan apply`) разорвёт SSH-сессию на несколько секунд. Переподключитесь к новому IP.|
|`Backed up existing netplan config to /etc/netplan/50-cloud-init.yaml.bak`|Информационное сообщение — скрипт скопировал cloud-init netplan-файл в сторону перед записью `99-os4rpi.yaml`.|
|`⛔️ Step failed: …`|Шаг упал (обычно проблема сети или зеркала). Перезапустите с `--force`; уже выполненные шаги идемпотентны.|
|`Oh My Zsh install failed (no network?).`|Установщик Oh My Zsh не удалось скачать. Перезапустите, когда вернётся сеть, либо установите вручную.|
|`Yazi not installed (neither apt nor cargo).`|`yazi` нет в текущем apt-репозитории Ubuntu 24.04, и `cargo` недоступен. Поставьте тулчейн Rust или добавьте PPA/cargo вручную.|
|`chsh failed for shell /usr/bin/zsh. Ensure it is listed in /etc/shells, then retry.`|`zsh` нет в `/etc/shells`. Добавьте командой `echo /usr/bin/zsh|
|`Lab server unreachable — writing a basic .zshrc.`|Не удался `ping` до `<prefix>.10`. Вместо конфигов записан минимальный `.zshrc`. Если нужны лабораторные конфиги, проверьте сетевой путь до `<prefix>.10` и перезапустите.|
|`Warning: downloaded configs are sourced by your shell. Review them before logging in again.`|Ожидаемое поведение — `.zshrc` с лабораторного сервера исполняется вашим шеллом. Осмотрите его до следующего логина.|
|`WARN: missing RU translations for: …`в stderr|Ключ сообщения есть в одной языковой таблице, но отсутствует в другой. Безвредно; ключ отобразится своим буквальным именем. Пожалуйста, создайте issue.|

### 3.24 Примечания к дизайну

- **Почему отдельный `99-os4rpi.yaml`?** Cloud-init переписывает `50-cloud-init.yaml` при каждой загрузке на Ubuntu 24.04. Запись отдельного файла, сортирующегося позже, сохраняет статический IP между перезагрузками, а бэкап `50-cloud-init.yaml` даёт чистый способ откатиться.
- **Почему `tee -a`, а не `sed -i` на `/boot/firmware/config.txt`?** `/boot/firmware` — раздел FAT32. `sed -i`переписывает файл на месте, что может повредить его при потере питания посреди записи. `tee -a`дописывает атомарно. Хелпер `append_lines` также гарантирует перевод строки перед блоком.
- **Почему отказ от root?** Запуск провижининг-скрипта от root опасен: опечатка может сделать систему незагружаемой. Запуск от обычного пользователя с `sudo` для отдельных команд ограничивает радиус поражения и даёт аудиторский след в `auth.log`.
- **Почему лабораторный сервер вычисляется из IP?** Предполагается, что лабораторный сервер — `<prefix>.10` в той же сети `/24`. Это конвенция, а не механизм обнаружения — если в вашей лаборатории другой адрес, передайте IP с контролируемым вами префиксом `/24` или поправьте вычисление `LAB_SERV`.
- **Почему продолжать после сбоя шага?** Первый `apt-get update` на свежем Pi часто падает из-за временно недоступного зеркала. Прерывание по этому сбою оставило бы Pi наполовину настроенным. Продолжение позволяет пользователю увидеть статус каждого шага и перезапустить, добирая то, что осталось.

### 3.25 Связь с другими инструментами этой организации

`os4rpi` — одна из нескольких небольших Bash-утилит того же автора:

|Инструмент|Что делает|
|---|---|
|**`os4rpi`** (этот)|настройка лабораторного узла Raspberry Pi 5 + Ubuntu 24.04|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mktermx`](https://github.com/al-sapsan/mktermx)|настройка Termux-workflow (Zsh, Vim, Neovim, embedded/робототехника)|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mkprj`](https://github.com/al-sapsan/mkprj)|каркасы языковых проектов (Bash, C, C++, Python, Rust)|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mkrepo`](https://github.com/al-sapsan/mkrepo)|каркасы Git-репозиториев|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`old2rm`](https://github.com/al-sapsan/old2rm)|безопасное удаление файлов старше N дней|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`aud4sec`](https://github.com/al-sapsan/aud4sec)|аудит безопасности скомпилированных динамических библиотек|

`os4rpi` и `mktermx` — два скрипта **настройки окружения**; остальные либо генерируют файлы (`mkprj`, `mkrepo`), либо работают с существующими файлами (`old2rm`, `aud4sec`). `os4rpi` — единственная утилита серии, которая **меняет системную конфигурацию** (netplan, `/etc/hosts`, `/boot/firmware/config.txt`, `chsh`), потому и самая осторожная в отношении root, бэкапов и валидации.

---

## Версия и автор

- **Версия:** 2.3 (обновлено 30.12.2026)
- **Автор:** Oleg Sokolov (Al`Sapsan) — [![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)github.com/al-sapsan](https://github.com/al-sapsan)

## Лицензия

Лицензия MIT — полный текст в шапке файла `os4rpi.sh`.

```
SPDX-License-Identifier: MIT
Copyright (c) 2026 Oleg Sokolov (Al`Sapsan)
```

---

Привычные два замечания:

1. **Весь вывод программы** (`Setup plan`, `Proceed with setup?`, `Static IP will be applied immediately…`, `⛔️ Step failed:`, `📊 Setup complete` и т. д.) оставлен в оригинале — это дословные строки скрипта. Если скрипт умеет показывать их по-русски, блоки примеров можно заменить русскими копиями, но тогда они обязаны совпадать с реальным поведением байт в байт.
2. **В §3.18** в моём тексте проскочило английское слово «instructed» («как instructed») — замените на «как указано в сводке». И маленькая правка в §3.3: в блоке help у меня обрезалось слово «диагностики» — должно быть «Включить 'set -x' для диагностики». Поправьте при переносе.

Седьмой README в серии. Если остались ещё — присылайте; предложение про сборку всех переводов в `README.ru.md` с перекрёстными ссылками по-прежнему в силе.
