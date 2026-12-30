#!/usr/bin/env bash
# ==============================================================================
#
#          FILE: old2rm.sh
#         USAGE: ./old2rm.sh
#
#   DESCRIPTION: safely erase files older than N days from a chosen directory.
#                See README.md for details.
#
#  REQUIREMENTS: find, sort, awk (POSIX)
#        AUTHOR: Oleg Sokolov (Al`Sapsan)
#        GitHub: https://github.com/al-sapsan
#       CREATED: 2025-12-12 18:33:27
#       VERSION: 2.3
#       UPDATED: 2026-12-30
#       LICENSE: MIT License
#
#      SPDX-License-Identifier: MIT
#      Copyright (c) 2025 Oleg Sokolov (Al`Sapsan)
# ==============================================================================

set -Eeuo pipefail
IFS=$'\n\t'
export LC_ALL=C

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
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/old2rm"
CONFIG_FILE="$CONFIG_DIR/lang"

# ==============================================================================
# i18n helpers
# ==============================================================================
declare -A MESSAGES_EN=(
  [banner_title]="OLD2RM — OLD FILE CLEANER"
  [banner_sub]="old2rm — safely delete files older than N days"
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
  [bad_days]="Invalid number of days: %s (must be a positive integer, 1-3650)."
  [refuse_dangerous]="Refusing to scan %s — it is too broad a target. Choose a subdirectory instead."
  [scanning]="🔍 Scanning %s for files older than %s days..."
  [scanning_1]="🔍 Scanning %s for files older than 1 day..."
  [scan_failed]="Failed to scan %s (permission denied or I/O error)."
  [no_files]="✨ No files older than %s days found in %s."
  [no_files_1]="✨ No files older than 1 day found in %s."
  [plan_header]="📋 Files to delete (%d):"
  [plan_size]="Total size to free: %s"
  [dry_run]="--dry-run: no files were deleted."
  [confirm]="Proceed and delete these files? [Y/n] "
  [aborted]="❌ Aborted. No files were deleted."
  [deleting]="🗑️  Deleting files..."
  [removed]="removed %s"
  [remove_failed]="⛔️ could not remove: %s"
  [removed_count]="✅ Deleted %d of %d file(s), freed %s."
  [removed_count_1]="✅ Deleted 1 file, freed %s."
  [done]="✅ Done."
  [log_written]="Log written to %s"
  [bad_option]="unknown option: %s (try --help)"
  [bad_lang]="invalid language: %s (expected 'en' or 'ru')"
  [no_tty]="stdin is not a TTY; pass --days and a directory explicitly"
  [help_usage]="Usage: old2rm [options] [directory]"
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
  [banner_title]="OLD2RM — УДАЛЕНИЕ СТАРЫХ ФАЙЛОВ"
  [banner_sub]="old2rm — безопасное удаление файлов старше N дней"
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
  [bad_days]="Неверное число дней: %s (должно быть положительным целым, 1-3650)."
  [refuse_dangerous]="Отказ сканировать %s — слишком широкая цель. Выберите подкаталог."
  [scanning]="🔍 Сканирование %s на наличие файлов старше %s дней..."
  [scanning_1]="🔍 Сканирование %s на наличие файлов старше 1 дня..."
  [scan_failed]="Не удалось просканировать %s (нет доступа или ошибка ввода-вывода)."
  [no_files]="✨ Файлов старше %s дней в %s не найдено."
  [no_files_1]="✨ Файлов старше 1 дня в %s не найдено."
  [plan_header]="📋 Файлы к удалению (%d):"
  [plan_size]="Всего будет освобождено: %s"
  [dry_run]="--dry-run: файлы не удалялись."
  [confirm]="Удалить эти файлы? [Y/n] "
  [aborted]="❌ Отменено. Файлы не удалены."
  [deleting]="🗑️  Удаление файлов..."
  [removed]="удалён %s"
  [remove_failed]="⛔️ не удалось удалить: %s"
  [removed_count]="✅ Удалено %d из %d файлов, освобождено %s."
  [removed_count_1]="✅ Удалён 1 файл, освобождено %s."
  [done]="✅ Готово."
  [log_written]="Лог записан в %s"
  [bad_option]="неизвестная опция: %s (см. --help)"
  [bad_lang]="неверный язык: %s (ожидается 'en' или 'ru')"
  [no_tty]="stdin не является TTY; передайте --days и каталог явно"
  [help_usage]="Использование: old2rm [опции] [каталог]"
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

# Verify EN and RU tables stay in sync at startup.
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
  local fmt="${MESSAGES[$key]:-$key}"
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
  # Pad by display columns, not bytes (UTF-8 aware via ${#var}).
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

die() { echo -e "${RED}✗ old2rm:${NC} $(t "$1" "${@:2}")" >&2; exit 1; }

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

# Validate DAYS as a bounded positive integer (1-3650) before use so huge
# values cannot cause arithmetic overflow in tests.
validate_days() {
  local v="$1"
  if ! [[ "$v" =~ ^[0-9]+$ ]]; then
    return 1
  fi
  local n="${v#"${v%%[!0]*}"}"
  [ -z "$n" ] && n="0"
  if [ "${#n}" -gt 4 ]; then
    return 1
  fi
  if [ "$n" -lt 1 ] || [ "$n" -gt 3650 ]; then
    return 1
  fi
  return 0
}

load_saved_language
select_messages
check_message_parity

while [ $# -gt 0 ]; do
  case "$1" in
    -d|--days)
      shift
      DAYS="${1:-}"
      if ! validate_days "$DAYS"; then
        die bad_days "$DAYS"
      fi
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

# ==============================================================================
# Helpers
# ==============================================================================

# read -p does not interpret \033 escapes; print the colored prompt with
# printf, then read with an empty prompt.
read_colored() {
  local __var="$1" __key="$2"
  printf '%s' "$(echo -e "${CYAN}$(t "$__key")${NC}")"
  IFS= read -r "$__var" || eval "$__var=''"
}

# Portable file size — tries GNU 'stat -c', then BSD 'stat -f', then 0.
# Output is stripped of whitespace so arithmetic never sees a trailing newline.
file_size() {
  local f="$1" s=""
  s=$(stat -c '%s' -- "$f" 2>/dev/null) || \
  s=$(stat -f '%z' -- "$f" 2>/dev/null) || \
  s="0"
  s="${s//[[:space:]]/}"
  [ -n "$s" ] || s="0"
  printf '%s' "$s"
}

# Human-readable size (B / KB / MB / GB).
human_size() {
  local bytes="$1"
  if [ "$bytes" -lt 1024 ]; then
    printf '%d B' "$bytes"
  elif [ "$bytes" -lt 1048576 ]; then
    printf '%.1f KB' "$(awk -v b="$bytes" 'BEGIN{printf "%.1f", b/1024}')"
  elif [ "$bytes" -lt 1073741824 ]; then
    printf '%.1f MB' "$(awk -v b="$bytes" 'BEGIN{printf "%.1f", b/1048576}')"
  else
    printf '%.1f GB' "$(awk -v b="$bytes" 'BEGIN{printf "%.1f", b/1073741824}')"
  fi
}

# Refuse to run on '/', '$HOME', an ancestor of $HOME, or a short system path.
is_dangerous_target() {
  local dir="$1"
  local abs
  abs="$(cd -- "$dir" 2>/dev/null && pwd -P)" || return 1
  # Exact matches.
  case "$abs" in
    /|/home|/usr|/var|/etc|/opt|/root|/Users|"$HOME") return 0 ;;
  esac
  # Refuse any ancestor of $HOME (e.g. /home when $HOME is /home/user).
  case "$HOME/" in
    "$abs"/*) return 0 ;;
  esac
  return 1
}

# Write a log of what was planned / deleted.
write_log() {
  local log_dir="$HOME/.local/state/old2rm"
  local log_file="$log_dir/old2rm_$(date +%Y%m%d_%H%M%S).log"
  mkdir -p -- "$log_dir" 2>/dev/null || return 1
  {
    printf 'old2rm log\n'
    printf 'timestamp: %s\n' "$(date)"
    printf 'target: %s\n' "$TARGET_DIR"
    printf 'days: %s\n' "$DAYS"
    printf 'dry_run: %s\n' "$DRY_RUN"
    printf 'total_bytes: %s\n' "$total_bytes"
    printf 'planned: %d\n' "${#FILES_TO_DELETE[@]}"
    printf 'deleted: %d\n' "${deleted_count:-0}"
    printf 'failed: %d\n' "${failed_count:-0}"
    printf -- '---\n'
    local i
    for i in "${!FILES_TO_DELETE[@]}"; do
      printf '%s\t%s\n' "${FILE_SIZES[$i]}" "${FILES_TO_DELETE[$i]}"
    done
  } > "$log_file"
  echo -e "${GREEN}$(t log_written "$log_file")${NC}"
}

# ==============================================================================
# Interactive prompts
# ==============================================================================

if [ -z "$TARGET_DIR" ]; then
  if [ ! -t 0 ]; then
    die no_tty
  fi
  read_colored TARGET_DIR ask_dir
  # Trim whitespace and default to the current directory.
  TARGET_DIR="${TARGET_DIR#"${TARGET_DIR%%[![:space:]]*}"}"
  TARGET_DIR="${TARGET_DIR%"${TARGET_DIR##*[![:space:]]}"}"
  TARGET_DIR="${TARGET_DIR:-$PWD}"
  # Expand a leading ~ so "~/Downloads" works.
  TARGET_DIR="${TARGET_DIR/#\~/$HOME}"
fi

if [ ! -d "$TARGET_DIR" ]; then
  die bad_dir "$TARGET_DIR"
fi

if is_dangerous_target "$TARGET_DIR"; then
  die refuse_dangerous "$TARGET_DIR"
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
        if [ -z "$custom" ]; then
          continue
        fi
        if validate_days "$custom"; then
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

if [ "$DAYS" -eq 1 ]; then
  echo -e "${CYAN}$(t scanning_1 "$TARGET_DIR")${NC}"
else
  echo -e "${CYAN}$(t scanning "$TARGET_DIR" "$DAYS")${NC}"
fi

declare -a FILES_TO_DELETE=()
declare -a FILE_SIZES=()
total_bytes=0

# GNU find: '+N' means "N+1 days or more", so:
#   "older than 1 day"  -> -mtime +0
#   "older than N days" -> -mtime +$((N-1))   (N > 1)
if [ "$DAYS" -le 1 ]; then
  MTIME_ARG="+0"
else
  MTIME_ARG="+$((DAYS - 1))"
fi

# Stream find output through a temp file so NUL bytes survive.
# Bash variables cannot hold NUL bytes — capturing 'find -print0' in a
# variable silently drops the separators and concatenates all paths.
TMP_FIND=$(mktemp) || { echo -e "${RED}mktemp failed${NC}" >&2; exit 1; }
trap 'rm -f -- "$TMP_FIND"' EXIT

if ! find "$TARGET_DIR" -type f -mtime "$MTIME_ARG" -print0 > "$TMP_FIND" 2>/dev/null; then
  # find exits non-zero if it cannot traverse any subdirectory (permission
  # denied, I/O error, broken symlink loop). It may still have emitted paths
  # it could read — warn and continue with whatever is in the temp file.
  echo -e "${YELLOW}$(t scan_failed "$TARGET_DIR")${NC}" >&2
fi

while IFS= read -r -d '' file; do
  [ -n "$file" ] || continue
  FILES_TO_DELETE+=("$file")
  size=$(file_size "$file")
  FILE_SIZES+=("$size")
  total_bytes=$((total_bytes + size))
done < "$TMP_FIND"

rm -f -- "$TMP_FIND"
trap - EXIT

# Sort the display order in bash (portable — no 'sort -z').
if [ "${#FILES_TO_DELETE[@]}" -gt 1 ]; then
  mapfile -t SORTED_IDX < <(
    for i in "${!FILES_TO_DELETE[@]}"; do
      printf '%d\t%s\n' "$i" "${FILES_TO_DELETE[$i]}"
    done | sort -t $'\t' -k2
  )
  declare -a NEW_FILES=() NEW_SIZES=()
  for entry in "${SORTED_IDX[@]}"; do
    idx="${entry%%$'\t'*}"
    NEW_FILES+=("${FILES_TO_DELETE[$idx]}")
    NEW_SIZES+=("${FILE_SIZES[$idx]}")
  done
  FILES_TO_DELETE=("${NEW_FILES[@]}")
  FILE_SIZES=("${NEW_SIZES[@]}")
fi

if [ "${#FILES_TO_DELETE[@]}" -eq 0 ]; then
  if [ "$DAYS" -eq 1 ]; then
    echo -e "${GREEN}$(t no_files_1 "$TARGET_DIR")${NC}"
  else
    echo -e "${GREEN}$(t no_files "$DAYS" "$TARGET_DIR")${NC}"
  fi
  exit 0
fi

# ==============================================================================
# Plan
# ==============================================================================

echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}📋 $(t plan_header "${#FILES_TO_DELETE[@]}")${NC}"
echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"

# Cache human_size results to avoid N awk forks.
declare -a HUMAN_SIZES=()
for i in "${!FILE_SIZES[@]}"; do
  HUMAN_SIZES[$i]="$(human_size "${FILE_SIZES[$i]}")"
done

for i in "${!FILES_TO_DELETE[@]}"; do
  printf '  %s- %s%s %s(%s)%s\n' \
    "$YELLOW" "${FILES_TO_DELETE[$i]}" "$NC" \
    "$CYAN" "${HUMAN_SIZES[$i]}" "$NC"
done

TOTAL_HUMAN="$(human_size "$total_bytes")"
echo
echo -e "${CYAN}$(t plan_size "$TOTAL_HUMAN")${NC}"
echo

if [ "$DRY_RUN" -eq 1 ]; then
  echo -e "${GREEN}$(t dry_run)${NC}"
  write_log || true
  exit 0
fi

if [ "$FORCE" -eq 0 ]; then
  printf '%s' "$(echo -e "${CYAN}$(t confirm)${NC}")"
  IFS= read -r ans || ans=""
  ans="${ans:-Y}"
  [[ "$ans" =~ ^[Yy] ]] || { echo -e "${YELLOW}$(t aborted)${NC}"; exit 0; }
fi

# ==============================================================================
# Delete
# ==============================================================================

echo -e "${CYAN}$(t deleting)${NC}"

deleted_count=0
failed_count=0
freed_bytes=0

for i in "${!FILES_TO_DELETE[@]}"; do
  f="${FILES_TO_DELETE[$i]}"
  if rm -f -- "$f" 2>/dev/null; then
    deleted_count=$((deleted_count + 1))
    freed_bytes=$((freed_bytes + ${FILE_SIZES[$i]}))
    echo -e "${GREEN}✓ $(t removed "$f")${NC}"
  else
    failed_count=$((failed_count + 1))
    echo -e "${RED}$(t remove_failed "$f")${NC}" >&2
  fi
done

FREED_HUMAN="$(human_size "$freed_bytes")"
if [ "$deleted_count" -eq 1 ] && [ "${#FILES_TO_DELETE[@]}" -eq 1 ]; then
  echo -e "${GREEN}$(t removed_count_1 "$FREED_HUMAN")${NC}"
else
  echo -e "${GREEN}$(t removed_count "$deleted_count" "${#FILES_TO_DELETE[@]}" "$FREED_HUMAN")${NC}"
fi

write_log || true

echo -e "${GREEN}$(t done)${NC}"
