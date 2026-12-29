#!/bin/bash -
#===============================================================================
#
#          FILE: file_eraser.sh
#
#         USAGE: ./file_eraser.sh
#
#   DESCRIPTION: 
#
#       OPTIONS: ---
#  REQUIREMENTS: ---
#          BUGS: ---
#         NOTES: ---
#        AUTHOR: Oleg Sokolov (Al`Sapsan), 
#        GitHub: https://github.com/al-sapsan
#       CREATED: 12/28/2026 18:33:27
#      REVISION:  ---
#===============================================================================

set -o nounset                                  # Treat unset variables as an error

#!/usr/bin/env bash
# file_eraser — safely erase files older than N days from a chosen directory.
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
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/file_eraser"
CONFIG_FILE="$CONFIG_DIR/lang"

# ==============================================================================
# i18n helpers
# ==============================================================================
declare -A MESSAGES_EN=(
  [banner_title]="FILE ERASER — OLD FILE CLEANER"
  [banner_sub]="file_eraser — safely delete files older than N days"
  [lang_prompt]="Select interface language:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Invalid choice. Please enter 1 or 2."
  [lang_saved]="Language saved. You can change it later with --lang en|ru."
  [ask_dir]="Directory to clean: "
  [days_menu_title]="How old must files be to be deleted?"
  [days_menu_1]="1 day"
  [days_menu_2]="2 days"
  [days_menu_3]="3 days"
  [days_menu_7]="7 days (1 week)"
  [days_menu_14]="14 days (2 weeks)"
  [days_menu_30]="30 days (1 month)"
  [days_menu_90]="90 days (3 months)"
  [days_menu_custom]="Custom number of days..."
  [days_menu_prompt]="Select> "
  [days_menu_invalid]="Invalid choice. Enter a number from the list."
  [days_custom_prompt]="Enter number of days: "
  [bad_dir]="Directory not found: %s"
  [bad_days]="Invalid number of days: %s (must be a positive integer)."
  [scanning]="🔍 Scanning %s for files older than %s days..."
  [no_files]="✨ No files older than %s days found in %s."
  [plan_header]="📋 Files to delete (%d):"
  [plan_size]="Total size to free: %s"
  [dry_run]="--dry-run: no files were deleted."
  [confirm]="Proceed and delete these files? [Y/n] "
  [aborted]="❎ Aborted. No files were deleted."
  [deleting]="🗑️  Deleting files..."
  [removed]="removed %s"
  [removed_count]="✅ Deleted %d file(s), freed %s."
  [done]="✅ Done."
  [log_written]="Log written to %s"
  [bad_option]="unknown option: %s (try --help)"
  [no_tty]="stdin is not a TTY; pass --days and a directory explicitly"
  [help_usage]="Usage: file_eraser [options] [directory]"
  [help_desc]="Finds and deletes files older than N days in the given directory.\nShows a plan of what will be deleted and asks for confirmation first."
  [help_interactive]="If no directory is given, you will be prompted for it.\nIf --days is not given, a numbered menu is shown to choose the age."
  [help_options]="Options:"
  [help_opt_d]="-d, --days N        Delete files older than N days (skips the age menu)"
  [help_opt_n]="-n, --dry-run       Show what would be deleted; make no changes"
  [help_opt_f]="-f, --force         Skip confirmation prompt"
  [help_opt_l]="-l, --lang en|ru    Interface language: for Russian type '--lang ru'"
  [help_opt_debug]="    --debug         Enable 'set -x' for troubleshooting"
  [help_opt_h]="-h, --help          Show this help and exit 0"
  [help_keys_title]="Age menu keys:"
  [help_keys_1]="  Enter the number of the age option (1, 2, 3, ...)."
  [help_keys_2]="  Choose the last option to enter a custom number of days."
)

declare -A MESSAGES_RU=(
  [banner_title]="УДАЛЕНИЕ СТАРЫХ ФАЙЛОВ"
  [banner_sub]="file_eraser — безопасное удаление файлов старше N дней"
  [lang_prompt]="Выберите язык интерфейса:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Неверный выбор. Введите 1 или 2."
  [lang_saved]="Язык сохранён. Изменить можно флагом --lang en|ru."
  [ask_dir]="Каталог для очистки: "
  [days_menu_title]="Файлы какого возраста нужно удалить?"
  [days_menu_1]="1 день"
  [days_menu_2]="2 дня"
  [days_menu_3]="3 дня"
  [days_menu_7]="7 дней (1 неделя)"
  [days_menu_14]="14 дней (2 недели)"
  [days_menu_30]="30 дней (1 месяц)"
  [days_menu_90]="90 дней (3 месяца)"
  [days_menu_custom]="Своё количество дней..."
  [days_menu_prompt]="Выбор> "
  [days_menu_invalid]="Неверный выбор. Введите номер из списка."
  [days_custom_prompt]="Введите количество дней: "
  [bad_dir]="Каталог не найден: %s"
  [bad_days]="Неверное число дней: %s (должно быть положительным целым)."
  [scanning]="🔍 Сканирование %s на наличие файлов старше %s дней..."
  [no_files]="✨ Файлов старше %s дней в %s не найдено."
  [plan_header]="📋 Файлы к удалению (%d):"
  [plan_size]="Всего будет освобождено: %s"
  [dry_run]="--dry-run: файлы не удалялись."
  [confirm]="Удалить эти файлы? [Y/n] "
  [aborted]="❎ Отменено. Файлы не удалены."
  [deleting]="🗑️  Удаление файлов..."
  [removed]="удалён %s"
  [removed_count]="✅ Удалено файлов: %d, освобождено %s."
  [done]="✅ Готово."
  [log_written]="Лог записан в %s"
  [bad_option]="неизвестная опция: %s (см. --help)"
  [no_tty]="stdin не является TTY; передайте --days и каталог явно"
  [help_usage]="Использование: file_eraser [опции] [каталог]"
  [help_desc]="Находит и удаляет файлы старше N дней в указанном каталоге.\nПоказывает план удаления и запрашивает подтверждение."
  [help_interactive]="Если каталог не указан, он будет запрошен интерактивно.\nЕсли --days не задан, показывается меню выбора возраста."
  [help_options]="Опции:"
  [help_opt_d]="-d, --days N        Удалить файлы старше N дней (пропускает меню возраста)"
  [help_opt_n]="-n, --dry-run       Показать, что будет удалено; ничего не менять"
  [help_opt_f]="-f, --force         Пропустить запрос подтверждения"
  [help_opt_l]="-l, --lang en|ru    Язык интерфейса: для английского '--lang en'"
  [help_opt_debug]="    --debug         Включить 'set -x' для отладки"
  [help_opt_h]="-h, --help          Показать справку и выйти с кодом 0"
  [help_keys_title]="Клавиши меню возраста:"
  [help_keys_1]="  Введите номер варианта возраста (1, 2, 3, ...)."
  [help_keys_2]="  Выберите последний вариант, чтобы ввести своё число дней."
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
  local fmt="${MESSAGES[$key]:-$key}"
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

die() { echo -e "${RED}✗ file_eraser:${NC} $(t "$1" "${@:2}")" >&2; exit 1; }

usage() {
  echo -e "${CYAN}$(t help_usage)${NC}"
  echo
  echo -e "$(t help_desc)"
  echo
  echo -e "$(t help_interactive)"
  echo
  echo -e "${YELLOW}$(t help_options)${NC}"
  echo -e "  ${GREEN}$(t help_opt_d)${NC}"
  echo -e "  ${GREEN}$(t help_opt_n)${NC}"
  echo -e "  ${GREEN}$(t help_opt_f)${NC}"
  echo -e "  ${GREEN}$(t help_opt_l)${NC}"
  echo -e "  ${GREEN}$(t help_opt_debug)${NC}"
  echo -e "  ${GREEN}$(t help_opt_h)${NC}"
  echo
  echo -e "${YELLOW}$(t help_keys_title)${NC}"
  echo -e "$(t help_keys_1)"
  echo -e "$(t help_keys_2)"
}

DAYS=""
DAYS_SET=0
FORCE=0
DRY_RUN=0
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
    -d|--days)
      shift
      DAYS="${1:-}"
      [[ "$DAYS" =~ ^[0-9]+$ ]] && [ "$DAYS" -gt 0 ] || die bad_days "$DAYS"
      DAYS_SET=1
      ;;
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

# ==============================================================================
# Interactive prompts
# ==============================================================================

if [ -z "$TARGET_DIR" ]; then
  if [ ! -t 0 ]; then
    die no_tty
  fi
  IFS= read -r -p "$(echo -e "${CYAN}$(t ask_dir)${NC}")" TARGET_DIR || TARGET_DIR=""
fi

if [ ! -d "$TARGET_DIR" ]; then
  die bad_dir "$TARGET_DIR"
fi

# ==============================================================================
# Age menu — fixed numbered options, custom entry last
# ==============================================================================

choose_days() {
  local -a values=(1 2 3 7 14 30 90)
  local -a labels=(
    "$(t days_menu_1)"
    "$(t days_menu_2)"
    "$(t days_menu_3)"
    "$(t days_menu_7)"
    "$(t days_menu_14)"
    "$(t days_menu_30)"
    "$(t days_menu_90)"
  )
  local custom_idx=$(( ${#values[@]} + 1 ))
  local custom_label
  custom_label="$(t days_menu_custom)"

  echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}"
  echo -e "${YELLOW}$(t days_menu_title)${NC}"
  echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}"

  local i
  for i in "${!values[@]}"; do
    printf '  %s%2d)%s %s\n' "$GREEN" "$((i+1))" "$NC" "${labels[$i]}"
  done
  printf '  %s%2d)%s %s\n' "$GREEN" "$custom_idx" "$NC" "$custom_label"
  echo

  local choice
  while :; do
    printf '%s' "$(t days_menu_prompt)"
    if ! IFS= read -r choice; then
      echo -e "${YELLOW}$(t aborted)${NC}"
      exit 0
    fi
    choice="${choice#"${choice%%[![:space:]]*}"}"
    choice="${choice%"${choice##*[![:space:]]}"}"
    [ -z "$choice" ] && continue

    if [[ "$choice" =~ ^[0-9]+$ ]]; then
      if [ "$choice" -ge 1 ] && [ "$choice" -le "${#values[@]}" ]; then
        DAYS="${values[$((choice-1))]}"
        return 0
      elif [ "$choice" -eq "$custom_idx" ]; then
        local custom
        printf '%s' "$(t days_custom_prompt)"
        if ! IFS= read -r custom; then
          echo -e "${YELLOW}$(t aborted)${NC}"
          exit 0
        fi
        custom="${custom#"${custom%%[![:space:]]*}"}"
        custom="${custom%"${custom##*[![:space:]]}"}"
        if [[ "$custom" =~ ^[0-9]+$ ]] && [ "$custom" -gt 0 ]; then
          DAYS="$custom"
          return 0
        else
          echo -e "${RED}$(t bad_days "$custom")${NC}"
        fi
      else
        echo -e "${RED}$(t days_menu_invalid)${NC}"
      fi
    else
      echo -e "${RED}$(t days_menu_invalid)${NC}"
    fi
  done
}

if [ "$DAYS_SET" -eq 0 ]; then
  if [ ! -t 0 ]; then
    die no_tty
  fi
  choose_days
fi

# ==============================================================================
# Scan for files
# ==============================================================================

echo -e "${CYAN}$(t scanning "$TARGET_DIR" "$DAYS")${NC}"

declare -a FILES_TO_DELETE=()
declare -a FILE_SIZES=()
total_bytes=0

while IFS= read -r -d '' file; do
  FILES_TO_DELETE+=("$file")
  size=$(stat -c '%s' "$file" 2>/dev/null || echo 0)
  FILE_SIZES+=("$size")
  total_bytes=$((total_bytes + size))
done < <(find "$TARGET_DIR" -type f -mtime "+$DAYS" -print0 2>/dev/null | sort -z)

human_size() {
  local bytes=$1
  if [ "$bytes" -lt 1024 ]; then
    printf '%d B' "$bytes"
  elif [ "$bytes" -lt 1048576 ]; then
    printf '%.1f KB' "$(awk -v b="$bytes" 'BEGIN{print b/1024}')"
  elif [ "$bytes" -lt 1073741824 ]; then
    printf '%.1f MB' "$(awk -v b="$bytes" 'BEGIN{print b/1048576}')"
  else
    printf '%.1f GB' "$(awk -v b="$bytes" 'BEGIN{print b/1073741824}')"
  fi
}

if [ "${#FILES_TO_DELETE[@]}" -eq 0 ]; then
  echo -e "${GREEN}$(t no_files "$DAYS" "$TARGET_DIR")${NC}"
  exit 0
fi

# ==============================================================================
# Plan
# ==============================================================================

echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}📋 $(t plan_header "${#FILES_TO_DELETE[@]}")${NC}"
echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"

for i in "${!FILES_TO_DELETE[@]}"; do
  printf '  %s- %s%s %s(%s)%s\n' \
    "$YELLOW" "${FILES_TO_DELETE[$i]}" "$NC" \
    "$CYAN" "$(human_size "${FILE_SIZES[$i]}")" "$NC"
done

echo
echo -e "${CYAN}$(t plan_size "$(human_size "$total_bytes")")${NC}"
echo

if [ "$DRY_RUN" -eq 1 ]; then
  echo -e "${GREEN}$(t dry_run)${NC}"
  exit 0
fi

if [ "$FORCE" -eq 0 ]; then
  IFS= read -r -p "$(echo -e "${CYAN}$(t confirm)${NC}")" ans || ans=""
  ans=${ans:-Y}
  [[ "$ans" =~ ^[Yy] ]] || { echo -e "${YELLOW}$(t aborted)${NC}"; exit 0; }
fi

# ==============================================================================
# Delete
# ==============================================================================

echo -e "${CYAN}$(t deleting)${NC}"

deleted_count=0
for i in "${!FILES_TO_DELETE[@]}"; do
  f="${FILES_TO_DELETE[$i]}"
  if rm -f -- "$f"; then
    deleted_count=$((deleted_count + 1))
    echo -e "${GREEN}✓ $(t removed "$f")${NC}"
  fi
done

echo -e "${GREEN}$(t removed_count "$deleted_count" "$(human_size "$total_bytes")")${NC}"
echo -e "${GREEN}✓ $(t done)${NC}"
