#!/usr/bin/env bash
# ==============================================================================
#
#          FILE: conv4num.sh
#         USAGE: ./conv4num.sh
#
#   DESCRIPTION: interactive Bash tool for converting numbers between decimal,
#                binary, and hexadecimal formats with cross-platform support.
#                See README.md for details.
#
#  REQUIREMENTS: bc (Basic Calculator) — optional; built-in fallback used.
#        AUTHOR: Oleg Sokolov (Al`Sapsan)
#        GitHub: https://github.com/al-sapsan
#       CREATED: 2026-02-20 22:14:58
#       VERSION: 2.4
#       UPDATED: 2026-12-30
#       LICENSE: MIT License
#
#      SPDX-License-Identifier: MIT
#      Copyright (c) 2026 Oleg Sokolov (Al`Sapsan)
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
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/conv4num"
CONFIG_FILE="$CONFIG_DIR/lang"

# ==============================================================================
# i18n helpers
# ==============================================================================
declare -A MESSAGES_EN=(
  [banner_title]="CONV4NUM"
  [banner_sub]="conv4num — decimal, binary and hexadecimal"
  [lang_prompt]="Select interface language:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Invalid choice. Please enter 1 or 2."
  [lang_saved]="Language saved. You can change it later with --lang en|ru."
  [menu_title]="🔢 Choose operation"
  [menu_dec]="Decimal → Binary and Hexadecimal"
  [menu_bin]="Binary → Decimal and Hexadecimal"
  [menu_hex]="Hexadecimal → Decimal and Binary"
  [menu_info]="ℹ️  Show system information"
  [menu_quit]="🚪 Exit"
  [menu_prompt]="Select> "
  [menu_invalid]="Invalid choice. Enter a number from the list."
  [ask_dec]="Enter a decimal number: "
  [ask_bin]="Enter a binary number: "
  [ask_hex]="Enter a hexadecimal number: "
  [bad_dec]="Invalid decimal number: %s (digits 0-9 only)."
  [bad_bin]="Invalid binary number: %s (digits 0-1 only)."
  [bad_hex]="Invalid hexadecimal number: %s (digits 0-9, A-F only)."
  [overflow_dec]="Decimal number too large for built-in arithmetic: %s"
  [overflow_bin]="Binary number too large for built-in arithmetic (%d bits): %s"
  [overflow_hex]="Hexadecimal number too large for built-in arithmetic: %s"
  [result_dec]="Decimal: %s"
  [result_bin]="Binary: %s"
  [result_hex]="Hexadecimal: %s"
  [warn_bc]="bc not found; using built-in conversion."
  [sysinfo_title]="System information"
  [sysinfo_os]="OS: %s %s"
  [sysinfo_arch]="Architecture: %s"
  [sysinfo_bc_yes]="bc: installed (%s)"
  [sysinfo_bc_yes_unknown]="bc: installed"
  [sysinfo_bc_no]="bc: not installed"
  [sysinfo_brew]="Homebrew: installed"
  [bye]="👋 Goodbye!"
  [done]="✅ Done."
  [bad_option]="unknown option: %s (try --help)"
  [bad_lang]="invalid language: %s (expected 'en' or 'ru')"
  [no_tty]="stdin is not a TTY; run interactively"
  [help_usage]="Usage: conv4num [options]"
  [help_desc]="Interactive converter between decimal, binary and hexadecimal numbers.\nShows a numbered menu, validates input and prints results in color."
  [help_options]="Options:"
  [help_opt_l]="-l, --lang en|ru    Interface language: for Russian type '--lang ru'"
  [help_opt_debug]="    --debug         Enable 'set -x' for troubleshooting"
  [help_opt_h]="-h, --help          Show this help and exit 0"
)

declare -A MESSAGES_RU=(
  [banner_title]="CONV4NUM"
  [banner_sub]="conv4num — десятичная, двоичная и шестнадцатеричная системы"
  [lang_prompt]="Выберите язык интерфейса:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Неверный выбор. Введите 1 или 2."
  [lang_saved]="Язык сохранён. Изменить можно флагом --lang en|ru."
  [menu_title]="🔢 Выберите операцию"
  [menu_dec]="Десятичное → Двоичное и Шестнадцатеричное"
  [menu_bin]="Двоичное → Десятичное и Шестнадцатеричное"
  [menu_hex]="Шестнадцатеричное → Десятичное и Двоичное"
  [menu_info]="ℹ️  Показать информацию о системе"
  [menu_quit]="🚪 Выход"
  [menu_prompt]="Выбор> "
  [menu_invalid]="Неверный выбор. Введите номер из списка."
  [ask_dec]="Введите десятичное число: "
  [ask_bin]="Введите двоичное число: "
  [ask_hex]="Введите шестнадцатеричное число: "
  [bad_dec]="Неверное десятичное число: %s (только цифры 0-9)."
  [bad_bin]="Неверное двоичное число: %s (только цифры 0-1)."
  [bad_hex]="Неверное шестнадцатеричное число: %s (цифры 0-9, A-F)."
  [overflow_dec]="Десятичное число слишком велико для встроенной арифметики: %s"
  [overflow_bin]="Двоичное число слишком велико для встроенной арифметики (%d бит): %s"
  [overflow_hex]="Шестнадцатеричное число слишком велико для встроенной арифметики: %s"
  [result_dec]="Десятичное: %s"
  [result_bin]="Двоичное: %s"
  [result_hex]="Шестнадцатеричное: %s"
  [warn_bc]="bc не найден; использую встроенное преобразование."
  [sysinfo_title]="Системная информация"
  [sysinfo_os]="ОС: %s %s"
  [sysinfo_arch]="Архитектура: %s"
  [sysinfo_bc_yes]="bc: установлен (%s)"
  [sysinfo_bc_yes_unknown]="bc: установлен"
  [sysinfo_bc_no]="bc: не установлен"
  [sysinfo_brew]="Homebrew: установлен"
  [bye]="👋 До свидания!"
  [done]="✅ Готово."
  [bad_option]="неизвестная опция: %s (см. --help)"
  [bad_lang]="неверный язык: %s (ожидается 'en' или 'ru')"
  [no_tty]="stdin не является TTY; запускайте интерактивно"
  [help_usage]="Использование: conv4num [опции]"
  [help_desc]="Интерактивный конвертер между десятичной, двоичной и шестнадцатеричной системами.\nПоказывает нумерованное меню, проверяет ввод и выводит результат в цвете."
  [help_options]="Опции:"
  [help_opt_l]="-l, --lang en|ru    Язык интерфейса: для английского '--lang en'"
  [help_opt_debug]="    --debug         Включить 'set -x' для отладки"
  [help_opt_h]="-h, --help          Показать справку и выйти с кодом 0"
)

declare -A MESSAGES=()

# FIX #14: verify EN and RU tables stay in sync at startup.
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
  # FIX #13: pad by display columns, not bytes (UTF-8 aware via ${#var}).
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

die() { echo -e "${RED}✗ conv4num:${NC} $(t "$1" "${@:2}")" >&2; exit 1; }

usage() {
  echo -e "${CYAN}$(t help_usage)${NC}"
  echo
  echo -e "$(t help_desc)"
  echo
  echo -e "${YELLOW}$(t help_options)${NC}"
  echo -e "  ${GREEN}$(t help_opt_l)${NC}"
  echo -e "  ${GREEN}$(t help_opt_debug)${NC}"
  echo -e "  ${GREEN}$(t help_opt_h)${NC}"
}

DEBUG=0
LANG_OVERRIDE=""

# FIX #1/#19: the redundant --lang= pre-scan block was removed entirely.
#             load_saved_language runs first, then the main while-loop
#             applies any explicit --lang / -l override (correct order,
#             single code path, both forms handled).

load_saved_language
select_messages

# FIX #2: use the dedicated 'bad_lang' key, not 'lang_invalid'.
while [ $# -gt 0 ]; do
  case "$1" in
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
    -*)               die bad_option "$1" ;;
    *)                die bad_option "$1" ;;
  esac
  shift
done

[ "$DEBUG" -eq 1 ] && set -x

if [ -z "$LANG_OVERRIDE" ] && [ ! -r "$CONFIG_FILE" ]; then
  interactive_language_menu
fi

print_banner

# ==============================================================================
# Helpers
# ==============================================================================

has_bc() { command -v bc >/dev/null 2>&1; }

# FIX #3/#6/#7/#8: bash arithmetic is signed 64-bit. Anything above
# INT64_MAX (9223372036854775807) silently wraps or errors. We validate
# input magnitude *before* any $((...)) use and refuse with a clear message.

INT64_MAX_DEC="9223372036854775807"          # 2^63 - 1
INT64_MAX_HEX="7FFFFFFFFFFFFFFF"             # 2^63 - 1
MAX_BIN_BITS=63

# Compare two non-negative decimal strings numerically without $((...)).
# Returns 0 if $1 <= $2, 1 otherwise. Both must match ^[0-9]+$.
dec_le() {
  local a="${1#"${1%%[!0]*}"}" b="${2#"${2%%[!0]*}"}"
  # strip leading zeros (keep at least one digit)
  [ -z "$a" ] && a="0"
  [ -z "$b" ] && b="0"
  if [ "${#a}" -lt "${#b}" ]; then return 0; fi
  if [ "${#a}" -gt "${#b}" ]; then return 1; fi
  # same length → lexicographic compare works for digits
  [ "$a" \< "$b" ] || [ "$a" = "$b" ]
}

# Compare a hex string (uppercase, no 0x) with INT64_MAX_HEX.
hex_le_int64() {
  local a="${1#"${1%%[!0]*}"}" b="$INT64_MAX_HEX"
  [ -z "$a" ] && a="0"
  if [ "${#a}" -lt "${#b}" ]; then return 0; fi
  if [ "${#a}" -gt "${#b}" ]; then return 1; fi
  [ "$a" \< "$b" ] || [ "$a" = "$b" ]
}

decimal_to_binary_fallback() {
  local dec=$1 bin=""
  if [ "$dec" -eq 0 ]; then
    echo "0"
    return
  fi
  while [ "$dec" -gt 0 ]; do
    bin="$((dec % 2))$bin"
    dec=$((dec / 2))
  done
  echo "$bin"
}

decimal_to_binary() {
  local dec=$1
  if has_bc; then
    # FIX #5: suppress bc's default 70-char line wrapping with BC_LINE_LENGTH=0
    #         and force scale=0 so bc never emits a decimal point.
    BC_LINE_LENGTH=0 printf 'obase=2; scale=0; %s\n' "$dec" | BC_LINE_LENGTH=0 bc
  else
    echo -e "${YELLOW}$(t warn_bc)${NC}" >&2
    decimal_to_binary_fallback "$dec"
  fi
}

# FIX #11: read -p does not interpret \033 escapes. Print the colored prompt
#          with printf, then read with an empty prompt.
read_colored() {
  local __var="$1" __key="$2"
  printf '%s' "$(echo -e "${CYAN}$(t "$__key")${NC}")"
  IFS= read -r "$__var" || eval "$__var=''"
}

# ==============================================================================
# Converters
# ==============================================================================

convert_decimal() {
  local dec bin hex
  read_colored dec ask_dec
  dec="${dec#"${dec%%[![:space:]]*}"}"
  dec="${dec%"${dec##*[![:space:]]}"}"
  if [ -z "$dec" ] || [[ ! "$dec" =~ ^[0-9]+$ ]]; then
    echo -e "${RED}$(t bad_dec "$dec")${NC}"
    return 1
  fi
  # FIX #3/#4/#24: refuse values that exceed signed 64-bit before any
  #                arithmetic/printf, which would wrap or error silently.
  if ! dec_le "$dec" "$INT64_MAX_DEC"; then
    echo -e "${RED}$(t overflow_dec "$dec")${NC}"
    return 1
  fi
  bin=$(decimal_to_binary "$dec")
  hex=$(printf '%X' "$dec")
  echo -e "${GREEN}$(t result_bin "$bin")${NC}"
  echo -e "${YELLOW}$(t result_hex "$hex")${NC}"
}

convert_binary() {
  local bin dec hex
  read_colored bin ask_bin
  bin="${bin#"${bin%%[![:space:]]*}"}"
  bin="${bin%"${bin##*[![:space:]]}"}"
  if [ -z "$bin" ] || [[ ! "$bin" =~ ^[01]+$ ]]; then
    echo -e "${RED}$(t bad_bin "$bin")${NC}"
    return 1
  fi
  # FIX #7: bash 2# conversion is signed 64-bit; >63 significant bits wraps.
  #         Strip leading zeros before measuring length.
  local trimmed="${bin#"${bin%%[!0]*}"}"
  [ -z "$trimmed" ] && trimmed="0"
  if [ "${#trimmed}" -gt "$MAX_BIN_BITS" ]; then
    echo -e "${RED}$(t overflow_bin "$MAX_BIN_BITS" "$bin")${NC}"
    return 1
  fi
  dec=$((2#$trimmed))
  hex=$(printf '%X' "$dec")
  echo -e "${BLUE}$(t result_dec "$dec")${NC}"
  echo -e "${YELLOW}$(t result_hex "$hex")${NC}"
}

convert_hex() {
  local hex hex_upper dec bin
  read_colored hex ask_hex
  hex="${hex#"${hex%%[![:space:]]*}"}"
  hex="${hex%"${hex##*[![:space:]]}"}"
  hex_upper=$(printf '%s' "$hex" | tr '[:lower:]' '[:upper:]')
  if [ -z "$hex_upper" ] || [[ ! "$hex_upper" =~ ^[0-9A-F]+$ ]]; then
    echo -e "${RED}$(t bad_hex "$hex")${NC}"
    return 1
  fi
  # FIX #8: same 64-bit guard for hex.
  if ! hex_le_int64 "$hex_upper"; then
    echo -e "${RED}$(t overflow_hex "$hex")${NC}"
    return 1
  fi
  dec=$((16#$hex_upper))
  bin=$(decimal_to_binary "$dec")
  echo -e "${BLUE}$(t result_dec "$dec")${NC}"
  echo -e "${GREEN}$(t result_bin "$bin")${NC}"
}

show_system_info() {
  echo -e "${CYAN}$(t sysinfo_title)${NC}"
  echo -e "  $(t sysinfo_os "$(uname -s)" "$(uname -r)")"
  echo -e "  $(t sysinfo_arch "$(uname -m)")"
  if has_bc; then
    # FIX #16: 'bc --version' is GNU-only; BSD/macOS bc prints usage to stderr.
    local bc_ver
    bc_ver=$(bc --version 2>/dev/null | head -n1 || true)
    if [ -n "$bc_ver" ]; then
      echo -e "  $(t sysinfo_bc_yes "$bc_ver")"
    else
      echo -e "  $(t sysinfo_bc_yes_unknown)"
    fi
  else
    echo -e "  ${RED}$(t sysinfo_bc_no)${NC}"
  fi
  if command -v brew >/dev/null 2>&1; then
    echo -e "  $(t sysinfo_brew)"
  fi
  echo
}

# ==============================================================================
# Main menu
# ==============================================================================

if [ ! -t 0 ]; then
  die no_tty
fi

while :; do
  echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
  echo -e "${CYAN}📋 $(t menu_title)${NC}"
  echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
  echo -e "  ${GREEN}1${NC}) $(t menu_dec)"
  echo -e "  ${GREEN}2${NC}) $(t menu_bin)"
  echo -e "  ${GREEN}3${NC}) $(t menu_hex)"
  echo -e "  ${GREEN}4${NC}) $(t menu_info)"
  echo -e "  ${GREEN}5${NC}) $(t menu_quit)"
  echo

  printf '%s' "$(t menu_prompt)"
  IFS= read -r choice || choice=""
  choice="${choice#"${choice%%[![:space:]]*}"}"
  choice="${choice%"${choice##*[![:space:]]}"}"

  # FIX #9: convert_* return 1 on invalid input; under 'set -e' a failing
  #         simple command inside a 'case' arm is NOT in an exempt context
  #         and would terminate the whole script. Explicitly swallow the
  #         return with '|| :' so the menu keeps looping.
  case "$choice" in
    1) convert_decimal || : ;;
    2) convert_binary  || : ;;
    3) convert_hex     || : ;;
    4) show_system_info ;;
    5) echo -e "${GREEN}$(t bye)${NC}"; break ;;
    *) echo -e "${RED}$(t menu_invalid)${NC}" ;;
  esac
  echo
done

echo -e "${GREEN}✓ $(t done)${NC}"
