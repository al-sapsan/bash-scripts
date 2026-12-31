


[Русская версия](#русская-версия)

# pack2rm

Safely remove ROS 2 packages from a colcon workspace — source trees, `build/`, `install/`, `log/` artifacts, and optionally the matching APT packages — without touching unrelated packages.

`pack2rm` discovers every ROS 2 package in `<workspace>/src` by reading each `package.xml`, lets you choose which ones to remove (by regex pattern or an interactive selector), prints a **plan** of everything it is about to delete, asks for confirmation, then deletes the package source directory and its `build/` / `install/` / `log/` artifacts in one go. It can also purge matching `ros-<distro>-<name>` APT packages and rebuild the workspace afterwards. The interface is bilingual (**English / Русский**) and the language choice is persisted between runs.

---

## 0. What this script is for

`pack2rm` is a **safe alternative to `rm -rf src/<pkg>`** in a ROS 2 colcon workspace. When you remove a package by hand you usually forget at least one of:

- the `src/<pkg>` directory itself,
- `build/<pkg>/`,
- `install/<pkg>/`,
- `log/<timestamp>/<pkg>/` (one per past build/test run),
- the matching `ros-<distro>-<name>` APT package.

`pack2rm` finds all of those, shows you the list, and deletes them together. It never touches packages you did not select.

### What every run does

1. **Resolves the workspace root** — `$ROS2_WS` if set, otherwise the current directory. Requires `<root>/src` to exist.
2. **Warns** if `build/`, `install/`, or `log/` are missing (but still proceeds).
3. **Discovers packages** — walks `<root>/src` for `package.xml`, parses `<name>`, and builds a name → path map. Duplicate names and name/directory mismatches are reported.
4. **Selects packages** — either from regex patterns you pass on the command line, or via an **interactive selector** (requires a TTY).
5. **Finds APT candidates** — for each selected package, checks whether `ros-<distro>-<name>` (or its underscore variant) is installed via `dpkg-query`. Skips this step with `--no-apt`.
6. **Prints a plan** — the selected packages, every path that will be deleted (`src/`, `build/`, `install/`, `log/`), and every APT package that will be purged.
7. **Asks for confirmation** (skipped with `--force`, short‑circuited by `--dry-run`).
8. **Deletes** the source directory and artifacts.
9. **Optionally purges** the APT packages (via `sudo apt-get purge` + `autoremove`).
10. **Optionally rebuilds** the workspace (`colcon build`) if `--rebuild` was passed.
11. **Prints a note** about refreshing your shell environment if you did not rebuild.

It is deliberately conservative: **never deletes without showing the plan first**, **refuses to touch the workspace root `src/` itself**, **warns when all packages are selected**, and **guards every `rm` with `-rf --`**.

### What it does *not* do

- It does **not** delete the workspace `src/`, `build/`, `install/`, or `log/` **directories themselves** — only the per‑package subdirectories inside them.
- It does **not** remove APT packages that are dependencies of other things — `apt-get autoremove` may prompt, and the purge is limited to the exact package names that match `<pkg>`.
- It does **not** know about packages installed under `/opt/ros/<distro>` (they have no source in your workspace).
- It does **not** re‑source the environment for you — you must run `source install/setup.bash` or `colcon build` yourself (the script prints a reminder).

---

## 1. Installation

### Typical installation

```bash
# 1. Clone (or copy the script next to your workspace)
git clone https://github.com/al-sapsan/pack2rm.git
cd pack2rm

# 2. Make it executable
chmod +x pack2rm.sh

# 3. Put it on your PATH so you can call it by name
#    (user-level, no root required)
mkdir -p ~/.local/bin
mv pack2rm.sh ~/.local/bin/pack2rm

# 4. Ensure ~/.local/bin is on PATH (if it isn't already)
export PATH="$HOME/.local/bin:$PATH"
# → add the line above to ~/.bashrc or ~/.zshrc for persistence
```

After that the tool is invoked as:

```bash
pack2rm
```

### Renaming the script to run it by name

The script has a `#!/usr/bin/env bash` shebang and does not depend on its own filename, so the `.sh` suffix is purely cosmetic. Any of these work equally well:

```bash
# User-local
mv pack2rm.sh ~/.local/bin/pack2rm

# System-wide (needs root)
sudo install -m 0755 pack2rm.sh /usr/local/bin/pack2rm

# Inside a workspace — call as ./pack2rm
mv pack2rm.sh ./pack2rm && chmod +x ./pack2rm && ./pack2rm --help
```

### Uninstall

```bash
rm ~/.local/bin/pack2rm
rm -f ~/.config/pack2rm/lang      # optional — removes the saved language
```

---

## 2. Dependencies

`pack2rm` needs a ROS 2 workspace and a handful of standard Unix tools. Nothing extra is strictly required beyond what a normal ROS 2 environment already provides.

### Required

| Tool | Purpose | Package |
|------|---------|---------|
| `bash` ≥ 4.3 | the script itself (associative arrays, `${var//}`) | usually preinstalled |
| `find` | discovering `package.xml` and `log/` artifacts | `findutils` |
| `awk` | parsing `<name>` out of `package.xml` | `gawk` / `mawk` |
| `sort` | deterministic ordering of package lists | `coreutils` |
| `rm`, `basename`, `dirname` | deletion and path handling | `coreutils` |

All of these are present on any normal ROS 2 install (they ship with Ubuntu).

### Optional

| Tool | Enables | Package |
|------|---------|---------|
| `dpkg-query` | APT package detection (to purge `ros-<distro>-<name>`) | `dpkg` (usually preinstalled) |
| `sudo` | elevation for `apt-get purge` | `sudo` |
| `colcon` | `--rebuild` (re‑building the workspace after removal) | `python3-colcon-common-extensions` |

Install the optional pieces on a fresh ROS 2 host:

```bash
# Ubuntu 24.04 / ROS 2 Jazzy
sudo apt-get install -y python3-colcon-common-extensions sudo dpkg

# Ubuntu 22.04 / ROS 2 Humble
sudo apt-get install -y python3-colcon-common-extensions sudo dpkg
```

If `dpkg-query` is missing, APT detection is silently skipped. If `colcon` is missing, `--rebuild` prints `colcon not found; skipping rebuild.` and continues.

### Where you must run it from

`pack2rm` must be run **from the root of a colcon workspace** — the directory that contains `src/`, `build/`, `install/`, and `log/`. There are two ways to point it at a workspace:

```bash
# 1. cd into the workspace root
cd ~/ros2_ws
pack2rm --list

# 2. Or set ROS2_WS in the environment
ROS2_WS=~/ros2_ws pack2rm --list
```

If `<root>/src` does not exist, the script exits with:

```
The target directory not found: /path/to/root/src
```

---

## 3. Usage

### 3.1 Listing workspace packages

```bash
pack2rm --list
pack2rm -l
```

Prints every package the script discovered, with its directory:

```
Packages in /home/me/ros2_ws:
  my_controller       /home/me/ros2_ws/src/my_controller
  my_perception       /home/me/ros2_ws/src/my_perception
  my_bringup          /home/me/ros2_ws/src/my_bringup
```

The script exits after listing — nothing is deleted.

### 3.2 Interactive selection

```bash
pack2rm
pack2rm --interactive
pack2rm -i
```

Shows a numbered menu:

```
══════════════════════════════════════════════════════════════
📦 Workspace: /home/me/ros2_ws
══════════════════════════════════════════════════════════════
Commands:
  1  QUIT
  2  ALL
  3  DONE
Packages (3):
    4) my_controller
    5) my_perception
    6) my_bringup

Enter a package number to toggle it, then DONE when finished.
Enter 2 for ALL, 3 for DONE, 1 for QUIT.
Select>
```

Type `4` to add `my_controller` to the selection, `5` to add `my_perception`, then `3` to confirm. Type `1` (or press Ctrl‑D) to cancel. Type `2` to select everything.

The numbered layout is fixed: **1 = QUIT, 2 = ALL, 3 = DONE**, packages start at **4**. This means the menu number you type and the `select` builtin's index are always the same — no counting past the packages to find ALL/DONE/QUIT.

If you select the same package twice, you get `(already selected: <name>)` and it is not added again.

### 3.3 Selecting by regex pattern

```bash
pack2rm my_controller
pack2rm 'my_.*'
pack2rm controller perception
```

Each positional argument is treated as a **regular expression**, matched against the full package name (`^<pattern>$`, anchored). Multiple patterns are OR‑ed together. A package is selected if it matches any of them.

```bash
pack2rm '^my_'                    # everything starting with my_
pack2rm 'controller|perception'   # two packages
pack2rm '.*'                      # everything (warns about "all selected")
```

Invalid regular expressions are reported and skipped:

```
invalid regular expression: [unclosed (skipping)
```

### 3.4 CLI options

```
Usage: pack2rm [options] [pattern1 pattern2 ...]

  -i, --interactive   Force interactive selector even if patterns are given
  -n, --dry-run       Show what would be removed; make no changes
  -l, --list          List workspace packages and exit
  -r, --rebuild       Rebuild the workspace after removal
  -f, --force         Skip confirmation prompt
      --no-apt        Do not touch system (APT) packages
      --lang en|ru    Interface language: for Russian type '--lang ru'
      --debug         Enable 'set -x' for troubleshooting
  -h, --help          Show this help and exit 0
```

Anything after `--` is treated as a pattern (useful for patterns starting with `-`):

```bash
pack2rm -- -weird-pkg
```

### 3.5 Dry run

Preview the plan without deleting anything:

```bash
pack2rm --dry-run my_controller
pack2rm -n 'my_.*'
```

The plan is printed, then the script exits with `--dry-run: no changes made.`

### 3.6 Force mode

Skip the confirmation prompt:

```bash
pack2rm --force my_controller
pack2rm -f 'old_.*'
```

`--force` is what you want in a CI job or a cleanup script. It does **not** skip the plan print and does **not** skip the workspace‑root check.

### 3.7 Skip APT removal

By default, `pack2rm` checks whether the matching `ros-<distro>-<name>` package is installed via `dpkg-query` and offers to purge it. If you only want to clean the workspace and leave APT alone:

```bash
pack2rm --no-apt my_controller
```

This skips the APT detection step entirely. The workspace directories are still removed.

### 3.8 Rebuild after removal

```bash
pack2rm --rebuild my_controller
pack2rm -r my_controller
```

After deleting the package and its artifacts, `pack2rm` runs `colcon build` in the workspace root. On success it prints:

```
Workspace rebuilt. Run in your shell:
  source /home/me/ros2_ws/install/setup.bash
```

If `colcon` is not installed, the script prints `colcon not found; skipping rebuild.` and continues.

If you do **not** pass `--rebuild`, the script prints a reminder:

```
Note: environment not refreshed. Run 'colcon build' or re-source install/setup.bash.
```

### 3.9 Language control

```bash
pack2rm --lang en            # force English
pack2rm --lang ru            # force Russian
pack2rm --lang=ru            # --lang=… form is also accepted
```

The chosen language is written to `~/.config/pack2rm/lang` and reused on subsequent runs. Delete that file to be prompted again.

### 3.10 How packages are discovered

The script walks `<root>/src` with `find -type f -name package.xml`. For each `package.xml` it:

1. **Parses `<name>`** out of the XML with `awk`. If parsing fails, it falls back to the **directory basename** and prints a warning.
2. **Validates** the name against `^[a-zA-Z0-9][a-zA-Z0-9_-]*$`. Invalid names are silently skipped.
3. **Detects duplicates** — if two `package.xml` files declare the same name, the second one is reported as a duplicate and ignored.
4. **Detects mismatches** — if the package name differs from the directory basename, it prints a note:
   ```
   Note: package my_controller is in src/old_controller (directory basename differs).
   ```
   The package is still indexed under its declared `<name>`.
5. **Skips** a `package.xml` sitting directly in `src/` (i.e. not inside a subdirectory).

The result is a name → directory map, sorted alphabetically for the menu and the plan.

### 3.11 What gets deleted for each selected package

For every package in the selection, the script deletes:

| Path | Condition |
|------|-----------|
| `<root>/src/<pkg_dir>` | if the source directory exists |
| `<root>/build/<pkg>` | if the build directory exists |
| `<root>/install/<pkg>` | if the install directory exists |
| `<root>/log/*/<pkg>` | every timestamped `log/` subdirectory matching the package name |

The workspace root `src/` itself is **never** deleted, and if `$pkg_dir` equals `<root>/src` (which only happens for a `package.xml` directly under `src/`, already excluded during discovery), the deletion is skipped.

`log/` artifacts are found with `find "$WORKSPACE_ROOT/log" -type d -name "$pkg"` — this matches `<log>/<timestamp>/<pkg>` and any other directory named exactly `$pkg` under `log/`.

### 3.12 APT package detection

When `--no-apt` is **not** passed, the script tries to determine the ROS distro and check `dpkg-query` for matching APT packages:

1. **Distro resolution** — uses `$ROS_DISTRO` if set; otherwise looks in `/opt/ros` and picks the first entry (e.g. `jazzy`, `humble`).
2. **Installed package list** — `dpkg-query -W -f='${Package}\n'` produces the full set of installed package names.
3. **Candidate matching** — for each selected package, checks two candidates:
   - `ros-<distro>-<name>` (e.g. `ros-jazzy-my-controller`)
   - `ros-<distro>-<name_with_underscores_to_dashes>` (e.g. `ros-jazzy-my_controller` → `ros-jazzy-my-controller`)
4. **Plan** — every candidate that is installed appears under `System (APT) packages to remove:` in the plan.
5. **Purge** — `sudo apt-get purge -y <packages>` followed by `sudo apt-get autoremove -y`.

If `$ROS_DISTRO` is unset, the script prints a warning:

```
⚠ $ROS_DISTRO unset, assuming 'jazzy' for APT lookup.
```

If `dpkg-query` is missing, the APT step is silently skipped.

### 3.13 The "all packages selected" warning

If the selection covers every package in the workspace, the script prints:

```
⚠ All 3 package(s) in the workspace are selected.
```

before the plan. This is a **warning only** — the run proceeds if you confirm. It exists to catch accidental `pack2rm '.*'` or `pack2rm --interactive` followed by `ALL`.

### 3.14 Example: remove one package by name

```bash
$ pack2rm my_controller
══════════════════════════════════════════════════════════════
📋 Workspace: /home/me/ros2_ws
══════════════════════════════════════════════════════════════
Packages selected:
  - my_controller
Paths to delete:
  - /home/me/ros2_ws/src/my_controller
  - /home/me/ros2_ws/build/my_controller
  - /home/me/ros2_ws/install/my_controller
  - /home/me/ros2_ws/log/20261229_104512/my_controller

Proceed and delete? [Y/n] y
✓ removed /home/me/ros2_ws/src/my_controller
✓   removed /home/me/ros2_ws/build/my_controller
✓   removed /home/me/ros2_ws/install/my_controller
✓   removed /home/me/ros2_ws/log/20261229_104512/my_controller
Note: environment not refreshed. Run 'colcon build' or re-source install/setup.bash.
✅ Done.
```

### 3.15 Example: remove several packages with APT purge

```bash
$ pack2rm --rebuild 'my_(controller|perception)'
══════════════════════════════════════════════════════════════
📋 Workspace: /home/me/ros2_ws
══════════════════════════════════════════════════════════════
Packages selected:
  - my_controller
  - my_perception
Paths to delete:
  - /home/me/ros2_ws/src/my_controller
  - /home/me/ros2_ws/build/my_controller
  - /home/me/ros2_ws/install/my_controller
  - /home/me/ros2_ws/src/my_perception
  - /home/me/ros2_ws/build/my_perception
  - /home/me/ros2_ws/install/my_perception
System (APT) packages to remove:
  - ros-jazzy-my-controller
  - ros-jazzy-my-perception

Proceed and delete? [Y/n] y
✓ removed /home/me/ros2_ws/src/my_controller
✓   removed /home/me/ros2_ws/build/my_controller
✓   removed /home/me/ros2_ws/install/my_controller
✓ removed /home/me/ros2_ws/src/my_perception
✓   removed /home/me/ros2_ws/build/my_perception
✓   removed /home/me/ros2_ws/install/my_perception
Removing system packages with apt...
sudo will prompt for a password...
[sudo] password for me:
...
Rebuilding workspace with colcon...
...
✓ Workspace rebuilt. Run in your shell:
  source /home/me/ros2_ws/install/setup.bash
✅ Done.
```

### 3.16 Example: interactive selection

```bash
$ pack2rm
══════════════════════════════════════════════════════════════
📦 Workspace: /home/me/ros2_ws
══════════════════════════════════════════════════════════════
Commands:
  1  QUIT
  2  ALL
  3  DONE
Packages (3):
    4) my_bringup
    5) my_controller
    6) my_perception

Enter a package number to toggle it, then DONE when finished.
Enter 2 for ALL, 3 for DONE, 1 for QUIT.
Select> 4
  + my_bringup (total: 1)
Select> 6
  + my_perception (total: 2)
Select> 4
  (already selected: my_bringup)
Select> 3

══════════════════════════════════════════════════════════════
📋 Workspace: /home/me/ros2_ws
...
Proceed and delete? [Y/n]
```

### 3.17 Example: dry run before removal

```bash
# Preview
pack2rm --dry-run my_controller

# If the plan looks right, run again without --dry-run
pack2rm my_controller
```

### 3.18 Example: scripted cleanup with `--force`

```bash
# In a CI job — remove known stale packages without prompting
pack2rm --force --rebuild --no-apt '^experimental_'
```

`--force` skips the confirmation. `--no-apt` avoids the sudo prompt. `--rebuild` re‑compiles the remaining packages.

### 3.19 Cross‑platform notes

| Platform | Notes |
|----------|-------|
| **Ubuntu 22.04 / 24.04 with ROS 2** | Fully supported. The intended target. |
| **Other Linux distros with ROS 2** | Workspace operations work. APT detection requires `dpkg-query` (Debian‑family only) — on Fedora/Arch the APT step is silently skipped. |
| **macOS / Windows** | Not supported — ROS 2 colcon workspaces are Linux‑only in practice. |
| **WSL (Ubuntu)** | Works the same as native Ubuntu. |

### 3.20 Troubleshooting

| Symptom | Fix |
|---------|-----|
| `The target directory not found: /path/src` | You are not in a colcon workspace root, or `$ROS2_WS` points to a directory without `src/`. `cd` into the workspace root or set `ROS2_WS`. |
| `⚠ /home/me/ros2_ws/build not found; nothing to clean there.` | Informational — the workspace has never been built. The run continues. |
| `No packages (package.xml) found under /path/src` | `find` did not locate any `package.xml` under `src/`. Check the workspace layout. |
| `interactive selection requires a TTY; pass patterns explicitly` | You ran `pack2rm` without patterns and without a terminal. Either pass patterns (`pack2rm my_pkg`) or run it interactively. |
| `No packages matched.` | The regex patterns you passed did not match any package. Use `pack2rm --list` to see the names. |
| `invalid regular expression: [unclosed (skipping)` | The pattern is not a valid regex. Fix it and re‑run. |
| `⚠ All N package(s) in the workspace are selected.` | Your pattern or selection covers every package. This is a warning — confirm to proceed or press `n` to abort. |
| `Warning: could not parse a valid <name> from /path/package.xml; falling back to directory basename.` | The `<name>` element in `package.xml` is missing or malformed. The directory name is used instead. |
| `Warning: duplicate package name 'foo' (also declared in /src/a); ignoring /src/b.` | Two `package.xml` files declare the same name. The first one wins; the second is ignored. |
| `Note: package foo is in src/bar (directory basename differs).` | Informational — the declared name differs from the directory name. The script indexes by the declared name. |
| `⚠ $ROS_DISTRO unset, assuming 'jazzy' for APT lookup.` | `$ROS_DISTRO` is not in your environment. Either source `setup.bash` first, or pass `--no-apt` to skip APT detection. |
| `sudo will prompt for a password...` | Normal — the script runs `sudo -n true` first to check whether a password prompt is needed. |
| `colcon not found; skipping rebuild.` | `colcon` is not on your `PATH`. Install `python3-colcon-common-extensions` or omit `--rebuild`. |
| `colcon build failed. See output above.` | The rebuild failed (usually a missing dependency from the removed package). Fix the remaining packages and re‑run `colcon build` manually. |
| `Note: environment not refreshed.` | You did not pass `--rebuild`. Run `colcon build` or `source install/setup.bash` yourself. |
| `WARN: missing RU translations for: …` on stderr | A message key exists in one language table but not the other. Harmless; the key falls back to its literal name. Please open an issue. |

### 3.21 Design notes

- **Why pattern matching instead of exact names?** Most removals are bulk (`rm all experimental_*`), and a regex covers both single‑name (`my_pkg`) and bulk (`my_pkg.*`) cases with the same syntax. Names are validated against `^[a-zA-Z0-9][a-zA-Z0-9_-]*$` during discovery, so the regex anchors (`^<pat>$`) never let a pattern like `.*` accidentally match a name with weird characters.
- **Why check `dpkg-query` for APT packages?** A ROS 2 package installed via `apt` (e.g. `ros-jazzy-rviz2`) has a `package.xml` in `/opt/ros/jazzy`, not in your workspace. A package in your `src/` that happens to share a name with an APT package should not silently remove the APT one — that's why the candidates are `ros-<distro>-<name>` (exact prefix match), not any package containing `<name>`.
- **Why purge + autoremove instead of just purge?** `apt-get purge` removes the named package but leaves its dependencies behind. `autoremove` cleans up the orphans. Both are idempotent and safe to re‑run.
- **Why `--no-apt`?** Removing APT packages needs `sudo` and touches the system. Some users want workspace‑only cleanup (e.g. on a shared machine where `sudo` is not available). `--no-apt` makes that the explicit choice.
- **Why is the interactive menu 1=QUIT 2=ALL 3=DONE instead of packages first?** The `select` builtin indexes in the order of the array it is given. If the packages came first, the user would have to count *past* all packages to find ALL/DONE/QUIT. Putting the commands first means the number you type and the number `select` sees are always the same.
- **Why check that the selected package is not the workspace `src/` root?** A `package.xml` sitting directly under `src/` (rare but possible in badly laid‑out workspaces) would give a package directory of `<root>/src`, and `rm -rf` on it would delete the whole `src/` tree. That case is excluded during discovery, and the delete step re‑checks with `[ "$pkg_dir" != "$WORKSPACE_ROOT/src" ]` as a belt‑and‑braces guard.

### 3.22 Relationship to the other tools in this org

`pack2rm` is one of several small Bash utilities by the same author:

| Tool | What it does |
|------|--------------|
| **`pack2rm`** (this) | Remove ROS 2 packages from a colcon workspace, safely |
| [`os4rpi`](https://github.com/al-sapsan/os4rpi) | Raspberry Pi 5 + Ubuntu 24.04 lab node setup (including ROS 2 Jazzy) |
| [`mktermx`](https://github.com/al-sapsan/mktermx) | Termux workflow setup |
| [`mkprj`](https://github.com/al-sapsan/mkprj) | Language project scaffolding |
| [`mkrepo`](https://github.com/al-sapsan/mkrepo) | Git repository scaffolding |
| [`old2rm`](https://github.com/al-sapsan/old2rm) | Delete files older than N days, safely |
| [`aud4sec`](https://github.com/al-sapsan/aud4sec) | Security audit for compiled dynamic libraries |

`pack2rm` and `old2rm` are the two **destructive** scripts — the ones that actually delete files. Both go to extra lengths with a plan, a confirmation prompt, and guards against dangerous targets. `os4rpi` sets up the environment `pack2rm` operates in (ROS 2 on a Pi 5); `mkprj` / `mkrepo` scaffold new projects; `mktermx` sets up a development shell on Android; `aud4sec` inspects compiled artifacts.

---

## Version & author

- **Version:** 1.8 (updated 2026-12-30)
- **Author:** Oleg Sokolov (Al\`Sapsan) — [github.com/al-sapsan](https://github.com/al-sapsan)

## License

MIT License — see the header of `pack2rm.sh` for the full notice.

```
SPDX-License-Identifier: MIT
Copyright (c) 2026 Oleg Sokolov (Al`Sapsan)
```
---
---

## Русская версия

Вот полная русская версия README — структура, кодовые блоки, таблицы и примеры вывода сохранены как есть, переведены только описательные тексты.

---

# pack2rm

Безопасно удаляет ROS 2-пакеты из colcon-workspace — исходники, артефакты `build/`, `install/`, `log/` и опционально соответствующие APT-пакеты — не трогая посторонние пакеты.

`pack2rm` находит каждый ROS 2-пакет в `<workspace>/src`, читая каждый `package.xml`, позволяет выбрать, какие удалить (регуляркой или интерактивным селектором), выводит **план** всего, что собирается удалить, запрашивает подтверждение, а затем удаляет каталог исходников пакета и его артефакты `build/` / `install/` / `log/` одним заходом. Он может также вычистить соответствующие APT-пакеты `ros-<distro>-<name>` и пересобрать workspace. Интерфейс двуязычный (**English / Русский**), выбор языка сохраняется между запусками.

---

## 0. Для чего нужен этот скрипт

`pack2rm` — **безопасная альтернатива `rm -rf src/<pkg>`** в ROS 2 colcon-workspace. Удаляя пакет вручную, вы обычно забываете хотя бы одно из:

- сам каталог `src/<pkg>`,
- `build/<pkg>/`,
- `install/<pkg>/`,
- `log/<timestamp>/<pkg>/` (по одному на каждый прошлый запуск build/test),
- соответствующий APT-пакет `ros-<distro>-<name>`.

`pack2rm` находит всё это, показывает список и удаляет вместе. Пакеты, которые вы не выбрали, он никогда не трогает.

### Что делает каждый запуск

1. **Определяет корень workspace** — `$ROS2_WS`, если задан, иначе текущий каталог. Требует существования `<root>/src`.
2. **Предупреждает**, если `build/`, `install/` или `log/` отсутствуют (но всё равно продолжает).
3. **Находит пакеты** — обходит `<root>/src` в поисках `package.xml`, парсит `<name>` и строит карту имя → путь. Дубликаты имён и несовпадения имени с каталогом выводятся в отчёт.
4. **Выбирает пакеты** — либо по регуляркам из командной строки, либо через **интерактивный селектор**(нужен TTY).
5. **Ищет APT-кандидатов** — для каждого выбранного пакета проверяет через `dpkg-query`, установлен ли `ros-<distro>-<name>` (или его вариант с подчёркиваниями). Пропускается с `--no-apt`.
6. **Выводит план** — выбранные пакеты, все пути к удалению (`src/`, `build/`, `install/`, `log/`) и все APT-пакеты к вычищению.
7. **Запрашивает подтверждение** (пропускается с `--force`, сокращается `--dry-run`).
8. **Удаляет** каталог исходников и артефакты.
9. **Опционально вычищает** APT-пакеты (через `sudo apt-get purge` + `autoremove`).
10. **Опционально пересобирает** workspace (`colcon build`), если передан `--rebuild`.
11. **Выводит напоминание** обновить окружение шелла, если пересборки не было.

Скрипт намеренно консервативен: **никогда не удаляет, не показав сначала план**, **отказывается трогать сам корень `src/` workspace**, **предупреждает, когда выбраны все пакеты**, и **защищает каждый `rm` парой `-rf --`**.

### Чего он _не_ делает

- **Не** удаляет сами каталоги workspace `src/`, `build/`, `install/` или `log/` — только подкаталоги отдельных пакетов внутри них.
- **Не** удаляет APT-пакеты, являющиеся зависимостями других вещей — `apt-get autoremove` может спросить, а вычищение ограничено точными именами пакетов, совпадающими с `<pkg>`.
- **Не** знает о пакетах, установленных в `/opt/ros/<distro>` (у них нет исходников в вашем workspace).
- **Не** перезагружает окружение за вас — нужно самому выполнить `source install/setup.bash` или `colcon build` (скрипт выводит напоминание).

---

## 1. Установка

### Обычная установка

```bash
# 1. Клонируйте (или скопируйте скрипт рядом со своим workspace)
git clone https://github.com/al-sapsan/pack2rm.git
cd pack2rm

# 2. Сделайте исполняемым
chmod +x pack2rm.sh

# 3. Добавьте на PATH, чтобы запускать по имени
#    (на уровне пользователя, без root)
mkdir -p ~/.local/bin
mv pack2rm.sh ~/.local/bin/pack2rm

# 4. Убедитесь, что ~/.local/bin есть на PATH (если ещё нет)
export PATH="$HOME/.local/bin:$PATH"
# → добавьте строку выше в ~/.bashrc или ~/.zshrc для постоянства
```

После этого инструмент вызывается так:

```bash
pack2rm
```

### Переименование скрипта для запуска по имени

Скрипт имеет шебанг `#!/usr/bin/env bash` и не зависит от собственного имени файла, поэтому суффикс `.sh` — чисто косметика. Все эти варианты равнозначны:

```bash
# На уровне пользователя
mv pack2rm.sh ~/.local/bin/pack2rm

# На уровне системы (нужен root)
sudo install -m 0755 pack2rm.sh /usr/local/bin/pack2rm

# Внутри workspace — запуск как ./pack2rm
mv pack2rm.sh ./pack2rm && chmod +x ./pack2rm && ./pack2rm --help
```

### Удаление

```bash
rm ~/.local/bin/pack2rm
rm -f ~/.config/pack2rm/lang      # опционально — удаляет сохранённый язык
```

---

## 2. Зависимости

`pack2rm` нужен ROS 2 workspace и горстка стандартных Unix-утилит. Ничего сверх того, что уже даёт обычная ROS 2-среда, строго не требуется.

### Обязательные

|Инструмент|Назначение|Пакет|
|---|---|---|
|`bash` ≥ 4.3|сам скрипт (ассоциативные массивы, `${var//}`)|обычно предустановлен|
|`find`|поиск `package.xml` и артефактов `log/`|`findutils`|
|`awk`|разбор `<name>` из `package.xml`|`gawk` / `mawk`|
|`sort`|детерминированный порядок списков пакетов|`coreutils`|
|`rm`, `basename`, `dirname`|удаление и работа с путями|`coreutils`|

Всё это есть в любой нормальной установке ROS 2 (поставляется с Ubuntu).

### Опциональные

|Инструмент|Что даёт|Пакет|
|---|---|---|
|`dpkg-query`|обнаружение APT-пакетов (для вычищения `ros-<distro>-<name>`)|`dpkg` (обычно предустановлен)|
|`sudo`|повышение прав для `apt-get purge`|`sudo`|
|`colcon`|`--rebuild` (пересборка workspace после удаления)|`python3-colcon-common-extensions`|

Установка опциональных компонентов на свежем ROS 2-хосте:

```bash
# Ubuntu 24.04 / ROS 2 Jazzy
sudo apt-get install -y python3-colcon-common-extensions sudo dpkg

# Ubuntu 22.04 / ROS 2 Humble
sudo apt-get install -y python3-colcon-common-extensions sudo dpkg
```

Если `dpkg-query` отсутствует, обнаружение APT молча пропускается. Если `colcon` отсутствует, `--rebuild`выведет `colcon not found; skipping rebuild.` и продолжит.

### Откуда его запускать

`pack2rm` нужно запускать **из корня colcon-workspace** — каталога, содержащего `src/`, `build/`, `install/` и `log/`. Указать workspace можно двумя способами:

```bash
# 1. Перейдите в корень workspace
cd ~/ros2_ws
pack2rm --list

# 2. Или задайте ROS2_WS в окружении
ROS2_WS=~/ros2_ws pack2rm --list
```

Если `<root>/src` не существует, скрипт завершается с сообщением:

```
The target directory not found: /path/to/root/src
```

---

## 3. Использование

### 3.1 Список пакетов workspace

```bash
pack2rm --list
pack2rm -l
```

Выводит каждый найденный скриптом пакет с его каталогом:

```
Packages in /home/me/ros2_ws:
  my_controller       /home/me/ros2_ws/src/my_controller
  my_perception       /home/me/ros2_ws/src/my_perception
  my_bringup          /home/me/ros2_ws/src/my_bringup
```

После вывода списка скрипт завершается — ничего не удаляется.

### 3.2 Интерактивный выбор

```bash
pack2rm
pack2rm --interactive
pack2rm -I
```

Показывает нумерованное меню:

```
══════════════════════════════════════════════════════════════
📦 Workspace: /home/me/ros2_ws
══════════════════════════════════════════════════════════════
Commands:
  1  QUIT
  2  ALL
  3  DONE
Packages (3):
    4) my_controller
    5) my_perception
    6) my_bringup

Enter a package number to toggle it, then DONE when finished.
Enter 2 for ALL, 3 for DONE, 1 for QUIT.
Select>
```

Введите `4`, чтобы добавить `my_controller` в выборку, `5` — чтобы добавить `my_perception`, затем `3` для подтверждения. Введите `1` (или нажмите Ctrl-D) для отмены. Введите `2`, чтобы выбрать всё.

Нумерация фиксирована: **1 = QUIT, 2 = ALL, 3 = DONE**, пакеты начинаются с **4**. Благодаря этому номер в меню и индекс встроенной команды `select` всегда совпадают — не нужно отсчитывать пакеты, чтобы найти ALL/DONE/QUIT.

Если выбрать один и тот же пакет дважды, вы получите `(already selected: <name>)`, и он не добавится повторно.

### 3.3 Выбор регулярными выражениями

```bash
pack2rm my_controller
pack2rm 'my_.*'
pack2rm controller perception
```

Каждый позиционный аргумент трактуется как **регулярное выражение**, сопоставляемое с полным именем пакета (`^<pattern>$`, с якорями). Несколько паттернов объединяются через OR. Пакет выбирается, если совпал хоть с одним из них.

```bash
pack2rm '^my_'                    # всё, что начинается с my_
pack2rm 'controller|perception'   # два пакета
pack2rm '.*'                      # всё (предупреждает "все выбраны")
```

Некорректные регулярные выражения выводятся в отчёт и пропускаются:

```
invalid regular expression: [unclosed (skipping)
```

### 3.4 Опции командной строки

```
Usage: pack2rm [options] [pattern1 pattern2 ...]

  -i, --interactive   Принудительно интерактивный селектор, даже если паттерны заданы
  -n, --dry-run       Показать, что будет удалено; ничего не менять
  -l, --list          Вывести список пакетов workspace и выйти
  -r, --rebuild       Пересобрать workspace после удаления
  -f, --force         Пропустить запрос подтверждения
      --no-apt        Не трогать системные (APT) пакеты
      --lang en|ru    Язык интерфейса: для русского введите '--lang ru'
      --debug         Включить 'set -x' для диагностики
  -h, --help          Показать справку и выйти со статусом 0
```

Всё после `--` трактуется как паттерн (удобно для паттернов, начинающихся с `-`):

```bash
pack2rm -- -weird-pkg
```

### 3.5 Сухой запуск (dry run)

Предпросмотр плана без удаления чего-либо:

```bash
pack2rm --dry-run my_controller
pack2rm -n 'my_.*'
```

План выводится, затем скрипт завершается сообщением `--dry-run: no changes made.`

### 3.6 Режим force

Пропуск запроса подтверждения:

```bash
pack2rm --force my_controller
pack2rm -f 'old_.*'
```

`--force` — то, что нужно в CI-задаче или скрипте очистки. Он **не** пропускает вывод плана и **не** пропускает проверку корня workspace.

### 3.7 Пропуск удаления APT

По умолчанию `pack2rm` проверяет через `dpkg-query`, установлен ли соответствующий пакет `ros-<distro>-<name>`, и предлагает его вычистить. Если хотите почистить только workspace, не трогая APT:

```bash
pack2rm --no-apt my_controller
```

Это полностью пропускает этап обнаружения APT. Каталоги workspace всё равно удаляются.

### 3.8 Пересборка после удаления

```bash
pack2rm --rebuild my_controller
pack2rm -r my_controller
```

После удаления пакета и его артефактов `pack2rm` запускает `colcon build` в корне workspace. При успехе выводит:

```
Workspace rebuilt. Run in your shell:
  source /home/me/ros2_ws/install/setup.bash
```

Если `colcon` не установлен, скрипт выведет `colcon not found; skipping rebuild.` и продолжит.

Если `--rebuild` **не** передан, скрипт выводит напоминание:

```
Note: environment not refreshed. Run 'colcon build' or re-source install/setup.bash.
```

### 3.9 Управление языком

```bash
pack2rm --lang en            # принудительно английский
pack2rm --lang ru            # принудительно русский
pack2rm --lang=ru            # форма --lang=… тоже поддерживается
```

Выбранный язык записывается в `~/.config/pack2rm/lang` и используется при последующих запусках. Удалите этот файл, чтобы снова был предложен выбор.

### 3.10 Как обнаруживаются пакеты

Скрипт обходит `<root>/src` через `find -type f -name package.xml`. Для каждого `package.xml` он:

1. **Парсит `<name>`** из XML через `awk`. Если разбор не удался, откатывается на **базовое имя каталога** и выводит предупреждение.
2. **Проверяет** имя по шаблону `^[a-zA-Z0-9][a-zA-Z0-9_-]*$`. Недопустимые имена молча пропускаются.
3. **Обнаруживает дубликаты** — если два `package.xml` объявляют одно имя, второй помечается как дубликат и игнорируется.
4. **Обнаруживает несовпадения** — если имя пакета отличается от базового имени каталога, выводится заметка:
    
    ```
    Note: package my_controller is in src/old_controller (directory basename differs).
    ```
    
    Пакет всё равно индексируется под объявленным `<name>`.
5. **Пропускает** `package.xml`, лежащий прямо в `src/` (то есть не в подкаталоге).

В результате получается карта имя → каталог, отсортированная по алфавиту для меню и плана.

### 3.11 Что удаляется для каждого выбранного пакета

Для каждого пакета из выборки скрипт удаляет:

|Путь|Условие|
|---|---|
|`<root>/src/<pkg_dir>`|если каталог исходников существует|
|`<root>/build/<pkg>`|если каталог сборки существует|
|`<root>/install/<pkg>`|если каталог установки существует|
|`<root>/log/*/<pkg>`|каждый каталог `log/` с меткой времени, совпадающий с именем пакета|

Сам корень workspace `src/` **никогда** не удаляется, а если `$pkg_dir` равен `<root>/src` (такое возможно только для `package.xml` прямо под `src/`, уже исключённого при обнаружении), удаление пропускается.

Артефакты `log/` ищутся через `find "$WORKSPACE_ROOT/log" -type d -name "$pkg"` — это находит `<log>/<timestamp>/<pkg>` и любой другой каталог с именем ровно `$pkg` под `log/`.

### 3.12 Обнаружение APT-пакетов

Когда `--no-apt` **не** передан, скрипт пытается определить дистрибутив ROS и проверить через `dpkg-query`совпадающие APT-пакеты:

1. **Определение дистрибутива** — берётся `$ROS_DISTRO`, если задана; иначе просматривается `/opt/ros` и берётся первая запись (например, `jazzy`, `humble`).
2. **Список установленных пакетов** — `dpkg-query -W -f='${Package}\n'` даёт полный набор имён установленных пакетов.
3. **Сопоставление кандидатов** — для каждого выбранного пакета проверяются два кандидата:
    - `ros-<distro>-<name>` (например, `ros-jazzy-my-controller`)
    - `ros-<distro>-<имя_с_подчёркиваниями_в_дефисы>` (например, `ros-jazzy-my_controller` → `ros-jazzy-my-controller`)
4. **План** — каждый установленный кандидат попадает в раздел `System (APT) packages to remove:` плана.
5. **Вычищение** — `sudo apt-get purge -y <пакеты>`, затем `sudo apt-get autoremove -y`.

Если `$ROS_DISTRO` не задана, скрипт выводит предупреждение:

```
⚠ $ROS_DISTRO unset, assuming 'jazzy' for APT lookup.
```

Если `dpkg-query` отсутствует, APT-шаг молча пропускается.

### 3.13 Предупреждение «выбраны все пакеты»

Если выборка покрывает каждый пакет workspace, скрипт выводит перед планом:

```
⚠ All 3 package(s) in the workspace are selected.
```

Это **только предупреждение** — при подтверждении запуск продолжится. Оно ловит случайный `pack2rm '.*'` или `pack2rm --interactive` с последующим `ALL`.

### 3.14 Пример: удаление одного пакета по имени

```bash
$ pack2rm my_controller
══════════════════════════════════════════════════════════════
📋 Workspace: /home/me/ros2_ws
══════════════════════════════════════════════════════════════
Packages selected:
  - my_controller
Paths to delete:
  - /home/me/ros2_ws/src/my_controller
  - /home/me/ros2_ws/build/my_controller
  - /home/me/ros2_ws/install/my_controller
  - /home/me/ros2_ws/log/20261229_104512/my_controller

Proceed and delete? [Y/n] y
✓ removed /home/me/ros2_ws/src/my_controller
✓   removed /home/me/ros2_ws/build/my_controller
✓   removed /home/me/ros2_ws/install/my_controller
✓   removed /home/me/ros2_ws/log/20261229_104512/my_controller
Note: environment not refreshed. Run 'colcon build' or re-source install/setup.bash.
✅ Done.
```

### 3.15 Пример: удаление нескольких пакетов с вычищением APT

```bash
$ pack2rm --rebuild 'my_(controller|perception)'
══════════════════════════════════════════════════════════════
📋 Workspace: /home/me/ros2_ws
══════════════════════════════════════════════════════════════
Packages selected:
  - my_controller
  - my_perception
Paths to delete:
  - /home/me/ros2_ws/src/my_controller
  - /home/me/ros2_ws/build/my_controller
  - /home/me/ros2_ws/install/my_controller
  - /home/me/ros2_ws/src/my_perception
  - /home/me/ros2_ws/build/my_perception
  - /home/me/ros2_ws/install/my_perception
System (APT) packages to remove:
  - ros-jazzy-my-controller
  - ros-jazzy-my-perception

Proceed and delete? [Y/n] y
✓ removed /home/me/ros2_ws/src/my_controller
✓   removed /home/me/ros2_ws/build/my_controller
✓   removed /home/me/ros2_ws/install/my_controller
✓ removed /home/me/ros2_ws/src/my_perception
✓   removed /home/me/ros2_ws/build/my_perception
✓   removed /home/me/ros2_ws/install/my_perception
Removing system packages with apt...
sudo will prompt for a password...
[sudo] password for me:
...
Rebuilding workspace with colcon...
...
✓ Workspace rebuilt. Run in your shell:
  source /home/me/ros2_ws/install/setup.bash
✅ Done.
```

### 3.16 Пример: интерактивный выбор

```bash
$ pack2rm
══════════════════════════════════════════════════════════════
📦 Workspace: /home/me/ros2_ws
══════════════════════════════════════════════════════════════
Commands:
  1  QUIT
  2  ALL
  3  DONE
Packages (3):
    4) my_bringup
    5) my_controller
    6) my_perception

Enter a package number to toggle it, then DONE when finished.
Enter 2 for ALL, 3 for DONE, 1 for QUIT.
Select> 4
  + my_bringup (total: 1)
Select> 6
  + my_perception (total: 2)
Select> 4
  (already selected: my_bringup)
Select> 3

══════════════════════════════════════════════════════════════
📋 Workspace: /home/me/ros2_ws
...
Proceed and delete? [Y/n]
```

### 3.17 Пример: сначала dry run, потом удаление

```bash
# Предпросмотр
pack2rm --dry-run my_controller

# Если план выглядит правильно, запустите снова без --dry-run
pack2rm my_controller
```

### 3.18 Пример: очистка по скрипту с `--force`

```bash
# В CI-задаче — удалить известные устаревшие пакеты без вопросов
pack2rm --force --rebuild --no-apt '^experimental_'
```

`--force` пропускает подтверждение. `--no-apt` избавляет от запроса пароля sudo. `--rebuild` пересобирает оставшиеся пакеты.

### 3.19 Кроссплатформенные примечания

|Платформа|Примечания|
|---|---|
|**Ubuntu 22.04 / 24.04 с ROS 2**|Полностью поддерживается. Целевая платформа.|
|**Другие Linux-дистрибутивы с ROS 2**|Операции с workspace работают. Для обнаружения APT нужен `dpkg-query` (только семейство Debian) — на Fedora/Arch APT-шаг молча пропускается.|
|**macOS / Windows**|Не поддерживается — colcon-workspace ROS 2 на практике живут только на Linux.|
|**WSL (Ubuntu)**|Работает так же, как нативная Ubuntu.|

### 3.20 Устранение неполадок

|Симптом|Решение|
|---|---|
|`The target directory not found: /path/src`|Вы не в корне colcon-workspace, либо `$ROS2_WS` указывает на каталог без `src/`. Перейдите в корень workspace (`cd`) или задайте `ROS2_WS`.|
|`⚠ /home/me/ros2_ws/build not found; nothing to clean there.`|Информационное — workspace никогда не собирался. Запуск продолжается.|
|`No packages (package.xml) found under /path/src`|`find` не нашёл ни одного `package.xml` под `src/`. Проверьте структуру workspace.|
|`interactive selection requires a TTY; pass patterns explicitly`|Вы запустили `pack2rm` без паттернов и без терминала. Передайте паттерны (`pack2rm my_pkg`) или запустите интерактивно.|
|`No packages matched.`|Ваши регулярки не совпали ни с одним пакетом. Посмотрите имена через `pack2rm --list`.|
|`invalid regular expression: [unclosed (skipping)`|Паттерн — не корректная регулярка. Исправьте и перезапустите.|
|`⚠ All N package(s) in the workspace are selected.`|Ваш паттерн или выборка покрывает все пакеты. Это предупреждение — подтвердите для продолжения или нажмите `n`для отмены.|
|`Warning: could not parse a valid <name> from /path/package.xml; falling back to directory basename.`|Элемент `<name>` в `package.xml` отсутствует или испорчен. Вместо него используется имя каталога.|
|`Warning: duplicate package name 'foo' (also declared in /src/a); ignoring /src/b.`|Два `package.xml` объявляют одно имя. Побеждает первый; второй игнорируется.|
|`Note: package foo is in src/bar (directory basename differs).`|Информационное — объявленное имя отличается от имени каталога. Скрипт индексирует по объявленному имени.|
|`⚠ $ROS_DISTRO unset, assuming 'jazzy' for APT lookup.`|`$ROS_DISTRO` нет в вашем окружении. Либо сначала выполните `source setup.bash`, либо передайте `--no-apt`, чтобы пропустить обнаружение APT.|
|`sudo will prompt for a password...`|Нормально — скрипт сначала выполняет `sudo -n true`, чтобы проверить, нужен ли запрос пароля.|
|`colcon not found; skipping rebuild.`|`colcon` нет на вашем `PATH`. Установите `python3-colcon-common-extensions` или уберите `--rebuild`.|
|`colcon build failed. See output above.`|Пересборка не удалась (обычно не хватает зависимости удалённого пакета). Исправьте оставшиеся пакеты и запустите `colcon build` вручную.|
|`Note: environment not refreshed.`|Вы не передали `--rebuild`. Запустите `colcon build` или `source install/setup.bash` сами.|
|`WARN: missing RU translations for: …` в stderr|Ключ сообщения есть в одной языковой таблице, но отсутствует в другой. Безвредно; ключ отобразится своим буквальным именем. Пожалуйста, создайте issue.|

### 3.21 Примечания к дизайну

- **Почему сопоставление паттернами, а не точными именами?** Большинство удалений массовые (`rm all experimental_*`), и регулярка покрывает и одиночное имя (`my_pkg`), и массовый случай (`my_pkg.*`) одним синтаксисом. Имена проверяются по шаблону `^[a-zA-Z0-9][a-zA-Z0-9_-]*$` на этапе обнаружения, поэтому якоря (`^<pat>$`) не позволят паттерну вроде `.*` случайно совпасть с именем, содержащим странные символы.
- **Зачем проверять `dpkg-query` для APT?** ROS 2-пакет, установленный через `apt` (например, `ros-jazzy-rviz2`), имеет `package.xml` в `/opt/ros/jazzy`, а не в вашем workspace. Пакет из вашего `src/`, совпавший по имени с APT-пакетом, не должен тихо удалить APT-версию — потому кандидаты это `ros-<distro>-<name>`(точное совпадение по префиксу), а не любой пакет, содержащий `<name>`.
- **Почему purge + autoremove, а не просто purge?** `apt-get purge` удаляет названный пакет, но оставляет его зависимости. `autoremove` подчищает сирот. Обе операции идемпотентны и безопасны для повторного запуска.
- **Зачем `--no-apt`?** Удаление APT-пакетов требует `sudo` и затрагивает систему. Некоторым пользователям нужна очистка только workspace (например, на общей машине, где `sudo` недоступен). `--no-apt` делает такой выбор явным.
- **Почему интерактивное меню 1=QUIT, 2=ALL, 3=DONE, а не пакеты сначала?** Встроенная команда `select` индексирует в порядке переданного массива. Если бы пакеты шли первыми, пользователю пришлось бы отсчитывать _после_ всех пакетов, чтобы найти ALL/DONE/QUIT. Команды в начале означают, что введённый номер и номер, который видит `select`, всегда совпадают.
- **Зачем проверять, что выбранный пакет — не корень `src/` workspace?** `package.xml`, лежащий прямо под `src/` (редко, но возможно в плохо структурированных workspace), дал бы каталог пакета `<root>/src`, и `rm -rf` по нему стёр бы всё дерево `src/`. Этот случай исключён на этапе обнаружения, а шаг удаления перепроверяет условием `[ "$pkg_dir" != "$WORKSPACE_ROOT/src" ]` — страховка поверх страховки.

### 3.22 Связь с другими инструментами этой организации

`pack2rm` — одна из нескольких небольших Bash-утилит того же автора:

|Инструмент|Что делает|
|---|---|
|**`pack2rm`** (этот)|безопасное удаление ROS 2-пакетов из colcon-workspace|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`os4rpi`](https://github.com/al-sapsan/os4rpi)|настройка лабораторного узла Raspberry Pi 5 + Ubuntu 24.04 (включая ROS 2 Jazzy)|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mktermx`](https://github.com/al-sapsan/mktermx)|настройка Termux-workflow|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mkprj`](https://github.com/al-sapsan/mkprj)|каркасы языковых проектов|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mkrepo`](https://github.com/al-sapsan/mkrepo)|каркасы Git-репозиториев|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`old2rm`](https://github.com/al-sapsan/old2rm)|безопасное удаление файлов старше N дней|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`aud4sec`](https://github.com/al-sapsan/aud4sec)|аудит безопасности скомпилированных динамических библиотек|

`pack2rm` и `old2rm` — два **деструктивных** скрипта серии: именно они удаляют файлы. Оба обставлены с запасом: план, запрос подтверждения, защита от опасных целей. `os4rpi` настраивает окружение, в котором живёт `pack2rm`(ROS 2 на Pi 5); `mkprj` / `mkrepo` генерируют новые проекты; `mktermx` поднимает девелоперский шелл на Android; `aud4sec` проверяет скомпилированные артефакты.

---

## Версия и автор

- **Версия:** 1.8 (обновлено 30.12.2026)
- **Автор:** Oleg Sokolov (Al`Sapsan) — [![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)github.com/al-sapsan](https://github.com/al-sapsan)

## Лицензия

Лицензия MIT — полный текст в шапке файла `pack2rm.sh`.

```
SPDX-License-Identifier: MIT
Copyright (c) 2026 Oleg Sokolov (Al`Sapsan)
```

---

Привычные два замечания:

1. **Весь вывод программы** (`Workspace:`, `Packages selected:`, `Paths to delete:`, `Proceed and delete?`, `✓ removed`, `Select>`, `✅ Done.` и т. д.) оставлен в оригинале — это дословные строки скрипта. Если скрипт умеет показывать их по-русски, блоки примеров можно заменить русскими копиями, но тогда они обязаны совпадать с реальным поведением байт в байт.
2. **Комментарии в кодовых блоках** (`# Preview`, `# If the plan looks right…`, `# In a CI job…`, `# everything starting with my_` и т. п.) перевёл как README-шный текст, не как вывод программы. Если они вам важны в оригинале — верните.

Восьмой README в серии — и, судя по самому документу, теперь серия полная: `os4rpi` уже упоминается с ROS 2 Jazzy, так что `pack2rm` встаёт в строй естественным финалом. Если захотите, могу собрать все семь переводов в единый набор `README.ru.md` с перекрёстными ссылками между репозиториями — в таблице «связь с другими инструментами» у каждого репо они теперь на двух языках.
