
[Русская версия](#русская-версия)

# aud4sec - Interactive security audit for compiled dynamic libraries.

`aud4sec` inspects shared objects and static libraries for common security risks: an oversized exported symbol surface, dangerous libc patterns, debug symbols left in production artifacts, C++ symbol leakage, and platform-specific hardening (RELRO, `@rpath`, …). It ships with an interactive menu and can also audit a single library straight from the command line.

The interface is bilingual (**English / Русский**) and the choice is persisted between runs.

---

## 0. What this script is for

`aud4sec` is a small, dependency-light wrapper around `nm`, `file` and the usual platform tooling. For every library it inspects, it produces a structured report covering:

| # | Check | What it looks for |
|---|-------|-------------------|
| 1 | File permissions & ownership | `stat`-style mode, owner, size |
| 2 | Debug symbols | `file` output contains `not stripped` → risk |
| 3 | Attack surface | number of exported symbols (`.so`, `.dylib`, `.dll`, `.a`, `.la`) |
| 4 | Dangerous function patterns | `gets`, `strcpy`, `strcat`, `sprintf`, `system`, `popen`, `exec`, `fork`, `malloc`, `free`, `realloc`, `memcpy`, `memset`, `memmove` |
| 5 | C++ symbol leakage | `_Z*`, `_GLOBAL*`, `__cxa*`, `.eh_frame` |
| 6 | Platform-specific checks | macOS `@rpath` via `otool`; Linux `checksec`/`readelf` hints |

It is intended as a **quick first-pass triage** before a full audit, a CI smoke-test gate, or a teaching aid for explaining the risks of a bloated export table.

It is **not** a replacement for `checksec`, `hardening-check`, `readelf`, `objdump`, `radare2`, `ghidra`, or a real security review.

---

## 1. Installation

### Typical installation

```bash
# 1. Clone (or copy the script next to your project)
git clone https://github.com/al-sapsan/bash-scripts.git
cd bash-scripts/scripts/aud4sec

# 2. Make it executable
chmod +x aud4sec.sh

# 3. Put it on your PATH so you can call it by name
#    (user-level, no root required)
mkdir -p ~/.local/bin
mv aud4sec.sh ~/.local/bin/aud4sec

# 4. Ensure ~/.local/bin is on PATH (if it isn't already)
export PATH="$HOME/.local/bin:$PATH"
# → add the line above to ~/.bashrc or ~/.zshrc for persistence
```

After that the tool is invoked as:

```bash
aud4sec
```

### Renaming the script to run it by name

The script has a `#!/usr/bin/env bash` shebang and does not depend on its own filename, so the `.sh` suffix is purely cosmetic. Any of these work equally well:

```bash
# User-local
mv aud4sec.sh ~/.local/bin/aud4sec

# System-wide (needs root)
sudo install -m 0755 aud4sec.sh /usr/local/bin/aud4sec

# Inside a project — call as ./aud4sec
mv aud4sec.sh ./aud4sec && chmod +x ./aud4sec && ./aud4sec --help
```

On Windows (Git Bash / MSYS2 / WSL) the same steps apply; only the `nm`/`file` backends change (see below).

### Uninstall

```bash
rm ~/.local/bin/aud4sec
rm -f ~/.config/aud4sec/lang      # optional — removes the saved language
```

---

## 2. Dependencies

`aud4sec` is deliberately small. Nothing is required that isn't already present on a normal build host.

### Required

| Tool | Purpose | Package |
|------|---------|---------|
| `bash` ≥ 4.3 | the script itself (associative arrays) | usually preinstalled |
| `nm` | symbol extraction for ELF/Mach-O/ar | `binutils` |
| `file` | library type detection, "stripped" check | `file` |

Install with your package manager:

```bash
# Debian / Ubuntu
sudo apt-get install -y binutils file

# Fedora / RHEL / CentOS
sudo dnf install -y binutils file

# Arch / Manjaro
sudo pacman -S --needed binutils file

# Alpine
sudo apk add binutils file

# openSUSE
sudo zypper install binutils file

# macOS (Homebrew)
brew install binutils file-formula
```

### Optional (nice-to-have, auto-detected)

| Tool | Enables | Package |
|------|---------|---------|
| `objdump` | symbol listing for Windows `.dll` files | `binutils` (already pulled in above) |
| `checksec` | RELRO / BIND_NOW / stack-canary summary for Linux `.so` | `checksec` (distro or `pip install checksec.py`) |
| `readelf` | hint to the user when `checksec` is absent | `binutils` |
| `otool` | `@rpath` check for macOS `.dylib` | Xcode Command Line Tools (`xcode-select --install`) |

If a required tool is missing, `aud4sec` prints exactly which tools are missing and exits with status 1. Missing optional tools are silently skipped.

---

## 3. Usage

### 3.1 Interactive mode

```bash
aud4sec
```

On first run you are asked to pick a language (saved to `~/.config/aud4sec/lang`). Then a menu appears:

```
1) Select and audit a single library
2) Batch audit all discovered libraries
3) Show quick help
4) 🚪 Exit
```

- **Option 1** discovers libraries under the current directory (`.so`, `.so.*`, `.dylib`, `.dll`, `.a`, `.la`, excluding `.git/`), lists them, and audits the one you pick.
- **Option 2** audits **every** library found, then offers to save one combined log.
- **Option 3** prints the built-in guidelines.
- **Option 4** exits.

### 3.2 Audit a single library directly (non-interactive)

```bash
aud4sec /path/to/libfoo.so
aud4sec ./target/release/libfoo.dylib
aud4sec vendor/bar.dll
```

The report is printed to stdout and, unless `--force` is set and stdin is a TTY, you are asked whether to save it to `./aud4sec_logs/`.

### 3.3 CLI options

```
Usage: aud4sec [options] [library]

  -l, --lang en|ru    Interface language: for Russian type '--lang ru'
  -f, --force         Skip the save-log prompt after audit
      --debug         Enable 'set -x' for troubleshooting
  -h, --help          Show help and exit 0
```

Anything after `--` is treated as a library path (useful for filenames starting with `-`):

```bash
aud4sec -- -weird-name.so
```

### 3.4 Language control

```bash
aud4sec --lang en            # force English
aud4sec --lang ru            # force Russian
aud4sec -l ru /lib/libx.so   # language + target in one go
```

The chosen language is written to `~/.config/aud4sec/lang` and reused on subsequent runs. Delete that file to be prompted again.

### 3.5 Log files

Every saved report is written to `./aud4sec_logs/`:

```
aud4sec_logs/
├── audit_libfoo.so_20261230_101530.log
└── audit_20261230_101812.log          # batch run
```

Each log starts with a header (timestamp, host, user, working directory) followed by the plain-text report.

### 3.6 Batch mode from the shell

Batch mode is only available from the interactive menu (option 2). To script a batch over your own file list, loop over `aud4sec` in your shell:

```bash
for lib in $(find . -name '*.so' -not -path '*/.git/*'); do
  aud4sec -f "$lib" || echo "FAILED: $lib" >&2
done
```

`--force` suppresses the save prompt so the loop never blocks.

### 3.7 CI usage

A minimal CI gate that fails the job when a dangerous pattern is found:

```yaml
# .github/workflows/aud4sec.yml
- name: Security audit of built libraries
  run: |
    for lib in build/**/*.so; do
      aud4sec -f "$lib"
    done
```

Because the tool prints a human report rather than machine-readable output, pair it with `tee` and `grep` if you want to fail on specific findings:

```bash
aud4sec -f build/libfoo.so | tee audit.log
grep -q '⛔' audit.log && exit 1 || true
```

### 3.8 Reading the results

Each finding is prefixed with a traffic light:

| Marker | Meaning |
|--------|---------|
| 🟢 | good / no issue |
| 🟡 | minimal — worth a look |
| 🟠 | moderate — review recommended |
| ⛔️ | high risk |

Symbol-count thresholds used for the attack-surface verdict:

- **< 30 exported symbols** — excellent, minimal surface
- **30 – 100** — acceptable, review needed
- **> 100** — high risk, consider refactoring

### 3.9 Reducing attack surface (built-in guidance)

`aud4sec --help` (and menu option 3) prints these recommendations:

- Compile with `-fvisibility=hidden`
- Mark internal functions `static` where possible
- Expose a minimal C API instead of the whole C++ surface
- Strip debug symbols in production builds

### 3.10 Troubleshooting

| Symptom | Fix |
|---------|-----|
| `stdin is not a TTY; pass a library path or run interactively` | You ran `aud4sec` without a target and without a terminal. Either pass a path (`aud4sec /path/lib.so`) or run it interactively. |
| `Missing required tools: nm file` | Install `binutils` and `file` (see §2). |
| `WARN: missing RU translations for: …` on stderr | A message key exists in one language table but not the other. Harmless; the key falls back to its literal name. Please open an issue. |
| No libraries found | `find_libraries` only searches the **current directory**. `cd` into the tree you want to audit first. |

---

## Version & author

- **Version:** 2.4 (updated 2026-12-30)
- **Author:** Oleg Sokolov (Al\`Sapsan)

## ⚖️ License
SPDX-License-Identifier: MIT 
Copyright (c) 2026 Oleg Sokolov (Al`Sapsan)

---
---

## Русская версия

# aud4sec — интерактивный аудит безопасности скомпилированных динамических библиотек.

`aud4sec` проверяет разделяемые объекты и статические библиотеки на типичные риски безопасности: чрезмерно большую поверхность экспортируемых символов, опасные паттерны libc, отладочные символы, оставшиеся в production-сборках, утечку C++-символов и платформозависимые механизмы защиты (RELRO, `@rpath`, …). Скрипт имеет интерактивное меню и умеет проверять отдельную библиотеку прямо из командной строки.

Интерфейс двуязычный (**English / Русский**), выбранный язык сохраняется между запусками.

---

## 0. Для чего нужен этот скрипт

`aud4sec` — небольшой обёрточный скрипт вокруг `nm`, `file` и стандартных утилит платформы, не требующий зависимостей. Для каждой проверяемой библиотеки он формирует структурированный отчёт:

|#|Проверка|Что ищет|
|---|---|---|
|1|Права и владельцы файла|режим доступа в стиле `stat`, владелец, размер|
|2|Отладочные символы|в выводе `file` есть `not stripped` → риск|
|3|Поверхность атаки|число экспортируемых символов (`.so`, `.dylib`, `.dll`, `.a`, `.la`)|
|4|Опасные функции libc|`gets`, `strcpy`, `strcat`, `sprintf`, `system`, `popen`, `exec`, `fork`, `malloc`, `free`, `realloc`, `memcpy`, `memset`, `memmove`|
|5|Утечка C++-символов|`_Z*`, `_GLOBAL*`, `__cxa*`, `.eh_frame`|
|6|Платформозависимые проверки|macOS: `@rpath` через `otool`; Linux: подсказки через `checksec`/`readelf`|

Скрипт задуман как **быстрый первичный осмотр** перед полноценным аудитом, контрольный шлюз в CI или учебное пособие, объясняющее риски раздутой таблицы экспорта.

Он **не** заменяет `checksec`, `hardening-check`, `readelf`, `objdump`, `radare2`, `ghidra` и настоящую проверку безопасности.

---

## 1. Установка

### Обычная установка

```bash
# 1. Клонируйте (или скопируйте скрипт рядом со своим проектом)
git clone https://github.com/al-sapsan/bash-scripts.git
cd bash-scripts/scripts/aud4sec

# 2. Сделайте исполняемым
chmod +x aud4sec.sh

# 3. Добавьте на PATH, чтобы запускать по имени
#    (на уровне пользователя, без root)
mkdir -p ~/.local/bin
mv aud4sec.sh ~/.local/bin/aud4sec

# 4. Убедитесь, что ~/.local/bin есть на PATH (если ещё нет)
export PATH="$HOME/.local/bin:$PATH"
# → добавьте строку выше в ~/.bashrc или ~/.zshrc для постоянства
```

После этого инструмент вызывается так:

```bash
aud4sec
```

### Переименование скрипта для запуска по имени

Скрипт имеет шебанг `#!/usr/bin/env bash` и не зависит от собственного имени файла, поэтому суффикс `.sh` — чисто косметика. Все эти варианты равнозначны:

```bash
# На уровне пользователя
mv aud4sec.sh ~/.local/bin/aud4sec

# На уровне системы (нужен root)
sudo install -m 0755 aud4sec.sh /usr/local/bin/aud4sec

# Внутри проекта — запуск как ./aud4sec
mv aud4sec.sh ./aud4sec && chmod +x ./aud4sec && ./aud4sec --help
```

На Windows (Git Bash / MSYS2 / WSL) шаги те же; меняются только бэкенды `nm`/`file` (см. ниже).

### Удаление

```bash
rm ~/.local/bin/aud4sec
rm -f ~/.config/aud4sec/lang      # опционально — удаляет сохранённый язык
```

---

## 2. Зависимости

`aud4sec` намеренно минимален. Ничего сверх уже установленного на обычной сборочной машине не требуется.

### Обязательные

|Инструмент|Назначение|Пакет|
|---|---|---|
|`bash` ≥ 4.3|сам скрипт (ассоциативные массивы)|обычно предустановлен|
|`nm`|извлечение символов для ELF/Mach-O/ar|`binutils`|
|`file`|определение типа библиотеки, проверка "stripped"|`file`|

Установка через пакетный менеджер:

```bash
# Debian / Ubuntu
sudo apt-get install -y binutils file

# Fedora / RHEL / CentOS
sudo dnf install -y binutils file

# Arch / Manjaro
sudo pacman -S --needed binutils file

# Alpine
sudo apk add binutils file

# openSUSE
sudo zypper install binutils file

# macOS (Homebrew)
brew install binutils file-formula
```

### Опциональные (желательно, определяются автоматически)

|Инструмент|Что даёт|Пакет|
|---|---|---|
|`objdump`|список символов для Windows-файлов `.dll`|`binutils` (ставится вместе с предыдущими)|
|`checksec`|сводка RELRO / BIND_NOW / stack-canary для Linux `.so`|`checksec` (из репозитория дистрибутива или `pip install checksec.py`)|
|`readelf`|подсказка пользователю при отсутствии `checksec`|`binutils`|
|`otool`|проверка `@rpath` для macOS `.dylib`|Xcode Command Line Tools (`xcode-select --install`)|

Если не хватает обязательного инструмента, `aud4sec` точно сообщит, какие именно инструменты отсутствуют, и завершится со статусом 1. Отсутствие опциональных инструментов молча пропускается.

---

## 3. Использование

### 3.1 Интерактивный режим

```bash
aud4sec
```

При первом запуске предлагается выбрать язык (сохраняется в `~/.config/aud4sec/lang`). Затем появляется меню:

```
1) Select and audit a single library
2) Batch audit all discovered libraries
3) Show quick help
4) 🚪 Exit
```

- **Пункт 1** находит библиотеки в текущем каталоге (`.so`, `.so.*`, `.dylib`, `.dll`, `.a`, `.la`, кроме каталогов `.git/`), выводит список и проверяет выбранную.
- **Пункт 2** проверяет **все** найденные библиотеки и затем предлагает сохранить общий лог.
- **Пункт 3** выводит встроенные рекомендации.
- **Пункт 4** — выход.

### 3.2 Проверка одной библиотеки напрямую (неинтерактивно)

```bash
aud4sec /path/to/libfoo.so
aud4sec ./target/release/libfoo.dylib
aud4sec vendor/bar.dll
```

Отчёт выводится в stdout и, если не задан `--force`, а stdin — терминал (TTY), предлагается сохранить его в `./aud4sec_logs/`.

### 3.3 Опции командной строки

```
Usage: aud4sec [options] [library]

  -l, --lang en|ru    Язык интерфейса: для русского введите '--lang ru'
  -f, --force         Пропустить запрос сохранения лога после проверки
      --debug         Включить 'set -x' для диагностики
  -h, --help          Показать справку и выйти со статусом 0
```

Всё после `--` трактуется как путь к библиотеке (удобно для имён файлов, начинающихся с `-`):

```bash
aud4sec -- -weird-name.so
```

### 3.4 Управление языком

```bash
aud4sec --lang en            # принудительно английский
aud4sec --lang ru            # принудительно русский
aud4sec -l ru /lib/libx.so   # язык и цель одной командой
```

Выбранный язык записывается в `~/.config/aud4sec/lang` и используется при последующих запусках. Удалите этот файл, чтобы снова был предложен выбор.

### 3.5 Файлы логов

Каждый сохранённый отчёт пишется в `./aud4sec_logs/`:

```
aud4sec_logs/
├── audit_libfoo.so_20261230_101530.log
└── audit_20261230_101812.log          # пакетный запуск
```

Каждый лог начинается с шапки (время, хост, пользователь, рабочий каталог), за которой следует отчёт в обычном тексте.

### 3.6 Пакетный режим из шелла

Пакетный режим доступен только из интерактивного меню (пункт 2). Чтобы пройтись по собственному списку файлов в скрипте, используйте цикл:

```bash
for lib in $(find . -name '*.so' -not -path '*/.git/*'); do
  aud4sec -f "$lib" || echo "FAILED: $lib" >&2
done
```

`--force` отключает запрос сохранения, чтобы цикл не блокировался.

### 3.7 Использование в CI

Минимальный CI-шлюз, который валит сборку при обнаружении опасного паттерна:

```yaml
# .github/workflows/aud4sec.yml
- name: Security audit of built libraries
  run: |
    for lib in build/**/*.so; do
      aud4sec -f "$lib"
    done
```

Поскольку инструмент выводит человекочитаемый отчёт, а не машиночитаемый формат, при необходимости падать по конкретным находкам объедините его с `tee` и `grep`:

```bash
aud4sec -f build/libfoo.so | tee audit.log
grep -q '⛔' audit.log && exit 1 || true
```

### 3.8 Как читать результаты

Каждая находка помечена цветовым индикатором:

|Маркер|Значение|
|---|---|
|🟢|хорошо / проблем нет|
|🟡|минимальный риск — стоит взглянуть|
|🟠|умеренный риск — рекомендуется проверка|
|⛔️|высокий риск|

Пороги количества символов для вердикта о поверхности атаки:

- **< 30 экспортируемых символов** — отлично, минимальная поверхность
- **30 – 100** — приемлемо, требуется внимание
- **> 100** — высокий риск, подумайте о рефакторинге

### 3.9 Сокращение поверхности атаки (встроенные рекомендации)

`aud4sec --help` (и пункт меню 3) выводит эти рекомендации:

- Компилируйте с `-fvisibility=hidden`
- Помечайте внутренние функции `static`, где это возможно
- Экспортируйте минимальный C-API вместо всей поверхности C++
- Удаляйте отладочные символы в production-сборках

### 3.10 Устранение неполадок

|Симптом|Решение|
|---|---|
|`stdin is not a TTY; pass a library path or run interactively`|Вы запустили `aud4sec` без цели и без терминала. Передайте путь (`aud4sec /path/lib.so`) или запустите интерактивно.|
|`Missing required tools: nm file`|Установите `binutils` и `file` (см. §2).|
|`WARN: missing RU translations for: …` в stderr|Ключ сообщения есть в одной языковой таблице, но отсутствует в другой. Безвредно; ключ отобразится своим буквальным именем. Пожалуйста, создайте issue.|
|Библиотеки не найдены|`find_libraries` ищет только в **текущем каталоге**. Сначала перейдите (`cd`) в дерево, которое хотите проверить.|

---

## Версия и автор

- **Версия:** 2.4 (обновлено 30.12.2026)
- **Автор:** Oleg Sokolov (Al`Sapsan)

## ⚖️ Лицензия

SPDX-License-Identifier: MIT  
Copyright (c) 2026 Oleg Sokolov (Al`Sapsan)
