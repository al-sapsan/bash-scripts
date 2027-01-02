

[Русская версия](#коллекция-bash-скриптов)

# 🔩 Bash Scripts Collection

**Automation Toolkit for Developers, Sysadmins & DevOps**

> A curated collection of production-ready bash scripts for everyday tasks, system management, and development workflows.

---

## 🎯 **Purpose**

This repository serves as a **practical toolbox** for anyone working with Unix-like systems. Each script is:
- **Standalone** – Copy and run anywhere
- **Documented** – Clear usage and examples
- **Tested** – Works across Linux/macOS/Termux
- **Minimal** – No unnecessary dependencies

Each script directory contains its own `README.md` with usage, options, and examples.

---

## 📁 **Categories**

### 💻 **Development & Security**
- **[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mkprj`](scripts/mkprj/README.md)** – Interactive project scaffolder for **Bash**, **C**, **C++**, **Python**, and **Rust**. Shows a dry-run plan, creates files safely, initializes Git, and makes the initial commit. Bilingual interface (**English / Русский**), with the language choice persisted between runs.
- **[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mkrepo`](scripts/mkrepo/README.md)** – Interactive Git repository scaffolder. Creates a new local repo with a README, `.gitignore` template, optional project structure, and a starter file. Displays a plan before writing, then initializes Git and makes the initial commit. Bilingual interface (**English / Русский**).
- **[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`aud4sec`](scripts/aud4sec/README.md)** – Inspects shared objects and static libraries for common security risks: oversized exported symbol surface, dangerous libc patterns, debug symbols in production artifacts, C++ symbol leakage, and platform hardening (RELRO, `@rpath`, …). Ships with an interactive menu and can audit a single library from the command line. Bilingual interface (**English / Русский**).

### ⚙️ **Embedded & Robotics**
- **[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mktermx`](scripts/mktermx/README.md)** – One-shot Termux setup: Zsh + Oh My Zsh + Powerlevel10k, Vim with vim-plug, Neovim with lazy.nvim, and an embedded/robotics toolchain on Android. Shows a plan, asks for confirmation, reports failing steps without aborting, and backs up existing configs with timestamps. Bilingual interface (**English / Русский**).
- **[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`os4rpi`](scripts/os4rpi/README.md)** – Base setup for a Raspberry Pi 5 lab node running **Ubuntu 24.04**: hostname, static IP, SSH password auth, `/etc/hosts`, fan control, base packages, Zsh + Oh My Zsh, CLI tools, optional configs from a lab server, and I2C. Shows a plan, asks for confirmation, and continues past failing steps. Bilingual interface (**English / Русский**).
- **[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`pack2rm`](scripts/pack2rm/README.md)** – Safely remove ROS 2 packages from a colcon workspace: source trees, `build/`, `install/`, `log/` artifacts, and optionally matching APT packages. Discovers packages via `package.xml`, supports regex or interactive selection, prints a plan, asks for confirmation, then deletes and optionally rebuilds the workspace. Bilingual interface (**English / Русский**).

### 🛠️ **System & DevOps**
- **[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`old2rm`](scripts/old2rm/README.md)** – Safely erase files older than N days from a chosen directory. Prints a plan with sizes and total, asks for confirmation, supports dry-run, and writes a timestamped log to `~/.local/state/old2rm/`. Refuses dangerous targets (`/`, `$HOME`, system directories) and offers a numbered age menu plus a custom entry. Bilingual interface (**English / Русский**).

### 📊 **Productivity**
- **[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`conv4num`](scripts/conv4num/README.md)** – Interactive Bash tool for converting numbers between **decimal**, **binary**, and **hexadecimal**. Shows a numbered menu, validates every input, refuses out-of-range values that would overflow 64-bit arithmetic, and prints colored results. Works on Linux, macOS, WSL, and Git Bash — with or without `bc`. Bilingual interface (**English / Русский**).

---

## 🚀 **Quick Start**

```bash
git clone https://github.com/al-sapsan/bash-scripts.git
cd bash-scripts
```

Then open the script directory you need and follow its `README.md`:

```bash
cd scripts/<script-name>
cat README.md
```

---
---
---

# Коллекция bash-скриптов

**Инструментарий автоматизации для разработчиков, сисадминов и DevOps**

> Подборка готовых к использованию bash-скриптов для повседневных задач, администрирования системы и рабочих процессов разработки.

---

## 🎯 **Назначение**

Этот репозиторий — **практический набор инструментов** для всех, кто работает с Unix-подобными системами. Каждый скрипт:

- **Автономный** — копируй и запускай где угодно
- **Документированный** — понятное описание использования с логичными примерами
- **Протестированный** — работает на Linux/macOS/Termux
- **Минималистичный** — без лишних зависимостей

В каталоге каждого скрипта лежит собственный `README.md` с описанием использования, опциями и примерами.

---
## 📁 **Категории**

### 💻 **Разработка и безопасность**

- **[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mkprj`](scripts/mkprj/README.md)** — интерактивный генератор проектов для **Bash**, **C**, **C++**, **Python** и **Rust**. Показывает план в режиме dry-run, безопасно создаёт файлы, инициализирует Git и делает первый коммит. Имеет двуязычный интерфейс (**English / Русский**) с сохранением выбранного языка между запусками.
- **[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mkrepo`](scripts/mkrepo/README.md)** — интерактивный генератор Git-репозитория. Создаёт новый локальный репозиторий с README, шаблоном `.gitignore`, опциональной структурой проекта и стартовым файлом. Показывает план перед записью, затем инициализирует Git и делает первый коммит. Реализует двуязычный интерфейс (**English / Русский**).
- **[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`aud4sec`](scripts/aud4sec/README.md)** — проверяет разделяемые библиотеки (shared objects) и статические библиотеки на типовые риски безопасности: чрезмерно широкую поверхность экспортируемых символов, опасные шаблоны libc, отладочные символы в production-артефактах, утечку символов C++ и защиту платформы (RELRO, `@rpath`, …). Оснащён интерактивным меню и умеет проверять отдельную библиотеку из командной строки. Также имеет двуязычный интерфейс (**English / Русский**).

### ⚙️ **Встраиваемые системы и робототехника**

- **[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`mktermx`](scripts/mktermx/README.md)** — базовая настройка Termux: Zsh + Oh My Zsh + Powerlevel10k, Vim с vim-plug, Neovim с lazy.nvim и инструментарий для встраиваемых систем и робототехники на Android. Показывает план, запрашивает подтверждение, сообщает о невыполненных шагах без прерывания работы и с метками времени, сохраняет резервные копии существующих конфигураций. Двуязычный интерфейс (**English / Русский**).
- **[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`os4rpi`](scripts/os4rpi/README.md)** — базовая настройка лабораторного узла на Raspberry Pi 5 под **Ubuntu 24.04**: имя хоста, статический IP, аутентификация SSH по паролю, `/etc/hosts`, управление вентилятором, базовые пакеты, Zsh + Oh My Zsh, CLI-утилиты, опциональные конфигурации с лабораторного сервера и I2C. Показывает план, запрашивает подтверждение и продолжает работу после неудачных шагов. Двуязычный интерфейс (**English / Русский**).
- **[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`pack2rm`](scripts/pack2rm/README.md)** — безопасное удаление пакетов ROS 2 из colcon-воркспейса: исходные деревья, артефакты `build/`, `install/`, `log/` и опционально соответствующие APT-пакеты. Обнаруживает пакеты через `package.xml`, поддерживает выбор по регулярному выражению или интерактивный, выводит план, запрашивает подтверждение, затем удаляет и опционально пересобирает воркспейс. Двуязычный интерфейс (**English / Русский**) присутствует.

### 🛠️ **Система и DevOps**

- **[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`old2rm`](scripts/old2rm/README.md)** — безопасное удаление файлов старше N дней из выбранного каталога. Выводит план с размерами и итоговой суммой освобождаемого места, запрашивает подтверждение, поддерживает dry-run и пишет журнал с меткой времени в `~/.local/state/old2rm/`. Отказывается работать с опасными целями (`/`, `$HOME`, системные каталоги) и предлагает нумерованное меню выбора по дате, плюс ручной ввод. Двуязычный интерфейс (**English / Русский**) имеется.

### 📊 **Продуктивность**

- **[![github.com](https://favicon.yandex.net/favicon/v2/github.com/?size=32&stub=1)`conv4num`](scripts/conv4num/README.md)** — интерактивный bash-инструмент для перевода чисел между **десятичной**, **двоичной** и **шестнадцатеричной** системами счисления. Показывает нумерованное меню, проверяет каждый ввод, отклоняет выходящие за диапазон значения, которые переполнили бы 64-битную арифметику, и выводит результаты. Работает на Linux, macOS, WSL и Git Bash — с `bc` или без него. Двуязычный интерфейс (**English / Русский**).

---

## 🚀 **Быстрый старт**

```bash
git clone https://github.com/al-sapsan/bash-scripts.git
cd bash-scripts
```

Затем откройте каталог нужного скрипта и следуйте его `README.md`:

```bash
cd scripts/<имя-скрипта>
cat README.md
```


---

**⚖️ License:** MIT | ⚙️ **Language:** Bash| 👤 **Author:** Oleg Sokolov (Al'Sapsan)

```
SPDX-License-Identifier: MIT
Copyright (c) 2025 Oleg Sokolov (Al'Sapsan)
```

---

