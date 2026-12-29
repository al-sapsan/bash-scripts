#!/bin/bash -
#===============================================================================
#
#          FILE: git-repo-creator.sh
#
#         USAGE: ./git-repo-creator.sh
#
#   DESCRIPTION: Enhanced GitHub Repository Creation Tool
#
#       OPTIONS: 
#  REQUIREMENTS: git, curl (for GitHub API features)
#          BUGS: ---
#         NOTES: ---
#        GitHub: https://github.com/al-sapsan
#       CREATED: 2026-12-28
#      REVISION: 2.0
#===============================================================================

#!/usr/bin/env bash
# git_repo_creator — create a local Git repository from a template, safely.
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
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/git_repo_creator"
CONFIG_FILE="$CONFIG_DIR/lang"

# ==============================================================================
# i18n helpers
# ==============================================================================
declare -A MESSAGES_EN=(
  [banner_title]="GIT REPOSITORY CREATOR"
  [banner_sub]="git_repo_creator — scaffold a new Git repo in seconds"
  [lang_prompt]="Select interface language:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Invalid choice. Please enter 1 or 2."
  [lang_saved]="Language saved. You can change it later with --lang en|ru."
  [ask_dir]="Where should the repository be created? [default: current directory] "
  [ask_name]="Repository name: "
  [bad_name]="Invalid repository name: %s (letters, digits, dot, dash, underscore only)."
  [dir_exists]="Directory already exists: %s"
  [dir_exists_use]="Use it anyway? [y/N] "
  [dir_creating]="Creating directory: %s"
  [plan_title]="Repository creation plan"
  [plan_location]="Location: %s"
  [plan_files]="Files and folders to create:"
  [plan_item_dir]="  %s📁 %s%s"
  [plan_item_file]="  %s📄 %s%s"
  [plan_item_starter]="  %s📄 %s%s %s(starter: %s)%s"
  [plan_none]="  (nothing yet — you will be asked next)"
  [ask_readme]="Create README.md? [Y/n] "
  [ask_readme_desc]="Short project description (optional): "
  [ask_gitignore]="Create .gitignore? [Y/n] "
  [gitignore_menu_title]="Choose a .gitignore template:"
  [gitignore_1]="Python"
  [gitignore_2]="Node.js"
  [gitignore_3]="Java"
  [gitignore_4]="Go"
  [gitignore_5]="Rust"
  [gitignore_6]="C / C++"
  [gitignore_7]="Custom (enter lines, empty line to finish)"
  [gitignore_prompt]="Select> "
  [gitignore_invalid]="Invalid choice. Enter a number from the list."
  [gitignore_custom_prompt]="Enter .gitignore lines (empty line to finish):"
  [ask_structure]="Create initial project structure (src/, tests/, docs/)? [Y/n] "
  [starter_menu_title]="Create a starter file?"
  [starter_none]="No starter file"
  [starter_bash]="Bash"
  [starter_python]="Python"
  [starter_cpp]="C / C++"
  [starter_rust]="Rust"
  [starter_prompt]="Select> "
  [starter_invalid]="Invalid choice. Enter a number from the list."
  [ask_commit]="Initial commit message [default: Initial commit]: "
  [confirm]="Proceed and create the repository? [Y/n] "
  [aborted]="❎ Aborted. Nothing was created."
  [creating]="📦 Creating repository..."
  [created_dir]="created %s"
  [created_file]="created %s"
  [created_starter]="created %s (starter: %s)"
  [git_init]="Initializing Git repository..."
  [git_init_done]="Git repository initialized."
  [git_commit]="Creating initial commit..."
  [git_commit_done]="Initial commit created: %s"
  [git_missing]="git not found; install git and retry."
  [done]="✅ Done."
  [summary_title]="Repository summary"
  [summary_location]="Location: %s"
  [summary_contents]="Contents:"
  [next_steps]="Next steps:"
  [next_step_cd]="  cd %s"
  [next_step_add]="  git add ."
  [next_step_commit]="  git commit -m 'Your message'"
  [next_step_push]="  git push"
  [bad_option]="unknown option: %s (try --help)"
  [help_usage]="Usage: git_repo_creator [options] [directory]"
  [help_desc]="Creates a new local Git repository with a README, .gitignore, optional\nproject structure and a starter file for Bash, Python, C/C++ or Rust.\nShows a plan of what will be created and asks for confirmation first."
  [help_interactive]="If no directory is given, the current directory is used as the default.\nThe repository name is always asked interactively."
  [help_options]="Options:"
  [help_opt_l]="-l, --lang en|ru    Interface language: for Russian type '--lang ru'"
  [help_opt_n]="-n, --dry-run       Show the plan; create nothing"
  [help_opt_f]="-f, --force         Skip confirmation prompt"
  [help_opt_debug]="    --debug         Enable 'set -x' for troubleshooting"
  [help_opt_h]="-h, --help          Show this help and exit 0"
)

declare -A MESSAGES_RU=(
  [banner_title]="СОЗДАНИЕ GIT-РЕПОЗИТОРИЯ"
  [banner_sub]="git_repo_creator — каркас нового Git-репозитория за секунды"
  [lang_prompt]="Выберите язык интерфейса:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Неверный выбор. Введите 1 или 2."
  [lang_saved]="Язык сохранён. Изменить можно флагом --lang en|ru."
  [ask_dir]="Где создать репозиторий? [по умолчанию: текущий каталог] "
  [ask_name]="Имя репозитория: "
  [bad_name]="Неверное имя репозитория: %s (только буквы, цифры, точка, дефис, подчёркивание)."
  [dir_exists]="Каталог уже существует: %s"
  [dir_exists_use]="Использовать его? [y/N] "
  [dir_creating]="Создание каталога: %s"
  [plan_title]="План создания репозитория"
  [plan_location]="Расположение: %s"
  [plan_files]="Файлы и каталоги к созданию:"
  [plan_item_dir]="  %s📁 %s%s"
  [plan_item_file]="  %s📄 %s%s"
  [plan_item_starter]="  %s📄 %s%s %s(стартовый файл: %s)%s"
  [plan_none]="  (пока ничего — вопросы будут заданы далее)"
  [ask_readme]="Создать README.md? [Y/n] "
  [ask_readme_desc]="Краткое описание проекта (необязательно): "
  [ask_gitignore]="Создать .gitignore? [Y/n] "
  [gitignore_menu_title]="Выберите шаблон .gitignore:"
  [gitignore_1]="Python"
  [gitignore_2]="Node.js"
  [gitignore_3]="Java"
  [gitignore_4]="Go"
  [gitignore_5]="Rust"
  [gitignore_6]="C / C++"
  [gitignore_7]="Свой (вводите строки, пустая строка — конец)"
  [gitignore_prompt]="Выбор> "
  [gitignore_invalid]="Неверный выбор. Введите номер из списка."
  [gitignore_custom_prompt]="Введите строки .gitignore (пустая строка — конец):"
  [ask_structure]="Создать структуру проекта (src/, tests/, docs/)? [Y/n] "
  [starter_menu_title]="Создать стартовый файл?"
  [starter_none]="Без стартового файла"
  [starter_bash]="Bash"
  [starter_python]="Python"
  [starter_cpp]="C / C++"
  [starter_rust]="Rust"
  [starter_prompt]="Выбор> "
  [starter_invalid]="Неверный выбор. Введите номер из списка."
  [ask_commit]="Сообщение первого коммита [по умолчанию: Initial commit]: "
  [confirm]="Создать репозиторий? [Y/n] "
  [aborted]="❎ Отменено. Ничего не создано."
  [creating]="📦 Создание репозитория..."
  [created_dir]="создан %s"
  [created_file]="создан %s"
  [created_starter]="создан %s (стартовый файл: %s)"
  [git_init]="Инициализация Git-репозитория..."
  [git_init_done]="Git-репозиторий инициализирован."
  [git_commit]="Создание первого коммита..."
  [git_commit_done]="Первый коммит создан: %s"
  [git_missing]="git не найден; установите git и повторите."
  [done]="✅ Готово."
  [summary_title]="Итог по репозиторию"
  [summary_location]="Расположение: %s"
  [summary_contents]="Содержимое:"
  [next_steps]="Дальнейшие шаги:"
  [next_step_cd]="  cd %s"
  [next_step_add]="  git add ."
  [next_step_commit]="  git commit -m 'Ваше сообщение'"
  [next_step_push]="  git push"
  [bad_option]="неизвестная опция: %s (см. --help)"
  [help_usage]="Использование: git_repo_creator [опции] [каталог]"
  [help_desc]="Создаёт новый локальный Git-репозиторий с README, .gitignore,\nопциональной структурой проекта и стартовым файлом для Bash, Python, C/C++ или Rust.\nПоказывает план создания и запрашивает подтверждение."
  [help_interactive]="Если каталог не указан, по умолчанию используется текущий.\nИмя репозитория всегда запрашивается интерактивно."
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

die() { echo -e "${RED}✗ git_repo_creator:${NC} $(t "$1" "${@:2}")" >&2; exit 1; }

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
# Ask: directory and repository name
# ==============================================================================

if [ -z "$TARGET_DIR" ]; then
  if [ ! -t 0 ]; then
    TARGET_DIR="$PWD"
  else
    IFS= read -r -p "$(echo -e "${CYAN}$(t ask_dir)${NC}")" TARGET_DIR || TARGET_DIR=""
    TARGET_DIR="${TARGET_DIR:-$PWD}"
  fi
fi

# Expand leading ~
TARGET_DIR="${TARGET_DIR/#\~/$HOME}"

if [ ! -d "$TARGET_DIR" ]; then
  echo -e "${YELLOW}$(t dir_creating "$TARGET_DIR")${NC}"
  mkdir -p -- "$TARGET_DIR"
fi

if [ ! -t 0 ]; then
  die no_tty
fi

IFS= read -r -p "$(echo -e "${CYAN}$(t ask_name)${NC}")" REPO_NAME || REPO_NAME=""
REPO_NAME="${REPO_NAME#"${REPO_NAME%%[![:space:]]*}"}"
REPO_NAME="${REPO_NAME%"${REPO_NAME##*[![:space:]]}"}"

if [ -z "$REPO_NAME" ] || [[ ! "$REPO_NAME" =~ ^[a-zA-Z0-9_.-]+$ ]]; then
  die bad_name "$REPO_NAME"
fi

FULL_PATH="$TARGET_DIR/$REPO_NAME"

if [ -d "$FULL_PATH" ]; then
  echo -e "${YELLOW}$(t dir_exists "$FULL_PATH")${NC}"
  IFS= read -r -p "$(echo -e "${CYAN}$(t dir_exists_use)${NC}")" use_it || use_it=""
  [[ "$use_it" =~ ^[Yy] ]] || { echo -e "${YELLOW}$(t aborted)${NC}"; exit 0; }
fi

# ==============================================================================
# Ask: what to create
# ==============================================================================

ask_yes() {
  local prompt="$1" ans
  IFS= read -r -p "$(echo -e "${CYAN}${prompt}${NC}")" ans || ans=""
  ans="${ans:-Y}"
  [[ "$ans" =~ ^[Yy] ]]
}

CREATE_README=0
README_DESC=""
if ask_yes "$(t ask_readme)"; then
  CREATE_README=1
  IFS= read -r -p "$(echo -e "${CYAN}$(t ask_readme_desc)${NC}")" README_DESC || README_DESC=""
fi

CREATE_GITIGNORE=0
GITIGNORE_CHOICE=""
GITIGNORE_CUSTOM=""
if ask_yes "$(t ask_gitignore)"; then
  CREATE_GITIGNORE=1
  echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}"
  echo -e "${YELLOW}$(t gitignore_menu_title)${NC}"
  echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}"
  echo -e "  ${GREEN}1${NC}) $(t gitignore_1)"
  echo -e "  ${GREEN}2${NC}) $(t gitignore_2)"
  echo -e "  ${GREEN}3${NC}) $(t gitignore_3)"
  echo -e "  ${GREEN}4${NC}) $(t gitignore_4)"
  echo -e "  ${GREEN}5${NC}) $(t gitignore_5)"
  echo -e "  ${GREEN}6${NC}) $(t gitignore_6)"
  echo -e "  ${GREEN}7${NC}) $(t gitignore_7)"
  while :; do
    printf '%s' "$(t gitignore_prompt)"
    IFS= read -r GITIGNORE_CHOICE || GITIGNORE_CHOICE=""
    GITIGNORE_CHOICE="${GITIGNORE_CHOICE#"${GITIGNORE_CHOICE%%[![:space:]]*}"}"
    GITIGNORE_CHOICE="${GITIGNORE_CHOICE%"${GITIGNORE_CHOICE##*[![:space:]]}"}"
    if [[ "$GITIGNORE_CHOICE" =~ ^[1-7]$ ]]; then
      break
    fi
    echo -e "${RED}$(t gitignore_invalid)${NC}"
  done
  if [ "$GITIGNORE_CHOICE" = "7" ]; then
    echo -e "${CYAN}$(t gitignore_custom_prompt)${NC}"
    while IFS= read -r line; do
      [ -z "$line" ] && break
      GITIGNORE_CUSTOM+="$line"$'\n'
    done
  fi
fi

CREATE_STRUCTURE=0
if ask_yes "$(t ask_structure)"; then
  CREATE_STRUCTURE=1
fi

STARTER_KIND="none"
if [ "$CREATE_STRUCTURE" -eq 1 ]; then
  echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}"
  echo -e "${YELLOW}$(t starter_menu_title)${NC}"
  echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}"
  echo -e "  ${GREEN}1${NC}) $(t starter_none)"
  echo -e "  ${GREEN}2${NC}) $(t starter_bash)"
  echo -e "  ${GREEN}3${NC}) $(t starter_python)"
  echo -e "  ${GREEN}4${NC}) $(t starter_cpp)"
  echo -e "  ${GREEN}5${NC}) $(t starter_rust)"
  while :; do
    printf '%s' "$(t starter_prompt)"
    IFS= read -r STARTER_CHOICE || STARTER_CHOICE=""
    STARTER_CHOICE="${STARTER_CHOICE#"${STARTER_CHOICE%%[![:space:]]*}"}"
    STARTER_CHOICE="${STARTER_CHOICE%"${STARTER_CHOICE##*[![:space:]]}"}"
    case "$STARTER_CHOICE" in
      1) STARTER_KIND="none"; break ;;
      2) STARTER_KIND="bash"; break ;;
      3) STARTER_KIND="python"; break ;;
      4) STARTER_KIND="cpp"; break ;;
      5) STARTER_KIND="rust"; break ;;
      *) echo -e "${RED}$(t starter_invalid)${NC}" ;;
    esac
  done
fi

# ==============================================================================
# Plan
# ==============================================================================

echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}📋 $(t plan_title)${NC}"
echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}$(t plan_location "$FULL_PATH")${NC}"
echo -e "${CYAN}$(t plan_files)${NC}"

printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH" "$NC"

if [ "$CREATE_README" -eq 1 ]; then
  printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/README.md" "$NC"
fi
if [ "$CREATE_GITIGNORE" -eq 1 ]; then
  printf "$(t plan_item_file)\n" "$YELLOW" "$FULL_PATH/.gitignore" "$NC"
fi
if [ "$CREATE_STRUCTURE" -eq 1 ]; then
  printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/src" "$NC"
  printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/tests" "$NC"
  printf "$(t plan_item_dir)\n" "$GREEN" "$FULL_PATH/docs" "$NC"
  case "$STARTER_KIND" in
    bash)
      printf "$(t plan_item_starter)\n" "$YELLOW" "$FULL_PATH/src/main.sh" "$NC" "$CYAN" "bash" "$NC"
      ;;
    python)
      printf "$(t plan_item_starter)\n" "$YELLOW" "$FULL_PATH/src/main.py" "$NC" "$CYAN" "python" "$NC"
      ;;
    cpp)
      printf "$(t plan_item_starter)\n" "$YELLOW" "$FULL_PATH/src/main.cpp" "$NC" "$CYAN" "C/C++" "$NC"
      ;;
    rust)
      printf "$(t plan_item_starter)\n" "$YELLOW" "$FULL_PATH/src/main.rs" "$NC" "$CYAN" "Rust" "$NC"
      ;;
  esac
fi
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

# README.md
if [ "$CREATE_README" -eq 1 ]; then
  {
    printf '# %s\n' "$REPO_NAME"
    if [ -n "$README_DESC" ]; then
      printf '\n## Description\n\n%s\n' "$README_DESC"
    fi
    printf '\n## Usage\n\n```bash\n# Add usage examples here\n```\n'
    printf '\n## License\n\n[Add your license here]\n'
  } > README.md
  echo -e "${GREEN}✓ $(t created_file "$FULL_PATH/README.md")${NC}"
fi

# .gitignore
if [ "$CREATE_GITIGNORE" -eq 1 ]; then
  case "$GITIGNORE_CHOICE" in
    1) printf '%s\n' "__pycache__/" "*.pyc" "*.pyo" "*.pyd" ".Python" "env/" "venv/" ".env" ".DS_Store" > .gitignore ;;
    2) printf '%s\n' "node_modules/" "npm-debug.log*" "yarn-debug.log*" "yarn-error.log*" ".env" ".DS_Store" > .gitignore ;;
    3) printf '%s\n' "*.class" "*.jar" "*.war" "*.ear" "target/" ".env" ".DS_Store" > .gitignore ;;
    4) printf '%s\n' "bin/" "vendor/" ".env" ".DS_Store" > .gitignore ;;
    5) printf '%s\n' "target/" "**/*.rs.bk" ".env" ".DS_Store" > .gitignore ;;
    6) printf '%s\n' "build/" "*.o" "*.a" "*.so" "*.out" ".env" ".DS_Store" > .gitignore ;;
    7) printf '%s' "$GITIGNORE_CUSTOM" > .gitignore ;;
  esac
  echo -e "${GREEN}✓ $(t created_file "$FULL_PATH/.gitignore")${NC}"
fi

# Project structure and starter file
if [ "$CREATE_STRUCTURE" -eq 1 ]; then
  mkdir -p src tests docs
  echo -e "${GREEN}✓ $(t created_dir "$FULL_PATH/src")${NC}"
  echo -e "${GREEN}✓ $(t created_dir "$FULL_PATH/tests")${NC}"
  echo -e "${GREEN}✓ $(t created_dir "$FULL_PATH/docs")${NC}"

  case "$STARTER_KIND" in
    bash)
      cat > src/main.sh <<EOF
#!/usr/bin/env bash
# $REPO_NAME — main script
set -Eeuo pipefail

echo "Hello from $REPO_NAME!"
EOF
      chmod +x src/main.sh
      echo -e "${GREEN}✓ $(t created_starter "$FULL_PATH/src/main.sh" "bash")${NC}"
      ;;
    python)
      cat > src/main.py <<EOF
#!/usr/bin/env python3
"""$REPO_NAME — main module."""

def main():
    print("Hello from $REPO_NAME!")

if __name__ == "__main__":
    main()
EOF
      chmod +x src/main.py
      echo -e "${GREEN}✓ $(t created_starter "$FULL_PATH/src/main.py" "python")${NC}"
      ;;
    cpp)
      cat > src/main.cpp <<EOF
// $REPO_NAME — main source
#include <iostream>

int main() {
    std::cout << "Hello from $REPO_NAME!" << std::endl;
    return 0;
}
EOF
      echo -e "${GREEN}✓ $(t created_starter "$FULL_PATH/src/main.cpp" "C/C++")${NC}"
      ;;
    rust)
      cat > src/main.rs <<EOF
// $REPO_NAME — main source
fn main() {
    println!("Hello from $REPO_NAME!");
}
EOF
      echo -e "${GREEN}✓ $(t created_starter "$FULL_PATH/src/main.rs" "Rust")${NC}"
      ;;
  esac
fi

# ==============================================================================
# Git init and first commit
# ==============================================================================

echo -e "${CYAN}$(t git_init)${NC}"
git init -q
git add -A

IFS= read -r -p "$(echo -e "${CYAN}$(t ask_commit)${NC}")" COMMIT_MSG || COMMIT_MSG=""
COMMIT_MSG="${COMMIT_MSG:-Initial commit}"

echo -e "${CYAN}$(t git_commit)${NC}"
git commit -q -m "$COMMIT_MSG"
echo -e "${GREEN}✓ $(t git_commit_done "$COMMIT_MSG")${NC}"

# ==============================================================================
# Summary
# ==============================================================================

echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}📊 $(t summary_title)${NC}"
echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}$(t summary_location "$FULL_PATH")${NC}"
echo -e "${CYAN}$(t summary_contents)${NC}"
ls -la
echo
echo -e "${YELLOW}$(t next_steps)${NC}"
echo -e "$(t next_step_cd "$FULL_PATH")"
echo -e "$(t next_step_add)"
echo -e "$(t next_step_commit)"
echo -e "$(t next_step_push)"
echo
echo -e "${GREEN}✓ $(t done)${NC}"
