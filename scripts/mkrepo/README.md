

[Русская версия](#русская-версия)

# mkrepo

Interactive Git repository scaffolder — creates a new local repo with a README, `.gitignore` template, optional project structure, and a starter file, all in one guided session.

`mkrepo` asks where the repository should live, what to call it, which optional extras you want, then shows a **plan of every file and folder** it is about to create before touching the filesystem. On confirmation it writes the files, initializes Git, and makes the initial commit. The interface is bilingual (**English / Русский**) and the language choice is persisted between runs.

---

## 0. What this script is for

`mkrepo` is a lightweight companion to `git init` — it automates the handful of things every new repository needs so you don't have to hand‑write them each time.

### What it can create

| Piece | Controlled by | Notes |
|-------|---------------|-------|
| `README.md` | yes/no prompt | optional short description embedded under `## Description` |
| `.gitignore` | yes/no prompt | 7 built‑in templates (Python, Node.js, Java, Go, Rust, C/C++, **Custom**) |
| `src/`, `tests/`, `docs/` | yes/no prompt | only created if you opt in |
| Starter source file | menu (only if structure is on) | none, Bash, Python, C/C++, or Rust |
| Git repository | automatic | `git init` + initial commit |

### What every run does

1. **Asks where** the repository should live (defaults to the current directory) and **what to call it**.
2. **Validates the name** — letters, digits, `.`, `-`, `_` only; must contain at least one alphanumeric character; `.` and `..` are rejected.
3. **Asks a series of yes/no questions** for README, `.gitignore`, and project structure.
4. **Shows a plan** of every directory and file that will be created.
5. **Asks for confirmation** (skipped with `--force`).
6. **Refuses to overwrite existing files** — anything already present is reported as `skip (exists)` instead of being clobbered.
7. **Creates the skeleton**.
8. **Initializes Git** — unless the target directory is already a Git repository, in which case the Git steps are skipped so your existing history and uncommitted changes are untouched.
9. **Stages only the paths `mkrepo` may have written** (`README.md`, `.gitignore`, `src/`, `tests/`, `docs/`) — not any unrelated pre‑existing files.
10. **Makes the initial commit** with a message you provide (default: `Initial commit`).
11. **Prints the repository contents and next steps** (`cd`, `git add`, `git commit`, `git push`).

It is deliberately conservative: **no `cd`**, **no silent overwrites**, **no `rm`**, **no `git init` inside an existing repository**, and **no committing of files it did not create**.

---

## 1. Installation

### Typical installation

```bash
# 1. Clone (or copy the script next to your project)
git clone https://github.com/al-sapsan/mkrepo.git
cd mkrepo

# 2. Make it executable
chmod +x mkrepo.sh

# 3. Put it on your PATH so you can call it by name
#    (user-level, no root required)
mkdir -p ~/.local/bin
mv mkrepo.sh ~/.local/bin/mkrepo

# 4. Ensure ~/.local/bin is on PATH (if it isn't already)
export PATH="$HOME/.local/bin:$PATH"
# → add the line above to ~/.bashrc or ~/.zshrc for persistence
```

After that the tool is invoked as:

```bash
mkrepo
```

### Renaming the script to run it by name

The script has a `#!/usr/bin/env bash` shebang and does not depend on its own filename, so the `.sh` suffix is purely cosmetic. Any of these work equally well:

```bash
# User-local
mv mkrepo.sh ~/.local/bin/mkrepo

# System-wide (needs root)
sudo install -m 0755 mkrepo.sh /usr/local/bin/mkrepo

# Inside a project — call as ./mkrepo
mv mkrepo.sh ./mkrepo && chmod +x ./mkrepo && ./mkrepo --help
```

On Windows (Git Bash / MSYS2 / WSL) the same steps apply.

### Uninstall

```bash
rm ~/.local/bin/mkrepo
rm -f ~/.config/mkrepo/lang      # optional — removes the saved language
```

---

## 2. Dependencies

`mkrepo` needs very little. Only `git` is strictly required.

### Required

| Tool | Purpose | Package |
|------|---------|---------|
| `bash` ≥ 4.3 | the script itself (associative arrays, `${var//}`) | usually preinstalled |
| `git` | repository initialization and the first commit | `git` |
| `ls` | prints the repository contents in the summary | `coreutils` (always present) |

Install `git`:

```bash
# Debian / Ubuntu
sudo apt-get install -y git

# Fedora / RHEL / CentOS
sudo dnf install -y git

# Arch / Manjaro
sudo pacman -S --needed git

# Alpine
sudo apk add git

# openSUSE
sudo zypper install git

# macOS (Homebrew)
brew install git
```

If `git` is missing, `mkrepo` exits immediately with `git not found; install git and retry.`

> **Note:** `mkrepo` uses `git -C <path>` for every Git operation, so it never changes your shell's working directory.

### Optional (for building the starter file)

`mkrepo` itself does **not** need any compiler or interpreter. But if you pick a starter file you'll want the corresponding toolchain to actually run it:

| Starter | Toolchain | Install |
|---------|-----------|---------|
| **Bash** | `bash` + `tar` | already present |
| **Python** | Python ≥ 3.8 | `sudo apt install python3` |
| **C / C++** | `g++` or `clang++` | `sudo apt install build-essential` |
| **Rust** | `rustc` + `cargo` | `curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \| sh` |

`mkrepo` does **not** verify that these are installed — it just writes the starter file. Compilation errors, if any, will only show up when you build it yourself.

---

## 3. Usage

### 3.1 Interactive walkthrough

```bash
mkrepo
```

You will be guided through a short series of questions:

```
Where should the repository be created? [default: current directory] ~/src
Repository name: my-new-project
Create README.md? [Y/n] y
Short project description (optional): A small demo repository
Create .gitignore? [Y/n] y
══════════════════════════════════════════════════════════════
Choose a .gitignore template:
══════════════════════════════════════════════════════════════
  1) Python
  2) Node.js
  3) Java
  4) Go
  5) Rust
  6) C / C++
  7) Custom (enter lines, empty line to finish)
Select> 1
Create initial project structure (src/, tests/, docs/)? [Y/n] y
══════════════════════════════════════════════════════════════
Create a starter file?
══════════════════════════════════════════════════════════════
  8) No starter file
  9) Bash
  10) Python
  11) C / C++
  12) Rust
Select> 3
```

Then the **plan** is printed:

```
📋 Repository creation plan
Location: /home/me/src/my-new-project
Files and folders to create:
  📁 /home/me/src/my-new-project
  📄 /home/me/src/my-new-project/README.md
  📄 /home/me/src/my-new-project/.gitignore
  📁 /home/me/src/my-new-project/src
  📁 /home/me/src/my-new-project/tests
  📁 /home/me/src/my-new-project/docs
  📄 /home/me/src/my-new-project/src/main.py (starter: python)

Proceed and create the repository? [Y/n] y
```

Then the files are created, Git is initialized, and you are prompted for the initial commit message (default `Initial commit`).

### 3.2 Passing the target directory on the command line

If you already know where the repository should live, pass it as a positional argument:

```bash
mkrepo ~/src
mkrepo ./projects
```

`mkrepo` uses that directory as the **parent**, then appends the repository name you type. The directory is **not** created until after you confirm the plan.

### 3.3 CLI options

```
Usage: mkrepo [options] [directory]

  -l, --lang en|ru    Interface language: for Russian type '--lang ru'
  -n, --dry-run       Show the plan; create nothing
  -f, --force         Skip confirmation prompt
      --debug         Enable 'set -x' for troubleshooting
  -h, --help          Show help and exit 0
```

Anything after `--` is treated as the target directory (useful for paths starting with `-`):

```bash
mkrepo -- -weird-dir
```

> **Important:** the **repository name and all yes/no questions are always asked interactively**. `mkrepo` has no non‑interactive “create this exact repo” mode — it requires a TTY on stdin (`stdin is not a TTY; run interactively` otherwise). `--force` only skips the *confirmation* prompt, not the setup questions.

### 3.4 Dry run

Preview the plan without touching the filesystem:

```bash
mkrepo --dry-run
mkrepo -n ~/src
```

You still answer all setup questions and see the full plan, but nothing is created and the script exits with `DRY RUN — nothing was created.`

### 3.5 Force mode

Skip the confirmation prompt after the plan:

```bash
mkrepo --force
```

The setup questions still appear. `--force` only auto‑answers `Proceed and create the repository? [Y/n]`.

### 3.6 Language control

```bash
mkrepo --lang en            # force English
mkrepo --lang ru            # force Russian
mkrepo -l ru                # short form
mkrepo --lang=ru            # --lang=… form is also accepted
```

The chosen language is written to `~/.config/mkrepo/lang` and reused on subsequent runs. Delete that file to be prompted again.

### 3.7 Name validation

Repository names must match:

```
^[a-zA-Z0-9_.-]+$
```

with the extra rules:

- at least one alphanumeric character (`[a-zA-Z0-9_]`)
- **`.`** and **`..`** are rejected explicitly (path traversal guard)
- names consisting only of dots/dashes are rejected

Invalid names exit with:

```
Invalid repository name: .. (letters, digits, dot, dash, underscore only; must not be '.' or '..').
```

### 3.8 The seven `.gitignore` templates

| # | Language | Ignored patterns |
|---|----------|------------------|
| 1 | Python | `__pycache__/`, `*.pyc`, `*.pyo`, `*.pyd`, `.Python`, `env/`, `venv/`, `.env`, `.DS_Store` |
| 2 | Node.js | `node_modules/`, `npm-debug.log*`, `yarn-debug.log*`, `yarn-error.log*`, `.env`, `.DS_Store` |
| 3 | Java | `*.class`, `*.jar`, `*.war`, `*.ear`, `target/`, `.env`, `.DS_Store` |
| 4 | Go | `*.exe`, `*.test`, `*.out`, `*.prof`, `.env`, `.DS_Store` |
| 5 | Rust | `target/`, `**/*.rs.bk`, `.env`, `.DS_Store` |
| 6 | C / C++ | `build/`, `*.o`, `*.a`, `*.so`, `*.out`, `.env`, `.DS_Store` |
| 7 | Custom | whatever you type, line by line (empty line ends input) |

If a `.gitignore` already exists in the target directory, `mkrepo` **does not overwrite it** — it reports `skip (exists): …`.

### 3.9 Starter files

Only offered when you opt into creating the project structure (`src/`, `tests/`, `docs/`):

| Choice | File created | Contents |
|--------|--------------|----------|
| 1 | *(none)* | nothing |
| 2 | `src/main.sh` (executable) | `#!/usr/bin/env bash` + `set -Eeuo pipefail` + `echo "Hello from <repo>"` |
| 3 | `src/main.py` (executable) | `#!/usr/bin/env python3` + `def main()` + `if __name__ == "__main__"` |
| 4 | `src/main.cpp` | `#include <iostream>` + `int main()` with `std::cout` |
| 5 | `src/main.rs` | `fn main() { println!(...) }` |

If the target file already exists, `mkrepo` reports `skip (exists): …` and does not touch it.

### 3.10 What happens if the target directory exists

If `$TARGET_DIR/$REPO_NAME` already exists, you are asked:

```
Directory already exists: /home/me/src/my-new-project
Use it anyway? Existing files may be overwritten. [y/N]
```

Answering `n` (or pressing Enter) aborts without creating anything. Answering `y` proceeds — but **existing files are still not overwritten**: each file is created only if it does not already exist, and skipped ones are printed as `skip (exists)`.

### 3.11 What happens if the target is already a Git repository

If `$FULL_PATH/.git` exists, `mkrepo` skips `git init`, `git add`, and `git commit` entirely and prints:

```
Git repository already exists; skipping init.
```

This prevents accidentally committing your pre‑existing uncommitted changes.

### 3.12 Selective staging

When `mkrepo` initializes a *fresh* repository it only stages the paths it knows about:

- `README.md` (if it exists at commit time)
- `.gitignore` (if it exists at commit time)
- `src/` (if it exists)
- `tests/` (if it exists)
- `docs/` (if it exists)

Other pre‑existing files in the directory are **left unstaged** so you can decide what belongs in the initial commit.

### 3.13 Git identity requirement

The initial commit uses `git commit`, which needs `user.name` and `user.email` to be configured:

```bash
git config --global user.name  "Your Name"
git config --global user.email "you@example.com"
```

If the commit fails, `mkrepo` prints `git commit failed (check user.name / user.email in git config).` and continues (the files are still created).

### 3.14 The final summary

After a successful run, `mkrepo` prints the repository path, a directory listing (`ls -la`), and next steps:

```
Repository summary
Location: /home/me/src/my-new-project
Contents:
total 8
drwxr-xr-x  4 me me  128 Dec 30 12:00 .
drwxr-xr-x  3 me me   96 Dec 30 11:59 ..
drwxr-xr-x  8 me me  256 Dec 30 12:00 .git
-rw-r--r--  1 me me   14 Dec 30 12:00 .gitignore
-rw-r--r--  1 me me   55 Dec 30 12:00 README.md
drwxr-xr-x  2 me me   64 Dec 30 12:00 docs
drwxr-xr-x  2 me me   64 Dec 30 12:00 src
drwxr-xr-x  2 me me   64 Dec 30 12:00 tests

Next steps:
  cd /home/me/src/my-new-project
  git add .
  git commit -m 'Your message'
  git push
```

### 3.15 Example: a minimal repository (README only)

```bash
$ mkrepo
Where should the repository be created? [default: current directory]
Repository name: notes
Create README.md? [Y/n] y
Short project description (optional):
Create .gitignore? [Y/n] n
Create initial project structure (src/, tests/, docs/)? [Y/n] n

📋 Repository creation plan
Location: /home/me/notes
Files and folders to create:
  📁 /home/me/notes
  📄 /home/me/notes/README.md

Proceed and create the repository? [Y/n] y
📦 Creating repository...
✓ created /home/me/notes
✓ created /home/me/notes/README.md
Initializing Git repository...
Creating initial commit...
Initial commit message [default: Initial commit]:
✓ Initial commit created: Initial commit
```

### 3.16 Example: a Python repository with a starter file (dry run first)

```bash
$ mkrepo --dry-run ~/src
Where should the repository be created? [default: current directory] ~/src
Repository name: py-demo
Create README.md? [Y/n] y
Short project description (optional): A Python demo
Create .gitignore? [Y/n] y
Select> 1
Create initial project structure (src/, tests/, docs/)? [Y/n] y
Select> 3

📋 Repository creation plan
Location: /home/me/src/py-demo
Files and folders to create:
  📁 /home/me/src/py-demo
  📄 /home/me/src/py-demo/README.md
  📄 /home/me/src/py-demo/.gitignore
  📁 /home/me/src/py-demo/src
  📁 /home/me/src/py-demo/tests
  📁 /home/me/src/py-demo/docs
  📄 /home/me/src/py-demo/src/main.py (starter: python)

DRY RUN — nothing was created.
```

Re‑run without `--dry-run` to actually create it.

### 3.17 Cross‑platform notes

| Platform | Notes |
|----------|-------|
| **Linux** | Fully supported. `git` available from every distro. |
| **macOS** | Fully supported. `git` ships with Xcode Command Line Tools. |
| **WSL** | Same as Linux. |
| **Git Bash / MSYS2** | Works. `git` is installed with Git for Windows. The Bash starter uses a `#!/usr/bin/env bash` shebang which Git Bash understands. |

### 3.18 Troubleshooting

| Symptom | Fix |
|---------|-----|
| `git not found; install git and retry.` | Install `git` (see §2). |
| `stdin is not a TTY; run interactively` | You piped into `mkrepo` or ran it without a terminal. All setup prompts require interactive input. |
| `Invalid repository name: …` | The name contained characters other than letters/digits/`.`/`-`/`_`, or was `.` / `..` / only dots and dashes. See §3.7. |
| `git commit failed (check user.name / user.email in git config).` | Run `git config --global user.name "…"` and `git config --global user.email "…"` (see §3.13). |
| `Directory already exists: …` then aborted | You answered `n` to *Use it anyway?*. Re‑run and answer `y`, or choose a different name. |
| Files reported as `skip (exists)` | `mkrepo` never overwrites existing files. Delete or move the file first if you want it regenerated. |
| `Git repository already exists; skipping init.` | The target directory already had a `.git`. `mkrepo` left it alone. Remove `.git` first if you want a fresh history. |
| `Nothing to commit (no changes staged).` | Nothing matched the selective staging list. Either the files already existed (so nothing was newly created), or only unrelated files are present. Stage them manually with `git add`. |
| `WARN: missing RU translations for: …` on stderr | A message key exists in one language table but not the other. Harmless; the key falls back to its literal name. Please open an issue. |

### 3.19 Using `mkrepo` from other scripts

Because the setup prompts are interactive, `mkrepo` is not well suited for unattended automation. For scripting, either:

- drive it with `expect` / `tmux send-keys`, or
- use `--dry-run` to preview, or
- copy the template files directly for bulk repo creation.

`--force` is safe to use in CI when you *do* have a TTY (e.g. a pseudo‑terminal), and `--dry-run` is safe to use anywhere.

### 3.20 Relationship to `mkprj`

This repository pairs with [`mkprj`](https://github.com/al-sapsan/mkprj) — a project scaffolder for Bash, C, C++, Python, and Rust that creates a **language‑specific** project layout plus a `Makefile` / `CMakeLists.txt` / `Cargo.toml` / `pyproject.toml`.

| | `mkrepo` | `mkprj` |
|--|----------|---------|
| Focus | Git‑centric scaffolding | Language project scaffolding |
| Files | README, `.gitignore`, optional `src/` / `tests/` / `docs/` + starter | Full language layout + build files |
| `.gitignore` templates | 7 languages + custom | fixed list |
| Build files | none | `Makefile` / `CMakeLists.txt` / `Cargo.toml` / `pyproject.toml` |
| Best for | Quick repositories, docs repos, polyglot repos | Real language projects that need to compile |

Use `mkrepo` when you just need a repo; use `mkprj` when you need a buildable project.

---

## Version & author

- **Version:** 2.2 (updated 2026-12-30)
- **Author:** Oleg Sokolov (Al\`Sapsan) — [github.com/al-sapsan](https://github.com/al-sapsan)

## License

MIT License — see the header of `mkrepo.sh` for the full notice.

```
SPDX-License-Identifier: MIT
Copyright (c) 2026 Oleg Sokolov (Al`Sapsan)
```
---
---

## Русская версия

Вот полная русская версия README — структура, кодовые блоки, план создания и примеры вывода сохранены как есть, переведены только описательные тексты.

---

# mkrepo

Интерактивный генератор Git-репозиториев — создаёт новый локальный репозиторий с README, шаблоном `.gitignore`, опциональной структурой проекта и стартовым файлом за один управляемый диалог.

`mkrepo` спрашивает, где разместить репозиторий, как его назвать и какие необязательные дополнения нужны, а затем показывает **план со всеми файлами и папками**, прежде чем трогать файловую систему. После подтверждения он записывает файлы, инициализирует Git и делает начальный коммит. Интерфейс двуязычный (**English / Русский**), выбор языка сохраняется между запусками.

---

## 0. Для чего нужен этот скрипт

`mkrepo` — лёгкое дополнение к `git init`: он автоматизирует несколько вещей, которые нужны каждому новому репозиторию, чтобы не набирать их вручную каждый раз.

### Что он может создать

|Компонент|Управляется|Примечания|
|---|---|---|
|`README.md`|вопрос да/нет|опциональное краткое описание, вставляется под `## Description`|
|`.gitignore`|вопрос да/нет|7 встроенных шаблонов (Python, Node.js, Java, Go, Rust, C/C++, **Custom**)|
|`src/`, `tests/`, `docs/`|вопрос да/нет|создаются только при согласии|
|Стартовый файл с исходным кодом|меню (только если структура включена)|нет, Bash, Python, C/C++ или Rust|
|Git-репозиторий|автоматически|`git init` + начальный коммит|

### Что делает каждый запуск

1. **Спрашивает, где** разместить репозиторий (по умолчанию — текущий каталог) и **как его назвать**.
2. **Проверяет имя** — только буквы, цифры, `.`, `-`, `_`; должен быть хотя бы один алфавитно-цифровой символ; `.`и `..` отклоняются.
3. **Задаёт серию вопросов да/нет** про README, `.gitignore` и структуру проекта.
4. **Показывает план** со списком всех каталогов и файлов, которые будут созданы.
5. **Запрашивает подтверждение** (пропускается с `--force`).
6. **Отказывается перезаписывать существующие файлы** — всё, что уже есть, помечается как `skip (exists)`, а не затирается.
7. **Создаёт каркас**.
8. **Инициализирует Git** — если целевой каталог уже является Git-репозиторием, Git-шаги пропускаются, чтобы не трогать существующую историю и незакоммиченные изменения.
9. **Стейджит только те пути, которые мог записать сам `mkrepo`** (`README.md`, `.gitignore`, `src/`, `tests/`, `docs/`) — а не случайные посторонние файлы, уже лежавшие в каталоге.
10. **Делает начальный коммит** с заданным вами сообщением (по умолчанию: `Initial commit`).
11. **Выводит содержимое репозитория и следующие шаги** (`cd`, `git add`, `git commit`, `git push`).

Скрипт намеренно консервативен: **без `cd`**, **без тихих перезаписей**, **без `rm`**, **без `git init` внутри существующего репозитория** и **без коммичивания файлов, которые он не создавал**.

---

## 1. Установка

### Обычная установка

```bash
# 1. Клонируйте (или скопируйте скрипт рядом со своим проектом)
git clone https://github.com/al-sapsan/mkrepo.git
cd mkrepo

# 2. Сделайте исполняемым
chmod +x mkrepo.sh

# 3. Добавьте на PATH, чтобы запускать по имени
#    (на уровне пользователя, без root)
mkdir -p ~/.local/bin
mv mkrepo.sh ~/.local/bin/mkrepo

# 4. Убедитесь, что ~/.local/bin есть на PATH (если ещё нет)
export PATH="$HOME/.local/bin:$PATH"
# → добавьте строку выше в ~/.bashrc или ~/.zshrc для постоянства
```

После этого инструмент вызывается так:

```bash
mkrepo
```

### Переименование скрипта для запуска по имени

Скрипт имеет шебанг `#!/usr/bin/env bash` и не зависит от собственного имени файла, поэтому суффикс `.sh` — чисто косметика. Все эти варианты равнозначны:

```bash
# На уровне пользователя
mv mkrepo.sh ~/.local/bin/mkrepo

# На уровне системы (нужен root)
sudo install -m 0755 mkrepo.sh /usr/local/bin/mkrepo

# Внутри проекта — запуск как ./mkrepo
mv mkrepo.sh ./mkrepo && chmod +x ./mkrepo && ./mkrepo --help
```

На Windows (Git Bash / MSYS2 / WSL) шаги те же.

### Удаление

```bash
rm ~/.local/bin/mkrepo
rm -f ~/.config/mkrepo/lang      # опционально — удаляет сохранённый язык
```

---

## 2. Зависимости

`mkrepo` требует совсем немного. Строго обязателен только `git`.

### Обязательные

|Инструмент|Назначение|Пакет|
|---|---|---|
|`bash` ≥ 4.3|сам скрипт (ассоциативные массивы, `${var//}`)|обычно предустановлен|
|`git`|инициализация репозитория и первый коммит|`git`|
|`ls`|выводит содержимое репозитория в сводке|`coreutils` (есть всегда)|

Установите `git`:

```bash
# Debian / Ubuntu
sudo apt-get install -y git

# Fedora / RHEL / CentOS
sudo dnf install -y git

# Arch / Manjaro
sudo pacman -S --needed git

# Alpine
sudo apk add git

# openSUSE
sudo zypper install git

# macOS (Homebrew)
brew install git
```

Если `git` отсутствует, `mkrepo` сразу завершается с ошибкой `git not found; install git and retry.`

> **Примечание:** `mkrepo` использует `git -C <path>` для всех Git-операций, поэтому никогда не меняет рабочий каталог вашего шелла.

### Опциональные (для запуска стартового файла)

Самому `mkrepo` **не** нужны компиляторы и интерпретаторы. Но если выбрали стартовый файл, для его запуска понадобится соответствующий тулчейн:

|Стартовый файл|Тулчейн|Установка|
|---|---|---|
|**Bash**|`bash` + `tar`|уже есть|
|**Python**|Python ≥ 3.8|`sudo apt install python3`|
|**C / C++**|`g++` или `clang++`|`sudo apt install build-essential`|
|**Rust**|`rustc` + `cargo`|`curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \| sh`|

`mkrepo` **не** проверяет их наличие — он просто записывает стартовый файл. Ошибки компиляции, если появятся, всплывут только когда вы соберёте его сами.

---

## 3. Использование

### 3.1 Интерактивный сценарий

```bash
mkrepo
```

Вас проведут через короткую серию вопросов:

```
Where should the repository be created? [default: current directory] ~/src
Repository name: my-new-project
Create README.md? [Y/n] y
Short project description (optional): A small demo repository
Create .gitignore? [Y/n] y
══════════════════════════════════════════════════════════════
Choose a .gitignore template:
══════════════════════════════════════════════════════════════
  1) Python
  2) Node.js
  3) Java
  4) Go
  5) Rust
  6) C / C++
  7) Custom (enter lines, empty line to finish)
Select> 1
Create initial project structure (src/, tests/, docs/)? [Y/n] y
══════════════════════════════════════════════════════════════
Create a starter file?
══════════════════════════════════════════════════════════════
  8) No starter file
  9) Bash
  10) Python
  11) C / C++
  12) Rust
Select> 3
```

Затем выводится **план**:

```
📋 Repository creation plan
Location: /home/me/src/my-new-project
Files and folders to create:
  📁 /home/me/src/my-new-project
  📄 /home/me/src/my-new-project/README.md
  📄 /home/me/src/my-new-project/.gitignore
  📁 /home/me/src/my-new-project/src
  📁 /home/me/src/my-new-project/tests
  📁 /home/me/src/my-new-project/docs
  📄 /home/me/src/my-new-project/src/main.py (starter: python)

Proceed and create the repository? [Y/n] y
```

Затем создаются файлы, инициализируется Git и запрашивается сообщение начального коммита (по умолчанию `Initial commit`).

### 3.2 Передача целевого каталога в командной строке

Если вы уже знаете, где разместить репозиторий, передайте каталог позиционным аргументом:

```bash
mkrepo ~/src
mkrepo ./projects
```

`mkrepo` использует этот каталог как **родительский**, а затем добавляет введённое имя репозитория. Сам каталог создаётся только после подтверждения плана.

### 3.3 Опции командной строки

```
Usage: mkrepo [options] [directory]

  -l, --lang en|ru    Язык интерфейса: для русского введите '--lang ru'
  -n, --dry-run       Показать план; ничего не создавать
  -f, --force         Пропустить запрос подтверждения
      --debug         Включить 'set -x' для диагностики
  -h, --help          Показать справку и выйти со статусом 0
```

Всё после `--` трактуется как целевой каталог (удобно для путей, начинающихся с `-`):

```bash
mkrepo -- -weird-dir
```

> **Важно:** **имя репозитория и все вопросы да/нет всегда запрашиваются интерактивно**. У `mkrepo` нет неинтерактивного режима «создай вот такой репозиторий» — ему нужен TTY на stdin (иначе: `stdin is not a TTY; run interactively`). `--force` пропускает только запрос _подтверждения_, но не вопросы настройки.

### 3.4 Сухой запуск (dry run)

Посмотреть план без изменений на файловой системе:

```bash
mkrepo --dry-run
mkrepo -n ~/src
```

Вы по-прежнему отвечаете на все вопросы настройки и видите полный план, но ничего не создаётся, а скрипт завершается сообщением `DRY RUN — nothing was created.`

### 3.5 Режим force

Пропуск запроса подтверждения после показа плана:

```bash
mkrepo --force
```

Вопросы настройки всё равно появляются. `--force` лишь автоматически отвечает `Proceed and create the repository? [Y/n]`.

### 3.6 Управление языком

```bash
mkrepo --lang en            # принудительно английский
mkrepo --lang ru            # принудительно русский
mkrepo -l ru                # короткая форма
mkrepo --lang=ru            # форма --lang=… тоже поддерживается
```

Выбранный язык записывается в `~/.config/mkrepo/lang` и используется при последующих запусках. Удалите этот файл, чтобы снова был предложен выбор.

### 3.7 Проверка имени

Имена репозиториев должны соответствовать шаблону:

```
^[a-zA-Z0-9_.-]+$
```

с дополнительными правилами:

- минимум один алфавитно-цифровой символ (`[a-zA-Z0-9_]`);
- имена **`.`** и **`..`** отклоняются явно (защита от обхода путей);
- имена, состоящие только из точек и дефисов, отклоняются.

Недопустимые имена завершают работу с сообщением:

```
Invalid repository name: .. (letters, digits, dot, dash, underscore only; must not be '.' or '..').
```

### 3.8 Семь шаблонов `.gitignore`

|#|Язык|Игнорируемые шаблоны|
|---|---|---|
|1|Python|`__pycache__/`, `*.pyc`, `*.pyo`, `*.pyd`, `.Python`, `env/`, `venv/`, `.env`, `.DS_Store`|
|2|Node.js|`node_modules/`, `npm-debug.log*`, `yarn-debug.log*`, `yarn-error.log*`, `.env`, `.DS_Store`|
|3|Java|`*.class`, `*.jar`, `*.war`, `*.ear`, `target/`, `.env`, `.DS_Store`|
|4|Go|`*.exe`, `*.test`, `*.out`, `*.prof`, `.env`, `.DS_Store`|
|5|Rust|`target/`, `**/*.rs.bk`, `.env`, `.DS_Store`|
|6|C / C++|`build/`, `*.o`, `*.a`, `*.so`, `*.out`, `.env`, `.DS_Store`|
|7|Custom|всё, что вы введёте построчно (пустая строка завершает ввод)|

Если в целевом каталоге уже есть `.gitignore`, `mkrepo` **не перезаписывает его** — выводит `skip (exists): …`.

### 3.9 Стартовые файлы

Предлагаются только если вы согласились создать структуру проекта (`src/`, `tests/`, `docs/`):

|Выбор|Создаваемый файл|Содержимое|
|---|---|---|
|1|_(нет)_|ничего|
|2|`src/main.sh` (исполняемый)|`#!/usr/bin/env bash` + `set -Eeuo pipefail` + `echo "Hello from <repo>"`|
|3|`src/main.py` (исполняемый)|`#!/usr/bin/env python3` + `def main()` + `if __name__ == "__main__"`|
|4|`src/main.cpp`|`#include <iostream>` + `int main()` с `std::cout`|
|5|`src/main.rs`|`fn main() { println!(...) }`|

Если целевой файл уже существует, `mkrepo` выводит `skip (exists): …` и не трогает его.

### 3.10 Если целевой каталог уже существует

Если `$TARGET_DIR/$REPO_NAME` уже существует, будет задан вопрос:

```
Directory already exists: /home/me/src/my-new-project
Use it anyway? Existing files may be overwritten. [y/N]
```

Ответ `n` (или просто Enter) прерывает работу без создания чего-либо. Ответ `y` продолжит выполнение — но **существующие файлы всё равно не перезаписываются**: каждый файл создаётся только при его отсутствии, а пропущенные выводятся как `skip (exists)`.

### 3.11 Если цель — уже Git-репозиторий

Если существует `$FULL_PATH/.git`, `mkrepo` полностью пропускает `git init`, `git add` и `git commit` и выводит:

```
Git repository already exists; skipping init.
```

Это защищает от случайного закоммичивания ваших прежних незакоммиченных изменений.

### 3.12 Выборочный стейджинг

При инициализации _свежего_ репозитория `mkrepo` стейджит только пути, о которых знает:

- `README.md` (если существует на момент коммита)
- `.gitignore` (если существует на момент коммита)
- `src/` (если существует)
- `tests/` (если существует)
- `docs/` (если существует)

Другие ранее существовавшие файлы в каталоге **остаются нестейдженными** — вы сами решаете, что попадёт в начальный коммит.

### 3.13 Требование к Git-идентичности

Начальный коммит использует `git commit`, которому нужны настроенные `user.name` и `user.email`:

```bash
git config --global user.name  "Your Name"
git config --global user.email "you@example.com"
```

Если коммит не удаётся, `mkrepo` выводит `git commit failed (check user.name / user.email in git config).`и продолжает работу (файлы всё равно создаются).

### 3.14 Итоговая сводка

После успешного запуска `mkrepo` выводит путь к репозиторию, список каталога (`ls -la`) и следующие шаги:

```
Repository summary
Location: /home/me/src/my-new-project
Contents:
total 8
drwxr-xr-x  4 me me  128 Dec 30 12:00 .
drwxr-xr-x  3 me me   96 Dec 30 11:59 ..
drwxr-xr-x  8 me me  256 Dec 30 12:00 .git
-rw-r--r--  1 me me   14 Dec 30 12:00 .gitignore
-rw-r--r--  1 me me   55 Dec 30 12:00 README.md
drwxr-xr-x  2 me me   64 Dec 30 12:00 docs
drwxr-xr-x  2 me me   64 Dec 30 12:00 src
drwxr-xr-x  2 me me   64 Dec 30 12:00 tests

Next steps:
  cd /home/me/src/my-new-project
  git add .
  git commit -m 'Your message'
  git push
```

### 3.15 Пример: минимальный репозиторий (только README)

```bash
$ mkrepo
Where should the repository be created? [default: current directory]
Repository name: notes
Create README.md? [Y/n] y
Short project description (optional):
Create .gitignore? [Y/n] n
Create initial project structure (src/, tests/, docs/)? [Y/n] n

📋 Repository creation plan
Location: /home/me/notes
Files and folders to create:
  📁 /home/me/notes
  📄 /home/me/notes/README.md

Proceed and create the repository? [Y/n] y
📦 Creating repository...
✓ created /home/me/notes
✓ created /home/me/notes/README.md
Initializing Git repository...
Creating initial commit...
Initial commit message [default: Initial commit]:
✓ Initial commit created: Initial commit
```

### 3.16 Пример: Python-репозиторий со стартовым файлом (сначала dry run)

```bash
$ mkrepo --dry-run ~/src
Where should the repository be created? [default: current directory] ~/src
Repository name: py-demo
Create README.md? [Y/n] y
Short project description (optional): A Python demo
Create .gitignore? [Y/n] y
Select> 1
Create initial project structure (src/, tests/, docs/)? [Y/n] y
Select> 3

📋 Repository creation plan
Location: /home/me/src/py-demo
Files and folders to create:
  📁 /home/me/src/py-demo
  📄 /home/me/src/py-demo/README.md
  📄 /home/me/src/py-demo/.gitignore
  📁 /home/me/src/py-demo/src
  📁 /home/me/src/py-demo/tests
  📁 /home/me/src/py-demo/docs
  📄 /home/me/src/py-demo/src/main.py (starter: python)

DRY RUN — nothing was created.
```

Перезапустите без `--dry-run`, чтобы создать всё по-настоящему.

### 3.17 Кроссплатформенные примечания

|Платформа|Примечания|
|---|---|
|**Linux**|Полностью поддерживается. `git` доступен в любом дистрибутиве.|
|**macOS**|Полностью поддерживается. `git` входит в Xcode Command Line Tools.|
|**WSL**|То же, что Linux.|
|**Git Bash / MSYS2**|Работает. `git` ставится вместе с Git for Windows. Bash-стартовый файл использует шебанг `#!/usr/bin/env bash`, который Git Bash понимает.|

### 3.18 Устранение неполадок

|Симптом|Решение|
|---|---|
|`git not found; install git and retry.`|Установите `git` (см. §2).|
|`stdin is not a TTY; run interactively`|Вы передали что-то в `mkrepo` через пайп или запустили без терминала. Все вопросы настройки требуют интерактивного ввода.|
|`Invalid repository name: …`|В имени есть символы, кроме букв/цифр/`.`/`-`/`_`, либо это `.` / `..` / только точки и дефисы. См. §3.7.|
|`git commit failed (check user.name / user.email in git config).`|Выполните `git config --global user.name "…"` и `git config --global user.email "…"` (см. §3.13).|
|`Directory already exists: …`, затем прерывание|Вы ответили `n` на вопрос _Use it anyway?_. Перезапустите и ответьте `y` либо выберите другое имя.|
|Файлы помечены как `skip (exists)`|`mkrepo` никогда не перезаписывает существующие файлы. Удалите или переместите файл, если хотите его перегенерировать.|
|`Git repository already exists; skipping init.`|В целевом каталоге уже был `.git`. `mkrepo` его не тронул. Удалите `.git`, если нужна новая история.|
|`Nothing to commit (no changes staged).`|Под выборочный список стейджинга ничего не попало. Либо файлы уже существовали (нового не создалось), либо в каталоге только посторонние файлы. Стейджьте их вручную через `git add`.|
|`WARN: missing RU translations for: …` в stderr|Ключ сообщения есть в одной языковой таблице, но отсутствует в другой. Безвредно; ключ отобразится своим буквальным именем. Пожалуйста, создайте issue.|

### 3.19 Использование `mkrepo` из других скриптов

Поскольку вопросы настройки интерактивны, `mkrepo` плохо подходит для полностью автоматизированных сценариев. Для скриптов либо:

- управляйте им через `expect` / `tmux send-keys`, либо
- используйте `--dry-run` для предпросмотра, либо
- копируйте файлы шаблонов напрямую при массовом создании репозиториев.

`--force` безопасен в CI, если TTY у вас _есть_ (например, псевдотерминал), а `--dry-run` безопасен где угодно.

### 3.20 Связь с `mkprj`

Этот репозиторий составляет пару с [![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mkprj`](https://github.com/al-sapsan/mkprj) — генератором каркасов проектов для Bash, C, C++, Python и Rust, который создаёт **языкоспецифичную** структуру проекта плюс `Makefile` / `CMakeLists.txt` / `Cargo.toml` / `pyproject.toml`.

||`mkrepo`|`mkprj`|
|---|---|---|
|Фокус|каркасы вокруг Git|каркасы языковых проектов|
|Файлы|README, `.gitignore`, опциональные `src/` / `tests/` / `docs/` + стартовый файл|полная языковая структура + файлы сборки|
|Шаблоны `.gitignore`|7 языков + свой вариант|фиксированный список|
|Файлы сборки|нет|`Makefile` / `CMakeLists.txt` / `Cargo.toml` / `pyproject.toml`|
|Лучше всего для|быстрых репозиториев, репозиториев документации, полиглот-репозиториев|реальных языковых проектов, которые нужно собирать|

Если нужен просто репозиторий — берите `mkrepo`; если нужен собираемый проект — `mkprj`.

---

## Версия и автор

- **Версия:** 2.2 (обновлено 30.12.2026)
- **Автор:** Oleg Sokolov (Al`Sapsan) — [![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)github.com/al-sapsan](https://github.com/al-sapsan)

## Лицензия

Лицензия MIT — полный текст в шапке файла `mkrepo.sh`.

```
SPDX-License-Identifier: MIT
Copyright (c) 2026 Oleg Sokolov (Al`Sapsan)
```

---

Как и в предыдущих двух README:

1. **Весь вывод программы** (`Repository creation plan`, `Where should the repository be created?`, `DRY RUN — nothing was created.` и т. д.) оставил в оригинале — это дословные строки скрипта, а не текст README. Кстати, в примере §3.16 в английской версии вывод `Select> 1` идёт сразу после вопроса о `.gitignore` — похоже, пропущена строка вопроса `Create initial project structure?` перед меню шаблонов. Стоит сверить с реальным поведением скрипта.
2. **В §3.20 таблица сравнения** — заголовки строк переведены, а имена инструментов и форматы файлов оставлены как есть.

Четвёртый проект в серии, кстати. Если дальше будет ещё README в том же стиле — присылайте, правила уже отработаны. И предложение про сборку всех переводов в `README.ru.md` с перекрёстными ссылками по-прежнему в силе.
