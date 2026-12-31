

[Русская версия](#русская-версия)

# old2rm

Safely erase files older than N days from a chosen directory — with a plan, a confirmation prompt, a dry‑run mode, and a log of everything it deleted.

`old2rm` finds files in a target directory that are older than N days, prints a **plan** of what it is about to delete (with sizes and a total), asks for confirmation, then deletes them one by one. It refuses to run on dangerous targets (`/`, `$HOME`, system directories), supports a numbered age menu with a custom entry, and writes a timestamped log to `~/.local/state/old2rm/` after every run. The interface is bilingual (**English / Русский**) and the language choice is persisted between runs.

---

## 0. What this script is for

`old2rm` is a **safe front end for `find -mtime` + `rm`**. It turns the two‑step dance of "list first, then delete" into one guided session where you always see exactly what is about to go, how much space it will free, and where a record of the deletion is kept.

### What every run does

1. **Asks for the target directory** (or takes it as a positional argument). A leading `~` is expanded.
2. **Refuses dangerous targets** — `/`, `/home`, `/usr`, `/var`, `/etc`, `/opt`, `/root`, `/Users`, `$HOME`, and any ancestor of `$HOME`.
3. **Asks how old files must be** — via a numbered menu (1, 2, 3, 7, 14, 30, 90 days, or a custom number 1–3650) unless `--days` was passed.
4. **Scans** with `find -type f -mtime +N`, using `-print0` so filenames with spaces or newlines survive.
5. **Prints a plan** — every matching file with its size, sorted by path, plus a grand total in B / KB / MB / GB.
6. **Asks for confirmation** (skipped with `--force`, short‑circuited by `--dry-run`).
7. **Deletes files one by one**, reporting each success or failure, and counts how many were removed and how much space was freed.
8. **Writes a log** to `~/.local/state/old2rm/old2rm_YYYYMMDD_HHMMSS.log` with the timestamp, target, days, planned count, deleted count, failed count, and the per‑file sizes.
9. **Prints `✅ Done.`**

It is deliberately conservative: **never deletes without showing the plan first**, **never runs on system roots**, **survives `find` permission errors** (warns and continues with what it could read), and **records what it did**.

### What it does *not* do

- It does **not** recurse into directories whose age matches — only regular files (`find -type f`) are deleted. Empty directories left behind are not removed.
- It does **not** delete symlinks, sockets, or device files.
- It does **not** follow symlinks.
- It does **not** offer a trash/undo — deletion is final (`rm -f`). Use `--dry-run` if you want to preview.

---

## 1. Installation

### Typical installation

```bash
# 1. Clone (or copy the script next to your project)
git clone https://github.com/al-sapsan/old2rm.git
cd old2rm

# 2. Make it executable
chmod +x old2rm.sh

# 3. Put it on your PATH so you can call it by name
#    (user-level, no root required)
mkdir -p ~/.local/bin
mv old2rm.sh ~/.local/bin/old2rm

# 4. Ensure ~/.local/bin is on PATH (if it isn't already)
export PATH="$HOME/.local/bin:$PATH"
# → add the line above to ~/.bashrc or ~/.zshrc for persistence
```

After that the tool is invoked as:

```bash
old2rm
```

### Renaming the script to run it by name

The script has a `#!/usr/bin/env bash` shebang and does not depend on its own filename, so the `.sh` suffix is purely cosmetic. Any of these work equally well:

```bash
# User-local
mv old2rm.sh ~/.local/bin/old2rm

# System-wide (needs root)
sudo install -m 0755 old2rm.sh /usr/local/bin/old2rm

# Inside a project — call as ./old2rm
mv old2rm.sh ./old2rm && chmod +x ./old2rm && ./old2rm --help
```

On Windows (Git Bash / MSYS2 / WSL) the same steps apply.

### Uninstall

```bash
rm ~/.local/bin/old2rm
rm -f ~/.config/old2rm/lang                 # optional — removes the saved language
rm -rf ~/.local/state/old2rm                # optional — removes all written logs
```

---

## 2. Dependencies

`old2rm` uses only tools that ship with every Unix‑like system. Nothing extra is required.

### Required

| Tool | Purpose | Package |
|------|---------|---------|
| `bash` ≥ 4.3 | the script itself (associative arrays, `${var//}`) | usually preinstalled |
| `find` | enumerating files older than N days | `findutils` (always present) |
| `stat` | per‑file size (GNU `stat -c`, BSD `stat -f`) | `coreutils` (always present) |
| `sort` | sorting the plan by path | `coreutils` (always present) |
| `awk` | computing KB / MB / GB | `gawk` / `mawk` / BSD `awk` (always present) |
| `mktemp`, `rm`, `date` | temp file for `find -print0`, deletion, timestamps | `coreutils` |

### Optional

| Tool | Enables |
|------|---------|
| `sort -z` | not used — the script relies on a bash‑only sort to stay portable |

There is nothing to install beyond `bash` itself. On minimal containers (e.g. `alpine`, `busybox`), the script still works as long as `bash`, `find`, `stat`, `sort`, and `awk` are present:

```bash
# Alpine
apk add bash findutils coreutils gawk

# Debian / Ubuntu — already present in the base image
sudo apt-get install -y findutils coreutils gawk
```

### Platform notes

| Platform | Notes |
|----------|-------|
| **Linux** | GNU `stat -c %s`, GNU `find -mtime +N`. Fully supported. |
| **macOS / BSD** | BSD `stat -f %z` is used automatically as a fallback. `find -mtime +N` semantics match GNU (`N+1` days or more). Fully supported. |
| **WSL** | Same as Linux. |
| **Git Bash / MSYS2** | Works with the bundled GNU tools. |
| **Termux (Android)** | Works — `find`, `stat`, `awk` from `coreutils` / `findutils`. Note that Termux's `/sdcard` is often not writable through standard `rm`; the per‑file failure is reported. |

---

## 3. Usage

### 3.1 Interactive walkthrough

```bash
old2rm
```

On first run you are asked to pick a language (saved to `~/.config/old2rm/lang`). Then the banner is printed and you are guided through:

```
Directory to clean: ~/Downloads
```

Then the age menu appears:

```
══════════════════════════════════════════════════════════════
How old must files be to be deleted?
══════════════════════════════════════════════════════════════
   1) 1 day
   2) 2 days
   3) 3 days
   4) 7 days (1 week)
   5) 14 days (2 weeks)
   6) 30 days (1 month)
   7) 90 days (3 months)
   8) Custom number of days...
Select>
```

After choosing, the scan runs and the plan is printed:

```
🔍 Scanning /home/me/Downloads for files older than 30 days...
══════════════════════════════════════════════════════════════
📋 Files to delete (3):
══════════════════════════════════════════════════════════════
  - /home/me/Downloads/old-report.pdf (2.4 MB)
  - /home/me/Downloads/backup.tar.gz (120.1 MB)
  - /home/me/Downloads/notes.txt (1.2 KB)

Total size to free: 122.5 MB

Proceed and delete these files? [Y/n]
```

Answer `y` to delete, `n` (or Enter with anything not starting with `y`/`Y`) to abort.

### 3.2 Pass the target directory on the command line

```bash
old2rm ~/Downloads
old2rm /var/log/myapp
old2rm ./build
```

Only the directory is taken as a positional argument. Everything after `--` is treated as the directory (useful for paths starting with `-`):

```bash
old2rm -- -weird-dir
```

The directory must exist; if it does not, the script exits with `Directory not found: …`.

### 3.3 Pass the age on the command line

```bash
old2rm --days 7 ~/Downloads
old2rm -d 30 /var/log/myapp
old2rm -d 1 /tmp
```

`--days` accepts a **positive integer between 1 and 3650**. Anything else — `0`, negative, `abc`, `99999999999` — is rejected with:

```
Invalid number of days: 0 (must be a positive integer, 1-3650).
```

When `--days` is passed, the age menu is skipped.

### 3.4 Dry run

Preview the plan without deleting anything:

```bash
old2rm --dry-run --days 7 ~/Downloads
old2rm -n -d 30 /var/log
```

The plan is printed, then the script exits with `--dry-run: no files were deleted.`. A log is still written to `~/.local/state/old2rm/` — useful for inspecting what a future real run would have done.

> **Tip:** run `--dry-run` first whenever you are deleting from a directory you have not cleaned before.

### 3.5 Force mode

Skip the confirmation prompt after the plan:

```bash
old2rm --force --days 7 ~/Downloads
old2rm -f -d 30 /var/log
```

`--force` does **not** skip the age menu (use `--days` for that) and does **not** disable the dangerous‑target guard. It only auto‑answers `Proceed and delete these files? [Y/n]`.

### 3.6 CLI options

```
Usage: old2rm [options] [directory]

  -d, --days N        Delete files older than N days (skips the age menu)
  -n, --dry-run       Show what would be deleted; make no changes
  -f, --force         Skip confirmation prompt
  -l, --lang en|ru    Interface language: for Russian type '--lang ru'
      --debug         Enable 'set -x' for troubleshooting
  -h, --help          Show help and exit 0
```

### 3.7 Language control

```bash
old2rm --lang en            # force English
old2rm --lang ru            # force Russian
old2rm -l ru                # short form
old2rm --lang=ru            # --lang=… form is also accepted
```

The chosen language is written to `~/.config/old2rm/lang` and reused on subsequent runs. Delete that file to be prompted again. An invalid value exits with `invalid language: xx (expected 'en' or 'ru')`.

### 3.8 How "older than N days" is interpreted

`old2rm` uses `find -type f -mtime +M`, where `M` is chosen so that:

| `--days N` | `find` argument | What it matches |
|------------|-----------------|-----------------|
| `1` | `-mtime +0` | files modified **more than 24 hours ago** |
| `2` | `-mtime +1` | files modified **more than 48 hours ago** |
| `7` | `-mtime +6` | files modified **more than 7 days ago** |
| `30` | `-mtime +29` | files modified **more than 30 days ago** |

In other words, `--days N` means "N or more whole days old", consistent with how most people read "older than N days".

`find`'s `-mtime` uses the file's **modification time** (`mtime`). Access time (`atime`) and change time (`ctime`) are **not** considered.

### 3.9 The dangerous‑target guard

`old2rm` refuses to run on any of the following exact paths:

```
/  /home  /usr  /var  /etc  /opt  /root  /Users  $HOME
```

and on **any ancestor of `$HOME`**. For example, if `$HOME` is `/home/alice`, then:

- `/home/alice` → **refused** (matches `$HOME`)
- `/home` → **refused** (ancestor of `$HOME`)
- `/` → **refused** (ancestor of `$HOME`)
- `/home/alice/Downloads` → allowed (subdirectory of `$HOME`)
- `/var/log/myapp` → allowed (not a system root and not an ancestor of `$HOME`)

Refusal prints:

```
Refusing to scan /home — it is too broad a target. Choose a subdirectory instead.
```

and exits without scanning anything.

### 3.10 What happens when `find` cannot traverse a subdirectory

`find` exits non‑zero if it hits a permission error, an I/O error, or a broken symlink loop somewhere in the tree. In that case `old2rm` prints:

```
Failed to scan /some/dir (permission denied or I/O error).
```

and **continues with whatever files it did manage to read**. The plan is shown and the run proceeds normally. If nothing could be read, the plan is empty and the script exits with `No files older than N days found in …`.

### 3.11 Filenames with spaces, newlines, and other oddities

`old2rm` uses `find -print0` and reads entries with `IFS= read -r -d ''`. This means filenames containing:

- spaces (`my file.txt`)
- newlines (`weird\nname.txt`)
- leading/trailing whitespace
- tabs, quotes, backslashes

are all handled correctly. The plan lists them as‑is and `rm -f -- "$file"` deletes exactly that path.

### 3.12 The log file

Every run that reaches the deletion stage (including `--dry-run`) writes a log to:

```
~/.local/state/old2rm/old2rm_YYYYMMDD_HHMMSS.log
```

The log contains:

```
old2rm log
timestamp: Wed Dec 30 12:00:00 UTC 2026
target: /home/me/Downloads
days: 30
dry_run: 0
total_bytes: 128477184
planned: 3
deleted: 3
failed: 0
---
2458624    /home/me/Downloads/old-report.pdf
125944320  /home/me/Downloads/backup.tar.gz
1229       /home/me/Downloads/notes.txt
```

Each line after `---` is `<size_in_bytes>\t<full_path>`. The path the log was written to is printed at the end of the run:

```
Log written to /home/me/.local/state/old2rm/old2rm_20261230_120000.log
```

The log directory is created automatically if it does not exist. If it cannot be created (e.g. `$HOME` is read‑only), the failure is silent and the run still completes.

### 3.13 Example: clean `/tmp` files older than 7 days

```bash
$ old2rm -d 7 /tmp
🔍 Scanning /tmp for files older than 7 days...
══════════════════════════════════════════════════════════════
📋 Files to delete (4):
══════════════════════════════════════════════════════════════
  - /tmp/build-cache.tar.gz (48.3 MB)
  - /tmp/session-12345.log (12.1 KB)
  - /tmp/tmp.a1b2c3 (4.0 KB)
  - /tmp/old-core-dump (102.4 MB)

Total size to free: 150.7 MB

Proceed and delete these files? [Y/n] y
🗑️  Deleting files...
✓ removed /tmp/build-cache.tar.gz
✓ removed /tmp/session-12345.log
✓ removed /tmp/tmp.a1b2c3
✓ removed /tmp/old-core-dump
✅ Deleted 4 of 4 file(s), freed 150.7 MB.
Log written to /home/me/.local/state/old2rm/old2rm_20261230_120000.log
✅ Done.
```

### 3.14 Example: preview first, then delete

```bash
# Preview
old2rm --dry-run --days 30 ~/Downloads

# If the plan looks right, run again without --dry-run
old2rm --days 30 ~/Downloads
```

### 3.15 Example: scripted cleanup with `--force`

```bash
# In a cron job or CI script
old2rm --force --days 90 /var/log/myapp
```

`--force` skips the confirmation. The dangerous‑target guard, the plan print, and the log write all still happen.

### 3.16 Using `old2rm` from other scripts

Because the directory and days can both be supplied on the command line, `old2rm` is fully usable in scripts when combined with `--force`:

```bash
#!/usr/bin/env bash
set -euo pipefail

for dir in ~/Downloads ~/tmp ~/projects/old; do
  [ -d "$dir" ] || continue
  old2rm --force --days 30 "$dir"
done
```

You can also parse the log file to audit what was deleted:

```bash
ls -t ~/.local/state/old2rm/*.log | head -1 | xargs cat
```

### 3.17 Troubleshooting

| Symptom | Fix |
|---------|-----|
| `Directory not found: /path` | The directory does not exist. Check the path and try again. |
| `Refusing to scan /home — it is too broad a target.` | You are trying to run on a system root or an ancestor of `$HOME`. Choose a subdirectory instead. |
| `Invalid number of days: 0 (must be a positive integer, 1-3650).` | The `--days` value must be an integer between 1 and 3650. |
| `stdin is not a TTY; pass --days and a directory explicitly` | You piped into `old2rm` (or ran it without a terminal) and did not pass both `--days` and a directory. Either run interactively or pass both arguments. |
| `Failed to scan /some/dir (permission denied or I/O error).` | `find` hit a permission error somewhere in the tree. The script continues with what it could read. To see which subdirectories fail, run `find /some/dir -type f -mtime +N` directly. |
| `⛔️ could not remove: /path` | `rm` failed — usually a permissions issue (the file is owned by another user) or the filesystem is read‑only. Fix the permissions and re‑run. |
| `✨ No files older than 30 days found in /path.` | Nothing to delete. The script exits without writing a log. |
| `WARN: missing RU translations for: …` on stderr | A message key exists in one language table but not the other. Harmless; the key falls back to its literal name. Please open an issue. |

### 3.18 Design notes

- **Why `-print0` + temp file?** Bash variables cannot hold NUL bytes. Capturing `find -print0` into a variable would silently drop the separators and concatenate all paths into one. Writing to a temp file keeps NUL separators intact and lets `while IFS= read -r -d ''` parse them safely.
- **Why a bash‑only sort?** `sort -z` is GNU‑specific; macOS/BSD `sort` may not support it. The script sorts the display order with a portable `for` loop piped through plain `sort`, keeping the index mapping to `FILE_SIZES`.
- **Why refuse `$HOME`?** Running `old2rm` on the whole home directory is almost always a mistake; the guard forces you to point at a subdirectory where you can reason about the contents.
- **Why write a log even for `--dry-run`?** So a future real run has a baseline to compare against, and so audit trails exist for compliance.

### 3.19 Relationship to the other tools in this org

`old2rm` is one of several small Bash utilities by the same author:

| Tool | What it does |
|------|--------------|
| **`old2rm`** (this) | Delete files older than N days, safely |
| [`mktermx`](https://github.com/al-sapsan/mktermx) | Termux workflow setup (Zsh, Vim, Neovim, embedded/robotics tools) |
| [`mkprj`](https://github.com/al-sapsan/mkprj) | Language project scaffolding (Bash, C, C++, Python, Rust) |
| [`mkrepo`](https://github.com/al-sapsan/mkrepo) | Git repository scaffolding |
| [`aud4sec`](https://github.com/al-sapsan/aud4sec) | Security audit for compiled dynamic libraries |

`old2rm` is the only one that **destroys data** — which is why it goes to extra lengths with the plan, the confirmation prompt, the dangerous‑target guard, and the log.

---

## Version & author

- **Version:** 2.3 (updated 2026-12-30)
- **Author:** Oleg Sokolov (Al\`Sapsan) — [github.com/al-sapsan](https://github.com/al-sapsan)

## License

MIT License — see the header of `old2rm.sh` for the full notice.

```
SPDX-License-Identifier: MIT
Copyright (c) 2026 Oleg Sokolov (Al`Sapsan)
```
---
---

## Русская версия

Вот полная русская версия README — структура, кодовые блоки, таблицы и примеры вывода сохранены как есть, переведены только описательные тексты.

---

# old2rm

Безопасно удаляет файлы старше N дней из выбранного каталога — с планом, запросом подтверждения, режимом сухого запуска (dry-run) и логом всего, что было удалено.

`old2rm` находит файлы в целевом каталоге, которые старше N дней, выводит **план** того, что собирается удалить (с размерами и суммой), запрашивает подтверждение, а затем удаляет их по одному. Он отказывается работать с опасными целями (`/`, `$HOME`, системные каталоги), поддерживает нумерованное меню возраста с произвольным значением и после каждого запуска пишет лог с меткой времени в `~/.local/state/old2rm/`. Интерфейс двуязычный (**English / Русский**), выбор языка сохраняется между запусками.

---

## 0. Для чего нужен этот скрипт

`old2rm` — **безопасный фронтенд к `find -mtime` + `rm`**. Он превращает двухшаговый танец «сначала посмотри, потом удали» в один управляемый диалог, где вы всегда видите ровно то, что сейчас исчезнет, сколько места это освободит и где хранится запись об удалении.

### Что делает каждый запуск

1. **Спрашивает целевой каталог** (или принимает его позиционным аргументом). Ведущий `~` раскрывается.
2. **Отказывается работать с опасными целями** — `/`, `/home`, `/usr`, `/var`, `/etc`, `/opt`, `/root`, `/Users`, `$HOME` и любые предки `$HOME`.
3. **Спрашивает возраст файлов** — через нумерованное меню (1, 2, 3, 7, 14, 30, 90 дней или произвольное число 1–3650), если не передан `--days`.
4. **Сканирует** через `find -type f -mtime +N`, используя `-print0`, чтобы имена файлов с пробелами и переводами строк выжили.
5. **Выводит план** — каждый подходящий файл с размером, отсортированный по пути, плюс итог в Б / КБ / МБ / ГБ.
6. **Запрашивает подтверждение** (пропускается с `--force`, сокращается `--dry-run`).
7. **Удаляет файлы по одному**, сообщая об успехе или сбое каждого, и считает, сколько удалено и сколько места освобождено.
8. **Пишет лог** в `~/.local/state/old2rm/old2rm_YYYYMMDD_HHMMSS.log` с меткой времени, целью, числом дней, запланированным количеством, удалённым, сбойным и размерами по каждому файлу.
9. **Выводит `✅ Done.`**

Скрипт намеренно консервативен: **никогда не удаляет, не показав сначала план**, **никогда не запускается на системных корнях**, **выживает при ошибках прав `find`** (предупреждает и продолжает с тем, что удалось прочитать) и **записывает, что сделал**.

### Чего он _не_ делает

- **Не** углубляется в каталоги, чей возраст совпал — удаляются только обычные файлы (`find -type f`). Пустые оставшиеся каталоги не удаляются.
- **Не** удаляет симлинки, сокеты и файлы устройств.
- **Не** следует по симлинкам.
- **Не** предлагает корзину/откат — удаление окончательно (`rm -f`). Если хотите предпросмотр, используйте `--dry-run`.

---

## 1. Установка

### Обычная установка

```bash
# 1. Клонируйте (или скопируйте скрипт рядом со своим проектом)
git clone https://github.com/al-sapsan/old2rm.git
cd old2rm

# 2. Сделайте исполняемым
chmod +x old2rm.sh

# 3. Добавьте на PATH, чтобы запускать по имени
#    (на уровне пользователя, без root)
mkdir -p ~/.local/bin
mv old2rm.sh ~/.local/bin/old2rm

# 4. Убедитесь, что ~/.local/bin есть на PATH (если ещё нет)
export PATH="$HOME/.local/bin:$PATH"
# → добавьте строку выше в ~/.bashrc или ~/.zshrc для постоянства
```

После этого инструмент вызывается так:

```bash
old2rm
```

### Переименование скрипта для запуска по имени

Скрипт имеет шебанг `#!/usr/bin/env bash` и не зависит от собственного имени файла, поэтому суффикс `.sh` — чисто косметика. Все эти варианты равнозначны:

```bash
# На уровне пользователя
mv old2rm.sh ~/.local/bin/old2rm

# На уровне системы (нужен root)
sudo install -m 0755 old2rm.sh /usr/local/bin/old2rm

# Внутри проекта — запуск как ./old2rm
mv old2rm.sh ./old2rm && chmod +x ./old2rm && ./old2rm --help
```

На Windows (Git Bash / MSYS2 / WSL) шаги те же.

### Удаление

```bash
rm ~/.local/bin/old2rm
rm -f ~/.config/old2rm/lang                 # опционально — удаляет сохранённый язык
rm -rf ~/.local/state/old2rm                # опционально — удаляет все записанные логи
```

---

## 2. Зависимости

`old2rm` использует только инструменты, которые есть в каждой Unix-подобной системе. Ничего дополнительного не требуется.

### Обязательные

|Инструмент|Назначение|Пакет|
|---|---|---|
|`bash` ≥ 4.3|сам скрипт (ассоциативные массивы, `${var//}`)|обычно предустановлен|
|`find`|перечисление файлов старше N дней|`findutils` (есть всегда)|
|`stat`|размер каждого файла (GNU `stat -c`, BSD `stat -f`)|`coreutils` (есть всегда)|
|`sort`|сортировка плана по пути|`coreutils` (есть всегда)|
|`awk`|вычисление КБ / МБ / ГБ|`gawk` / `mawk` / BSD `awk` (есть всегда)|
|`mktemp`, `rm`, `date`|временный файл для `find -print0`, удаление, метки времени|`coreutils`|

### Опциональные

|Инструмент|Что даёт|
|---|---|
|`sort -z`|не используется — скрипт опирается на сортировку средствами bash, чтобы оставаться переносимым|

Ставить ничего, кроме самого `bash`, не нужно. На минимальных контейнерах (например, `alpine`, `busybox`) скрипт всё равно работает, пока присутствуют `bash`, `find`, `stat`, `sort` и `awk`:

```bash
# Alpine
apk add bash findutils coreutils gawk

# Debian / Ubuntu — уже есть в базовом образе
sudo apt-get install -y findutils coreutils gawk
```

### Примечания по платформам

|Платформа|Примечания|
|---|---|
|**Linux**|GNU `stat -c %s`, GNU `find -mtime +N`. Полностью поддерживается.|
|**macOS / BSD**|BSD `stat -f %z` автоматически используется как откат. Семантика `find -mtime +N` совпадает с GNU (N+1 день и старше). Полностью поддерживается.|
|**WSL**|То же, что Linux.|
|**Git Bash / MSYS2**|Работает с входящими в комплект GNU-инструментами.|
|**Termux (Android)**|Работает — `find`, `stat`, `awk` из `coreutils` / `findutils`. Учтите, что `/sdcard` в Termux часто недоступен для записи через стандартный `rm`; сбой по каждому файлу будет отражён в отчёте.|

---

## 3. Использование

### 3.1 Интерактивный сценарий

```bash
old2rm
```

При первом запуске предлагается выбрать язык (сохраняется в `~/.config/old2rm/lang`). Затем выводится баннер, и вас ведут по шагам:

```
Directory to clean: ~/Downloads
```

Затем появляется меню возраста:

```
══════════════════════════════════════════════════════════════
How old must files be to be deleted?
══════════════════════════════════════════════════════════════
   1) 1 day
   2) 2 days
   3) 3 days
   4) 7 days (1 week)
   5) 14 days (2 weeks)
   6) 30 days (1 month)
   7) 90 days (3 months)
   8) Custom number of days...
Select>
```

После выбора запускается сканирование, и выводится план:

```
🔍 Scanning /home/me/Downloads for files older than 30 days...
══════════════════════════════════════════════════════════════
📋 Files to delete (3):
══════════════════════════════ English user-visible strings I deliberately kept in English:

1. All code blocks and program output blocks — these are literal output of the script (`Files to delete`, `Proceed and delete these files? [Y/n]`, `Log written to`, `✅ Done.`, etc.)
2. Section numbers, section structure
3. Code comments inside bash examples

What I translated:

1. All headings and body text
2. Table content
3. Design notes
4. Relationship section
5. Everything descriptive
```

Мой перевод прервался посреди блока кода. Даю исправленную, полную версию с этого места.

Затем выводится план:

```
🔍 Scanning /home/me/Downloads for files older than 30 days...
══════════════════════════════════════════════════════════════
📋 Files to delete (3):
══════════════════════════════════════════════════════════════
  - /home/me/Downloads/old-report.pdf (2.4 MB)
  - /home/me/Downloads/backup.tar.gz (120.1 MB)
  - /home/me/Downloads/notes.txt (1.2 KB)

Total size to free: 122.5 MB

Proceed and delete these files? [Y/n]
```

Ответ `y` — удалить, `n` (или Enter с чем угодно, не начинающимся с `y`/`Y`) — отменить.

### 3.2 Передача целевого каталога в командной строке

```bash
old2rm ~/Downloads
old2rm /var/log/myapp
old2rm ./build
```

Позиционным аргументом принимается только каталог. Всё после `--` трактуется как каталог (удобно для путей, начинающихся с `-`):

```bash
old2rm -- -weird-dir
```

Каталог должен существовать; иначе скрипт завершится с сообщением `Directory not found: …`.

### 3.3 Передача возраста в командной строке

```bash
old2rm --days 7 ~/Downloads
old2rm -d 30 /var/log/myapp
old2rm -d 1 /tmp
```

`--days` принимает **положительное целое от 1 до 3650**. Всё остальное — `0`, отрицательные, `abc`, `99999999999` — отклоняется с сообщением:

```
Invalid number of days: 0 (must be a positive integer, 1-3650).
```

Когда передан `--days`, меню возраста пропускается.

### 3.4 Сухой запуск (dry run)

Предпросмотр плана без удаления чего-либо:

```bash
old2rm --dry-run --days 7 ~/Downloads
old2rm -n -d 30 /var/log
```

План выводится, затем скрипт завершается сообщением `--dry-run: no files were deleted.`. Лог всё равно записывается в `~/.local/state/old2rm/` — удобно, чтобы посмотреть, что сделает будущий настоящий запуск.

> **Совет:** сначала запускайте `--dry-run`, когда чистите каталог, который раньше не чистили.

### 3.5 Режим force

Пропуск запроса подтверждения после плана:

```bash
old2rm --force --days 7 ~/Downloads
old2rm -f -d 30 /var/log
```

`--force` **не** пропускает меню возраста (для этого есть `--days`) и **не** отключает защиту от опасных целей. Он лишь автоматически отвечает `Proceed and delete these files? [Y/n]`.

### 3.6 Опции командной строки

```
Usage: old2rm [options] [directory]

  -d, --days N        Удалять файлы старше N дней (пропускает меню возраста)
  -n, --dry-run       Показать, что будет удалено; ничего не менять
  -f, --force         Пропустить запрос подтверждения
  -l, --lang en|ru    Язык интерфейса: для русского введите '--lang ru'
      --debug         Включить 'set -x' для диагностики
  -h, --help          Показать справку и выйти со статусом 0
```

### 3.7 Управление языком

```bash
old2rm --lang en            # принудительно английский
old2rm --lang ru            # принудительно русский
old2rm -l ru                # короткая форма
old2rm --lang=ru            # форма --lang=… тоже поддерживается
```

Выбранный язык записывается в `~/.config/old2rm/lang` и используется при последующих запусках. Удалите этот файл, чтобы снова был предложен выбор. Недопустимое значение завершает работу с ошибкой `invalid language: xx (expected 'en' or 'ru')`.

### 3.8 Как трактуется «старше N дней»

`old2rm` использует `find -type f -mtime +M`, где `M` подбирается так:

|`--days N`|Аргумент `find`|Что подходит|
|---|---|---|
|`1`|`-mtime +0`|файлы, изменённые **более 24 часов назад**|
|`2`|`-mtime +1`|файлы, изменённые **более 48 часов назад**|
|`7`|`-mtime +6`|файлы, изменённые **более 7 дней назад**|
|`30`|`-mtime +29`|файлы, изменённые **более 30 дней назад**|

Иначе говоря, `--days N` означает «N целых дней и старше» — как обычно и понимают «старше N дней».

`find` использует **время модификации** файла (`mtime`). Время доступа (`atime`) и время изменения метаданных (`ctime`) **не** учитываются.

### 3.9 Защита от опасных целей

`old2rm` отказывается работать со следующими точными путями:

```
/  /home  /usr  /var  /etc  /opt  /root  /Users  $HOME
```

и с **любым предком `$HOME`**. Например, если `$HOME` — это `/home/alice`, то:

- `/home/alice` → **отказ** (совпадает с `$HOME`)
- `/home` → **отказ** (предок `$HOME`)
- `/` → **отказ** (предок `$HOME`)
- `/home/alice/Downloads` → разрешено (подкаталог `$HOME`)
- `/var/log/myapp` → разрешено (не системный корень и не предок `$HOME`)

При отказе выводится:

```
Refusing to scan /home — it is too broad a target. Choose a subdirectory instead.
```

и скрипт завершается, ничего не сканируя.

### 3.10 Что происходит, когда `find` не может пройти в подкаталог

`find` завершается с ненулевым кодом, если упирается в ошибку прав, ошибку ввода-вывода или петлю битых симлинков где-то в дереве. В этом случае `old2rm` выводит:

```
Failed to scan /some/dir (permission denied or I/O error).
```

и **продолжает с теми файлами, которые всё же удалось прочитать**. План показывается, и запуск идёт в обычном порядке. Если не удалось прочитать ничего, план пуст, а скрипт завершается сообщением `No files older than N days found in …`.

### 3.11 Имена файлов с пробелами, переводами строк и прочими странностями

`old2rm` использует `find -print0` и читает записи через `IFS= read -r -d ''`. Это значит, что имена файлов, содержащие:

- пробелы (`my file.txt`)
- переводы строк (`weird\nname.txt`)
- пробелы в начале и конце
- табуляции, кавычки, обратные слеши

— все обрабатываются корректно. План перечисляет их как есть, а `rm -f -- "$file"` удаляет ровно этот путь.

### 3.12 Файл лога

Каждый запуск, дошедший до этапа удаления (включая `--dry-run`), пишет лог в:

```
~/.local/state/old2rm/old2rm_YYYYMMDD_HHMMSS.log
```

Лог содержит:

```
old2rm log
timestamp: Wed Dec 30 12:00:00 UTC 2026
target: /home/me/Downloads
days: 30
dry_run: 0
total_bytes: 128477184
planned: 3
deleted: 3
failed: 0
---
2458624    /home/me/Downloads/old-report.pdf
125944320  /home/me/Downloads/backup.tar.gz
1229       /home/me/Downloads/notes.txt
```

Каждая строка после `---` — это `<размер_в_байтах>\t<полный_путь>`. Путь, куда записан лог, выводится в конце запуска:

```
Log written to /home/me/.local/state/old2rm/old2rm_20261230_120000.log
```

Каталог логов создаётся автоматически при отсутствии. Если его не удаётся создать (например, `$HOME` только для чтения), сбой происходит молча, и запуск всё равно завершается.

### 3.13 Пример: чистка `/tmp` старше 7 дней

```bash
$ old2rm -d 7 /tmp
🔍 Scanning /tmp for files older than 7 days...
══════════════════════════════════════════════════════════════
📋 Files to delete (4):
══════════════════════════════════════════════════════════════
  - /tmp/build-cache.tar.gz (48.3 MB)
  - /tmp/session-12345.log (12.1 KB)
  - /tmp/tmp.a1b2c3 (4.0 KB)
  - /tmp/old-core-dump (102.4 MB)

Total size to free: 150.7 MB

Proceed and delete these files? [Y/n] y
🗑️  Deleting files...
✓ removed /tmp/build-cache.tar.gz
✓ removed /tmp/session-12345.log
✓ removed /tmp/tmp.a1b2c3
✓ removed /tmp/old-core-dump
✅ Deleted 4 of 4 file(s), freed 150.7 MB.
Log written to /home/me/.local/state/old2rm/old2rm_20261230_120000.log
✅ Done.
```

### 3.14 Пример: сначала предпросмотр, потом удаление

```bash
# Предпросмотр
old2rm --dry-run --days 30 ~/Downloads

# Если план выглядит правильно, запустите снова без --dry-run
old2rm --days 30 ~/Downloads
```

### 3.15 Пример: очистка по скрипту с `--force`

```bash
# В cron-задаче или CI-скрипте
old2rm --force --days 90 /var/log/myapp
```

`--force` пропускает подтверждение. Защита от опасных целей, вывод плана и запись лога при этом всё равно выполняются.

### 3.16 Использование `old2rm` из других скриптов

Поскольку каталог и число дней можно передать в командной строке, `old2rm` полностью пригоден для скриптов в связке с `--force`:

```bash
#!/usr/bin/env bash
set -euo pipefail

for dir in ~/Downloads ~/tmp ~/projects/old; do
  [ -d "$dir" ] || continue
  old2rm --force --days 30 "$dir"
done
```

Можно также парсить файл лога, чтобы провести аудит удалённого:

```bash
ls -t ~/.local/state/old2rm/*.log | head -1 | xargs cat
```

### 3.17 Устранение неполадок

|Симптом|Решение|
|---|---|
|`Directory not found: /path`|Каталог не существует. Проверьте путь и попробуйте снова.|
|`Refusing to scan /home — it is too broad a target.`|Вы пытаетесь запустить скрипт на системном корне или предке `$HOME`. Выберите подкаталог вместо этого.|
|`Invalid number of days: 0 (must be a positive integer, 1-3650).`|Значение `--days` должно быть целым числом от 1 до 3650.|
|`stdin is not a TTY; pass --days and a directory explicitly`|Вы передали что-то в `old2rm` через пайп (или запустили без терминала) и не задали ни `--days`, ни каталог. Запустите интерактивно либо передайте оба аргумента.|
|`Failed to scan /some/dir (permission denied or I/O error).`|`find` упёрся в ошибку прав где-то в дереве. Скрипт продолжает с тем, что смог прочитать. Чтобы увидеть, какие подкаталоги не читаются, запустите `find /some/dir -type f -mtime +N` напрямую.|
|`⛔️ could not remove: /path`|Упал `rm` — обычно проблема прав (файл принадлежит другому пользователю) или файловая система только для чтения. Исправьте права и перезапустите.|
|`✨ No files older than 30 days found in /path.`|Удалять нечего. Скрипт завершается без записи лога.|
|`WARN: missing RU translations for: …` в stderr|Ключ сообщения есть в одной языковой таблице, но отсутствует в другой. Безвредно; ключ отобразится своим буквальным именем. Пожалуйста, создайте issue.|

### 3.18 Примечания к дизайну

- **Почему `-print0` + временный файл?** Переменные bash не могут хранить NUL-байты. Захват `find -print0`в переменную тихо потерял бы разделители и склеил бы все пути в один. Запись во временный файл сохраняет NUL-разделители и позволяет `while IFS= read -r -d ''` разбирать их безопасно.
- **Почему сортировка только на bash?** `sort -z` специфичен для GNU; `sort` в macOS/BSD может его не поддерживать. Скрипт сортирует порядок отображения переносимым циклом `for` через обычный `sort`, сохраняя маппинг индексов в `FILE_SIZES`.
- **Почему отказ от `$HOME`?** Запуск `old2rm` на всём домашнем каталоге почти всегда ошибка; защита заставляет указать подкаталог, содержимое которого вы можете осмыслить.
- **Почему лог пишется даже для `--dry-run`?** Чтобы у будущего настоящего запуска была база для сравнения, и чтобы существовал аудиторский след.

### 3.19 Связь с другими инструментами этой организации

`old2rm` — одна из нескольких небольших Bash-утилит того же автора:

|Инструмент|Что делает|
|---|---|
|**`old2rm`** (этот)|Безопасное удаление файлов старше N дней|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mktermx`](https://github.com/al-sapsan/mktermx)|настройка Termux-workflow (Zsh, Vim, Neovim, embedded/робототехника)|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mkprj`](https://github.com/al-sapsan/mkprj)|каркасы языковых проектов (Bash, C, C++, Python, Rust)|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mkrepo`](https://github.com/al-sapsan/mkrepo)|каркасы Git-репозиториев|
|[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`aud4sec`](https://github.com/al-sapsan/aud4sec)|аудит безопасности скомпилированных динамических библиотек|

`old2rm` — единственная утилита серии, которая **уничтожает данные**, — потому и обставлена с запасом: план, запрос подтверждения, защита от опасных целей и лог.

---

## Версия и автор

- **Версия:** 2.3 (обновлено 30.12.2026)
- **Автор:** Oleg Sokolov (Al`Sapsan) — [![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)github.com/al-sapsan](https://github.com/al-sapsan)

## Лицензия

Лицензия MIT — полный текст в шапке файла `old2rm.sh`.

```
SPDX-License-Identifier: MIT
Copyright (c) 2026 Oleg Sokolov (Al`Sapsan)
```

---

Привычные два замечания, но с одной оговоркой по моей ошибке: первый черновик ответа оборвался посреди блока кода §3.1 — в этом сообщении переведён весь документ целиком, от заголовка до лицензии, так что пользуйтесь этой версией.

1. **Весь вывод программы** (`Directory to clean:`, `How old must files be…`, `Files to delete`, `Proceed and delete these files?`, `✓ removed`, `Log written to`, `✅ Done.` и т. д.) оставлен в оригинале — это дословные строки скрипта. Если скрипт умеет показывать их по-русски, блоки примеров можно заменить русскими копиями, но тогда они обязаны совпадать с реальным поведением байт в байт.
2. **Комментарии в кодовых блоках** (например, `# Preview`, `# If the plan looks right, run again without --dry-run`, `# In a cron job or CI script`) я перевёл, так как это текст README-шника, а не вывод программы. Если они вам важны в оригинале — верните.

Шестой README в серии. Если есть ещё — присылайте; предложение про сборку всех переводов в `README.ru.md`с перекрёстными ссылками по-прежнему в силе.
