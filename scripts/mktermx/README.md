

[Русская версия](#скрипт-mktermx)

# mktermx

One‑shot Termux setup script — Zsh + Oh My Zsh + Powerlevel10k, Vim with vim‑plug, Neovim with lazy.nvim, and an embedded/robotics toolchain, all wired together on Android.

`mktermx` shows a plan of everything it is about to install and configure, asks for confirmation, then walks through the setup step by step. A failing step (network down, mirror hiccup, package missing) is reported but does **not** abort the rest of the run. Existing configs are backed up with timestamps before being replaced. The interface is bilingual (**English / Русский**) and the language choice is persisted between runs.

---

## 0. What this script is for

`mktermx` turns a fresh (or half‑configured) **Termux** install into a comfortable development environment for **embedded and robotics work on Android**. ⚠️ It is intentionally a *workflow* script, not a package manager: it installs a curated set of packages, writes opinionated configs, and gets out of your way.

### What it sets up

| Area | What you get |
|------|--------------|
| **Shell** | Zsh as default shell, Oh My Zsh, Powerlevel10k theme, `zsh-autosuggestions`, `zsh-syntax-highlighting` |
| **Vim for Bash and Python** | `~/.vimrc` with vim‑plug + 21 plugins (airline, NERDTree, gruvbox, fzf, auto‑pairs, commentary, bash-support, vim-pythonsense, black, fugitive, gitgutter, coc.nvim, ALE, Tagbar, floaterm, etc) |
| **Neovim for C/C++** | `~/.config/nvim/` with lazy.nvim, LSP (clangd), nvim‑cmp, treesitter, conform.nvim, nvim‑autopairs, cmake‑tools, telescope, kanagawa, lualine, aerial, snacks |
| **Embedded / robotics** | `build-essential`, `clang`, `lldb`, `cmake`, `ninja`, `python`, `nodejs`, `termux-api`, `universal-ctags`, `shellcheck`, `silversearcher-ag` |
| **CLI tools** | `ripgrep`, `fd`, `bat`, `eza`, `zoxide`, `fzf`, `lazygit`, `yazi` (via TUR) |
| **Python** | `pynvim`, `black`, `flake8` |
| **Node.js** | `pyright`, `bash-language-server` |

### What every run does

1. **Guards against non‑Termux hosts** — if `TERMUX_VERSION` is unset and `/data/data/com.termux` is missing, it asks whether to continue anyway.
2. **Shows a plan** listing every package and config file it will touch.
3. **Asks for confirmation** (skipped with `--force`).
4. **Installs packages** via `pkg install`.
5. **Installs Python and Node tooling** via `pip` and `npm`.
6. **Installs TUR** and `yazi` from it.
7. **Configures Zsh** — installs Oh My Zsh (unattended), clones Powerlevel10k and the two plugins, writes `~/.zshrc`.
8. **Configures Vim** — downloads `plug.vim`, writes `~/.vimrc`.
9. **Configures Neovim** — writes the `lua/` tree (options, keymaps, plugin specs, per‑plugin config modules).
10. **Switches the default shell** to Zsh via `chsh`.
11. **Prints next steps** (restart Termux, `:PlugInstall` in Vim, `p10k configure`).

It is deliberately conservative: **backs up existing configs** (with timestamped names), **guards every network call**, **continues after a failed step**, and **does not overwrite anything unless backed up first**.

---

## 1. Installation

### Typical installation (inside Termux)

```bash
# 1. Make sure git and curl exist (Termux ships them usually)
pkg install -y git curl

# 2. Clone the repo
git clone https://github.com/al-sapsan/bash-scripts.git
cd bash-scripts/scripts/mktermx

# 3. Make the script executable
chmod +x mktermx.sh

# 4. Put it on your PATH so you can call it by name
mkdir -p ~/.local/bin
mv mktermx.sh ~/.local/bin/mktermx
export PATH="$HOME/.local/bin:$PATH"
# → add the export line to ~/.bashrc or ~/.zshrc for persistence
```

After that the tool is invoked as:

```bash
mktermx
```

### Renaming the script to run it by name

The script has a `#!/usr/bin/env bash` shebang and does not depend on its own filename, so the `.sh` suffix is purely cosmetic. Any of these work equally well:

```bash
# User-local (recommended inside Termux)
mv mktermx.sh ~/.local/bin/mktermx

# Inside a project — call as ./mktermx
mv mktermx.sh ./mktermx && chmod +x ./mktermx && ./mktermx --help
```

There is no system-wide location on Termux (`/usr/local/bin` does not exist the way it does on desktop Linux). `~/.local/bin` or `$PREFIX/bin` are the usual choices.

### Uninstall

`mktermx` does not have an uninstaller — it installs packages via `pkg` and writes config files. To revert:

```bash
rm ~/.local/bin/mktermx
rm -f ~/.config/mktermx/lang          # remove saved language

# Configs you may want to restore from their backups:
ls -d ~/.zshrc.bak.* ~/.vimrc.bak.* ~/.config/nvim.bak.* 2>/dev/null
# → move the desired backup back into place

# Optional: reset the default shell back to bash
chsh -s bash
```

Removing installed **packages** is outside the scope of this script — use `pkg uninstall <name>` for the ones you no longer want.

---

## 2. Dependencies

`mktermx` needs **Termux** itself, plus `git` and `curl`. Everything else it needs is installed *by* the script.

### Required

| Dependency | Purpose | Install |
|------------|---------|---------|
| **Termux** (Android) | the whole environment | [F‑Droid](https://f-droid.org/packages/com.termux/) ❌ not the Play Store |
| `bash` | the script itself | Termux ships bash |
| `git` | cloning Oh My Zsh, plugins, plug.vim, lazy.nvim | `pkg install git` |
| `curl` | downloading `plug.vim`, Oh My Zsh installer | `pkg install curl` |


> The Google Play version of Termux has been abandoned since 2020. The Termux app there is stuck on an outdated build — Google won’t let developers publish updates containing new binaries that circumvent its policies. That’s why the developers withdrew the listing and migrated to F-Droid and GitHub.

If you start from a very fresh Termux install:

```bash
pkg update -y
pkg install -y git curl
```

### Non‑Termux systems

The script **will run on desktop Linux / macOS / WSL**, but it will first ask:

```
This script is intended for Termux on Android. Continue anyway? [y/N]
```

Answering `y` proceeds. On those systems, `pkg` is not available, so the package‑installation steps will fail — the script reports them and continues to write the config files anyway. This is useful if you want the **Zsh / Vim / Neovim configs** without Termux, but the package list is Termux‑specific (names like `termux-api`, `tur-repo`, `eza` behave differently on desktop).

### Optional dependencies (installed by the script, not required up front)

The script installs these through `pkg` / `pip` / `npm` — you do **not** need to preinstall them:

- `zsh`, `wget`, `unzip`, `tar`, `neovim`, `vim`
- `build-essential`, `clang`, `lldb`, `cmake`, `ninja`
- `python`, `nodejs`
- `ripgrep`, `fd`, `bat`, `eza`, `zoxide`, `fzf`
- `termux-api`
- `silversearcher-ag`, `universal-ctags`, `lazygit`, `shellcheck`
- `tur-repo`, `yazi`, `ffmpegthumbnailer`
- Python: `pynvim`, `black`, `flake8`
- Node.js: `pyright`, `bash-language-server`

---

## 3. Usage

### 3.1 Interactive setup (the main mode)

```bash
mktermx
```

On first run you are asked to pick a language (saved to `~/.config/mktermx/lang`). Then you see a banner and the plan:

```
══════════════════════════════════════════════════════════════
📋 Installation plan
══════════════════════════════════════════════════════════════
Core packages to install:
  - zsh
  - git
  - wget
  ...
  - shellcheck
Zsh: Oh My Zsh, Powerlevel10k, plugins → ~/.zshrc
Vim: vim-plug, ~/.vimrc with plugins
Neovim: ~/.config/nvim with lazy.nvim
Default shell → zsh

Proceed with installation? [Y/n]
```

Answer `y` to proceed, or anything else to abort without changing anything.

### 3.2 Dry run

Preview the plan without changing the system:

```bash
mktermx --dry-run
mktermx -n
```

The plan is printed, then the script exits with `--dry-run: no changes were made.`

### 3.3 Force mode

Skip the confirmation prompt:

```bash
mktermx --force
mktermx -f
```

`--force` also auto‑answers the non‑Termux guard, so on desktop Linux it will proceed without asking. Useful in scripts; use with care.

### 3.4 CLI options

```
Usage: mktermx [options]

  -l, --lang en|ru    Interface language: for Russian type '--lang ru'
  -n, --dry-run       Show the plan; make no changes
  -f, --force         Skip confirmation prompt
      --debug         Enable 'set -x' for troubleshooting
  -h, --help          Show help and exit 0
```

`mktermx` accepts **no positional arguments** — anything else fails with `unexpected argument: … (this script takes no positional arguments)`.

### 3.5 Language control

```bash
mktermx --lang en            # force English
mktermx --lang ru            # force Russian
mktermx -l ru                # short form
mktermx --lang=ru            # --lang=… form is also accepted
```

The chosen language is written to `~/.config/mktermx/lang` and reused on subsequent runs. Delete that file to be prompted again.

### 3.6 What gets backed up

Before replacing any config, `mktermx` renames the existing file or directory to a timestamped backup:

| Original | Backup name |
|----------|-------------|
| `~/.zshrc` | `~/.zshrc.bak.YYYYMMDD_HHMMSS` |
| `~/.vimrc` | `~/.vimrc.bak.YYYYMMDD_HHMMSS` |
| `~/.config/nvim` | `~/.config/nvim.bak.YYYYMMDD_HHMMSS` |

If a backup name already exists (you re‑run within the same second), a counter is appended: `.bak.YYYYMMDD_HHMMSS.1`, `.2`, …

The message `Backed up existing config to: …` tells you the exact path.

### 3.7 What happens when a step fails

Network mirrors go down, packages get renamed, `pip` times out. `mktermx` handles this by **reporting the failure and continuing**:

```
❎ Step failed (continuing): Installing Python dependencies...
```

`pkg update` returning exit code **100** (updates available) is treated as success, not failure — that is a Termux quirk.

If you want to see exactly what each step is doing, run with `--debug`:

```bash
mktermx --debug
```

This turns on `set -x` for the entire run.

### 3.8 After the run — the next steps

At the end you see:

```
Setup complete
1. Restart Termux.
2. Open Vim and run :PlugInstall
3. Open Neovim — plugins install automatically.
4. Run 'p10k configure' to set up your prompt.
```

Those four things are what actually finishes the setup:

| Step | What it does |
|------|--------------|
| **Restart Termux** | Picks up the `chsh` shell change and starts Zsh |
| **`:PlugInstall` in Vim** | Downloads all vim‑plug plugins into `~/.vim/plugged` |
| **Open Neovim** | lazy.nvim auto‑installs the plugins on first launch |
| **`p10k configure`** | Runs Powerlevel10k's interactive prompt wizard |

`p10k configure` is the one you can skip if you like the defaults written into `~/.zshrc` — the prompt already renders with sensible `LEFT_PROMPT_ELEMENTS` and `RIGHT_PROMPT_ELEMENTS`.

> Various errors or messages may appear at this point, but they fall outside the script’s normal operation and are meant to be handled by the user’s expertise.

### 3.9 Example: fresh Termux install

```bash
# On a fresh Termux
pkg update -y
pkg install -y git curl
git clone https://github.com/al-sapsan/mktermx.git
cd mktermx
chmod +x mktermx.sh
./mktermx.sh
```

Answer the language prompt, review the plan, answer `y`. Wait for the steps to complete. Restart Termux. Run `:PlugInstall` in Vim. Open `nvim`. Run `p10k configure`.

### 3.10 Example: re‑run after a partial failure

If a network step failed and you want to re‑run:

```bash
mktermx --force
```

- Packages already installed are skipped (`pkg install` is idempotent).
- Oh My Zsh, Powerlevel10k, and plugins are skipped if their directories already exist (`clone_if_missing`).
- `plug.vim` is re‑downloaded, which is harmless.
- `~/.zshrc`, `~/.vimrc`, and `~/.config/nvim` are backed up again before being rewritten.

You end up with a fresh set of `.bak.*` files alongside the new configs; the old ones are never lost.

### 3.11 Cross‑platform notes

| Platform | Notes |
|----------|-------|
| **Termux (Android)** | The intended target. All steps work as written. |
| **Desktop Linux** | Non‑Termux guard asks; `pkg` steps fail but configs are written. |
| **macOS** | Same as desktop Linux. `pkg` steps fail; configs written. |
| **WSL** | Same as desktop Linux. |

> 🔥 The **Zsh / Vim / Neovim config files** are portable — they work on any Unix‑like system. Only the **package installation** step is Termux‑specific.

### 3.12 The generated Zsh configuration

The `~/.zshrc` written by the script includes:

- Powerlevel10k instant prompt guard
- `EDITOR` and `VISUAL` set to `nvim`
- `ZSH_THEME` set to Powerlevel10k if the theme directory is present, else `robbyrussell`
- `plugins=(git zsh-autosuggestions zsh-syntax-highlighting)`
- Safe `source` of Oh My Zsh (skipped if not installed)
- `eza` aliases for `ls` / `ll` / `la` / `tree`, falling back to plain `ls`
- Common aliases (`..`, `...`, `nv`, `v`, `zconf`, `zreload`, `gs`, `ga`, `gcm`, `gp`, `gpl`, `lg`)
- `zoxide` initialization if `zoxide` is present
- `fzf` defaults
- A guarded `y()` wrapper for `yazi` (only defined when `yazi` is installed)
- `bindkey -v` (vi mode)
- Sourcing `~/.p10k.zsh` if it exists

Every external tool is guarded with `command -v` or `[[ -d ]]`, so a missing binary does **not** spam errors on every shell startup.

## 3.13 Generated Vim Configuration

`~/.vimrc` uses **vim-plug** and installs 21 plugins:

**UI and themes**

|Plugin|Purpose|
|---|---|
|`vim-airline/vim-airline`|status line|
|`vim-airline/vim-airline-themes`|themes for the status line|
|`preservim/nerdtree`|file tree|
|`ryanoasis/vim-devicons`|file icons in NERDTree and airline|
|`morhetz/gruvbox`|color scheme|
|`kien/rainbow_parentheses.vim`|coloring for nested brackets|
|`junegunn/fzf`|fuzzy search (the binary is installed on first run via `fzf#install()`)|
|`junegunn/fzf.vim`|fzf integration with Vim (`:Files`, `:Rg`, etc.)|
|`jiangmiao/auto-pairs`|auto-pairs for brackets and quotes|
|`tpope/vim-commentary`|comment toggling (`gc`)|
|`voldikss/vim-floaterm`|floating terminal|

**Git**

|Plugin|Purpose|
|---|---|
|`tpope/vim-fugitive`|Git integration (`:Gstatus`, `:Gblame`)|
|`airblade/vim-gitgutter`|diff markers in the sign column|

**Python and development**

|Plugin|Purpose|
|---|---|
|`preservim/tagbar`|ctags browser (file symbols)|
|`jeetsukumaran/vim-pythonsense`|Python text objects (class, function, import)|
|`psf/black`|auto-formatting via Black|

**Testing**

|Plugin|Purpose|
|---|---|
|`vim-test/vim-test`|running tests from Vim (`:TestFile`, `:TestNearest`)|

**Linting and LSP**

|Plugin|Purpose|
|---|---|
|`dense-analysis/ale`|linting (flake8, shellcheck)|
|`neoclide/coc.nvim`|LSP via coc (Python / sh / json extensions), pinned to the `release` branch|

**Shell and Bash**

|Plugin|Purpose|
|---|---|
|`WolfgangMehner/bash-support`|templates and helper for Bash scripts|
|`koalaman/shellcheck`|wrapper for running the shellcheck static analyzer|

Leader is **space**. Common keymaps:

| Key | Action |
|-----|--------|
| `jk` (insert) | Escape |
| `<C-s>` | Save |
| `<C-q>` | Save and quit |
| `<leader>t` | Terminal |
| `<leader>e` | NERDTree toggle |
| `<leader>o` | Tagbar toggle |
| `<leader>ff` | `:Files` |
| `<leader>fb` | `:Buffers` |
| `<leader>fg` | `:Rg` |

Run `:PlugInstall` in Vim **after** setup completes to download all plugins.

### 3.14 The generated Neovim configuration

`~/.config/nvim/` contains:

```
init.lua
lua/
├── core/
│   ├── options.lua       # general options
│   └── keymaps.lua       # leader = space, keymaps
├── plugins/
│   └── init.lua          # lazy.nvim bootstrap + plugin specs
└── config/
    ├── lsp.lua           # clangd LSP (guarded)
    ├── cmp.lua           # nvim-cmp (guarded)
    ├── autopairs.lua     # nvim-autopairs (guarded)
    ├── formatting.lua    # conform.nvim (guarded)
    ├── cmake.lua         # cmake-tools (guarded)
    └── treesitter.lua    # treesitter (guarded)
```

Every `config/*.lua` module is wrapped in `pcall(require, …)` — a missing plugin or a missing `clangd` binary does **not** crash Neovim startup. Plugins are installed automatically on first `nvim` launch by **lazy.nvim**.

That makes 18 entries in total: 14 standalone plugins and 4 dependencies of `nvim-cmp`:

|Plugin|Purpose|
|---|---|
|`nvim-lua/plenary.nvim`|utility library used as a dependency by many plugins (helpers, async)|
|`rebelot/kanagawa.nvim`|color scheme|
|`nvim-tree/nvim-tree.lua`|file tree|
|`nvim-lualine/lualine.nvim`|status line|
|`nvim-treesitter/nvim-treesitter`|treesitter-based parser and syntax highlighting|
|`neovim/nvim-lspconfig`|LSP server configuration (clangd)|
|`hrsh7th/nvim-cmp`|completion engine|
|`hrsh7th/cmp-nvim-lsp`|LSP-based completion source|
|`hrsh7th/cmp-buffer`|completion source from open buffers|
|`hrsh7th/cmp-path`|filesystem path completion source|
|`L3MON4D3/LuaSnip`|snippets and snippet engine|
|`windwp/nvim-autopairs`|auto-pairs for brackets and quotes|
|`stevearc/conform.nvim`|code formatting on save|
|`stevearc/aerial.nvim`|file symbol panel (code outline)|
|`Civitasv/cmake-tools.nvim`|CMake integration (generation, build, run)|
|`folke/snacks.nvim`|collection of small UI utilities (dashboard, indicators, etc.)|
|`folke/todo-comments.nvim`|highlighting and search for TODO/FIXME and similar markers|
|`nvim-telescope/telescope.nvim`|fuzzy search for files, buffers, symbols|


### 3.15 Troubleshooting

| Symptom | Fix |
|---------|-----|
| `This script is intended for Termux on Android. Continue anyway?` | You are not on Termux. Answer `n` to abort, or `y` to install only the config files. |
| `❎ Step failed (continuing): Installing core packages...` | A `pkg install` failed — usually a network or mirror issue. Re‑run `mktermx --force`; already‑installed packages are skipped. |
| `❎ Step failed (continuing): Installing Yazi via TUR...` | The TUR repository may be down, or `yazi` was renamed. Re‑run, or `pkg install yazi` manually later. |
| `❎ Step failed (continuing): Changing default shell to Zsh...` | `chsh` failed. Verify with `echo $SHELL`; if still `bash`, run `chsh -s $(command -v zsh)` manually. |
| `stdin is not a TTY; run interactively` | You piped into `mktermx` or ran it without a terminal. It requires a TTY for the confirmation prompt. |
| `invalid language: xx (expected 'en' or 'ru')` | Use `--lang en` or `--lang ru` (or `-l`). |
| `unexpected argument: foo (this script takes no positional arguments)` | `mktermx` only accepts flags. There is no target directory / project name argument. |
| Zsh starts but the prompt is plain | Run `p10k configure`, or check that `~/.oh-my-zsh/custom/themes/powerlevel10k` exists. |
| Vim starts but plugins are missing | Run `:PlugInstall` inside Vim. |
| Neovim shows "not found" errors on launch | Some plugin config module failed to load — it's guarded, so it should not abort. Check `:checkhealth` inside Neovim, and re‑open Neovim to let lazy.nvim finish installing. |
| Existing `.zshrc` / `.vimrc` / `nvim/` were replaced | Restore from the `.bak.YYYYMMDD_HHMMSS` file the script printed in `Backed up existing config to: …`. |
| `WARN: missing RU translations for: …` on stderr | A message key exists in one language table but not the other. Harmless; the key falls back to its literal name. Please open an issue. |

### 3.16 Using `mktermx` from other scripts

`mktermx` is safe to drive from a script when you use `--force` (which also skips the non‑Termux guard):

```bash
mktermx --force --lang en
```

`--dry-run` is safe anywhere and changes nothing:

```bash
mktermx --dry-run
```

For a one‑shot install on a fresh device:

```bash
pkg update -y && pkg install -y git curl && \
  git clone https://github.com/al-sapsan/mktermx.git ~/mktermx && \
  ~/mktermx/mktermx.sh --force
```

### 3.17 Relationship to the other tools

`mktermx` is one of four small Bash utilities:

| Tool | What it does |
|------|--------------|
| **`mktermx`** (this) | Termux workflow setup — Zsh, Vim, Neovim, embedded/robotics tools |
| [![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mkprj`](https://github.com/al-sapsan/bash-scripts/tree/main/scripts/mkprj) | Language project scaffolding (Bash, C, C++, Python, Rust) |
| [![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mkrepo`](https://github.com/al-sapsan/bash-scripts/tree/main/scripts/mkrepo) | Git repository scaffolding (README, `.gitignore`, structure, starter) |
| [![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`aud4sec`](https://github.com/al-sapsan/bash-scripts/tree/main/scripts/aud4sec) | Security audit for compiled dynamic libraries |

Use `mktermx` during the Android setup to provision the environment, and run the remaining scripts as needed.

---
---
---

# Скрипт mktermx

Скрипт настройки Termux в один проход — Zsh + Oh My Zsh + Powerlevel10k, Vim с vim-plug, Neovim с lazy.nvim и тулчейн для embedded/робототехники, всё связанное воедино на Android.

`mktermx` показывает план всего, что собирается установить и настроить, запрашивает подтверждение, а затем проходит настройку шаг за шагом. Сбойный шаг (нет сети, глючит зеркало, пакет отсутствует) выводится в отчёт, но **не** прерывает остальной запуск. Существующие конфиги перед заменой бэкапятся с меткой времени. Интерфейс двуязычный (**English / Русский**), выбор языка сохраняется между запусками.

---

## 0. Для чего нужен этот скрипт

`mktermx` превращает свежую (или наполовину настроенную) установку **Termux** в комфортную среду разработки для **embedded- и робототехнической работы на Android**. ⚠️ Это _workflow_-скрипт, а не пакетный менеджер: он ставит подобранный набор пакетов, записывает конфиги и не мешает дальше.

### Что он настраивает

|Область|Что вы получаете|
|---|---|
|**Shell**|Zsh как shell по умолчанию, Oh My Zsh, тема Powerlevel10k, `zsh-autosuggestions`, `zsh-syntax-highlighting`|
|**Vim для Bash и Python**|`~/.vimrc` с vim-plug + 21 плагин (airline, NERDTree, gruvbox, fzf, auto‑pairs, commentary, bash-support, vim-pythonsense, black, fugitive, gitgutter, coc.nvim, ALE, Tagbar, floaterm, etc)|
|**Neovim для C/C++**|`~/.config/nvim/` с lazy.nvim, LSP (clangd), nvim-cmp, treesitter, conform.nvim, nvim-autopairs, cmake-tools, telescope, kanagawa, lualine, aerial, snacks|
|**Embedded / робототехника**|`build-essential`, `clang`, `lldb`, `cmake`, `ninja`, `python`, `nodejs`, `termux-api`, `universal-ctags`, `shellcheck`, `silversearcher-ag`|
|**CLI-инструменты**|`ripgrep`, `fd`, `bat`, `eza`, `zoxide`, `fzf`, `lazygit`, `yazi` (через TUR)|
|**Python**|`pynvim`, `black`, `flake8`|
|**Node.js**|`pyright`, `bash-language-server`|

### Что делает каждый запуск

1. **Защищается от не-Termux-хостов** — если `TERMUX_VERSION` не задан и `/data/data/com.termux` отсутствует, спрашивает, продолжать ли всё равно.
2. **Показывает план** со списком всех пакетов и конфиг-файлов, которых он коснётся.
3. **Запрашивает подтверждение** (пропускается с `--force`).
4. **Устанавливает пакеты** через `pkg install`.
5. **Ставит инструменты Python и Node** через `pip` и `npm`.
6. **Устанавливает TUR** и `yazi` из него.
7. **Настраивает Zsh** — ставит Oh My Zsh (без вопросов), клонирует Powerlevel10k и два плагина, пишет `~/.zshrc`.
8. **Настраивает Vim** — скачивает `plug.vim`, пишет `~/.vimrc`.
9. **Настраивает Neovim** — пишет дерево `lua/` (options, keymaps, спецификации плагинов, конфиг-модули по каждому плагину).
10. **Переключает shell по умолчанию** на Zsh через `chsh`.
11. **Выводит следующие шаги** (перезапуск Termux, `:PlugInstall` в Vim, `p10k configure`).

Скрипт намеренно консервативен 🧐 : **бэкапит существующие конфиги** (с именами по метке времени), **защищает каждый сетевой вызов**, **продолжает после сбойного шага** и **ничего не перезаписывает, пока не сделан бэкап**.

---

## 1. Установка

### Обычная установка (внутри Termux)

```bash
# 1. Убедитесь, что есть git и curl (Termux обычно их уже содержит)
pkg install -y git curl

# 2. Клонируйте репозиторий
git clone https://github.com/al-sapsan/bash-scripts.git
cd bash-scripts/scripts/mktermx

# 3. Сделайте скрипт исполняемым
chmod +x mktermx.sh

# 4. Добавьте на PATH, чтобы запускать по имени
mkdir -p ~/.local/bin
mv mktermx.sh ~/.local/bin/mktermx
export PATH="$HOME/.local/bin:$PATH"
# → добавьте строку export в ~/.bashrc или ~/.zshrc при необходимости
```

После этого инструмент вызывается так:

```bash
mktermx
```

### Переименование скрипта для запуска по имени

Скрипт имеет шебанг `#!/usr/bin/env bash` и не зависит от собственного имени файла, поэтому расширение `.sh` — здесь просто косметика. Все следующие варианты установки и запуска равнозначны:

```bash
# На уровне пользователя (рекомендуется внутри Termux)
mv mktermx.sh ~/.local/bin/mktermx

# Внутри проекта — запуск как ./mktermx
mv mktermx.sh ./mktermx && chmod +x ./mktermx && ./mktermx --help
```

На Termux нет системно-широкого каталога (в отличие от десктопного Linux, `/usr/local/bin` там не существует). Обычный выбор — `~/.local/bin` или `$PREFIX/bin`.

### Удаление

У `mktermx` нет деинсталлятора — он ставит пакеты через `pkg` и пишет конфиг-файлы. Чтобы откатить:

```bash
rm ~/.local/bin/mktermx
rm -f ~/.config/mktermx/lang          # удалить сохранённый язык

# Конфиги, которые можно восстановить из бэкапов:
ls -d ~/.zshrc.bak.* ~/.vimrc.bak.* ~/.config/nvim.bak.* 2>/dev/null
# → верните нужный бэкап на место

# Опционально: вернуть shell по умолчанию на bash
chsh -s bash
```

⚠️ Удаление установленных **пакетов** выходит за рамки этого скрипта — используйте `pkg uninstall <name>` для того, что больше не нужно.

---

## 2. Зависимости

`mktermx` требует сам **Termux**, плюс `git` и `curl`. Всё остальное он ставит сам.

### Обязательные

|Зависимость|Назначение|Установка|
|---|---|---|
|**Termux** (Android)|вся среда|[F‑Droid](https://f-droid.org/packages/com.termux/) ❌ категорически не использовать Play Store|
|`bash`|сам скрипт|в Termux bash предустановлен|
|`git`|клонирование Oh My Zsh, плагинов, plug.vim, lazy.nvim|`pkg install git`|
|`curl`|скачивание `plug.vim`, установщика Oh My Zsh|`pkg install curl`|

> Версия Termux в Google Play заброшена с 2020 года. Termux из Play Store застрял на старой сборке: Google не даёт разработчикам публиковать обновления с новыми бинарниками в обход их политик, поэтому команда сняла пакет с публикации и переехала на F-Droid и GitHub.


Если стартуете с совсем свежего Termux:

```bash
pkg update -y
pkg install -y git curl
```

### Не-Termux системы

Скрипт **запустится и на десктопном Linux / macOS / WSL**, но сначала спросит:

```
Скрипт рассчитан на Termux (Android). Продолжить? [y/N]
```

Ответ `y` продолжит выполнение. На этих системах `pkg` недоступен, поэтому шаги установки пакетов завершатся ошибкой — скрипт сообщит о них и всё равно продолжит писать конфиг-файлы. Это полезно, если нужны только **конфиги Zsh / Vim / Neovim** без Termux; но список пакетов привязан к Termux (имена вроде `termux-api`, `tur-repo`, `eza` на десктопе ведут себя иначе).

### Опциональные зависимости (ставятся скриптом, заранее не требуются)

Скрипт устанавливает их через `pkg` / `pip` / `npm` — **не** нужно ставить их заранее:

- `zsh`, `wget`, `unzip`, `tar`, `neovim`, `vim`
- `build-essential`, `clang`, `lldb`, `cmake`, `ninja`
- `python`, `nodejs`
- `ripgrep`, `fd`, `bat`, `eza`, `zoxide`, `fzf`
- `termux-api`
- `silversearcher-ag`, `universal-ctags`, `lazygit`, `shellcheck`
- `tur-repo`, `yazi`, `ffmpegthumbnailer`
- Python: `pynvim`, `black`, `flake8`
- Node.js: `pyright`, `bash-language-server`

---

## 3. Использование

### 3.1 Интерактивная настройка (основной режим)

```bash
mktermx
```

При первом запуске предлагается выбрать язык (сохраняется в `~/.config/mktermx/lang`). Затем вы видите баннер и план:

```
══════════════════════════════════════════════════════════════
📋 План установки
══════════════════════════════════════════════════════════════
Основные пакеты к установке:
  - zsh
  - git
  - wget
  ...
  - shellcheck
Zsh: Oh My Zsh, Powerlevel10k, plugins → ~/.zshrc
Vim: vim-plug, ~/.vimrc with plugins
Neovim: ~/.config/nvim with lazy.nvim
Оболочка по умолчанию → zsh

Начать установку? [Y/n]
```

Ответьте `y` для продолжения или иную клавишу для отмены без изменений.

### 3.2 Пробный запуск (dry run)

Предпросмотр плана без изменения системы:

```bash
mktermx --dry-run
mktermx -n
```

План выводится, затем скрипт завершается сообщением `--dry-run: изменения не вносились.`

### 3.3 Режим force

Пропуск запроса подтверждения:

```bash
mktermx --force
mktermx -f
```

`--force` также автоматически отвечает на защиту от не-Termux-хостов, поэтому на десктопном Linux скрипт продолжит без вопросов. Полезно в скриптах, но применяйте осторожно.

### 3.4 Опции командной строки

```
Usage: mktermx [options]

  -l, --lang en|ru    Язык интерфейса: для русского введите '--lang ru'
  -n, --dry-run       Показать план; ничего не менять
  -f, --force         Пропустить запрос подтверждения
      --debug         Включить 'set -x' для диагностики
  -h, --help          Показать справку и выйти со статусом 0
```

`mktermx` **не принимает позиционных аргументов** — всё остальное завершается ошибкой `не ожидаемый аргумент: %s (скрипт не принимает позиционных аргументов)`.

### 3.5 Управление языком

```bash
mktermx --lang en            # принудительно английский
mktermx --lang ru            # принудительно русский
mktermx -l ru                # короткая форма
mktermx --lang=ru            # форма --lang=… тоже поддерживается
```

Выбранный язык записывается в `~/.config/mktermx/lang` и используется при последующих запусках. Удалите этот файл, чтобы снова был предложен выбор.

### 3.6 Что попадает в бэкап

Перед заменой любого конфига `mktermx` переименовывает существующий файл или каталог в бэкап с меткой времени:

|Оригинал|Имя бэкапа|
|---|---|
|`~/.zshrc`|`~/.zshrc.bak.YYYYMMDD_HHMMSS`|
|`~/.vimrc`|`~/.vimrc.bak.YYYYMMDD_HHMMSS`|
|`~/.config/nvim`|`~/.config/nvim.bak.YYYYMMDD_HHMMSS`.1, `.2`, …|

Если имя бэкапа уже занято (перезапуск в ту же секунду), добавляется счётчик: `.bak.YYYYMMDD_HHMMSS.1`, `.2`, …

Сообщение `Существующая конфигурация сохранена в: …` укажет точный путь.

### 3.7 Что происходит при сбое шага

Сетевые зеркала падают, пакеты переименовываются, `pip` отвалится по таймауту. `mktermx` реагирует **сообщением о сбое и продолжением**:

```
❎ Шаг не удался (продолжаем): Installing Python dependencies...
```

Код выхода **100** (updates available) от `pkg update` трактуется как успех, а не сбой — это особенность Termux.

Если хотите видеть, что именно делает каждый шаг, запустите с `--debug`:

```bash
mktermx --debug
```

Это включает `set -x` на весь запуск.

### 3.8 После запуска — следующие шаги

В конце вы увидите:

```
Установка завершена
1. Перезапустите Termux.
2. Откройте Vim и выполните :PlugInstall
3. Откройте Neovim — плагины установятся автоматически.
4. Выполните 'p10k configure' для настройки приглашения.
```

Именно эти четыре действия доводят настройку до конца:

|Шаг|Что делает|
|---|---|
|**Перезапуск Termux**|Подхватывает смену shell через `chsh` и запускает Zsh|
|**`:PlugInstall` в Vim**|Скачивает все vim-plug-плагины в `~/.vim/plugged`|
|**Открыть Neovim**|lazy.nvim сам ставит плагины при первом запуске|
|**`p10k configure`**|Запускает интерактивный мастер настройки приглашения Powerlevel10k|

`p10k configure` можно пропустить, если нравится конфиг по умолчанию из `~/.zshrc` — приглашение уже рендерится с разумными `LEFT_PROMPT_ELEMENTS` и `RIGHT_PROMPT_ELEMENTS`.

> На данном этапе возможны различные ошибки и сообщения, но они уже не относятся к работе самого скрипта, а решаются знаниями и умениями пользователя. 

### 3.9 Пример: свежая установка Termux

```bash
# На свежем Termux
pkg update -y
pkg install -y git curl
git clone https://github.com/al-sapsan/mktermx.git
cd mktermx
chmod +x mktermx.sh
./mktermx.sh
```

Ответьте на выбор языка, просмотрите план, ответьте `y`. Дождитесь завершения шагов. Перезапустите Termux. Запустите `:PlugInstall` в Vim. Откройте `nvim`. Запустите `p10k configure`.

### 3.10 Пример: повторный запуск после частичного сбоя

Если сбоил сетевой шаг и хотите повторить:

```bash
mktermx --force
```

- Уже установленные пакеты пропускаются (`pkg install` идемпотентен).
- Oh My Zsh, Powerlevel10k и плагины пропускаются, если их каталоги уже есть (`clone_if_missing`).
- `plug.vim` скачивается заново — безвредно.
- `~/.zshrc`, `~/.vimrc` и `~/.config/nvim` снова бэкапятся перед перезаписью.

В итоге рядом с новыми конфигами будет свежий набор `.bak.*` файлов; старые никогда не теряются.

### 3.11 Кроссплатформенные примечания

|Платформа|Примечания|
|---|---|
|**Termux (Android)**|Целевая платформа. Все шаги работают как написано.|
|**Десктопный Linux**|Защита не-Termux спросит; шаги `pkg` упадут, но конфиги будут записаны.|
|**macOS**|То же, что десктопный Linux. Шаги `pkg` упадут; конфиги будут записаны.|
|**WSL**|То же, что десктопный Linux.|

> 🔥 **Конфиг-файлы Zsh / Vim / Neovim** переносимы — работают на любой Unix-подобной системе. Только шаг **установки пакетов** специфичен для Termux.

### 3.12 Сгенерированная конфигурация Zsh

`~/.zshrc`, который пишет скрипт, включает:

- защитный блок instant prompt Powerlevel10k
- `EDITOR` и `VISUAL` = `nvim`
- `ZSH_THEME` = Powerlevel10k, если каталог темы есть, иначе `robbyrussell`
- `plugins=(git zsh-autosuggestions zsh-syntax-highlighting)`
- Безопасный `source` Oh My Zsh (пропускается, если не установлен)
- Алиасы `eza` для `ls` / `ll` / `la` / `tree`, с откатом на обычный `ls`
- Частые алиасы (`..`, `...`, `nv`, `v`, `zconf`, `zreload`, `gs`, `ga`, `gcm`, `gp`, `gpl`, `lg`)
- Инициализация `zoxide` при наличии
- Дефолты `fzf`
- Защищённая обёртка `y()` для `yazi` (определяется только при установленном `yazi`)
- `bindkey -v` (vi-режим)
- Подхват `~/.p10k.zsh` при наличии

Каждый внешний инструмент защищён `command -v` или `[[ -d ]]`, поэтому отсутствующий бинарник не засоряет вывод ошибками при каждом старте шелла.

### 3.13 Сгенерированная конфигурация Vim

`~/.vimrc` использует **vim-plug** и ставит 21 плагин:

**UI и темы**

|Плагин|Назначение|
|---|---|
|`vim-airline/vim-airline`|статусная строка|
|`vim-airline/vim-airline-themes`|темы для статусной строки|
|`preservim/nerdtree`|дерево файлов|
|`ryanoasis/vim-devicons`|иконки файлов в NERDTree и airline|
|`morhetz/gruvbox`|цветовая схема|
|`kien/rainbow_parentheses.vim`|раскраска вложенных скобок|
|`junegunn/fzf`|нечёткий поиск (бинарник устанавливается при первом запуске через `fzf#install()`)|
|`junegunn/fzf.vim`|интеграция fzf с Vim (`:Files`, `:Rg` и т. д.)|
|`jiangmiao/auto-pairs`|автопары скобок и кавычек|
|`tpope/vim-commentary`|переключение комментариев (`gc`)|
|`voldikss/vim-floaterm`|плавающий терминал|

**Git**

|Плагин|Назначение|
|---|---|
|`tpope/vim-fugitive`|интеграция с Git (`:Gstatus`, `:Gblame`)|
|`airblade/vim-gitgutter`|маркеры diff в строке знаков|

**Python и разработка**

|Плагин|Назначение|
|---|---|
|`preservim/tagbar`|браузер ctags (символы файла)|
|`jeetsukumaran/vim-pythonsense`|текстовые объекты Python (класс, функция, импорт)|
|`psf/black`|автоформатирование через Black|

**Тестирование**

|Плагин|Назначение|
|---|---|
|`vim-test/vim-test`|запуск тестов из Vim (`:TestFile`, `:TestNearest`)|

**Линтинг и LSP**

|Плагин|Назначение|
|---|---|
|`dense-analysis/ale`|линтинг (flake8, shellcheck)|
|`neoclide/coc.nvim`|LSP через coc (расширения Python / sh / json), установлен на ветке `release`|

**Shell и Bash**

|Плагин|Назначение|
|---|---|
|`WolfgangMehner/bash-support`|шаблоны и помощник для Bash-скриптов|
|`koalaman/shellcheck`|обёртка для запуска статического анализатора shellcheck|

Лидер клавиша — **пробел**. Частые кеймапы:

|Клавиша|Действие|
|---|---|
|`jk` (insert)|Escape|
|`<C-s>`|Сохранить|
|`<C-q>`|Сохранить и выйти|
|`<leader>t`|Терминал|
|`<leader>e`|Переключить NERDTree|
|`<leader>o`|Переключить Tagbar|
|`<leader>ff`|`:Files`|
|`<leader>fb`|`:Buffers`|
|`<leader>fg`|`:Rg`|

Запустите `:PlugInstall` в Vim **после** завершения настройки, чтобы скачать все плагины.

### 3.14 Сгенерированная конфигурация Neovim

`~/.config/nvim/` содержит:

```
init.lua
lua/
├── core/
│   ├── options.lua       # общие настройки
│   └── keymaps.lua       # leader = пробел, привязки клавиш
├── plugins/
│   └── init.lua          # загрузка lazy.nvim + описания плагинов
└── config/
    ├── lsp.lua           # LSP clangd (с проверкой)
    ├── cmp.lua           # nvim-cmp (с проверкой)
    ├── autopairs.lua     # nvim-autopairs (с проверкой)
    ├── formatting.lua    # conform.nvim (с проверкой)
    ├── cmake.lua         # cmake-tools (с проверкой)
    └── treesitter.lua    # treesitter (с проверкой)
```

Каждый модуль `config/*.lua` обёрнут в `pcall(require, …)` — отсутствующий плагин или отсутствующий бинарник `clangd` **не** роняют запуск Neovim. Плагины ставятся автоматически при первом запуске `nvim` силами **lazy.nvim**.

В сумме получается 18 позиций: 14 самостоятельных плагинов и 4 зависимости `nvim-cmp`:

|Плагин|Назначение|
|---|---|
|`nvim-lua/plenary.nvim`|библиотека-зависимость для многих плагинов (утилиты, асинхронность)|
|`rebelot/kanagawa.nvim`|цветовая схема|
|`nvim-tree/nvim-tree.lua`|дерево файлов|
|`nvim-lualine/lualine.nvim`|статусная строка|
|`nvim-treesitter/nvim-treesitter`|парсер и подсветка синтаксиса на базе treesitter|
|`neovim/nvim-lspconfig`|конфигурация LSP-серверов (clangd)|
|`hrsh7th/nvim-cmp`|автодополнение (движок)|
|`hrsh7th/cmp-nvim-lsp`|источник дополнений из LSP|
|`hrsh7th/cmp-buffer`|источник дополнений из открытых буферов|
|`hrsh7th/cmp-path`|источник дополнения путей файловой системы|
|`L3MON4D3/LuaSnip`|сниппеты и движок сниппетов|
|`windwp/nvim-autopairs`|автопары скобок и кавычек|
|`stevearc/conform.nvim`|форматирование кода по сохранению|
|`stevearc/aerial.nvim`|панель символов файла (структура кода)|
|`Civitasv/cmake-tools.nvim`|интеграция с CMake (генерация, сборка, запуск)|
|`folke/snacks.nvim`|набор мелких UI-утилит (dashboard, индикаторы и т. п.)|
|`folke/todo-comments.nvim`|подсветка и поиск TODO/FIXME и подобных меток|
|`nvim-telescope/telescope.nvim`|нечёткий поиск файлов, буферов, символов|


### 3.15 Устранение неполадок

|Симптом|Решение|
|---|---|
|`Скрипт рассчитан на Termux (Android). Продолжить? [y/N]`|Вы не в Termux. Ответ `n` — выход, `y` — установка только конфиг-файлов.|
|`❎ Шаг не удался (продолжаем): Установка основных пакетов...`|Упал `pkg install` — обычно проблема сети или зеркала. Перезапустите `mktermx --force`; установленные пакеты пропускаются.|
|`❎ Шаг не удался (продолжаем): Установка Yazi через TUR...`|Репозиторий TUR может быть недоступен, либо `yazi` переименовали. Перезапустите или позже поставьте `pkg install yazi` вручную.|
|`❎ Шаг не удался (продолжаем): Смена оболочки по умолчанию на Zsh...`|Упал `chsh`. Проверьте через `echo $SHELL`; если всё ещё `bash`, выполните `chsh -s $(command -v zsh)` вручную.|
|`stdin не является TTY; запускайте интерактивно`|Вы передали что-то в `mktermx` через пайп или запустили без терминала. Для запроса подтверждения нужен TTY.|
|`неверный язык: ... (ожидается 'en' или 'ru')`|Используйте `--lang en` или `--lang ru` (или `-l`).|
|`не ожидаемый аргумент: ... (скрипт не принимает позиционных аргументов)`|`mktermx` принимает только флаги. Аргументов «целевой каталог / имя проекта» нет.|
|Zsh стартует, но приглашение простое|Запустите `p10k configure` или проверьте, что существует `~/.oh-my-zsh/custom/themes/powerlevel10k`.|
|Vim стартует, но плагинов нет|Запустите `:PlugInstall` внутри Vim.|
|Neovim показывает ошибки "not found" при запуске|Какой-то конфиг-модуль плагина не загрузился — он защищён, поэтому не прерывает работу. Проверьте `:checkhealth` внутри Neovim и снова откройте его, чтобы lazy.nvim закончил установку.|
|Существующие `.zshrc` / `.vimrc`/ `nvim/` были заменены|Восстановите из файла `.bak.YYYYMMDD_HHMMSS`, путь которого скрипт выводил в `Backed up existing config to: …`.|
|`WARN: missing RU translations for: …` в stderr|Ключ сообщения есть в одной языковой таблице, но отсутствует в другой. Безвредно; ключ отобразится своим буквальным именем. Пожалуйста, создайте issue.|

### 3.16 Использование `mktermx` из других скриптов

`mktermx` безопасно запускать из скрипта с `--force` (он также пропускает защиту от не-Termux):

```bash
mktermx --force --lang en
```

`--dry-run` безопасен везде и ничего не меняет:

```bash
mktermx --dry-run
```

Для одного захода на свежем устройстве:

```bash
pkg update -y && pkg install -y git curl && \
  git clone https://github.com/al-sapsan/mktermx.git ~/mktermx && \
  ~/mktermx/mktermx.sh --force
```

### 3.17 Связь с другими скриптами репозитория

`mktermx` — один из четырёх небольших Bash-утилит:

|Инструмент|Что делает|
|---|---|
|**`mktermx`** (этот скрипт)|настройка Termux-workflow — Zsh, Vim, Neovim, embedded/робототехника|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mkprj`](https://github.com/al-sapsan/bash-scripts/tree/main/scripts/mkprj)|создание проектов (Bash, C, C++, Python, Rust)|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mkrepo`](https://github.com/al-sapsan/bash-scripts/tree/main/scripts/mkrepo)|создание Git-репозиториев (README, `.gitignore`, структура, стартовый файл)|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`aud4sec`](https://github.com/al-sapsan/bash-scripts/tree/main/scripts/aud4sec)|аудит безопасности скомпилированных динамических библиотек|

Используйте `mktermx` при установке на Android-устройство, чтобы поднять среду, а остальные скрипты по мере необходимости.


---

**⚖️ License:** MIT | ⚙️ **Language:** Bash| 👤 **Author:** Oleg Sokolov (Al'Sapsan)

```
SPDX-License-Identifier: MIT
Copyright (c) 2025 Oleg Sokolov (Al'Sapsan)
```

---

