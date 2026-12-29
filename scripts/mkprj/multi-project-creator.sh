#!/bin/bash -
#===============================================================================
#
#          FILE: multi-project-creator.sh
#
#         USAGE: ./multi-project-creator.sh
#
#   DESCRIPTION: Multi-language Project Repository Creator
#                Supports: Bash, C, C++, Python, Rust
#
#       OPTIONS: ---
#  REQUIREMENTS: git, (optional: cargo for Rust, gcc for C/C++)
#          BUGS: ---
#         NOTES: ---
#        AUTHOR: Oleg Sokolov (Al`Sapsan), 
#  ORGANIZATION: al-sapsan@mail.ru
#       CREATED: 02/06/2026 22:00:03
#      REVISION:  ---
#===============================================================================

#!/usr/bin/env bash
# multi_project_creator — scaffold a new project repo for Bash, C, C++, Python or Rust.
# See README.md for details.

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
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/multi_project_creator"
CONFIG_FILE="$CONFIG_DIR/lang"

# ==============================================================================
# i18n helpers
# ==============================================================================
declare -A MESSAGES_EN=(
  [banner_title]="MULTI-LANGUAGE PROJECT CREATOR"
  [banner_sub]="multi_project_creator — scaffold Bash, C, C++, Python or Rust"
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
  [bad_name]="Invalid project name: %s (lowercase letters, digits, dashes only)."
  [dir_exists]="Directory already exists: %s"
  [dir_exists_use]="Use it anyway? [y/N] "
  [plan_title]="Project creation plan"
  [plan_location]="Location: %s"
  [plan_language]="Language: %s"
  [plan_files]="Files and folders to create:"
  [plan_item_dir]="  %s📁 %s%s"
  [plan_item_file]="  %s📄 %s%s"
  [confirm]="Proceed and create the project? [Y/n] "
  [aborted]="❎ Aborted. Nothing was created."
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
  [git_commit]="Creating initial commit..."
  [git_commit_done]="Initial commit created: %s"
  [git_missing]="git not found; install git and retry."
  [ask_commit]="Initial commit message [default: Initial commit]: "
  [bad_option]="unknown option: %s (try --help)"
  [no_tty]="stdin is not a TTY; pass --lang and arguments explicitly"
  [help_usage]="Usage: multi_project_creator [options] [directory]"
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
  [banner_title]="СОЗДАНИЕ ПРОЕКТА НА РАЗНЫХ ЯЗЫКАХ"
  [banner_sub]="multi_project_creator — каркас проекта Bash, C, C++, Python или Rust"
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
  [bad_name]="Неверное имя проекта: %s (только строчные буквы, цифры, дефисы)."
  [dir_exists]="Каталог уже существует: %s"
  [dir_exists_use]="Использовать его? [y/N] "
  [plan_title]="План создания проекта"
  [plan_location]="Расположение: %s"
  [plan_language]="Язык: %s"
  [plan_files]="Файлы и каталоги к созданию:"
  [plan_item_dir]="  %s📁 %s%s"
  [plan_item_file]="  %s📄 %s%s"
  [confirm]="Создать проект? [Y/n] "
  [aborted]="❎ Отменено. Ничего не создано."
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
  [git_commit]="Создание первого коммита..."
  [git_commit_done]="Первый коммит создан: %s"
  [git_missing]="git не найден; установите git и повторите."
  [ask_commit]="Сообщение первого коммита [по умолчанию: Initial commit]: "
  [bad_option]="неизвестная опция: %s (см. --help)"
  [no_tty]="stdin не является TTY; передайте --lang и аргументы явно"
  [help_usage]="Использование: multi_project_creator [опции] [каталог]"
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
  printf '║  %-58s  ║\n' "$(t banner_title)"
  printf '║  %-58s  ║\n' "$(t banner_sub)"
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

die() { echo -e "${RED}✗ multi_project_creator:${NC} $(t "$1" "${@:2}")" >&2; exit 1; }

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

for arg in "$@"; do
  case "$arg" in
    --lang=*) LANG_OVERRIDE="${arg#--lang=}" ;;
  esac
done
if [ -n "$LANG_OVERRIDE" ]; then
  case "$LANG_OVERRIDE" in
    en|ru) LANG_CODE="$LANG_OVERRIDE" ;;
  esac
fi
load_saved_language
if [ -n "$LANG_OVERRIDE" ]; then
  case "$LANG_OVERRIDE" in
    en|ru) LANG_CODE="$LANG_OVERRIDE" ;;
  esac
fi
select_messages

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
        *) die lang_invalid ;;
      esac
      ;;
    --lang=*)
      LANG_OVERRIDE="${1#--lang=}"
      case "$LANG_OVERRIDE" in
        en|ru) LANG_CODE="$LANG_OVERRIDE"; select_messages; save_language ;;
        *) die lang_invalid ;;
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

if [ -z "$TARGET_DIR" ]; then
  IFS= read -r -p "$(echo -e "${CYAN}$(t ask_dir)${NC}")" TARGET_DIR || TARGET_DIR=""
  TARGET_DIR="${TARGET_DIR#"${TARGET_DIR%%[![:space:]]*}"}"
  TARGET_DIR="${TARGET_DIR%"${TARGET_DIR##*[![:space:]]}"}"
  TARGET_DIR="${TARGET_DIR:-$PWD}"
  TARGET_DIR="${TARGET_DIR/#\~/$HOME}"
fi

if [ ! -d "$TARGET_DIR" ]; then
  echo -e "${YELLOW}$(t created_dir "$TARGET_DIR")${NC}"
  mkdir -p -- "$TARGET_DIR"
fi

IFS= read -r -p "$(echo -e "${CYAN}$(t ask_name)${NC}")" PROJECT_NAME || PROJECT_NAME=""
PROJECT_NAME="${PROJECT_NAME#"${PROJECT_NAME%%[![:space:]]*}"}"
PROJECT_NAME="${PROJECT_NAME%"${PROJECT_NAME##*[![:space:]]}"}"
PROJECT_NAME="$(printf '%s' "$PROJECT_NAME" | tr '[:upper:]' '[:lower:]' | tr ' _' '--')"

if [ -z "$PROJECT_NAME" ] || [[ ! "$PROJECT_NAME" =~ ^[a-z0-9][a-z0-9-]*[a-z0-9]$ ]]; then
  die bad_name "$PROJECT_NAME"
fi

if [ "$PROJECT_TYPE" = "rust" ]; then
  CRATE_NAME="${PROJECT_NAME//-/_}"
else
  CRATE_NAME="$PROJECT_NAME"
fi

FULL_PATH="$TARGET_DIR/$PROJECT_NAME"

if [ -d "$FULL_PATH" ]; then
  echo -e "${YELLOW}$(t dir_exists "$FULL_PATH")${NC}"
  IFS= read -r -p "$(echo -e "${CYAN}$(t dir_exists_use)${NC}")" use_it || use_it=""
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

printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH" "$NC"

case "$PROJECT_TYPE" in
  bash)
    printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/src/bin" "$NC"
    printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/src/lib" "$NC"
    printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/src/utils" "$NC"
    printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/tests" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/src/bin/main.sh" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/src/lib/common.sh" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/src/utils/helpers.sh" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/tests/test_basic.sh" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/build.sh" "$NC"
    ;;
  c)
    printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/src/core" "$NC"
    printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/src/utils" "$NC"
    printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/include" "$NC"
    printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/tests" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/include/project.h" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/include/utils.h" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/src/core/main.c" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/src/core/project.c" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/src/utils/utils.c" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/tests/test_basic.c" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/Makefile" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/CMakeLists.txt" "$NC"
    ;;
  cpp)
    printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/src/core" "$NC"
    printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/include" "$NC"
    printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/tests" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/include/project.hpp" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/src/core/main.cpp" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/src/core/project.cpp" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/tests/test_basic.cpp" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/CMakeLists.txt" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/Makefile" "$NC"
    ;;
  python)
    printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/src/$CRATE_NAME" "$NC"
    printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/tests" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/setup.cfg" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/setup.py" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/pyproject.toml" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/src/$CRATE_NAME/__init__.py" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/src/$CRATE_NAME/core/main.py" "$NC"
    ;;
  rust)
    printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/src" "$NC"
    printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/tests" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/Cargo.toml" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/src/main.rs" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/src/lib.rs" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/tests/basic.rs" "$NC"
    ;;
  generic)
    printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/src" "$NC"
    printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/docs" "$NC"
    printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/README.md" "$NC"
    ;;
esac
echo

if [ "$DRY_RUN" -eq 1 ]; then
  echo -e "${GREEN}$(t dry_run)${NC}"
  exit 0
fi

if [ "$FORCE" -eq 0 ]; then
  IFS= read -r -p "$(echo -e "${CYAN}$(t confirm)${NC}")" ans || ans=""
  ans="${ans:-Y}"
  [[ "$ans" =~ ^[Yy] ]] || { echo -e "${YELLOW}$(t aborted)${NC}"; exit 0; }
fi

# ==============================================================================
# Create
# ==============================================================================

echo -e "${CYAN}$(t creating)${NC}"
mkdir -p -- "$FULL_PATH"
echo -e "${GREEN}✓ $(t created_dir "$FULL_PATH")${NC}"
cd "$FULL_PATH"

create_bash() {
  mkdir -p src/bin src/lib src/utils tests
  cat > src/bin/main.sh <<'EOF'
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
  cat > src/lib/common.sh <<'EOF'
#!/usr/bin/env bash
# Common functions library
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'

log_info()    { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error()   { echo -e "${RED}[ERROR]${NC} $1"; }
EOF
  cat > src/utils/helpers.sh <<'EOF'
#!/usr/bin/env bash
# Utility functions
contains()    { [[ "$1" == *"$2"* ]] && return 0 || return 1; }
file_exists() { [[ -f "$1" && -r "$1" ]] && return 0 || return 1; }
get_extension() { echo "${1##*.}"; }
get_basename()  { echo "${1%.*}"; }
EOF
  cat > tests/test_basic.sh <<'EOF'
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
  cat > build.sh <<'EOF'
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
  chmod +x src/bin/main.sh src/lib/common.sh src/utils/helpers.sh tests/test_basic.sh build.sh
  echo -e "${GREEN}✓ $(t created_file "$FULL_PATH/src/bin/main.sh")${NC}"
  echo -e "${GREEN}✓ $(t created_file "$FULL_PATH/src/lib/common.sh")${NC}"
  echo -e "${GREEN}✓ $(t created_file "$FULL_PATH/src/utils/helpers.sh")${NC}"
  echo -e "${GREEN}✓ $(t created_file "$FULL_PATH/tests/test_basic.sh")${NC}"
  echo -e "${GREEN}✓ $(t created_file "$FULL_PATH/build.sh")${NC}"
}

create_c() {
  mkdir -p src/core src/utils include tests
  cat > include/project.h <<'EOF'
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
  cat > include/utils.h <<'EOF'
#ifndef UTILS_H
#define UTILS_H
#include "project.h"
char* string_trim(char* str);
bool file_exists(const char* path);
long file_size(const char* path);
#endif /* UTILS_H */
EOF
  cat > src/core/main.c <<'EOF'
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
  cat > src/core/project.c <<'EOF'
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
  cat > src/utils/utils.c <<'EOF'
#include "project.h"

char* project_string_duplicate(const char* str) {
    if (!str) return NULL;
    size_t len = strlen(str) + 1;
    char* copy = (char*)malloc(len);
    if (copy) strcpy(copy, str);
    return copy;
}

bool project_string_equals(const char* a, const char* b) {
    if (!a || !b) return a == b;
    return strcmp(a, b) == 0;
}
EOF
  cat > tests/test_basic.c <<'EOF'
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
  cat > Makefile <<'EOF'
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
  cat > CMakeLists.txt <<'EOF'
cmake_minimum_required(VERSION 3.10)
project(project LANGUAGES C)
set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
include_directories(include)
file(GLOB_RECURSE SRC_FILES src/*.c)
add_executable(${PROJECT_NAME} ${SRC_FILES})
EOF
  echo -e "${GREEN}✓ $(t created_file "$FULL_PATH/include/project.h")${NC}"
  echo -e "${GREEN}✓ $(t created_file "$FULL_PATH/include/utils.h")${NC}"
  echo -e "${GREEN}✓ $(t created_file "$FULL_PATH/src/core/main.c")${NC}"
  echo -e "${GREEN}✓ $(t created_file "$FULL_PATH/src/core/project.c")${NC}"
  echo -e "${GREEN}✓ $(t created_file "$FULL_PATH/src/utils/utils.c")${NC}"
  echo -e "${GREEN}✓ $(t created_file "$FULL_PATH/tests/test_basic.c")${NC}"
  echo -e "${GREEN}✓ $(t created_file "$FULL_PATH/Makefile")${NC}"
  echo -e "${GREEN}✓ $(t created_file
