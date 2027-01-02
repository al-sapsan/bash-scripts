
[Русская версия](#скрипт-conv4num)

# conv4num

Interactive Bash tool for converting numbers between **decimal**, **binary**, and **hexadecimal** formats, with cross‑platform support and a bilingual interface (English / Русский).

`conv4num` shows a numbered menu, validates every input, refuses out‑of‑range values that would overflow 64‑bit arithmetic, and prints results in color. It works on Linux, macOS, WSL, and Git Bash — with or without `bc` installed.

---

## 0. What this script is for

`conv4num` is a small interactive converter for the three number bases developers touch most often:

| Menu option | Conversion |
|-------------|------------|
| 1 | Decimal → Binary **and** Hexadecimal |
| 2 | Binary → Decimal **and** Hexadecimal |
| 3 | Hexadecimal → Decimal **and** Binary |
| 4 | Show system information (`OS`, `arch`, `bc` availability, `Homebrew`) |
| 5 | Exit |

Each conversion:

- **validates** the input against the expected character set (`0-9`, `0-1`, `0-9A-F`);
- **normalizes** case for hex (`deadbeef` → `DEADBEEF`) and strips leading zeros for binary;
- **guards against 64‑bit overflow** *before* doing any arithmetic — values above `9223372036854775807` (2⁶³ − 1) are rejected with a clear error instead of silently wrapping;
- **prints both other representations** in color.

⚠️ It is designed as a **quick reference / teaching tool**, a shell‑prompt helper, or a sanity‑check for bit‑level work — not as a programmatic converter. If you need a machine‑readable converter for scripts, use `printf '%X'`, `$((2#...))`, or `bc` directly.

The interface is bilingual (**English / Русский**) and the choice is persisted between runs.

---

## 1. Installation

### Typical installation

```bash
# 1. Clone (or copy the script next to your project)
git clone https://github.com/al-sapsan/bash-scripts.git
cd bash-scripts/scripts/conv4num

# 2. Make it executable
chmod +x conv4num.sh

# 3. Put it on your PATH so you can call it by name
#    (user-level, no root required)
mkdir -p ~/.local/bin
mv conv4num.sh ~/.local/bin/conv4num

# 4. Ensure ~/.local/bin is on PATH (if it isn't already)
export PATH="$HOME/.local/bin:$PATH"
# → add the line above to ~/.bashrc or ~/.zshrc for persistence
```

After that the tool is invoked as:

```bash
conv4num
```

### Renaming the script to run it by name

The script has a `#!/usr/bin/env bash` shebang and does not depend on its own filename, so the `.sh` suffix is purely cosmetic. Any of these work equally well:

```bash
# User-local
mv conv4num.sh ~/.local/bin/conv4num

# System-wide (needs root)
sudo install -m 0755 conv4num.sh /usr/local/bin/conv4num

# Inside a project — call as ./conv4num
mv conv4num.sh ./conv4num && chmod +x ./conv4num && ./conv4num --help
```

On Windows (Git Bash / MSYS2 / WSL) the same steps apply; only the `bc` availability and `uname` output change (see §2 and §3.7).

### Uninstall

```bash
rm ~/.local/bin/conv4num
rm -f ~/.config/conv4num/lang      # optional — removes the saved language
```

---

## 2. Dependencies

`conv4num` is deliberately minimal. **No dependency is strictly required** — everything works with stock bash on Linux, macOS, WSL, and Git Bash.

### Required

| Tool | Purpose | Package |
|------|---------|---------|
| `bash` ≥ 4.3 | the script itself (associative arrays, `${var//}`) | usually preinstalled |
| `uname` | system‑information screen (option 4) | `coreutils` (always present) |
| `tr`, `printf`, `head` | hex case normalization, formatting | `coreutils` (always present) |

### Optional

| Tool | Enables | Package |
|------|---------|---------|
| `bc` | fast arbitrary‑size binary conversion; otherwise a pure‑bash fallback is used | `bc` |
| `brew` | reported as available in the system‑information screen (macOS only) | Homebrew |

Install `bc` with your package manager:

```bash
# Debian / Ubuntu
sudo apt-get install -y bc

# Fedora / RHEL / CentOS
sudo dnf install -y bc

# Arch / Manjaro
sudo pacman -S --needed bc

# Alpine
sudo apk add bc

# openSUSE
sudo zypper install bc

# macOS (Homebrew) — note: macOS ships BSD bc, so this is often a no-op
brew install bc
```

If `bc` is **not** installed, the script prints a one‑time warning (`bc not found; using built-in conversion.`) and falls back to a pure‑bash decimal→binary loop. Hex→binary and binary→decimal always use bash arithmetic and never need `bc`.

> **Note:** even with `bc` present, `conv4num` still caps inputs at **63 significant bits** so the results from `bc` and from the bash fallback agree. Values above `2⁶³ − 1` are rejected with an overflow message.

---

## 3. Usage

### 3.1 Interactive mode (the only mode)

```bash
conv4num
```

`conv4num` is **interactive only** — it requires a TTY on stdin (`stdin is not a TTY; run interactively` otherwise). ⛔️ There is no “convert one number from the command line” flag; the menu is the interface.

On first run you are asked to pick a language (saved to `~/.config/conv4num/lang`). Then the menu appears:

```
══════════════════════════════════════════════════════════════
📋 🔢 Choose operation
══════════════════════════════════════════════════════════════
  1) Decimal → Binary and Hexadecimal
  2) Binary → Decimal and Hexadecimal
  3) Hexadecimal → Decimal and Binary
  4) ℹ️  Show system information
  5) 🚪 Exit
```

Pick a number and you are prompted for the corresponding value. Invalid input returns you to the menu without losing your place.

### 3.2 Example session

```
Select> 1
Enter a decimal number: 305419896
Binary: 10010001101000110110111001111000
Hexadecimal: 12345678
```

```
Select> 2
Enter a binary number: 1111000010101010
Decimal: 61610
Hexadecimal: F0AA
```

```
Select> 3
Enter a hexadecimal number: deadbeef
Decimal: 3735928559
Binary: 11011110101011011011111011101111
```

### 3.3 CLI options

```
Usage: conv4num [options]

  -l, --lang en|ru    Interface language: for Russian type '--lang ru'
      --debug         Enable 'set -x' for troubleshooting
  -h, --help          Show this help and exit 0
```

The script accepts **no positional arguments** — anything other than a recognized flag fails with `unknown option: … (try --help)`.

### 3.4 Language control

```bash
conv4num --lang en            # force English
conv4num --lang ru            # force Russian
conv4num -l ru                # short form
conv4num --lang=ru            # --lang=… form is also accepted
```

The chosen language is written to `~/.config/conv4num/lang` and reused on subsequent runs. Delete that file to be prompted again. An invalid value exits with `invalid language: xx (expected 'en' or 'ru')`.

### 3.5 Input rules and limits

| Input | Accepted characters | Notes |
|-------|---------------------|-------|
| Decimal | `0-9` | Leading zeros are preserved for range checking; must fit in 63 bits |
| Binary | `0-1` | Leading zeros are stripped before the length check; up to **63 significant bits** |
| Hexadecimal | `0-9`, `A-F` (case‑insensitive, `a-f` accepted) | Normalized to uppercase; must fit in 63 bits |

Leading/trailing whitespace on the input line is trimmed automatically. An empty line is treated as an error and returns you to the menu.

**Overflow examples** — all three are rejected cleanly:

```
Decimal:     9223372036854775808   (2^63)
Binary:      1 followed by 63 zeros
Hexadecimal: 8000000000000000
```

### 3.6 System information (option 4)

Prints:

```
System information
  OS: Linux 6.8.0-arch1-1
  Architecture: x86_64
  bc: installed (bc 1.07.1)
  Homebrew: installed          # only shown on macOS with brew on PATH
```

If `bc` is missing, `bc: not installed` is shown in red. On BSD/macOS `bc`, where `--version` is unsupported, the version field degrades gracefully to `bc: installed` with no version string.

### 3.7 Cross‑platform notes

| Platform | Notes |
|----------|-------|
| **Linux** | Fully supported. `apt`/`dnf`/`pacman`/`apk` all carry `bc`. |
| **macOS** | Fully supported. BSD `bc` works but prints no version; the `bc: installed` line handles that. `brew` is reported by option 4. |
| **WSL** | Same as Linux; `uname` reports the Linux kernel, not Windows. |
| **Git Bash / MSYS2** | Works. `uname` reports `MINGW64_NT-…`; `bc` may be absent, and the pure‑bash fallback handles it. |

### 3.8 Troubleshooting

| Symptom | Fix |
|---------|-----|
| `stdin is not a TTY; run interactively` | You piped something into `conv4num` or ran it without a terminal. Run it directly from a shell; there is no non‑interactive mode. |
| `bc not found; using built-in conversion.` | Optional dependency missing. Install `bc` (see §2) for faster conversion, or ignore it — the fallback produces the same results. |
| `Decimal number too large for built-in arithmetic: …` | The value exceeds `2⁶³ − 1`. The tool refuses to wrap silently. Use `bc` directly for larger numbers: `echo 'obase=2; 99999999999999999999' | bc`. |
| `Invalid hexadecimal number: … (digits 0-9, A-F only).` | The input contained a non‑hex character (e.g. `0x` prefix, underscore, `G`). Remove the `0x` prefix — the prompt already assumes hex. |
| `WARN: missing RU translations for: …` on stderr | A message key exists in one language table but not the other. Harmless; the key falls back to its literal name. Please open an issue. |
| Menu reappears after invalid input | Expected — `convert_*` returns non‑zero on bad input and the menu loop keeps running. |

### 3.9 Tips for scripting around it

Since `conv4num` has no non‑interactive mode, prefer native shell primitives when you need a one‑liner:

```bash
# Decimal → hex
printf '%X\n' 305419896                    # 12345678

# Decimal → binary
echo "obase=2; 305419896" | bc             # 10010001101000110110111001111000

# Binary → decimal
echo $((2#1111000010101010))               # 61610

# Hex → decimal
echo $((16#DEADBEEF))                      # 3735928559
```

`conv4num` is best used **interactively** when you want both alternate representations, validation, and a readable colorized result in one step.

---
---
---

# Скрипт conv4num

Интерактивный Bash-инструмент для перевода чисел между **десятичной**, **двоичной** и **шестнадцатеричной** системами счисления с кроссплатформенной поддержкой и двуязычным интерфейсом (English / Русский).

`conv4num` показывает нумерованное меню, проверяет каждый ввод, отклоняет значения вне диапазона, которые переполнили бы 64-битную арифметику, и выводит результаты. Работает на Linux, macOS, WSL и Git Bash — с установленным `bc` или без него.

---

## 0. Для чего нужен этот скрипт

`conv4num` — небольшой интерактивный конвертер для трёх систем счисления, с которыми разработчики сталкиваются чаще всего:

|Пункт меню|Перевод|
|---|---|
|1|Десятичное → двоичное **и** шестнадцатеричное|
|2|Двоичное → десятичное **и** шестнадцатеричное|
|3|Шестнадцатеричное → десятичное **и** двоичное|
|4|Показать информацию о системе (`ОС`, `архитектура`, наличие `bc`, `Homebrew`)|
|5|Выход|

Каждый перевод:

- **проверяет** ввод по ожидаемому набору символов (`0-9`, `0-1`, `0-9A-F`);
- **нормализует** регистр для шестнадцатеричных чисел (`deadbeef` → `DEADBEEF`) и убирает ведущие нули в двоичных;
- **защищается от 64-битного переполнения** _до_ любых вычислений — значения выше `9223372036854775807`(2⁶³ − 1) отклоняются с ошибкой вместо тихого сворачивания;
- **выводит оба других представления** в цвете.

⚠️ Инструмент задуман как **быстрая шпаргалка / учебное пособие**, помощник в командной строке или способ перепроверить побитовую работу — но не как конвертер для программ. Если нужен машиночитаемый конвертер для скриптов, используйте напрямую `printf '%X'`, `$((2#...))` или `bc`.

Интерфейс двуязычный (**English / Русский**), выбранный язык сохраняется между запусками.

---

## 1. Установка

### Обычная установка

```bash
# 1. Клонируйте (или скопируйте скрипт рядом со своим проектом)
git clone https://github.com/al-sapsan/bash-scripts.git
cd bash-scripts/scripts/conv4num

# 2. Сделайте исполняемым
chmod +x conv4num.sh

# 3. Добавьте на PATH, чтобы запускать по имени
#    (на уровне пользователя, без root)
mkdir -p ~/.local/bin
mv conv4num.sh ~/.local/bin/conv4num

# 4. Убедитесь, что ~/.local/bin есть на PATH (если ещё нет)
export PATH="$HOME/.local/bin:$PATH"
# → добавьте строку выше в ~/.bashrc или ~/.zshrc для постоянства
```

После этого инструмент вызывается так:

```bash
conv4num
```

### Переименование скрипта для запуска по имени

Скрипт имеет шебанг `#!/usr/bin/env bash` и не зависит от собственного имени файла, поэтому расширение `.sh` — не обязателено. Все следующие варианты установки и запуска равнозначны:

```bash
# На уровне пользователя
mv conv4num.sh ~/.local/bin/conv4num

# На уровне системы (нужен root)
sudo install -m 0755 conv4num.sh /usr/local/bin/conv4num

# Внутри проекта — запуск как ./conv4num
mv conv4num.sh ./conv4num && chmod +x ./conv4num && ./conv4num --help
```

На Windows (Git Bash / MSYS2 / WSL) шаги те же; меняются только доступность `bc` и вывод `uname` (см. §2 и §3.7).

### Удаление

```bash
rm ~/.local/bin/conv4num
rm -f ~/.config/conv4num/lang      # опционально — удаляет сохранённый язык
```

---

## 2. Зависимости

`conv4num` намеренно минимален. **Ни одна зависимость не является строго обязательной** — всё работает со штатным bash на Linux, macOS, WSL и Git Bash.

### Обязательные

|Инструмент|Назначение|Пакет|
|---|---|---|
|`bash` ≥ 4.3|сам скрипт (ассоциативные массивы, `${var//}`)|обычно предустановлен|
|`uname`|экран информации о системе (пункт 4)|`coreutils` (есть всегда)|
|`tr`, `printf`, `head`|нормализация регистра hex, форматирование|`coreutils` (есть всегда)|

### Опциональные

|Инструмент|Что даёт|Пакет|
|---|---|---|
|`bc`|быстрый перевод в двоичную систему произвольного размера; иначе используется чисто bash-овский запасной вариант|`bc`|
|`brew`|отображается как доступный на экране информации о системе (только macOS)|Homebrew|

Установите `bc` через пакетный менеджер:

```bash
# Debian / Ubuntu
sudo apt-get install -y bc

# Fedora / RHEL / CentOS
sudo dnf install -y bc

# Arch / Manjaro
sudo pacman -S --needed bc

# Alpine
sudo apk add bc

# openSUSE
sudo zypper install bc

# macOS (Homebrew) — примечание: в macOS поставляется BSD-версия bc,
# поэтому установка через brew часто ничего не меняет
brew install bc
```

Если `bc` **не** установлен, скрипт один раз выведет предупреждение (`bc не найден; использую встроенное преобразование.`) и перейдёт на чисто bash-овский цикл десятичное→двоичное. Переводы hex→binary и binary→decimal всегда используют арифметику bash и в `bc` не нуждаются.

> **Примечание:** даже при наличии `bc` скрипт ограничивает ввод **63 значащими битами**, чтобы результаты `bc` и bash-запасного варианта совпадали. Значения выше 2⁶³ − 1 отклоняются с сообщением о переполнении.

---

## 3. Использование

### 3.1 Интерактивный режим (единственный режим)

```bash
conv4num
```

`conv4num` работает **только интерактивно** — ему нужен TTY на stdin (иначе: `stdin не является TTY; запускайте интерактивно`). ⛔️ Флага «перевести одно число из командной строки» нет; интерфейс — это меню.

При первом запуске предлагается выбрать язык (сохраняется в `~/.config/conv4num/lang`). Затем появляется меню:

```
══════════════════════════════════════════════════════════════
📋 🔢 Выберите операцию
══════════════════════════════════════════════════════════════
  1) Десятичное → Двоичное и Шестнадцатеричное
  2) Двоичное → Десятичное и Шестнадцатеричное
  3) Шестнадцатеричное → Десятичное и Двоичное
  4) ℹ️  Показать информацию о системе
  5) 🚪 Выход
```

Выберите номер — и вам предложат ввести соответствующее значение. Некорректный ввод возвращает в меню, не теряя контекста.

### 3.2 Пример сессии

```
Выбор> 1
Введите десятичное число: 305419896
Двоичное: 10010001101000110110111001111000
Шестнадцатеричное: 12345678
```

```
Выбор> 2
Введите двоичное число: 1111000010101010
Десятичное: 61610
Шестнадцатеричное: F0AA
```

```
Выбор> 3
Введите шестнадцатеричное число: deadbeef
Десятичное: 3735928559
Двоичное: 11011110101011011011111011101111
```

### 3.3 Опции командной строки

```
Использование: conv4num [опции]

  -l, --lang en|ru    Язык интерфейса: для русского введите '--lang ru'
      --debug         Включить 'set -x' для диагностики
  -h, --help          Показать справку и выйти со статусом 0
```

Скрипт **не принимает позиционных аргументов** — всё, что не является распознанным флагом, завершается ошибкой `неизвестная опция: ... (см. --help)`.

### 3.4 Управление языком

```bash
conv4num --lang en            # принудительно английский
conv4num --lang ru            # принудительно русский
conv4num -l ru                # короткая форма
conv4num --lang=ru            # форма --lang=… тоже поддерживается
```

Выбранный язык записывается в `~/.config/conv4num/lang` и используется при последующих запусках. Удалите этот файл, чтобы снова был предложен выбор. Недопустимое значение завершает работу с ошибкой `неверный язык: ... (ожидается 'en' или 'ru')`.

### 3.5 Правила и ограничения ввода

|Ввод|Допустимые символы|Примечания|
|---|---|---|
|Десятичное|`0-9`|Ведущие нули сохраняются для проверки диапазона; число должно укладываться в 63 бита|
|Двоичное|`0-1`|Ведущие нули убираются перед проверкой длины; до **63 значащих бит**|
|Шестнадцатеричное|`0-9`, `A-F` (регистр не важен, `a-f` принимается)|Приводится к верхнему регистру; число должно укладываться в 63 бита|

Пробелы в начале и конце строки ввода убираются автоматически. Пустая строка считается ошибкой и возвращает в меню.

**Примеры переполнения** — все три аккуратно отклоняются:

```
Десятичное:  9223372036854775808   (2^63)
Двоичное:    1 и 63 нуля следом
Шестнадцатеричное: 8000000000000000
```

### 3.6 Информация о системе (пункт 4)

Выводит:

```
Системная информация
  ОС: Linux 6.8.0-arch1-1
  Архитектура: x86_64
  bc: установлен (bc 1.07.1)
  Homebrew: установлен          # показывается только на macOS с brew на PATH
```

Если `bc` отсутствует, строка `bc: не установлен` выводится красным. На BSD/macOS-версии `bc`, где `--version` не поддерживается, поле версии корректно деградирует до `bc: установлен` без строки версии.

### 3.7 Кроссплатформенные примечания

|Платформа|Примечания|
|---|---|
|**Linux**|Полностью поддерживается. `bc` есть в `apt`/`dnf`/`pacman`/`apk`.|
|**macOS**|Полностью поддерживается. BSD-версия `bc` работает, но не выводит версию — строка `bc: installed` это учитывает. `brew` отображается в пункте 4.|
|**WSL**|То же, что Linux; `uname` сообщает о ядре Linux, а не о Windows.|
|**Git Bash / MSYS2**|Работает. `uname` выводит `MINGW64_NT-…`; `bc` может отсутствовать — запасной вариант на чистом bash это компенсирует.|

### 3.8 Устранение неполадок

|Симптом|Решение|
|---|---|
|`stdin не является TTY; запускайте интерактивно`|Вы передали что-то в `conv4num` через пайп или запустили без терминала. Запустите напрямую из шелла; неинтерактивного режима нет.|
|`bc не найден; использую встроенное преобразование.`|Не хватает опциональной зависимости. Установите `bc` (см. §2) для более быстрого перевода — либо игнорируйте: запасной вариант даёт те же результаты.|
|`Десятичное число слишком велико для встроенной арифметики: …`|Значение превышает 2⁶³ − 1. Инструмент отказывается тихо заворачивать число. Для больших значений используйте `bc` напрямую: `echo 'obase=2; 99999999999999999999'|
|`Неверное шестнадцатеричное число: … (digits 0-9, A-F only).`|Во вводе есть символ вне шестнадцатеричного набора (например, префикс `0x`, подчёркивание или `G`). Уберите префикс `0x` — приглашение уже подразумевает hex.|
|`WARN: missing RU translations for: …` в stderr|Ключ сообщения есть в одной языковой таблице, но отсутствует в другой. Безвредно; ключ отобразится своим буквальным именем. Пожалуйста, создайте issue.|
|Меню появляется снова после некорректного ввода|Это ожидаемое поведение — `convert_*` возвращает ненулевой код при ошибке, и цикл меню продолжает работу.|

### 3.9 Советы по написанию скриптов вокруг него

Поскольку неинтерактивного режима у `conv4num` нет, для однострочников лучше использовать штатные средства шелла:

```bash
# Десятичное → hex
printf '%X\n' 305419896                    # 12345678

# Десятичное → двоичное
echo "obase=2; 305419896" | bc             # 10010001101000110110111001111000

# Двоичное → десятичное
echo $((2#1111000010101010))               # 61610

# Hex → десятичное
echo $((16#DEADBEEF))                      # 3735928559
```

`conv4num` предназначен для **интерактивной** работы — когда нужно за один шаг получить оба альтернативных представления, проверку ввода и читаемый результат.


---

**⚖️ License:** MIT | ⚙️ **Language:** Bash| 👤 **Author:** Oleg Sokolov (Al'Sapsan)

```
SPDX-License-Identifier: MIT
Copyright (c) 2025 Oleg Sokolov (Al'Sapsan)
```

---

