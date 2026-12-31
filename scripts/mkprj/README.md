

[Русская версия](#русская-версия)

# mkprj

Interactive project scaffolder for **Bash**, **C**, **C++**, **Python**, and **Rust** — with a dry‑run plan, safe file creation, and automatic Git initialization.

`mkprj` asks which kind of project you want, where to put it, and what to call it. It then shows you a **plan of every file and folder** it is about to create, asks for confirmation, scaffolds the project, initializes a Git repository, and makes the initial commit. The interface is bilingual (**English / Русский**) and the language choice is persisted between runs.

---

## 0. What this script is for

`mkprj` creates a ready‑to‑build project skeleton so you don't have to hand‑write boilerplate every time you start something new. It is **not** a package manager and **not** a build system — it just lays down a sensible layout plus a working starter file set for each language.

### Project types

| Menu option | Language | What you get |
|-------------|----------|--------------|
| 1 | **Bash** | `src/bin/main.sh`, `src/lib/common.sh`, `src/utils/helpers.sh`, `tests/test_basic.sh`, `build.sh` |
| 2 | **C** | `include/project.h`, `include/utils.h`, `src/core/{main,project}.c`, `src/utils/utils.c`, `tests/test_basic.c`, `Makefile`, `CMakeLists.txt` |
| 3 | **C++** | `include/project.hpp`, `src/core/{main,project}.cpp`, `tests/test_basic.cpp`, `Makefile`, `CMakeLists.txt` |
| 4 | **Python** | `setup.py`, `setup.cfg`, `pyproject.toml`, `src/<pkg>/__init__.py`, `src/<pkg>/core/main.py`, `tests/test_basic.py` |
| 5 | **Rust** | `Cargo.toml`, `src/main.rs`, `src/lib.rs`, `tests/basic.rs` |
| 6 | **Generic** | `README.md`, `src/`, `docs/` |

### What every run does

1. **Asks for the project type** (menu 1–6).
2. **Asks where** the project should live (defaults to the current directory) and **what to call it**.
3. **Validates the name** — lowercase letters, digits, and single dashes only; must be at least 2 characters and must not start or end with a dash. `My Project` is normalized to `my-project`.
4. **Shows a plan** listing every directory and file that will be created.
5. **Refuses to overwrite existing files** — anything already present is reported as `skip (exists)` instead of being clobbered.
6. **Asks for confirmation** (skipped with `--force`).
7. **Creates the skeleton**.
8. **Initializes Git** — unless the target directory is already a Git repository, in which case the Git steps are skipped so your existing history and uncommitted changes are untouched.
9. **Creates `.gitignore`** (unless one already exists).
10. **Makes the initial commit** with a message you provide (default: `Initial commit`).
11. **Prints next steps** (how to `cd` into the project and build it).

It is deliberately conservative: **no `cd`**, **no silent overwrites**, **no `rm`**, and **no `git init` inside an existing repository**.

---

## 1. Installation

### Typical installation

```bash
# 1. Clone (or copy the script next to your project)
git clone https://github.com/al-sapsan/mkprj.git
cd mkprj

# 2. Make it executable
chmod +x mkprj.sh

# 3. Put it on your PATH so you can call it by name
#    (user-level, no root required)
mkdir -p ~/.local/bin
mv mkprj.sh ~/.local/bin/mkprj

# 4. Ensure ~/.local/bin is on PATH (if it isn't already)
export PATH="$HOME/.local/bin:$PATH"
# → add the line above to ~/.bashrc or ~/.zshrc for persistence
```

After that the tool is invoked as:

```bash
mkprj
```

### Renaming the script to run it by name

The script has a `#!/usr/bin/env bash` shebang and does not depend on its own filename, so the `.sh` suffix is purely cosmetic. Any of these work equally well:

```bash
# User-local
mv mkprj.sh ~/.local/bin/mkprj

# System-wide (needs root)
sudo install -m 0755 mkprj.sh /usr/local/bin/mkprj

# Inside a project — call as ./mkprj
mv mkprj.sh ./mkprj && chmod +x ./mkprj && ./mkprj --help
```

On Windows (Git Bash / MSYS2 / WSL) the same steps apply.

### Uninstall

```bash
rm ~/.local/bin/mkprj
rm -f ~/.config/mkprj/lang      # optional — removes the saved language
```

---

## 2. Dependencies

`mkprj` needs very little. Only `git` is strictly required.

### Required

| Tool | Purpose | Package |
|------|---------|---------|
| `bash` ≥ 4.3 | the script itself (associative arrays, `${var//}`) | usually preinstalled |
| `git` | repository initialization and the first commit | `git` |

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

If `git` is missing, `mkprj` exits immediately with `git not found; install git and retry.`

> **Note:** `mkprj` uses `git -C <path>` for every Git operation, so it never changes your shell's working directory.

### Optional (for building the scaffolded projects)

`mkprj` itself does **not** need any compiler or interpreter. But to actually *build* what it generates, you'll want the appropriate toolchain:

| Project type | Toolchain | Install |
|--------------|-----------|---------|
| **Bash** | — (just `bash` + `tar`) | already present |
| **C** | `gcc` or `clang`, `make`, optionally `cmake` | `sudo apt install build-essential cmake` |
| **C++** | `g++` or `clang++`, `make`, optionally `cmake` | `sudo apt install build-essential cmake` |
| **Python** | Python ≥ 3.8, `pip`, optionally `pytest` | `sudo apt install python3 python3-pip` |
| **Rust** | `rustc` + `cargo` | `curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \| sh` |

`mkprj` does **not** verify that these are installed — it just writes files. Build errors will only show up when you run the generated build command.

---

## 3. Usage

### 3.1 Interactive walkthrough

```bash
mkprj
```

You will be guided through:

```
══════════════════════════════════════════════════════════════
🎯 Select project type
══════════════════════════════════════════════════════════════
  1) Bash Script Project
  2) C Project
  3) C++ Project
  4) Python Project
  5) Rust Project
  6) Custom / Generic
Select> 2
Where should the project be created? [default: current directory] ~/src
Project name (lowercase, dashes): my-c-tool
```

Then the **plan** is printed:

```
📋 Project creation plan
Location: /home/me/src/my-c-tool
Language: c
Files and folders to create:
  📁 /home/me/src/my-c-tool
  📁 /home/me/src/my-c-tool/src/core
  📁 /home/me/src/my-c-tool/src/utils
  📁 /home/me/src/my-c-tool/include
  📁 /home/me/src/my-c-tool/tests
  📄 /home/me/src/my-c-tool/include/project.h
  📄 /home/me/src/my-c-tool/include/utils.h
  📄 /home/me/src/my-c-tool/src/core/main.c
  📄 /home/me/src/my-c-tool/src/core/project.c
  📄 /home/me/src/my-c-tool/src/utils/utils.c
  📄 /home/me/src/my-c-tool/tests/test_basic.c
  📄 /home/me/src/my-c-tool/Makefile
  📄 /home/me/src/my-c-tool/CMakeLists.txt

Proceed and create the project? [Y/n] y
```

Then files are created, Git is initialized, and you are prompted for the initial commit message (default `Initial commit`).

### 3.2 Passing the target directory on the command line

If you already know where the project should live, pass it as a positional argument:

```bash
mkprj ~/src
mkprj ./projects
```

`mkprj` uses that directory as the **parent**, then appends the project name you type. The directory is **not** created until after you confirm the plan.

### 3.3 CLI options

```
Usage: mkprj [options] [directory]

  -l, --lang en|ru    Interface language: for Russian type '--lang ru'
  -n, --dry-run       Show the plan; create nothing
  -f, --force         Skip confirmation prompt
      --debug         Enable 'set -x' for troubleshooting
  -h, --help          Show help and exit 0
```

Anything after `--` is treated as the target directory (useful for paths starting with `-`):

```bash
mkprj -- -weird-dir
```

> **Important:** the **project type and name are always asked interactively**. `mkprj` has no non‑interactive “create this exact project” mode — it requires a TTY on stdin (`stdin is not a TTY; pass --lang and arguments explicitly` otherwise). `--force` only skips the *confirmation* prompt, not the type/name prompts.

### 3.4 Dry run

Preview the plan without touching the filesystem:

```bash
mkprj --dry-run
mkprj -n ~/src
```

You still answer the type and name prompts and see the full plan, but nothing is created and the script exits with `DRY RUN — nothing was created.`

### 3.5 Force mode (CI / scripting)

Skip the confirmation prompt after the plan:

```bash
mkprj --force
```

The type menu, directory, and name prompts still appear. `--force` only auto‑answers `Proceed and create the project? [Y/n]`.

### 3.6 Language control

```bash
mkprj --lang en            # force English
mkprj --lang ru            # force Russian
mkprj -l ru                # short form
mkprj --lang=ru            # --lang=… form is also accepted
```

The chosen language is written to `~/.config/mkprj/lang` and reused on subsequent runs. Delete that file to be prompted again.

### 3.7 Name validation

Project names must match:

```
^[a-z0-9]+(-[a-z0-9]+)*$
```

Rules enforced:

- **lowercase** letters and digits only
- **single dashes** allowed between groups, never at the start or end
- **at least 2 characters**
- `My Project`, `my_project`, and `my  project` are normalized to `my-project` before validation

Invalid names exit with:

```
Invalid project name: Bad_Name (lowercase letters, digits, dashes only; at least 2 characters; must not start or end with a dash).
```

For Python and Rust, dashes are internally rewritten to underscores (`my-tool` → `my_tool`) so the crate/package name is a valid identifier. The directory name keeps the dash.

### 3.8 What happens if the target directory exists

If `$TARGET_DIR/$PROJECT_NAME` already exists, you are asked:

```
Directory already exists: /home/me/src/my-c-tool
Use it anyway? Existing files may be overwritten. [y/N]
```

Answering `n` (or pressing Enter) aborts without creating anything. Answering `y` proceeds — but **existing files are still not overwritten**: each file is created only if it does not already exist, and skipped ones are printed as `skip (exists)`.

### 3.9 What happens if the target is already a Git repository

If `$FULL_PATH/.git` exists, `mkprj` skips `git init`, `git add`, and `git commit` entirely and prints:

```
Git repository already exists; skipping init.
```

This prevents accidentally committing your pre‑existing uncommitted changes.

### 3.10 Git identity requirement

The initial commit uses `git commit`, which needs `user.name` and `user.email` to be configured:

```bash
git config --global user.name  "Your Name"
git config --global user.email "you@example.com"
```

If the commit fails, `mkprj` prints `git commit failed (check user.name / user.email in git config).` and continues (the project files are still created).

### 3.11 Next steps printed after creation

At the end of a successful run, `mkprj` prints:

```
Next steps:
  cd /home/me/src/my-c-tool
  make
  cmake -B build && cmake --build build
  # run your project
```

The commands depend on the project type:

| Type | Suggested build commands |
|------|--------------------------|
| Bash | `./build.sh` |
| C / C++ | `make`, then `cmake -B build && cmake --build build` |
| Rust | `cargo build` |
| Python | *(none — use `python -m` or `pip install -e .`)* |
| Generic | *(none)* |

### 3.12 Example: creating a Rust project

```bash
$ mkprj ~/src
Select> 5
Where should the project be created? [default: current directory] ~/src
Project name (lowercase, dashes): my-rust-tool
...
Proceed and create the project? [Y/n] y
📦 Creating project...
✓ created /home/me/src/my-rust-tool
✓ created /home/me/src/my-rust-tool/Cargo.toml
✓ created /home/me/src/my-rust-tool/src/main.rs
✓ created /home/me/src/my-rust-tool/src/lib.rs
✓ created /home/me/src/my-rust-tool/tests/basic.rs
Initializing Git repository...
Creating initial commit...
Initial commit message [default: Initial commit]:
✓ Initial commit created: Initial commit
```

The `Cargo.toml` uses `name = "my_rust_tool"` (underscores) while the folder stays `my-rust-tool`, and `tests/basic.rs` references the correct crate name.

### 3.13 Example: dry run before creating a C project

```bash
$ mkprj --dry-run ~/src
Select> 2
...
📋 Project creation plan
Location: /home/me/src/my-c-tool
Language: c
...
DRY RUN — nothing was created.
```

### 3.14 Cross‑platform notes

| Platform | Notes |
|----------|-------|
| **Linux** | Fully supported. `git` available from every distro. |
| **macOS** | Fully supported. `git` ships with Xcode Command Line Tools. |
| **WSL** | Same as Linux. |
| **Git Bash / MSYS2** | Works. `git` is installed with Git for Windows. The Bash project uses `#!/usr/bin/env bash` shebangs which Git Bash understands. |

### 3.15 Troubleshooting

| Symptom | Fix |
|---------|-----|
| `git not found; install git and retry.` | Install `git` (see §2). |
| `stdin is not a TTY; pass --lang and arguments explicitly` | You piped into `mkprj` or ran it without a terminal. The type and name prompts require interactive input. |
| `Invalid project name: …` | The name contained uppercase letters, underscores, or leading/trailing dashes, or was shorter than 2 characters. See §3.7. |
| `git commit failed (check user.name / user.email in git config).` | Run `git config --global user.name "…"` and `git config --global user.email "…"` (see §3.10). |
| `Directory already exists: …` then aborted | You answered `n` to *Use it anyway?*. Re‑run and answer `y`, or choose a different name. |
| Files reported as `skip (exists)` | `mkprj` never overwrites existing files. Delete or move the file first if you want it regenerated. |
| `Git repository already exists; skipping init.` | The target directory already had a `.git`. `mkprj` left it alone. Remove `.git` first if you want a fresh history. |
| `WARN: missing RU translations for: …` on stderr | A message key exists in one language table but not the other. Harmless; the key falls back to its literal name. Please open an issue. |

### 3.16 Using `mkprj` from other scripts

Because the type and name prompts are interactive, `mkprj` is not well suited for unattended automation. For scripting, either:

- drive it with `expect` / `tmux send-keys`, or
- use `--dry-run` to preview, or
- copy the template files directly for bulk project creation.

`--force` is safe to use in CI when you *do* have a TTY (e.g. a pseudo‑terminal), and `--dry-run` is safe to use anywhere.

---

## Version & author

- **Version:** 2.5 (updated 2026-12-30)
- **Author:** Oleg Sokolov (Al\`Sapsan) — [github.com/al-sapsan](https://github.com/al-sapsan)

## License

MIT License — see the header of `mkprj.sh` for the full notice.

```
SPDX-License-Identifier: MIT
Copyright (c) 2026 Oleg Sokolov (Al`Sapsan)
```

---
---

## Русская версия

Вот полная русская версия README — структура, кодовые блоки, план создания и примеры вывода сохранены как есть, переведены только описательные тексты.

---

# mkprj

Интерактивный генератор каркасов проектов для **Bash**, **C**, **C++**, **Python** и **Rust** — с планом сухого запуска (dry-run), безопасным созданием файлов и автоматической инициализацией Git.

`mkprj` спрашивает, какой проект нужен, куда его положить и как назвать. Затем показывает **план со всеми файлами и папками**, которые собирается создать, запрашивает подтверждение, разворачивает каркас, инициализирует репозиторий Git и делает начальный коммит. Интерфейс двуязычный (**English / Русский**), выбор языка сохраняется между запусками.

---

## 0. Для чего нужен этот скрипт

`mkprj` создаёт готовый к сборке каркас проекта, чтобы не набирать boilerplate вручную каждый раз, когда вы начинаете что-то новое. Он **не** пакетный менеджер и **не** система сборки — он лишь раскладывает разумную структуру и рабочий стартовый набор файлов для каждого языка.

### Типы проектов

|Пункт меню|Язык|Что вы получаете|
|---|---|---|
|1|**Bash**|`src/bin/main.sh`, `src/lib/common.sh`, `src/utils/helpers.sh`, `tests/test_basic.sh`, `build.sh`|
|2|**C**|`include/project.h`, `include/utils.h`, `src/core/{main,project}.c`, `src/utils/utils.c`, `tests/test_basic.c`, `Makefile`, `CMakeLists.txt`|
|3|**C++**|`include/project.hpp`, `src/core/{main,project}.cpp`, `tests/test_basic.cpp`, `Makefile`, `CMakeLists.txt`|
|4|**Python**|`setup.py`, `setup.cfg`, `pyproject.toml`, `src/<pkg>/__init__.py`, `src/<pkg>/core/main.py`, `tests/test_basic.py`|
|5|**Rust**|`Cargo.toml`, `src/main.rs`, `src/lib.rs`, `tests/basic.rs`|
|6|**Generic**|`README.md`, `src/`, `docs/`|

### Что делает каждый запуск

1. **Спрашивает тип проекта** (меню 1–6).
2. **Спрашивает, где** разместить проект (по умолчанию — текущий каталог) и **как его назвать**.
3. **Проверяет имя** — только строчные буквы, цифры и одиночные дефисы; минимум 2 символа; не может начинаться или заканчиваться дефисом. `My Project` нормализуется в `my-project`.
4. **Показывает план** со списком всех каталогов и файлов, которые будут созданы.
5. **Отказывается перезаписывать существующие файлы** — всё, что уже есть, помечается как `skip (exists)`, а не затирается.
6. **Запрашивает подтверждение** (пропускается с `--force`).
7. **Создаёт каркас**.
8. **Инициализирует Git** — если целевой каталог уже является Git-репозиторием, Git-шаги пропускаются, чтобы не трогать существующую историю и незакоммиченные изменения.
9. **Создаёт `.gitignore`** (если такой ещё не существует).
10. **Делает начальный коммит** с заданным вами сообщением (по умолчанию: `Initial commit`).
11. **Выводит следующие шаги** (как перейти в проект и собрать его).

Скрипт намеренно консервативен: **без `cd`**, **без тихих перезаписей**, **без `rm`** и **без `git init` внутри существующего репозитория**.

---

## 1. Установка

### Обычная установка

```bash
# 1. Клонируйте (или скопируйте скрипт рядом со своим проектом)
git clone https://github.com/al-sapsan/mkprj.git
cd mkprj

# 2. Сделайте исполняемым
chmod +x mkprj.sh

# 3. Добавьте на PATH, чтобы запускать по имени
#    (на уровне пользователя, без root)
mkdir -p ~/.local/bin
mv mkprj.sh ~/.local/bin/mkprj

# 4. Убедитесь, что ~/.local/bin есть на PATH (если ещё нет)
export PATH="$HOME/.local/bin:$PATH"
# → добавьте строку выше в ~/.bashrc или ~/.zshrc для постоянства
```

После этого инструмент вызывается так:

```bash
mkprj
```

### Переименование скрипта для запуска по имени

Скрипт имеет шебанг `#!/usr/bin/env bash` и не зависит от собственного имени файла, поэтому суффикс `.sh` — чисто косметика. Все эти варианты равнозначны:

```bash
# На уровне пользователя
mv mkprj.sh ~/.local/bin/mkprj

# На уровне системы (нужен root)
sudo install -m 0755 mkprj.sh /usr/local/bin/mkprj

# Внутри проекта — запуск как ./mkprj
mv mkprj.sh ./mkprj && chmod +x ./mkprj && ./mkprj --help
```

На Windows (Git Bash / MSYS2 / WSL) шаги те же.

### Удаление

```bash
rm ~/.local/bin/mkprj
rm -f ~/.config/mkprj/lang      # опционально — удаляет сохранённый язык
```

---

## 2. Зависимости

`mkprj` требует совсем немного. Строго обязателен только `git`.

### Обязательные

|Инструмент|Назначение|Пакет|
|---|---|---|
|`bash` ≥ 4.3|сам скрипт (ассоциативные массивы, `${var//}`)|обычно предустановлен|
|`git`|инициализация репозитория и первый коммит|`git`|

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

Если `git` отсутствует, `mkprj` сразу завершается с ошибкой `git not found; install git and retry.`

> **Примечание:** `mkprj` использует `git -C <path>` для всех Git-операций, поэтому никогда не меняет рабочий каталог вашего шелла.

### Опциональные (для сборки сгенерированных проектов)

Самому `mkprj` **не** нужны компиляторы и интерпретаторы. Но чтобы реально _собрать_ то, что он генерирует, понадобится подходящий тулчейн:

|Тип проекта|Тулчейн|Установка|
|---|---|---|
|**Bash**|— (только `bash` + `tar`)|уже есть|
|**C**|`gcc` или `clang`, `make`, опционально `cmake`|`sudo apt install build-essential cmake`|
|**C++**|`g++` или `clang++`, `make`, опционально `cmake`|`sudo apt install build-essential cmake`|
|**Python**|Python ≥ 3.8, `pip`, опционально `pytest`|`sudo apt install python3 python3-pip`|
|**Rust**|`rustc` + `cargo`|`curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \| sh`|

`mkprj` **не** проверяет их наличие — он просто записывает файлы. Ошибки сборки проявятся только при запуске сгенерированной команды сборки.

---

## 3. Использование

### 3.1 Интерактивный сценарий

```bash
mkprj
```

Вас проведут по шагам:

```
══════════════════════════════════════════════════════════════
🎯 Select project type
══════════════════════════════════════════════════════════════
  1) Bash Script Project
  2) C Project
  3) C++ Project
  4) Python Project
  5) Rust Project
  6) Custom / Generic
Select> 2
Where should the project be created? [default: current directory] ~/src
Project name (lowercase, dashes): my-c-tool
```

Затем выводится **план**:

```
📋 Project creation plan
Location: /home/me/src/my-c-tool
Language: c
Files and folders to create:
  📁 /home/me/src/my-c-tool
  📁 /home/me/src/my-c-tool/src/core
  📁 /home/me/src/my-c-tool/src/utils
  📁 /home/me/src/my-c-tool/include
  📁 /home/me/src/my-c-tool/tests
  📄 /home/me/src/my-c-tool/include/project.h
  📄 /home/me/src/my-c-tool/include/utils.h
  📄 /home/me/src/my-c-tool/src/core/main.c
  📄 /home/me/src/my-c-tool/src/core/project.c
  📄 /home/me/src/my-c-tool/src/utils/utils.c
  📄 /home/me/src/my-c-tool/tests/test_basic.c
  📄 /home/me/src/my-c-tool/Makefile
  📄 /home/me/src/my-c-tool/CMakeLists.txt

Proceed and create the project? [Y/n] y
```

Затем создаются файлы, инициализируется Git и запрашивается сообщение начального коммита (по умолчанию `Initial commit`).

### 3.2 Передача целевого каталога в командной строке

Если вы уже знаете, где разместить проект, передайте каталог позиционным аргументом:

```bash
mkprj ~/src
mkprj ./projects
```

`mkprj` использует этот каталог как **родительский**, а затем добавляет введённое имя проекта. Сам каталог создаётся только после подтверждения плана.

### 3.3 Опции командной строки

```
Usage: mkprj [options] [directory]

  -l, --lang en|ru    Язык интерфейса: для русского введите '--lang ru'
  -n, --dry-run       Показать план; ничего не создавать
  -f, --force         Пропустить запрос подтверждения
      --debug         Включить 'set -x' для диагностики
  -h, --help          Показать справку и выйти со статусом 0
```

Всё после `--` трактуется как целевой каталог (удобно для путей, начинающихся с `-`):

```bash
mkprj -- -weird-dir
```

> **Важно:** **тип и имя проекта всегда запрашиваются интерактивно**. У `mkprj` нет неинтерактивного режима «создай вот такой проект» — ему нужен TTY на stdin (иначе: `stdin is not a TTY; pass --lang and arguments explicitly`). `--force` пропускает только запрос _подтверждения_, но не запросы типа и имени.

### 3.4 Сухой запуск (dry run)

Посмотреть план без изменений на файловой системе:

```bash
mkprj --dry-run
mkprj -n ~/src
```

Вы по-прежнему отвечаете на запросы типа и имени и видите полный план, но ничего не создаётся, а скрипт завершается сообщением `DRY RUN — nothing was created.`

### 3.5 Режим force (CI / скрипты)

Пропуск запроса подтверждения после показа плана:

```bash
mkprj --force
```

Запросы меню типа, каталога и имени всё равно появляются. `--force` лишь автоматически отвечает `Proceed and create the project? [Y/n]`.

### 3.6 Управление языком

```bash
mkprj --lang en            # принудительно английский
mkprj --lang ru            # принудительно русский
mkprj -l ru                # короткая форма
mkprj --lang=ru            # форма --lang=… тоже поддерживается
```

Выбранный язык записывается в `~/.config/mkprj/lang` и используется при последующих запусках. Удалите этот файл, чтобы снова был предложен выбор.

### 3.7 Проверка имени

Имена проектов должны соответствовать шаблону:

```
^[a-z0-9]+(-[a-z0-9]+)*$
```

Применяемые правила:

- только **строчные** буквы и цифры;
- **одиночные дефисы** допустимы между группами, но не в начале и не в конце;
- **минимум 2 символа**;
- `My Project`, `my_project` и `my project` нормализуются в `my-project` до проверки.

Недопустимые имена завершают работу с сообщением:

```
Invalid project name: Bad_Name (lowercase letters, digits, dashes only; at least 2 characters; must not start or end with a dash).
```

Для Python и Rust дефисы внутренне заменяются на подчёркивания (`my-tool` → `my_tool`), чтобы имя пакета/крейта было корректным идентификатором. Имя каталога сохраняет дефис.

### 3.8 Если целевой каталог уже существует

Если `$TARGET_DIR/$PROJECT_NAME` уже существует, будет задан вопрос:

```
Directory already exists: /home/me/src/my-c-tool
Use it anyway? Existing files may be overwritten. [y/N]
```

Ответ `n` (или просто Enter) прерывает работу без создания чего-либо. Ответ `y` продолжит выполнение — но **существующие файлы всё равно не перезаписываются**: каждый файл создаётся только при его отсутствии, а пропущенные выводятся как `skip (exists)`.

### 3.9 Если цель — уже Git-репозиторий

Если существует `$FULL_PATH/.git`, `mkprj` полностью пропускает `git init`, `git add` и `git commit` и выводит:

```
Git repository already exists; skipping init.
```

Это защищает от случайного закоммичивания ваших прежних незакоммиченных изменений.

### 3.10 Требование к Git-идентичности

Начальный коммит использует `git commit`, которому нужны настроенные `user.name` и `user.email`:

```bash
git config --global user.name  "Your Name"
git config --global user.email "you@example.com"
```

Если коммит не удаётся, `mkprj` выводит `git commit failed (check user.name / user.email in git config).` и продолжает работу (файлы проекта всё равно создаются).

### 3.11 Следующие шаги после создания

В конце успешного запуска `mkprj` выводит:

```
Next steps:
  cd /home/me/src/my-c-tool
  make
  cmake -B build && cmake --build build
  # run your project
```

Команды зависят от типа проекта:

|Тип|Рекомендуемые команды сборки|
|---|---|
|Bash|`./build.sh`|
|C / C++|`make`, затем `cmake -B build && cmake --build build`|
|Rust|`cargo build`|
|Python|_(нет — используйте `python -m` или `pip install -e .`)_|
|Generic|_(нет)_|

### 3.12 Пример: создание Rust-проекта

```bash
$ mkprj ~/src
Select> 5
Where should the project be created? [default: current directory] ~/src
Project name (lowercase, dashes): my-rust-tool
...
Proceed and create the project? [Y/n] y
📦 Creating project...
✓ created /home/me/src/my-rust-tool
✓ created /home/me/src/my-rust-tool/Cargo.toml
✓ created /home/me/src/my-rust-tool/src/main.rs
✓ created /home/me/src/my-rust-tool/src/lib.rs
✓ created /home/me/src/my-rust-tool/tests/basic.rs
Initializing Git repository...
Creating initial commit...
Initial commit message [default: Initial commit]:
✓ Initial commit created: Initial commit
```

В `Cargo.toml` используется `name = "my_rust_tool"` (с подчёркиваниями), а папка остаётся `my-rust-tool`, при этом `tests/basic.rs` ссылается на правильное имя крейта.

### 3.13 Пример: dry run перед созданием C-проекта

```bash
$ mkprj --dry-run ~/src
Select> 2
...
📋 Project creation plan
Location: /home/me/src/my-c-tool
Language: c
...
DRY RUN — nothing was created.
```

### 3.14 Кроссплатформенные примечания

|Платформа|Примечания|
|---|---|
|**Linux**|Полностью поддерживается. `git` доступен в любом дистрибутиве.|
|**macOS**|Полностью поддерживается. `git` входит в Xcode Command Line Tools.|
|**WSL**|То же, что Linux.|
|**Git Bash / MSYS2**|Работает. `git` ставится вместе с Git for Windows. Bash-проект использует шебанги `#!/usr/bin/env bash`, которые Git Bash понимает.|

### 3.15 Устранение неполадок

|Симптом|Решение|
|---|---|
|`git not found; install git and retry.`|Установите `git` (см. §2).|
|`stdin is not a TTY; pass --lang and arguments explicitly`|Вы передали что-то в `mkprj` через пайп или запустили без терминала. Запросы типа и имени требуют интерактивного ввода.|
|`Invalid project name: …`|В имени есть заглавные буквы, подчёркивания, дефисы в начале/конце либо короче 2 символов. См. §3.7.|
|`git commit failed (check user.name / user.email in git config).`|Выполните `git config --global user.name "…"` и `git config --global user.email "…"` (см. §3.10).|
|`Directory already exists: …`, затем прерывание|Вы ответили `n` на вопрос _Use it anyway?_. Перезапустите и ответьте `y` либо выберите другое имя.|
|Файлы помечены как `skip (exists)`|`mkprj` никогда не перезаписывает существующие файлы. Удалите или переместите файл, если хотите его перегенерировать.|
|`Git repository already exists; skipping init.`|В целевом каталоге уже был `.git`. `mkprj` его не тронул. Удалите `.git`, если нужна новая история.|
|`WARN: missing RU translations for: …` в stderr|Ключ сообщения есть в одной языковой таблице, но отсутствует в другой. Безвредно; ключ отобразится своим буквальным именем. Пожалуйста, создайте issue.|

### 3.16 Использование `mkprj` из других скриптов

Поскольку запросы типа и имени интерактивны, `mkprj` плохо подходит для полностью автоматизированных сценариев. Для скриптов либо:

- управляйте им через `expect` / `tmux send-keys`, либо
- используйте `--dry-run` для предпросмотра, либо
- копируйте файлы шаблонов напрямую при массовом создании проектов.

`--force` безопасен в CI, если TTY у вас _есть_ (например, псевдотерминал), а `--dry-run` безопасен где угодно.

---

## Версия и автор

- **Версия:** 2.5 (обновлено 30.12.2026)
- **Автор:** Oleg Sokolov (Al`Sapsan) — [![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)github.com/al-sapsan](https://github.com/al-sapsan)

## Лицензия

Лицензия MIT — полный текст в шапке файла `mkprj.sh`.

```
SPDX-License-Identifier: MIT
Copyright (c) 2026 Oleg Sokolov (Al`Sapsan)
```

---

Привычные два замечания:

1. **Весь вывод программы** (`Select project type`, `Project creation plan`, `Where should the project be created?` и т. д.) оставил как есть — это дословные строки скрипта. Если скрипт сам умеет показывать их по-русски, можно заменить блоки примеров на русские копии вывода — но тогда они обязаны совпадать с реальным поведением байт в байт.
2. **В §3.12 пример сессии** тоже не переводил по той же причине — включая `Initial commit created: Initial commit`.

Кстати, из трёх ваших README у этого самый богатый интерактивный сценарий, так что если планируете показать русское меню на скриншоте или в GIF — это будет нагляднее любого перевода интерфейсных строк в тексте. Могу собрать перевод в `README.ru.md` с перекрёстными ссылками, как предлагал раньше — скажите только.
