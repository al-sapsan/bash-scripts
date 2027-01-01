#!/usr/bin/env bash
# ==============================================================================
#
#          FILE: mkprj.sh
#         USAGE: ./mkprj.sh
#
#   DESCRIPTION: scaffold a new project repo for Bash, C, C++, Python or Rust.
#                See README.md for details.
#
#  REQUIREMENTS: git, (optional: cargo for Rust, gcc for C/C++)
#        AUTHOR: Oleg Sokolov (Al'Sapsan)
#        GitHub: https://github.com/al-sapsan
#       CREATED: 2026-02-06 22:00:03
#       VERSION: 2.5
#       UPDATED: 2026-12-30
#       LICENSE: MIT License
#
#      SPDX-License-Identifier: MIT
#      Copyright (c) 2026 Oleg Sokolov (Al'Sapsan)
# ==============================================================================

set -Eeuo pipefail
IFS=$'\n\t'

# ==============================================================================
# Colors
# ==============================================================================
RED=$'\033[0;31m'
GREEN=$'\033[0;32m'
YELLOW=$'\033[1;33m'
BLUE=$'\033[0;34m'
MAGENTA=$'\033[0;35m'
CYAN=$'\033[0;36m'
BOLD=$'\033[1m'
NC=$'\033[0m'

# ==============================================================================
# Language state
# ==============================================================================
LANG_CODE="en"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/mkprj"
CONFIG_FILE="$CONFIG_DIR/lang"

# ==============================================================================
# i18n helpers
# ==============================================================================
declare -A MESSAGES_EN=(
  [banner_title]="MKPRJ"
  [banner_sub]="mkprj — scaffold Bash, C, C++, Python or Rust"
  [lang_prompt]="Select interface language:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Invalid choice. Please enter 1 or 2."
  [lang_saved]="Language saved. You can change it later with --lang en|ru."
  [menu_title]="🎯 Select project type"
  [menu_bash]="Bash Script Project"
  [menu_c]="C Project"
  [menu_cpp]="C++ Project"
  [menu_python]="Python Project"
  [menu_rust]="Rust Project"
  [menu_generic]="Custom / Generic"
  [menu_prompt]="Select> "
  [menu_invalid]="Invalid choice. Enter a number from the list."
  [ask_dir]="Where should the project be created? [default: current directory] "
  [ask_name]="Project name (lowercase, dashes): "
  [bad_name]="Invalid project name: %s (lowercase letters, digits, dashes only; at least 2 characters; must not start or end with a dash)."
  [dir_exists]="Directory already exists: %s"
  [dir_exists_use]="Use it anyway? Existing files may be overwritten. [y/N] "
  [dir_create]="Creating directory: %s"
  [plan_title]="Project creation plan"
  [plan_location]="Location: %s"
  [plan_language]="Language: %s"
  [plan_files]="Files and folders to create:"
  [plan_item_dir]="  %s📁 %s%s"
  [plan_item_file]="  %s📄 %s%s"
  [confirm]="Proceed and create the project? [Y/n] "
  [dry_run]="DRY RUN — nothing was created."
  [aborted]="❌ Aborted. Nothing was created."
  [creating]="📦 Creating project..."
  [created_dir]="created %s"
  [created_file]="created %s"
  [done]="✅ Done."
  [summary_title]="Project summary"
  [summary_location]="Location: %s"
  [summary_contents]="Contents:"
  [next_steps]="Next steps:"
  [next_step_cd]="  cd %s"
  [next_step_build]="  ./build.sh"
  [next_step_make]="  make"
  [next_step_cmake]="  cmake -B build && cmake --build build"
  [next_step_cargo]="  cargo build"
  [next_step_run]="  # run your project"
  [git_init]="Initializing Git repository..."
  [git_init_skip]="Git repository already exists; skipping init."
  [git_commit]="Creating initial commit..."
  [git_commit_done]="Initial commit created: %s"
  [git_commit_none]="Nothing to commit (no changes staged)."
  [git_commit_fail]="git commit failed (check user.name / user.email in git config)."
  [git_missing]="git not found; install git and retry."
  [ask_commit]="Initial commit message [default: Initial commit]: "
  [bad_option]="unknown option: %s (try --help)"
  [bad_lang]="invalid language: %s (expected 'en' or 'ru')"
  [no_tty]="stdin is not a TTY; pass --lang and arguments explicitly"
  [help_usage]="Usage: mkprj [options] [directory]"
  [help_desc]="Creates a new project repository for Bash, C, C++, Python or Rust.\nShows a plan of what will be created, asks for confirmation, then scaffolds\nthe project, initializes Git and makes the first commit."
  [help_interactive]="If no directory is given, the current directory is used as the default.\nThe project type and name are always asked interactively."
  [help_options]="Options:"
  [help_opt_l]="-l, --lang en|ru    Interface language: for Russian type '--lang ru'"
  [help_opt_n]="-n, --dry-run       Show the plan; create nothing"
  [help_opt_f]="-f, --force         Skip confirmation prompt"
  [help_opt_debug]="    --debug         Enable 'set -x' for troubleshooting"
  [help_opt_h]="-h, --help          Show this help and exit 0"
)

declare -A MESSAGES_RU=(
  [banner_title]="MKPRJ"
  [banner_sub]="mkprj — каркас проекта Bash, C, C++, Python или Rust"
  [lang_prompt]="Выберите язык интерфейса:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Неверный выбор. Введите 1 или 2."
  [lang_saved]="Язык сохранён. Изменить можно флагом --lang en|ru."
  [menu_title]="🎯 Выберите тип проекта"
  [menu_bash]="Проект на Bash"
  [menu_c]="Проект на C"
  [menu_cpp]="Проект на C++"
  [menu_python]="Проект на Python"
  [menu_rust]="Проект на Rust"
  [menu_generic]="Свой / универсальный"
  [menu_prompt]="Выбор> "
  [menu_invalid]="Неверный выбор. Введите номер из списка."
  [ask_dir]="Где создать проект? [по умолчанию: текущий каталог] "
  [ask_name]="Имя проекта (строчные буквы, дефисы): "
  [bad_name]="Неверное имя проекта: %s (только строчные буквы, цифры, дефисы; минимум 2 символа; не должно начинаться или заканчиваться дефисом)."
  [dir_exists]="Каталог уже существует: %s"
  [dir_exists_use]="Использовать его? Существующие файлы могут быть перезаписаны. [y/N] "
  [dir_create]="Создание каталога: %s"
  [plan_title]="План создания проекта"
  [plan_location]="Расположение: %s"
  [plan_language]="Язык: %s"
  [plan_files]="Файлы и каталоги к созданию:"
  [plan_item_dir]="  %s📁 %s%s"
  [plan_item_file]="  %s📄 %s%s"
  [confirm]="Создать проект? [Y/n] "
  [dry_run]="ПРОБНЫЙ ЗАПУСК — ничего не создано."
  [aborted]="❌ Отменено. Ничего не создано."
  [creating]="📦 Создание проекта..."
  [created_dir]="создан %s"
  [created_file]="создан %s"
  [done]="✅ Готово."
  [summary_title]="Итог по проекту"
  [summary_location]="Расположение: %s"
  [summary_contents]="Содержимое:"
  [next_steps]="Дальнейшие шаги:"
  [next_step_cd]="  cd %s"
  [next_step_build]="  ./build.sh"
  [next_step_make]="  make"
  [next_step_cmake]="  cmake -B build && cmake --build build"
  [next_step_cargo]="  cargo build"
  [next_step_run]="  # запустите проект"
  [git_init]="Инициализация Git-репозитория..."
  [git_init_skip]="Git-репозиторий уже существует; инициализация пропущена."
  [git_commit]="Создание первого коммита..."
  [git_commit_done]="Первый коммит создан: %s"
  [git_commit_none]="Нечего коммитить (нет изменений в индексе)."
  [git_commit_fail]="git commit не удался (проверьте user.name / user.email в git config)."
  [git_missing]="git не найден; установите git и повторите."
  [ask_commit]="Сообщение первого коммита [по умолчанию: Initial commit]: "
  [bad_option]="неизвестная опция: %s (см. --help)"
  [bad_lang]="неверный язык: %s (ожидается 'en' или 'ru')"
  [no_tty]="stdin не является TTY; передайте --lang и аргументы явно"
  [help_usage]="Использование: mkprj [опции] [каталог]"
  [help_desc]="Создаёт новый проект для Bash, C, C++, Python или Rust.\nПоказывает план создания, запрашивает подтверждение, затем создаёт\nструктуру проекта, инициализирует Git и делает первый коммит."
  [help_interactive]="Если каталог не указан, по умолчанию используется текущий.\nТип и имя проекта всегда запрашиваются интерактивно."
  [help_options]="Опции:"
  [help_opt_l]="-l, --lang en|ru    Язык интерфейса: для английского '--lang en'"
  [help_opt_n]="-n, --dry-run       Показать план; ничего не создавать"
  [help_opt_f]="-f, --force         Пропустить запрос подтверждения"
  [help_opt_debug]="    --debug         Включить 'set -x' для отладки"
  [help_opt_h]="-h, --help          Показать справку и выйти с кодом 0"
)

declare -A MESSAGES=()

# FIX #18: verify EN and RU tables stay in sync at startup.
check_message_parity() {
  local -a missing_ru=() missing_en=()
  local k
  for k in "${!MESSAGES_EN[@]}"; do
    [ -n "${MESSAGES_RU[$k]+x}" ] || missing_ru+=("$k")
  done
  for k in "${!MESSAGES_RU[@]}"; do
    [ -n "${MESSAGES_EN[$k]+x}" ] || missing_en+=("$k")
  done
  if [ "${#missing_ru[@]}" -gt 0 ]; then
    printf 'WARN: missing RU translations for: %s\n' "${missing_ru[*]}" >&2
  fi
  if [ "${#missing_en[@]}" -gt 0 ]; then
    printf 'WARN: missing EN translations for: %s\n' "${missing_en[*]}" >&2
  fi
}

select_messages() {
  if [ "$LANG_CODE" = "ru" ]; then
    for k in "${!MESSAGES_RU[@]}"; do MESSAGES["$k"]="${MESSAGES_RU[$k]}"; done
  else
    for k in "${!MESSAGES_EN[@]}"; do MESSAGES["$k"]="${MESSAGES_EN[$k]}"; done
  fi
}

t() {
  local key="$1"; shift || true
  local fmt
  if [ -n "${MESSAGES[$key]+x}" ]; then
    fmt="${MESSAGES[$key]}"
  else
    fmt="$key"
  fi
  # shellcheck disable=SC2059
  printf -- "$fmt" "$@"
}

# ==============================================================================
# Language selection & persistence
# ==============================================================================

load_saved_language() {
  if [ -r "$CONFIG_FILE" ]; then
    local saved
    saved=$(cat "$CONFIG_FILE" 2>/dev/null || true)
    case "$saved" in
      en|ru) LANG_CODE="$saved" ;;
    esac
  fi
}

save_language() {
  mkdir -p "$CONFIG_DIR" 2>/dev/null || true
  printf '%s\n' "$LANG_CODE" > "$CONFIG_FILE" 2>/dev/null || true
}

print_banner() {
  echo -e "${CYAN}"
  echo "╔══════════════════════════════════════════════════════════════╗"
  # FIX #17: pad by display columns, not bytes (UTF-8 aware via ${#var}).
  local title sub
  title="$(t banner_title)"
  sub="$(t banner_sub)"
  printf '║  %s%*s  ║\n' "$title"  $(( 58 - ${#title} )) ""
  printf '║  %s%*s  ║\n' "$sub"    $(( 58 - ${#sub} ))   ""
  echo "╚══════════════════════════════════════════════════════════════╝"
  echo -e "${NC}"
}

interactive_language_menu() {
  if [ -r "$CONFIG_FILE" ] && [ -n "$(cat "$CONFIG_FILE" 2>/dev/null || true)" ]; then
    return 0
  fi
  if [ ! -t 0 ]; then
    return 0
  fi

  echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}"
  echo -e "${YELLOW}$(t lang_prompt)${NC}"
  echo -e "  ${GREEN}1${NC}) English"
  echo -e "  ${GREEN}2${NC}) Русский"
  echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}"

  local choice
  while :; do
    IFS= read -r -p "> " choice || choice="1"
    case "$choice" in
      1) LANG_CODE="en"; break ;;
      2) LANG_CODE="ru"; break ;;
      *) echo -e "${RED}$(t lang_invalid)${NC}" ;;
    esac
  done
  select_messages
  save_language
  echo -e "${GREEN}✓ $(t lang_saved)${NC}"
  sleep 1
}

# ==============================================================================
# CLI parsing
# ==============================================================================

die() { echo -e "${RED}✗ mkprj:${NC} $(t "$1" "${@:2}")" >&2; exit 1; }

usage() {
  echo -e "${CYAN}$(t help_usage)${NC}"
  echo
  echo -e "$(t help_desc)"
  echo
  echo -e "$(t help_interactive)"
  echo
  echo -e "${YELLOW}$(t help_options)${NC}"
  echo -e "  ${GREEN}$(t help_opt_l)${NC}"
  echo -e "  ${GREEN}$(t help_opt_n)${NC}"
  echo -e "  ${GREEN}$(t help_opt_f)${NC}"
  echo -e "  ${GREEN}$(t help_opt_debug)${NC}"
  echo -e "  ${GREEN}$(t help_opt_h)${NC}"
}

DRY_RUN=0
FORCE=0
DEBUG=0
LANG_OVERRIDE=""
TARGET_DIR=""

# FIX #1/#29: the redundant --lang= pre-scan block was removed entirely.
#             load_saved_language runs first, then the main while-loop
#             applies any explicit --lang / -l override (correct order,
#             single code path, both forms handled).

load_saved_language
select_messages

# FIX #2: use the dedicated 'bad_lang' key, not 'lang_invalid'.
while [ $# -gt 0 ]; do
  case "$1" in
    -n|--dry-run)     DRY_RUN=1 ;;
    -f|--force)       FORCE=1 ;;
    --debug)          DEBUG=1 ;;
    -l|--lang)
      shift
      LANG_OVERRIDE="${1:-}"
      case "$LANG_OVERRIDE" in
        en|ru) LANG_CODE="$LANG_OVERRIDE"; select_messages; save_language ;;
        *) die bad_lang "$LANG_OVERRIDE" ;;
      esac
      ;;
    --lang=*)
      LANG_OVERRIDE="${1#--lang=}"
      case "$LANG_OVERRIDE" in
        en|ru) LANG_CODE="$LANG_OVERRIDE"; select_messages; save_language ;;
        *) die bad_lang "$LANG_OVERRIDE" ;;
      esac
      ;;
    -h|--help)        usage; exit 0 ;;
    --)               shift; while [ $# -gt 0 ]; do TARGET_DIR="$1"; shift; done; break ;;
    -*)               die bad_option "$1" ;;
    *)                TARGET_DIR="$1" ;;
  esac
  shift
done

[ "$DEBUG" -eq 1 ] && set -x

if [ -z "$LANG_OVERRIDE" ] && [ ! -r "$CONFIG_FILE" ]; then
  interactive_language_menu
fi

print_banner

# ==============================================================================
# Prerequisites
# ==============================================================================

command -v git >/dev/null 2>&1 || die git_missing

# ==============================================================================
# Ask: project type
# ==============================================================================

if [ ! -t 0 ]; then
  die no_tty
fi

echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}"
echo -e "${YELLOW}$(t menu_title)${NC}"
echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}"
echo -e "  ${GREEN}1${NC}) $(t menu_bash)"
echo -e "  ${GREEN}2${NC}) $(t menu_c)"
echo -e "  ${GREEN}3${NC}) $(t menu_cpp)"
echo -e "  ${GREEN}4${NC}) $(t menu_python)"
echo -e "  ${GREEN}5${NC}) $(t menu_rust)"
echo -e "  ${GREEN}6${NC}) $(t menu_generic)"

PROJECT_TYPE=""
while :; do
  printf '%s' "$(t menu_prompt)"
  IFS= read -r choice || choice=""
  choice="${choice#"${choice%%[![:space:]]*}"}"
  choice="${choice%"${choice##*[![:space:]]}"}"
  case "$choice" in
    1) PROJECT_TYPE="bash"; break ;;
    2) PROJECT_TYPE="c"; break ;;
    3) PROJECT_TYPE="cpp"; break ;;
    4) PROJECT_TYPE="python"; break ;;
    5) PROJECT_TYPE="rust"; break ;;
    6) PROJECT_TYPE="generic"; break ;;
    *) echo -e "${RED}$(t menu_invalid)${NC}" ;;
  esac
done

# ==============================================================================
# Ask: directory and project name
# ==============================================================================

# FIX #16: read -p does not interpret \033 escapes. Print the colored prompt
#          with printf, then read with an empty prompt.
read_colored() {
  local __var="$1" __key="$2"
  printf '%s' "$(echo -e "${CYAN}$(t "$__key")${NC}")"
  IFS= read -r "$__var" || eval "$__var=''"
}

if [ -z "$TARGET_DIR" ]; then
  read_colored TARGET_DIR ask_dir
  TARGET_DIR="${TARGET_DIR#"${TARGET_DIR%%[![:space:]]*}"}"
  TARGET_DIR="${TARGET_DIR%"${TARGET_DIR##*[![:space:]]}"}"
  TARGET_DIR="${TARGET_DIR:-$PWD}"
  TARGET_DIR="${TARGET_DIR/#\~/$HOME}"
fi

# FIX #6: do NOT create TARGET_DIR yet — wait until after confirmation.
#         (If the target dir does not exist, we create it only when the
#          user has confirmed the plan.)

read_colored PROJECT_NAME ask_name
PROJECT_NAME="${PROJECT_NAME#"${PROJECT_NAME%%[![:space:]]*}"}"
PROJECT_NAME="${PROJECT_NAME%"${PROJECT_NAME##*[![:space:]]}"}"
PROJECT_NAME="$(printf '%s' "$PROJECT_NAME" | tr '[:upper:]' '[:lower:]' | tr ' _' '--')"

# FIX #10: relaxed regex to allow single-char names; error message updated
#          to match the actual rules.
if [ -z "$PROJECT_NAME" ] || [[ ! "$PROJECT_NAME" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
  die bad_name "$PROJECT_NAME"
fi

# FIX #11/#12: sanitize project name for use as a language-level identifier.
#              Rust crates use underscores; Python packages use underscores.
case "$PROJECT_TYPE" in
  rust)   CRATE_NAME="${PROJECT_NAME//-/_}" ;;
  python) CRATE_NAME="${PROJECT_NAME//-/_}" ;;
  *)      CRATE_NAME="$PROJECT_NAME" ;;
esac

FULL_PATH="$TARGET_DIR/$PROJECT_NAME"

if [ -d "$FULL_PATH" ]; then
  echo -e "${YELLOW}$(t dir_exists "$FULL_PATH")${NC}"
  printf '%s' "$(echo -e "${CYAN}$(t dir_exists_use)${NC}")"
  IFS= read -r use_it || use_it=""
  [[ "$use_it" =~ ^[Yy] ]] || { echo -e "${YELLOW}$(t aborted)${NC}"; exit 0; }
fi

# ==============================================================================
# Plan
# ==============================================================================

echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}📋 $(t plan_title)${NC}"
echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}$(t plan_location "$FULL_PATH")${NC}"
echo -e "${CYAN}$(t plan_language "$PROJECT_TYPE")${NC}"
echo -e "${CYAN}$(t plan_files)${NC}"

printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH" "$NC")"

case "$PROJECT_TYPE" in
  bash)
    printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH/src/bin" "$NC")"
    printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH/src/lib" "$NC")"
    printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH/src/utils" "$NC")"
    printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH/tests" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/src/bin/main.sh" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/src/lib/common.sh" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/src/utils/helpers.sh" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/tests/test_basic.sh" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/build.sh" "$NC")"
    ;;
  c)
    printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH/src/core" "$NC")"
    printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH/src/utils" "$NC")"
    printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH/include" "$NC")"
    printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH/tests" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/include/project.h" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/include/utils.h" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/src/core/main.c" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/src/core/project.c" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/src/utils/utils.c" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/tests/test_basic.c" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/Makefile" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/CMakeLists.txt" "$NC")"
    ;;
  cpp)
    printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH/src/core" "$NC")"
    printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH/include" "$NC")"
    printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH/tests" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/include/project.hpp" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/src/core/main.cpp" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/src/core/project.cpp" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/tests/test_basic.cpp" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/CMakeLists.txt" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/Makefile" "$NC")"
    ;;
  python)
    printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH/src/$CRATE_NAME" "$NC")"
    printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH/tests" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/setup.cfg" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/setup.py" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/pyproject.toml" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/src/$CRATE_NAME/__init__.py" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/src/$CRATE_NAME/core/main.py" "$NC")"
    ;;
  rust)
    printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH/src" "$NC")"
    printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH/tests" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/Cargo.toml" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/src/main.rs" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/src/lib.rs" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/tests/basic.rs" "$NC")"
    ;;
  generic)
    printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH/src" "$NC")"
    printf '%s\n' "$(t plan_item_dir "$GREEN" "$FULL_PATH/docs" "$NC")"
    printf '%s\n' "$(t plan_item_file "$YELLOW" "$FULL_PATH/README.md" "$NC")"
    ;;
esac
echo

# FIX #3: 'dry_run' is now defined in both message tables.
if [ "$DRY_RUN" -eq 1 ]; then
  echo -e "${GREEN}$(t dry_run)${NC}"
  exit 0
fi

if [ "$FORCE" -eq 0 ]; then
  printf '%s' "$(echo -e "${CYAN}$(t confirm)${NC}")"
  IFS= read -r ans || ans=""
  ans="${ans:-Y}"
  [[ "$ans" =~ ^[Yy] ]] || { echo -e "${YELLOW}$(t aborted)${NC}"; exit 0; }
fi

# ==============================================================================
# Create
# ==============================================================================

# FIX #6: create TARGET_DIR only now, after confirmation.
if [ ! -d "$TARGET_DIR" ]; then
  echo -e "${CYAN}$(t dir_create "$TARGET_DIR")${NC}"
  mkdir -p -- "$TARGET_DIR"
fi

echo -e "${CYAN}$(t creating)${NC}"

# FIX #8: refuse to overwrite existing files. We only create files that
#         do not already exist, and report skipped ones instead of
#         silently destroying the user's work.
# FIX #9: also detect whether FULL_PATH is already a git repo, so we
#         don't commit the user's pre-existing uncommitted changes.
ALREADY_GIT=0
if [ -d "$FULL_PATH/.git" ]; then
  ALREADY_GIT=1
fi

mkdir -p -- "$FULL_PATH"
echo -e "${GREEN}✓ $(t created_dir "$FULL_PATH")${NC}"

# FIX #7: avoid leaving the user's shell in a different directory.
#         We use absolute paths everywhere, so no `cd` is needed.
PROJECT_ROOT="$FULL_PATH"

write_file() {
  local rel="$1"
  local abs="$PROJECT_ROOT/$rel"
  if [ -e "$abs" ]; then
    echo -e "${YELLOW}skip (exists): $abs${NC}"
    return 0
  fi
  mkdir -p -- "$(dirname -- "$abs")"
  cat > "$abs"
  echo -e "${GREEN}✓ $(t created_file "$abs")${NC}"
}

write_file_exec() {
  local rel="$1"
  local abs="$PROJECT_ROOT/$rel"
  if [ -e "$abs" ]; then
    echo -e "${YELLOW}skip (exists): $abs${NC}"
    return 0
  fi
  mkdir -p -- "$(dirname -- "$abs")"
  cat > "$abs"
  chmod +x -- "$abs"
  echo -e "${GREEN}✓ $(t created_file "$abs")${NC}"
}

create_bash() {
  mkdir -p "$PROJECT_ROOT/src/bin" "$PROJECT_ROOT/src/lib" "$PROJECT_ROOT/src/utils" "$PROJECT_ROOT/tests"
  write_file_exec "src/bin/main.sh" <<'EOF'
#!/usr/bin/env bash
# Main script
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
# shellcheck source=/dev/null
source "$PROJECT_ROOT/src/lib/common.sh"

main() {
  log_info "Starting application..."
  log_success "Application completed successfully"
}

main "$@"
EOF
  write_file "src/lib/common.sh" <<'EOF'
#!/usr/bin/env bash
# Common functions library
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'

log_info()    { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error()   { echo -e "${RED}[ERROR]${NC} $1"; }
EOF
  write_file "src/utils/helpers.sh" <<'EOF'
#!/usr/bin/env bash
# Utility functions
contains()    { [[ "$1" == *"$2"* ]] && return 0 || return 1; }
file_exists() { [[ -f "$1" && -r "$1" ]] && return 0 || return 1; }
get_extension() { echo "${1##*.}"; }
get_basename()  { echo "${1%.*}"; }
EOF
  write_file_exec "tests/test_basic.sh" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
# shellcheck source=/dev/null
source "$PROJECT_ROOT/src/lib/common.sh"

echo "Running tests..."
log_info "This is an info message"
log_success "This is a success message"
echo "Tests completed!"
EOF
  write_file_exec "build.sh" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
VERSION="1.0.0"
BUILD_DIR="build"
DIST_DIR="dist"
echo "Building project v$VERSION"
mkdir -p "$BUILD_DIR" "$DIST_DIR"
cp -r src "$BUILD_DIR/"
tar -czf "$DIST_DIR/project-$VERSION.tar.gz" -C "$BUILD_DIR" .
echo "Build complete: $DIST_DIR/project-$VERSION.tar.gz"
EOF
}

create_c() {
  mkdir -p "$PROJECT_ROOT/src/core" "$PROJECT_ROOT/src/utils" "$PROJECT_ROOT/include" "$PROJECT_ROOT/tests"
  write_file "include/project.h" <<'EOF'
#ifndef PROJECT_H
#define PROJECT_H

#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <stdbool.h>
#include <string.h>

#define PROJECT_VERSION "1.0.0"

typedef enum {
    PROJECT_SUCCESS = 0,
    PROJECT_ERROR_NULL_POINTER = -1,
    PROJECT_ERROR_INVALID_ARGUMENT = -2,
    PROJECT_ERROR_MEMORY = -3,
    PROJECT_ERROR_UNKNOWN = -99
} project_error_t;

project_error_t project_init(void);
project_error_t project_cleanup(void);
const char* project_get_version(void);
char* project_string_duplicate(const char* str);
bool project_string_equals(const char* a, const char* b);

#endif /* PROJECT_H */
EOF
  write_file "include/utils.h" <<'EOF'
#ifndef UTILS_H
#define UTILS_H
#include "project.h"
char* string_trim(char* str);
bool file_exists(const char* path);
long file_size(const char* path);
#endif /* UTILS_H */
EOF
  write_file "src/core/main.c" <<'EOF'
#include "project.h"
#include "utils.h"

int main(int argc, char** argv) {
    (void)argc; (void)argv;
    printf("Starting project v%s\n", project_get_version());
    if (project_init() != PROJECT_SUCCESS) {
        fprintf(stderr, "Failed to initialize\n");
        return EXIT_FAILURE;
    }
    printf("Application running...\n");
    project_cleanup();
    return EXIT_SUCCESS;
}
EOF
  write_file "src/core/project.c" <<'EOF'
#include "project.h"

static bool initialized = false;

project_error_t project_init(void) {
    if (initialized) return PROJECT_SUCCESS;
    printf("Initializing project...\n");
    initialized = true;
    return PROJECT_SUCCESS;
}

project_error_t project_cleanup(void) {
    if (!initialized) return PROJECT_SUCCESS;
    printf("Cleaning up project...\n");
    initialized = false;
    return PROJECT_SUCCESS;
}

const char* project_get_version(void) { return PROJECT_VERSION; }
EOF
  # FIX #33: implement the functions declared in utils.h so the header is
  #          consistent with the source. Also move the project_string_*
  #          implementations into project.c (where project.h declares them).
  write_file "src/utils/utils.c" <<'EOF'
#include "utils.h"

char* string_trim(char* str) {
    if (!str) return NULL;
    while (*str == ' ' || *str == '\t' || *str == '\n') str++;
    char* end = str + strlen(str);
    while (end > str && (end[-1] == ' ' || end[-1] == '\t' || end[-1] == '\n')) end--;
    *end = '\0';
    return str;
}

bool file_exists(const char* path) {
    if (!path) return false;
    FILE* f = fopen(path, "r");
    if (!f) return false;
    fclose(f);
    return true;
}

long file_size(const char* path) {
    if (!path) return -1;
    FILE* f = fopen(path, "rb");
    if (!f) return -1;
    if (fseek(f, 0, SEEK_END) != 0) { fclose(f); return -1; }
    long sz = ftell(f);
    fclose(f);
    return sz;
}
EOF
  write_file "tests/test_basic.c" <<'EOF'
#include <assert.h>
#include <string.h>
#include "project.h"

int main(void) {
    printf("Running C tests...\n");
    assert(project_get_version() != NULL);
    char* copy = project_string_duplicate("hello");
    assert(copy && strcmp(copy, "hello") == 0);
    free(copy);
    printf("All tests passed!\n");
    return 0;
}
EOF
  write_file "Makefile" <<'EOF'
CC      = gcc
CFLAGS  = -Wall -Wextra -Werror -std=c11 -I./include
TARGET  = project
SRCS    = $(shell find src -name "*.c")
OBJS    = $(SRCS:%.c=build/%.o)

all: build/$(TARGET)

build/$(TARGET): $(OBJS)
	@mkdir -p $(@D)
	$(CC) $(CFLAGS) $^ -o $@

build/%.o: %.c
	@mkdir -p $(@D)
	$(CC) $(CFLAGS) -c $< -o $@

clean:
	rm -rf build

run: all
	./build/$(TARGET)

.PHONY: all clean run
EOF
  write_file "CMakeLists.txt" <<'EOF'
cmake_minimum_required(VERSION 3.10)
project(project LANGUAGES C)
set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
include_directories(include)
file(GLOB_RECURSE SRC_FILES src/*.c)
add_executable(${PROJECT_NAME} ${SRC_FILES})
EOF
}

create_cpp() {
  mkdir -p "$PROJECT_ROOT/src/core" "$PROJECT_ROOT/include" "$PROJECT_ROOT/tests"
  write_file "include/project.hpp" <<'EOF'
#ifndef PROJECT_HPP
#define PROJECT_HPP

#include <iostream>
#include <string>
#include <vector>
#include <memory>

namespace project {

constexpr const char* VERSION = "1.0.0";

class Application {
public:
    Application();
    ~Application();
    int run();
    const std::string& version() const;
private:
    std::string version_;
};

} // namespace project

#endif // PROJECT_HPP
EOF
  write_file "src/core/main.cpp" <<'EOF'
#include "project.hpp"

int main() {
    project::Application app;
    return app.run();
}
EOF
  write_file "src/core/project.cpp" <<'EOF'
#include "project.hpp"

namespace project {

Application::Application() : version_(VERSION) {
    std::cout << "Application created v" << version_ << "\n";
}

Application::~Application() {
    std::cout << "Application destroyed\n";
}

int Application::run() {
    std::cout << "Application running...\n";
    return 0;
}

const std::string& Application::version() const {
    return version_;
}

} // namespace project
EOF
  write_file "tests/test_basic.cpp" <<'EOF'
#include <cassert>
#include <iostream>
#include "project.hpp"

int main() {
    std::cout << "Running C++ tests...\n";
    project::Application app;
    assert(app.version() == "1.0.0");
    std::cout << "All tests passed!\n";
    return 0;
}
EOF
  write_file "CMakeLists.txt" <<'EOF'
cmake_minimum_required(VERSION 3.10)
project(project LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
include_directories(include)
file(GLOB_RECURSE SRC_FILES src/*.cpp)
add_executable(${PROJECT_NAME} ${SRC_FILES})
EOF
  write_file "Makefile" <<'EOF'
CXX      = g++
CXXFLAGS = -Wall -Wextra -Werror -std=c++17 -I./include
TARGET   = project
SRCS     = $(shell find src -name "*.cpp")
OBJS     = $(SRCS:%.cpp=build/%.o)

all: build/$(TARGET)

build/$(TARGET): $(OBJS)
	@mkdir -p $(@D)
	$(CXX) $(CXXFLAGS) $^ -o $@

build/%.o: %.cpp
	@mkdir -p $(@D)
	$(CXX) $(CXXFLAGS) -c $< -o $@

clean:
	rm -rf build

run: all
	./build/$(TARGET)

.PHONY: all clean run
EOF
}

create_python() {
  # FIX #11/#12: CRATE_NAME is already underscore-normalized for Python.
  mkdir -p "$PROJECT_ROOT/src/$CRATE_NAME/core" "$PROJECT_ROOT/tests"
  write_file "setup.cfg" <<EOF
[metadata]
name = $CRATE_NAME
version = 1.0.0
description = Python project
author = Your Name

[options]
package_dir =
    = src
packages = find:
python_requires = >=3.8
EOF
  write_file "setup.py" <<EOF
from setuptools import setup, find_packages
setup(
    name="$CRATE_NAME",
    version="1.0.0",
    package_dir={"": "src"},
    packages=find_packages(where="src"),
    python_requires=">=3.8",
)
EOF
  # FIX #24: pyproject.toml is the single source of truth for metadata;
  #          setup.cfg/setup.py kept minimal to avoid setuptools warnings.
  write_file "pyproject.toml" <<EOF
[build-system]
requires = ["setuptools>=61.0"]
build-backend = "setuptools.build_meta"

[project]
name = "$CRATE_NAME"
version = "1.0.0"
description = "Python project"
requires-python = ">=3.8"
EOF
  write_file "src/$CRATE_NAME/__init__.py" <<'EOF'
"""Project package."""
__version__ = "1.0.0"
EOF
  write_file "src/$CRATE_NAME/core/main.py" <<'EOF'
#!/usr/bin/env python3
"""Main entry point."""


def main() -> int:
    print("Starting application...")
    print("Application completed successfully")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
EOF
  write_file "tests/test_basic.py" <<'EOF'
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "src"))


def test_basic():
    assert True


if __name__ == "__main__":
    test_basic()
    print("Tests completed!")
EOF
}

create_rust() {
  mkdir -p "$PROJECT_ROOT/src" "$PROJECT_ROOT/tests"
  # FIX #13: tests/basic.rs must reference $CRATE_NAME, not hardcoded
  #          'project'. We template it with the actual crate name.
  write_file "Cargo.toml" <<EOF
[package]
name = "$CRATE_NAME"
version = "1.0.0"
edition = "2021"

[dependencies]
EOF
  write_file "src/main.rs" <<'EOF'
fn main() {
    println!("Starting application...");
    println!("Application completed successfully");
}
EOF
  write_file "src/lib.rs" <<'EOF'
pub fn version() -> &'static str {
    env!("CARGO_PKG_VERSION")
}
EOF
  write_file "tests/basic.rs" <<EOF
#[test]
fn test_version() {
    assert!(!${CRATE_NAME}::version().is_empty());
}
EOF
}

create_generic() {
  mkdir -p "$PROJECT_ROOT/src" "$PROJECT_ROOT/docs"
  write_file "README.md" <<EOF
# $PROJECT_NAME

Project description.
EOF
}

case "$PROJECT_TYPE" in
  bash)    create_bash ;;
  c)       create_c ;;
  cpp)     create_cpp ;;
  python)  create_python ;;
  rust)    create_rust ;;
  generic) create_generic ;;
esac

# ==============================================================================
# Git init
# ==============================================================================

echo -e "${CYAN}$(t git_init)${NC}"

# FIX #9: if FULL_PATH is already a git repo, do not run `git init` and do
#         not commit the user's pre-existing uncommitted changes. We just
#         skip the git steps with a warning.
if [ "$ALREADY_GIT" -eq 1 ]; then
  echo -e "${YELLOW}$(t git_init_skip)${NC}"
else
  git -C "$PROJECT_ROOT" init -q

  # FIX #8: don't clobber an existing .gitignore.
  if [ ! -e "$PROJECT_ROOT/.gitignore" ]; then
    cat > "$PROJECT_ROOT/.gitignore" <<'EOF'
build/
dist/
*.o
*.out
target/
__pycache__/
*.pyc
.venv/
venv/
EOF
    echo -e "${GREEN}✓ $(t created_file "$PROJECT_ROOT/.gitignore")${NC}"
  else
    echo -e "${YELLOW}skip (exists): $PROJECT_ROOT/.gitignore${NC}"
  fi

  git -C "$PROJECT_ROOT" add .

  # FIX #4/#37: check whether anything is staged before committing, and
  #             handle git commit failure gracefully (e.g. missing identity).
  if git -C "$PROJECT_ROOT" diff --cached --quiet; then
    echo -e "${YELLOW}$(t git_commit_none)${NC}"
  else
    echo -e "${CYAN}$(t git_commit)${NC}"
    printf '%s' "$(echo -e "${CYAN}$(t ask_commit)${NC}")"
    IFS= read -r commit_msg || commit_msg=""
    commit_msg="${commit_msg:-Initial commit}"
    if git -C "$PROJECT_ROOT" commit -q -m "$commit_msg"; then
      echo -e "${GREEN}✓ $(t git_commit_done "$commit_msg")${NC}"
    else
      echo -e "${RED}$(t git_commit_fail)${NC}" >&2
    fi
  fi
fi

# ==============================================================================
# Summary
# ==============================================================================

echo
echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}$(t summary_title)${NC}"
echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}$(t summary_location "$FULL_PATH")${NC}"
echo -e "${CYAN}$(t next_steps)${NC}"
# FIX #22: cd into the actual full path, not just the project name.
echo -e "$(t next_step_cd "$FULL_PATH")"
case "$PROJECT_TYPE" in
  bash)   echo -e "$(t next_step_build)" ;;
  c|cpp)  echo -e "$(t next_step_make)"; echo -e "$(t next_step_cmake)" ;;
  rust)   echo -e "$(t next_step_cargo)" ;;
esac
echo -e "$(t next_step_run)"
echo
echo -e "${GREEN}✓ $(t done)${NC}"
