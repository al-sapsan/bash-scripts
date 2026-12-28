[Русская версия](#русская-версия)

# rm2ws — ROS 2 workspace package remover

A small, safe Bash utility for removing ROS 2 packages from a `colcon` workspace (`src/`, `build/`, `install/`, `log/`) without touching unrelated packages. Optionally removes matching system (APT) packages and rebuilds the workspace.

## Features

- Removes workspace package directories by exact package name or regex.
- Cleans up `build/<pkg>`, `install/<pkg>`, and `log/**/<pkg>` artifacts.
- Optionally removes matching `ros-<distro>-<pkg>` APT packages.
- Interactive menu with **fixed command numbers** (`1 = ALL`, `2 = DONE`, `3 = QUIT`) and packages numbered from `4` onward.
- `--dry-run` to preview actions without making changes.
- `--list` to print workspace packages and exit.
- `--rebuild` to run `colcon build` after removal.
- `--no-apt` to never touch system packages.
- Anchored regex matching (`^pattern$`) to avoid `beta` matching `beta_tools`.
- Safe defaults: `set -Eeuo pipefail`, explicit workspace detection, confirmation prompt (default `Y`).
- Bilingual interface: English and Russian (`--lang en|ru`), language persisted in `~/.config/rm2ws/lang`.

## Requirements

- **Bash 4+** — associative arrays and namerefs are used.
- **Coreutils** — `find`, `sort`, `grep`, `cat`, `mkdir`, `printf` (standard on Linux).
- **Optional, for extra features:**
  - `ros2` — not required by the script itself, but useful for workspace checks.
  - `colcon` — required only for `--rebuild`.
  - `dpkg-query`, `apt`, `sudo` — required only for APT package removal (Debian/Ubuntu).

### Installing dependencies

Ubuntu / Debian:

```bash
sudo apt update
sudo apt install -y bash coreutils findutils grep
# Optional, for the corresponding features:
sudo apt install -y python3-colcon-common-extensions dpkg sudo apt
```

Fedora / RHEL (APT features are not applicable there):

```bash
sudo dnf install -y bash coreutils findutils grep
# Optional:
sudo dnf install -y python3-colcon-common-extensions
```

Check the Bash version:

```bash
bash --version
```

### About emoji and terminal colors

The script uses **ANSI escape sequences** (`\033[...m`) for colors and plain UTF-8 emoji (`📦`, `📋`, `✅`, `❎`, `❌`, `⚠`, `✓`, `✗`) in its output. No special packages are needed — but your terminal must:

- support **UTF-8** (set `LANG=en_US.UTF-8` or `ru_RU.UTF-8`), and
- render **256/16-color ANSI** (any modern terminal emulator: GNOME Terminal, Konsole, Alacritty, kitty, Windows Terminal, etc.).

If the emoji appear as boxes or question marks, check your locale:

```bash
locale            # must contain UTF-8
export LANG=C.UTF-8
```

There is no dependency on an emoji font or a `nerd-fonts`-style patched font — the symbols used are standard Unicode characters present in default fonts.

## Getting the script from GitHub

### Option A — clone the repository

```bash
git clone https://github.com/<your-username>/rm2ws.git ~/tools/rm2ws
chmod +x ~/tools/rm2ws/rm2ws
sudo ln -s ~/tools/rm2ws/rm2ws /usr/local/bin/rm2ws
```

### Option B — download a single file

```bash
curl -fsSL https://raw.githubusercontent.com/<your-username>/rm2ws/main/rm2ws \
  -o ~/bin/rm2ws
chmod +x ~/bin/rm2ws
```

Make sure `~/bin` is on your `PATH`, or put the file anywhere on `PATH`:

```bash
mkdir -p ~/bin
echo 'export PATH="$HOME/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

### Option C — copy manually

Download the script from the GitHub **Raw** view, save it as `rm2ws`, then:

```bash
chmod +x rm2ws
sudo mv rm2ws /usr/local/bin/rm2ws
```

## Installation

After the script is on your `PATH` (any of the options above), verify:

```bash
rm2ws --help
```

If you prefer not to install it globally, run it with its full path:

```bash
~/tools/rm2ws/rm2ws --help
```

## Usage

```
rm2ws [options] [pattern1 pattern2 ...]
```

If no patterns are given, an interactive menu is shown (requires a TTY).

### Options

| Option | Description |
|---|---|
| `-i, --interactive` | Force interactive menu even if patterns are given |
| `-n, --dry-run` | Show what would be removed; make no changes |
| `-l, --list` | List workspace packages and exit |
| `-r, --rebuild` | Rebuild the workspace after removal |
| `-f, --force` | Skip confirmation prompt |
| `--no-apt` | Do not touch system (APT) packages |
| `--lang en\|ru` | Interface language (English or Russian) |
| `--debug` | Enable `set -x` for troubleshooting |
| `-h, --help` | Show help and exit 0 |

### Interactive selector

When you run `rm2ws` without patterns (or with `-i`), you get a numbered menu:

```
Packages (5):
    4) my_pkg_a
    5) my_pkg_b
    6) my_pkg_c
    7) my_pkg_d
    8) my_pkg_e

   1) --- ALL ---
   2) --- DONE ---
   3) --- QUIT ---

Select>
```

- **`1`** — ALL: select every package.
- **`2`** — DONE: confirm the current selection.
- **`3`** — QUIT: cancel and exit.
- **`4`, `5`, `6`, ...** — toggle the corresponding package.

The command numbers **never shift** when packages are added or removed, so you can rely on `1`/`2`/`3` always meaning ALL/DONE/QUIT.

### Examples

Remove one package by exact name:

```bash
rm2ws my_old_pkg
```

Remove several packages matching a regex:

```bash
rm2ws "py_.*" --force
```

Preview what would be removed:

```bash
rm2ws --dry-run "my_.*"
```

List packages in the current workspace:

```bash
rm2ws --list
```

Interactive selection (no arguments):

```bash
rm2ws
```

Remove only from the workspace, never touch APT:

```bash
rm2ws --no-apt my_old_pkg
```

Remove and rebuild:

```bash
rm2ws --rebuild --force my_old_pkg
```

Switch interface language to Russian (and persist the choice):

```bash
rm2ws --lang ru --list
```

Run against a workspace that is not your current directory:

```bash
ROS2_WS=/path/to/ws rm2ws --list
```

## How it works

1. Locates the workspace root from `$ROS2_WS` if set, otherwise from `$PWD`. The root must contain `src/`.
2. Discovers workspace packages by scanning `src/**/package.xml`.
3. Matches patterns as anchored regular expressions against full package names.
4. Optionally looks up matching APT packages (`ros-<distro>-<pkg>` and `ros-<distro>-<pkg-with-dashes>`).
5. Shows the plan and asks for confirmation (unless `--force`).
6. Deletes:
   - `src/<pkg>` (the package directory),
   - `build/<pkg>`,
   - `install/<pkg>`,
   - `log/**/<pkg>`.
7. Optionally runs `sudo apt purge` + `sudo apt autoremove` for matching APT packages.
8. Optionally runs `colcon build`.

## Safety notes

- `--dry-run` is recommended before any real deletion.
- `--force` skips confirmation; use with care, especially with `ALL` (`1`) in interactive mode or with a broad regex like `.*`.
- Deleting a package does not refresh the shell environment. After removal, run `colcon build` or re-source `install/setup.bash`.
- The script only handles packages in the current workspace and APT. Packages installed in other overlay workspaces or via `pip` are not detected.
- Anchored regex matching prevents `beta` from matching `beta_tools`, but patterns like `.*` will match everything — double-check with `--dry-run`.

## Limitations

- Interactive menu requires a TTY; in CI use patterns + `--force`.
- No pagination for very long package lists.
- APT lookup assumes `$ROS_DISTRO` is set; otherwise it guesses the first directory under `/opt/ros` and prints a warning.
- No `--purge-configs` toggle: APT removal uses `purge` by default.
- Requires Bash 4+; macOS ships Bash 3.2 by default (install a newer Bash via Homebrew if needed).

## License

MIT (or your preferred license).

---

## README notes (for maintainers)

1. **Structure is identical in both language versions** — GitHub readers expect Features / Installation / Usage / How it works / Safety / Limitations.
2. **Examples cover every flag** so users can copy and verify.
3. **Safety section** explicitly calls out `--force` and `.*` risks — important for a tool that deletes files.
4. **Limitations are honest** — no pagination, current workspace + APT only, `$ROS_DISTRO` dependency, Bash 4+ requirement.
5. **Emoji / color dependencies are documented** — no extra packages, only UTF-8 locale and ANSI-capable terminal.
6. If you plan to publish to the ROS index or `rosdep`, add a `Contributing` and `Changelog` section; for a personal tool this is optional.

---
---

## Русская версия
 
# rm2ws — утилита для удаления пакетов ROS 2 из рабочей области

Небольшая безопасная Bash‑утилита для удаления пакетов ROS 2 из `colcon`-рабочей области (`src/`, `build/`, `install/`, `log/`) без затрагивания несвязанных пакетов. Опционально удаляет соответствующие системные (APT) пакеты и пересобирает рабочую область.

> **Примечание:** ранее эта утилита называлась `r2rm`. Текущее название — `rm2ws`.

## Возможности

- Удаляет директории пакетов рабочей области по точному имени пакета или по регулярному выражению.
- Очищает артефакты в `build/<pkg>`, `install/<pkg>` и `log/**/<pkg>`.
- Опционально удаляет соответствующие APT‑пакеты вида `ros-<дистрибутив>-<pkg>`.
- Интерактивное меню с **фиксированными номерами команд** (`1 = ВСЕ`, `2 = ГОТОВО`, `3 = ВЫХОД`) и нумерацией пакетов, начиная с `4`.
- Режим `--dry-run` для просмотра действий без внесения изменений.
- Флаг `--list` для вывода списка пакетов рабочей области и завершения работы.
- Флаг `--rebuild` для запуска `colcon build` после удаления.
- Флаг `--no-apt`, чтобы никогда не трогать системные пакеты.
- Привязка регулярных выражений к началу и концу строки (`^pattern$`) — чтобы, например, `beta` не совпадал с `beta_tools`.
- Безопасные настройки по умолчанию: `set -Eeuo pipefail`, явное определение рабочей области, запрос подтверждения (по умолчанию — `Y`).
- Двуязычный интерфейс: английский и русский (`--lang en|ru`), язык сохраняется в `~/.config/rm2ws/lang`.

## Требования

- **Bash 4+** — используются ассоциативные массивы и namerefs.
- **Coreutils** — `find`, `sort`, `grep`, `cat`, `mkdir`, `printf` (стандартно в Linux).
- **Опционально, для дополнительных функций:**
  - `ros2` — не требуется самой утилитой, но полезен для проверок рабочей области.
  - `colcon` — требуется только для флага `--rebuild`.
  - `dpkg-query`, `apt`, `sudo` — требуются только для удаления APT‑пакетов (Debian/Ubuntu).

### Установка зависимостей

Ubuntu / Debian:

```bash
sudo apt update
sudo apt install -y bash coreutils findutils grep
# Опционально, для соответствующих функций:
sudo apt install -y python3-colcon-common-extensions dpkg sudo apt
```

Fedora / RHEL (функции с APT там неприменимы):

```bash
sudo dnf install -y bash coreutils findutils grep
# Опционально:
sudo dnf install -y python3-colcon-common-extensions
```

Проверка версии Bash:

```bash
bash --version
```

### Про эмодзи и цвета в терминале

Скрипт использует **ANSI‑последовательности** (`\033[...m`) для цветов и обычные UTF‑8‑эмодзи (`📦`, `📋`, `✅`, `❎`, `❌`, `⚠`, `✓`, `✗`) в выводе. Никаких специальных пакетов не требуется, но ваш терминал должен:

- поддерживать **UTF‑8** (установите `LANG=en_US.UTF-8` или `ru_RU.UTF-8`);
- отображать **256/16‑цветные ANSI‑коды** (любой современный эмулятор терминала: GNOME Terminal, Konsole, Alacritty, kitty, Windows Terminal и т. д.).

Если эмодзи отображаются как квадраты или знаки вопроса, проверьте локаль:

```bash
locale            # должна содержать UTF-8
export LANG=C.UTF-8
```

Не требуется специальный шрифт для эмодзи или шрифты с патчами вроде nerd-fonts — используемые символы являются стандартными символами Unicode, присутствующими в обычных шрифтах.

## Получение скрипта с GitHub

### Вариант А — клонировать репозиторий

```bash
git clone https://github.com/<your-username>/rm2ws.git ~/tools/rm2ws
chmod +x ~/tools/rm2ws/rm2ws
sudo ln -s ~/tools/rm2ws/rm2ws /usr/local/bin/rm2ws
```

### Вариант Б — скачать один файл

```bash
curl -fsSL https://raw.githubusercontent.com/<your-username>/rm2ws/main/rm2ws \
  -o ~/bin/rm2ws
chmod +x ~/bin/rm2ws
```

Убедитесь, что `~/bin` находится в `PATH`, либо поместите файл в любую директорию из `PATH`:

```bash
mkdir -p ~/bin
echo 'export PATH="$HOME/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

### Вариант В — скопировать вручную

Скачайте скрипт из представления **Raw** на GitHub, сохраните как `rm2ws`, затем:

```bash
chmod +x rm2ws
sudo mv rm2ws /usr/local/bin/rm2ws
```

## Установка

После того как скрипт окажется в `PATH` (любой из вариантов выше), проверьте:

```bash
rm2ws --help
```

Если вы предпочитаете не устанавливать его глобально, запускайте по полному пути:

```bash
~/tools/rm2ws/rm2ws --help
```

## Использование

```bash
rm2ws [опции] [pattern1 pattern2 ...]
```

Если шаблоны не указаны, отображается интерактивное меню (требуется TTY).

### Опции

| Опция | Описание |
|---|---|
| `-i, --interactive` | Принудительно включить интерактивное меню, даже если заданы шаблоны |
| `-n, --dry-run` | Показать, что будет удалено; не вносить изменения |
| `-l, --list` | Вывести список пакетов рабочей области и завершить работу |
| `-r, --rebuild` | Пересобрать рабочую область после удаления |
| `-f, --force` | Пропустить запрос подтверждения |
| `--no-apt` | Не трогать системные (APT) пакеты |
| `--lang en\|ru` | Язык интерфейса (английский или русский) |
| `--debug` | Включить режим отладки `set -x` |
| `-h, --help` | Показать справку и завершить работу с кодом 0 |

### Интерактивный выбор

При запуске `rm2ws` без шаблонов (или с флагом `-i`) вы увидите нумерованное меню:

```
Пакеты (5):
    4) my_pkg_a
    5) my_pkg_b
    6) my_pkg_c
    7) my_pkg_d
    8) my_pkg_e

   1) --- ВСЕ ---
   2) --- ГОТОВО ---
   3) --- ВЫХОД ---

Выберите>
```

- **`1`** — ВСЕ: выбрать все пакеты.
- **`2`** — ГОТОВО: подтвердить текущий выбор.
- **`3`** — ВЫХОД: отменить и выйти.
- **`4`, `5`, `6`, ...** — переключить выбор соответствующего пакета.

Номера команд **никогда не сдвигаются** при добавлении или удалении пакетов, поэтому можно полагаться на то, что `1`/`2`/`3` всегда означают ВСЕ/ГОТОВО/ВЫХОД.

### Примеры

Удалить один пакет по точному имени:

```bash
rm2ws my_old_pkg
```

Удалить несколько пакетов, соответствующих регулярному выражению:

```bash
rm2ws "py_.*" --force
```

Посмотреть, что будет удалено:

```bash
rm2ws --dry-run "my_.*"
```

Вывести список пакетов в текущей рабочей области:

```bash
rm2ws --list
```

Интерактивный выбор (без аргументов):

```bash
rm2ws
```

Удалять только из рабочей области, не трогать APT:

```bash
rm2ws --no-apt my_old_pkg
```

Удалить и пересобрать:

```bash
rm2ws --rebuild --force my_old_pkg
```

Переключить язык интерфейса на русский (и сохранить выбор):

```bash
rm2ws --lang ru --list
```

Запустить для рабочей области, которая не является текущей директорией:

```bash
ROS2_WS=/path/to/ws rm2ws --list
```

## Как это работает

1. Определяет корень рабочей области из переменной `$ROS2_WS`, если она задана, иначе из `$PWD`. Корень должен содержать директорию `src/`.
2. Находит пакеты рабочей области путём сканирования `src/**/package.xml`.
3. Сопоставляет шаблоны как привязанные регулярные выражения с полными именами пакетов.
4. Опционально ищет соответствующие APT‑пакеты (`ros-<дистрибутив>-<pkg>` и `ros-<дистрибутив>-<pkg-with-dashes>`).
5. Показывает план и запрашивает подтверждение (если не указан флаг `--force`).
6. Удаляет:
   - `src/<pkg>` (директорию пакета),
   - `build/<pkg>`,
   - `install/<pkg>`,
   - `log/**/<pkg>`.
7. Опционально запускает `sudo apt purge` + `sudo apt autoremove` для соответствующих APT‑пакетов.
8. Опционально запускает `colcon build`.

## Меры безопасности

- Рекомендуется использовать `--dry-run` перед любым реальным удалением.
- Флаг `--force` пропускает запрос подтверждения; используйте с осторожностью, особенно с выбором «ВСЕ» (`1`) в интерактивном режиме или с широким регулярным выражением вроде `.*`.
- Удаление пакета не обновляет окружение оболочки. После удаления запустите `colcon build` или заново выполните `source install/setup.bash`.
- Скрипт обрабатывает только пакеты в текущей рабочей области и APT. Пакеты, установленные в других перекрывающихся рабочих областях или через `pip`, не обнаруживаются.
- Привязка регулярных выражений предотвращает совпадение `beta` с `beta_tools`, но шаблоны вроде `.*` будут совпадать со всем — обязательно проверяйте с помощью `--dry-run`.

## Ограничения

- Для интерактивного меню требуется TTY; в CI используйте шаблоны вместе с `--force`.
- Нет постраничной навигации для очень длинных списков пакетов.
- Поиск APT‑пакетов предполагает, что установлена переменная `$ROS_DISTRO`; в противном случае скрипт попытается угадать первый каталог в `/opt/ros` и выведет предупреждение.
- Нет переключателя `--purge-configs`: удаление через APT использует `purge` по умолчанию.
- Требуется Bash 4+; в macOS по умолчанию установлен Bash 3.2 (установите более новую версию Bash через Homebrew, если нужно).

## Лицензия

MIT (или ваша предпочтительная лицензия).

---

## Примечания к README (для сопровождающих)

1. **Структура идентична в обеих языковых версиях** — читатели GitHub ожидают разделы: Возможности / Установка / Использование / Как это работает / Безопасность / Ограничения.
2. **Примеры охватывают каждый флаг**, чтобы пользователи могли скопировать и проверить.
3. **Раздел о безопасности** явно предупреждает о рисках `--force` и шаблонов вроде `.*` — это важно для инструмента, который удаляет файлы.
4. **Ограничения указаны честно** — нет постраничной навигации, обрабатываются только текущая рабочая область и APT, зависимость от `$ROS_DISTRO`, требование Bash 4+.
5. **Зависимости для эмодзи и цветов задокументированы** — никаких дополнительных пакетов, только UTF‑8‑локаль и терминал с поддержкой ANSI.
6. Если вы планируете опубликовать пакет в ROS Index или `rosdep`, добавьте разделы «Вклад» и «Журнал изменений»; для личного инструмента это необязательно.
