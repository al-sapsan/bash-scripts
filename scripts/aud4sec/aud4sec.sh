#!/usr/bin/env bash
# ==============================================================================
#
#          FILE: aud4sec.sh
#         USAGE: ./aud4sec.sh
#
#   DESCRIPTION: interactive security audit for compiled dynamic libraries.
#                See README.md for details.
#
#        AUTHOR: Oleg Sokolov (Al`Sapsan)
#        GitHub: https://github.com/al-sapsan
#       CREATED: 2026-01-27 18:39:47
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
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/aud4sec"
CONFIG_FILE="$CONFIG_DIR/lang"

# ==============================================================================
# i18n helpers
# ==============================================================================
declare -A MESSAGES_EN=(
  [banner_title]="AUD4SEC"
  [banner_sub]="aud4sec — inspect dynamic libraries for common risks"
  [lang_prompt]="Select interface language:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Invalid choice. Please enter 1 or 2."
  [lang_saved]="Language saved. You can change it later with --lang en|ru."
  [menu_title]="🔐 Choose action"
  [menu_scan]="Select and audit a single library"
  [menu_all]="Batch audit all discovered libraries"
  [menu_help]="Show quick help"
  [menu_quit]="🚪 Exit"
  [menu_prompt]="Select> "
  [menu_invalid]="Invalid choice. Enter a number from the list."
  [missing_tools]="Missing required tools: %s"
  [install_tools]="Install missing tools and try again."
  [no_libraries]="No library files found under %s."
  [found_libs]="Found %d library file(s) under %s."
  [pick_lib]="Select a library to audit:"
  [pick_prompt]="Library> "
  [no_selection]="Nothing selected. Returning to menu."
  [audit_header]="🔐 SECURITY AUDIT: %s"
  [audit_path]="📂 Path: %s"
  [audit_type]="📋 Type: %s"
  [audit_time]="⏰ Time: %s"
  [audit_missing]="❌ File not found: %s"
  [audit_failed]="❌ Audit failed for: %s"
  [sec_perms]="1. File Permissions & Ownership"
  [sec_debug]="2. Debug Symbols Check"
  [sec_symbols]="3. Attack Surface (exported symbols)"
  [sec_danger]="4. Dangerous Function Patterns"
  [sec_cpp]="5. C++ Symbol Analysis"
  [sec_platform]="6. Platform-Specific Checks"
  [perm_line]="%s"
  [debug_present]="⛔️ Debug symbols present (security risk for production)"
  [debug_stripped]="🟢 Stripped — no debug symbols"
  [sym_large]="⛔️ Large attack surface: %d symbols"
  [sym_moderate]="🟠 Moderate attack surface: %d symbols"
  [sym_minimal]="🟡 Minimal attack surface: %d symbols"
  [sym_top]="Top 10 exported symbols:"
  [danger_found]="⛔️ Dangerous pattern: %s"
  [danger_none]="🟢 No dangerous function patterns detected"
  [cpp_found]="🟠 C++ symbols detected: %d"
  [cpp_sample]="Sample C++ symbols:"
  [cpp_none]="🟢 Clean C API (no C++ symbols)"
  [platform_macos]="macOS-specific:"
  [platform_linux]="Linux-specific:"
  [platform_none]="No platform-specific checks available."
  [rpath_found]="🟢 Uses @rpath (good for relocation)"
  [checksec_line]="%s"
  [readelf_hint]="Run: readelf -d %s | grep -E '(RELRO|BIND_NOW|DEBUG)'"
  [summary_title]="📊 Audit Summary"
  [summary_library]="Library: %s"
  [summary_symbols]="Symbols: %d exported"
  [summary_status]="Status: %s"
  [summary_complete]="Audit complete"
  [save_prompt]="Save audit results to a log file? [y/N] "
  [saved_to]="✅ Audit log saved to: %s"
  [not_saved]="❌ Audit results not saved."
  [view_prompt]="View the log file now? [y/N] "
  [log_header]="SECURITY AUDIT LOG"
  [log_timestamp]="Timestamp: %s"
  [log_host]="Host: %s"
  [log_user]="User: %s"
  [log_cwd]="Working Directory: %s"
  [pause_prompt]="Press any key to continue..."
  [bye]="👋 Exiting. Goodbye!"
  [done]="✅ Done."
  [bad_option]="unknown option: %s (try --help)"
  [bad_lang]="invalid language: %s (expected 'en' or 'ru')"
  [no_tty]="stdin is not a TTY; pass a library path or run interactively"
  [help_usage]="Usage: aud4sec [options] [library]"
  [help_desc]="Audits compiled dynamic libraries for common security risks:\nexported symbol count, dangerous function patterns, debug symbols,\nC++ symbol leakage and platform-specific checks."
  [help_interactive]="If a library path is given, it is audited directly.\nOtherwise an interactive menu is shown (requires a TTY)."
  [help_options]="Options:"
  [help_opt_l]="-l, --lang en|ru    Interface language: for Russian type '--lang ru'"
  [help_opt_f]="-f, --force         Skip the save-log prompt after audit"
  [help_opt_debug]="    --debug         Enable 'set -x' for troubleshooting"
  [help_opt_h]="-h, --help          Show this help and exit 0"
  [help_body]="What this tool checks:\n  • Exported symbol count (attack surface)\n  • Dangerous function patterns\n  • Debug symbols presence\n  • File permissions\n  • C++ symbol leakage\n\nSecurity guidelines:\n  • < 30 symbols: excellent (minimal attack surface)\n  • 30-100 symbols: acceptable (review needed)\n  • > 100 symbols: high risk (consider refactoring)\n\nHow to reduce attack surface:\n  • Use -fvisibility=hidden in compiler flags\n  • Mark functions as static when possible\n  • Provide a minimal C API for libraries\n  • Strip debug symbols in production"
)

declare -A MESSAGES_RU=(
  [banner_title]="AUD4SEC"
  [banner_sub]="aud4sec — проверка динамических библиотек на риски"
  [lang_prompt]="Выберите язык интерфейса:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Неверный выбор. Введите 1 или 2."
  [lang_saved]="Язык сохранён. Изменить можно флагом --lang en|ru."
  [menu_title]="🔐 Выберите действие"
  [menu_scan]="Выбрать и проверить одну библиотеку"
  [menu_all]="Пакетная проверка всех найденных библиотек"
  [menu_help]="Показать краткую справку"
  [menu_quit]="🚪 Выход"
  [menu_prompt]="Выбор> "
  [menu_invalid]="Неверный выбор. Введите номер из списка."
  [missing_tools]="Отсутствуют необходимые утилиты: %s"
  [install_tools]="Установите недостающие утилиты и повторите."
  [no_libraries]="Библиотеки не найдены в %s."
  [found_libs]="Найдено файлов библиотек: %d в %s."
  [pick_lib]="Выберите библиотеку для проверки:"
  [pick_prompt]="Библиотека> "
  [no_selection]="Ничего не выбрано. Возврат в меню."
  [audit_header]="🔐 АУДИТ БЕЗОПАСНОСТИ: %s"
  [audit_path]="📂 Путь: %s"
  [audit_type]="📋 Тип: %s"
  [audit_time]="⏰ Время: %s"
  [audit_missing]="❌ Файл не найден: %s"
  [audit_failed]="❌ Ошибка аудита: %s"
  [sec_perms]="1. Права доступа и владелец"
  [sec_debug]="2. Проверка отладочных символов"
  [sec_symbols]="3. Поверхность атаки (экспортируемые символы)"
  [sec_danger]="4. Опасные функции"
  [sec_cpp]="5. Анализ C++ символов"
  [sec_platform]="6. Платформенные проверки"
  [perm_line]="%s"
  [debug_present]="⛔️ Отладочные символы присутствуют (риск для продакшена)"
  [debug_stripped]="🟢 Символы удалены — отладочных символов нет"
  [sym_large]="⛔️ Большая поверхность атаки: %d символов"
  [sym_moderate]="🟠 Умеренная поверхность атаки: %d символов"
  [sym_minimal]="🟡 Минимальная поверхность атаки: %d символов"
  [sym_top]="Топ-10 экспортируемых символов:"
  [danger_found]="⛔️ Опасный шаблон: %s"
  [danger_none]="🟢 Опасных функций не обнаружено"
  [cpp_found]="🟠 Обнаружены C++ символы: %d"
  [cpp_sample]="Примеры C++ символов:"
  [cpp_none]="🟢 Чистый C API (C++ символов нет)"
  [platform_macos]="Специфика macOS:"
  [platform_linux]="Специфика Linux:"
  [platform_none]="Платформенные проверки недоступны."
  [rpath_found]="🟢 Использует @rpath (удобно для перемещения)"
  [checksec_line]="%s"
  [readelf_hint]="Запустите: readelf -d %s | grep -E '(RELRO|BIND_NOW|DEBUG)'"
  [summary_title]="📊 Итог аудита"
  [summary_library]="Библиотека: %s"
  [summary_symbols]="Символов экспортировано: %d"
  [summary_status]="Статус: %s"
  [summary_complete]="Аудит завершён"
  [save_prompt]="Сохранить результаты аудита в лог-файл? [y/N] "
  [saved_to]="✅ Лог аудита сохранён: %s"
  [not_saved]="❌ Результаты не сохранены."
  [view_prompt]="Показать лог-файл сейчас? [y/N] "
  [log_header]="ЛОГ АУДИТА БЕЗОПАСНОСТИ"
  [log_timestamp]="Время: %s"
  [log_host]="Хост: %s"
  [log_user]="Пользователь: %s"
  [log_cwd]="Рабочий каталог: %s"
  [pause_prompt]="Нажмите любую клавишу для продолжения..."
  [bye]="👋 Выход. До свидания!"
  [done]="✅ Готово."
  [bad_option]="неизвестная опция: %s (см. --help)"
  [bad_lang]="неверный язык: %s (ожидается 'en' или 'ru')"
  [no_tty]="stdin не является TTY; передайте путь к библиотеке или запускайте интерактивно"
  [help_usage]="Использование: aud4sec [опции] [библиотека]"
  [help_desc]="Проверяет скомпилированные динамические библиотеки на типовые риски:\nчисло экспортируемых символов, опасные функции, отладочные символы,\nC++ символы и платформенные проверки."
  [help_interactive]="Если путь к библиотеке задан, она проверяется сразу.\nИначе показывается интерактивное меню (требуется TTY)."
  [help_options]="Опции:"
  [help_opt_l]="-l, --lang en|ru    Язык интерфейса: для английского '--lang en'"
  [help_opt_f]="-f, --force         Не спрашивать о сохранении лога после аудита"
  [help_opt_debug]="    --debug         Включить 'set -x' для отладки"
  [help_opt_h]="-h, --help          Показать справку и выйти с кодом 0"
  [help_body]="Что проверяет инструмент:\n  • Число экспортируемых символов (поверхность атаки)\n  • Опасные функции\n  • Наличие отладочных символов\n  • Права доступа к файлу\n  • Утечку C++ символов\n\nРекомендации:\n  • < 30 символов: отлично (минимальная поверхность атаки)\n  • 30-100 символов: приемлемо (нужен обзор)\n  • > 100 символов: высокий риск (стоит отрефакторить)\n\nКак уменьшить поверхность атаки:\n  • Используйте -fvisibility=hidden при сборке\n  • Помечайте функции static, где возможно\n  • Предоставляйте минимальный C API\n  • Удаляйте отладочные символы в продакшене"
)

declare -A MESSAGES=()

# FIX #9: verify EN and RU message tables stay in sync at startup.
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

# FIX #7: escape stray '%' in translated format strings so printf cannot
#         interpret them as format specifiers. Messages themselves use %s/%d,
#         which we must preserve — so we only escape '%' that is NOT followed
#         by a valid specifier char. Simpler & safe: build the format string
#         ourselves via a helper that trusts our own tables.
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
  # FIX #20: pad by display columns (bash 4.4+ supports ${#var} char count,
  #          not byte count, under UTF-8 locale). We compute the width in
  #          characters and pad manually.
  local title sub
  title="$(t banner_title)"
  sub="$(t banner_sub)"
  printf '║  %s%*s  ║\n' "$title"  $(( 58 - ${#title} )) "" 2>/dev/null || \
    printf '║  %-58s  ║\n' "$title"
  printf '║  %s%*s  ║\n' "$sub"    $(( 58 - ${#sub} ))   "" 2>/dev/null || \
    printf '║  %-58s  ║\n' "$sub"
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

die() { echo -e "${RED}✗ aud4sec:${NC} $(t "$1" "${@:2}")" >&2; exit 1; }

usage() {
  echo -e "${CYAN}$(t help_usage)${NC}"
  echo
  echo -e "$(t help_desc)"
  echo
  echo -e "$(t help_interactive)"
  echo
  echo -e "${YELLOW}$(t help_options)${NC}"
  echo -e "  ${GREEN}$(t help_opt_l)${NC}"
  echo -e "  ${GREEN}$(t help_opt_f)${NC}"
  echo -e "  ${GREEN}$(t help_opt_debug)${NC}"
  echo -e "  ${GREEN}$(t help_opt_h)${NC}"
  echo
  echo -e "$(t help_body)"
}

FORCE=0
DEBUG=0
LANG_OVERRIDE=""
TARGET_LIB=""

# FIX #4: the redundant --lang= pre-scan block was removed.
#         load_saved_language runs first, then the main while-loop applies
#         any explicit --lang / -l override (in the correct order).

load_saved_language
select_messages

# FIX #2: use the proper 'bad_lang' message key (not 'lang_invalid').
while [ $# -gt 0 ]; do
  case "$1" in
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
    --)               shift; while [ $# -gt 0 ]; do TARGET_LIB="$1"; shift; done; break ;;
    -*)               die bad_option "$1" ;;
    *)                TARGET_LIB="$1" ;;
  esac
  shift
done

[ "$DEBUG" -eq 1 ] && set -x

if [ -z "$LANG_OVERRIDE" ] && [ ! -r "$CONFIG_FILE" ]; then
  interactive_language_menu
fi

print_banner

# ==============================================================================
# Dependencies
# ==============================================================================

check_tools() {
  local missing=()
  for tool in nm file; do
    command -v "$tool" >/dev/null 2>&1 || missing+=("$tool")
  done
  if [ "${#missing[@]}" -gt 0 ]; then
    echo -e "${RED}$(t missing_tools "${missing[*]}")${NC}" >&2
    echo -e "${YELLOW}$(t install_tools)${NC}" >&2
    exit 1
  fi
}

check_tools

# ==============================================================================
# Helpers
# ==============================================================================

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
AUDIT_PLAIN=""
declare -a OUTPUT_LINES=()

add_output() {
  local plain="$1" colored="$2"
  if [ -n "$colored" ]; then
    echo -e "$colored"
  else
    echo "$plain"
  fi
  OUTPUT_LINES+=("$plain")
}

find_libraries() {
  local root="${1:-.}"
  # FIX: use -not -path to exclude only .git directories, not any path
  #      that merely contains the substring '.git'.
  find "$root" -type f \
    \( -name '*.so' -o -name '*.so.*' -o -name '*.dylib' -o -name '*.dll' -o -name '*.a' -o -name '*.la' \) \
    -not -path '*/.git/*' \
    2>/dev/null | sort -u || true
}

pick_library() {
  local -a libs=()
  mapfile -t libs < <(find_libraries ".")
  if [ "${#libs[@]}" -eq 0 ]; then
    echo -e "${YELLOW}$(t no_libraries "$(pwd)")${NC}" >&2
    return 1
  fi
  echo -e "${CYAN}$(t found_libs "${#libs[@]}" "$(pwd)")${NC}" >&2
  echo -e "${CYAN}$(t pick_lib)${NC}" >&2
  local i
  for i in "${!libs[@]}"; do
    printf '  %s%3d)%s %s\n' "$GREEN" "$((i+1))" "$NC" "${libs[$i]}" >&2
  done
  # FIX #10: use a dedicated prompt key rather than reusing menu_prompt.
  while :; do
    printf '%s' "$(t pick_prompt)" >&2
    local n
    IFS= read -r n || return 1
    n="${n#"${n%%[![:space:]]*}"}"
    n="${n%"${n##*[![:space:]]}"}"
    if [[ "$n" =~ ^[0-9]+$ ]] && [ "$n" -ge 1 ] && [ "$n" -le "${#libs[@]}" ]; then
      printf '%s\n' "${libs[$((n-1))]}"
      return 0
    fi
    echo -e "${RED}$(t menu_invalid)${NC}" >&2
  done
}

get_library_type() {
  local lib="$1" out
  out=$(file "$lib" 2>/dev/null || true)
  if echo "$out" | grep -qi "mach-o.*dynamically linked shared library"; then
    echo "macos_dylib"
  elif echo "$out" | grep -qi "elf.*shared object"; then
    echo "linux_so"
  elif echo "$out" | grep -qi "pe32.*dll"; then
    echo "windows_dll"
  elif echo "$out" | grep -qi "ar archive"; then
    echo "static_lib"
  else
    echo "unknown"
  fi
}

extract_symbols() {
  local lib="$1" lib_type="$2"
  case "$lib_type" in
    macos_dylib) nm -gU "$lib" 2>/dev/null || true ;;
    linux_so)    nm -D --defined-only "$lib" 2>/dev/null || true ;;
    # FIX #1: guard objdump; it is not part of check_tools().
    windows_dll)
      if command -v objdump >/dev/null 2>&1; then
        objdump -p "$lib" 2>/dev/null | grep -i "export" || true
      fi
      ;;
    static_lib)  nm -g --defined-only "$lib" 2>/dev/null || true ;;
    *)           nm -g "$lib" 2>/dev/null || true ;;
  esac
}

# ==============================================================================
# Audit
# ==============================================================================

audit_library() {
  local lib="$1"
  # FIX #5: use a proper missing-file message, and reset state up front so
  #         that a failed audit never leaves stale AUDIT_PLAIN/OUTPUT_LINES
  #         from a previous library (bug #6).
  OUTPUT_LINES=()
  AUDIT_PLAIN=""

  if [ ! -f "$lib" ]; then
    echo -e "${RED}$(t audit_missing "$lib")${NC}" >&2
    return 1
  fi

  local lib_type lib_name symbols symbol_count
  lib_type=$(get_library_type "$lib")
  lib_name=$(basename "$lib")

  add_output "" ""
  add_output "══════════════════════════════════════════════════════════════" \
             "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
  add_output "$(t audit_header "$lib_name")" \
             "${CYAN}$(t audit_header "$lib_name")${NC}"
  add_output "$(t audit_path "$lib")" \
             "${CYAN}$(t audit_path "$lib")${NC}"
  add_output "$(t audit_type "$lib_type")" \
             "${CYAN}$(t audit_type "$lib_type")${NC}"
  add_output "$(t audit_time "$(date)")" \
             "${CYAN}$(t audit_time "$(date)")${NC}"
  add_output "══════════════════════════════════════════════════════════════" \
             "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"

  # 1. Permissions
  add_output "" ""
  add_output "$(t sec_perms)" "${BLUE}$(t sec_perms)${NC}"
  local perms
  perms=$(stat -c "%A %U:%G %s bytes" "$lib" 2>/dev/null || \
          stat -f "%Sp %Su:%Sg %z bytes" "$lib" 2>/dev/null || echo "n/a")
  add_output "   $perms" "   ${YELLOW}$perms${NC}"

  # 2. Debug symbols
  add_output "" ""
  add_output "$(t sec_debug)" "${BLUE}$(t sec_debug)${NC}"
  if file "$lib" 2>/dev/null | grep -q "not stripped"; then
    add_output "   $(t debug_present)" "   ${RED}$(t debug_present)${NC}"
  else
    add_output "   $(t debug_stripped)" "   ${GREEN}$(t debug_stripped)${NC}"
  fi

  # 3. Symbols
  add_output "" ""
  add_output "$(t sec_symbols)" "${BLUE}$(t sec_symbols)${NC}"
  symbols=$(extract_symbols "$lib" "$lib_type")
  symbol_count=$(printf '%s\n' "$symbols" | sed '/^$/d' | wc -l | tr -d ' ')

  if [ "$symbol_count" -gt 100 ]; then
    add_output "   $(t sym_large "$symbol_count")" "   ${RED}$(t sym_large "$symbol_count")${NC}"
  elif [ "$symbol_count" -gt 30 ]; then
    add_output "   $(t sym_moderate "$symbol_count")" "   ${YELLOW}$(t sym_moderate "$symbol_count")${NC}"
  else
    add_output "   $(t sym_minimal "$symbol_count")" "   ${GREEN}$(t sym_minimal "$symbol_count")${NC}"
  fi

  if [ "$symbol_count" -gt 0 ]; then
    add_output "   $(t sym_top)" "   ${CYAN}$(t sym_top)${NC}"
    local counter=0
    while IFS= read -r symbol; do
      [ -n "$symbol" ] || continue
      [ "$counter" -ge 10 ] && break
      add_output "     $symbol" "     $symbol"
      counter=$((counter + 1))
    done <<< "$symbols"
  fi

  # 4. Dangerous patterns
  add_output "" ""
  add_output "$(t sec_danger)" "${BLUE}$(t sec_danger)${NC}"
  local danger_found=0
  local patterns=("gets(" "strcpy(" "strcat(" "sprintf(" "system(" "popen(" "exec(" "fork(" "malloc(" "free(" "realloc(" "memcpy(" "memset(" "memmove(")
  local p
  for p in "${patterns[@]}"; do
    if printf '%s' "$symbols" | grep -Fiq -- "$p"; then
      add_output "   $(t danger_found "$p")" "   ${RED}$(t danger_found "$p")${NC}"
      danger_found=1
    fi
  done
  if [ "$danger_found" -eq 0 ]; then
    add_output "   $(t danger_none)" "   ${GREEN}$(t danger_none)${NC}"
  fi

  # 5. C++ symbols
  add_output "" ""
  add_output "$(t sec_cpp)" "${BLUE}$(t sec_cpp)${NC}"
  local cpp_symbols cpp_count
  cpp_symbols=$(printf '%s\n' "$symbols" | grep -E '_Z|_GLOBAL|\.eh_frame|__cxa' || true)
  if [ -n "$cpp_symbols" ]; then
    cpp_count=$(printf '%s\n' "$cpp_symbols" | sed '/^$/d' | wc -l | tr -d ' ')
    add_output "   $(t cpp_found "$cpp_count")" "   ${YELLOW}$(t cpp_found "$cpp_count")${NC}"
    add_output "   $(t cpp_sample)" "   ${CYAN}$(t cpp_sample)${NC}"
    local counter=0
    while IFS= read -r symbol; do
      [ -n "$symbol" ] || continue
      [ "$counter" -ge 5 ] && break
      add_output "     $symbol" "     $symbol"
      counter=$((counter + 1))
    done <<< "$cpp_symbols"
  else
    add_output "   $(t cpp_none)" "   ${GREEN}$(t cpp_none)${NC}"
  fi

  # 6. Platform-specific
  add_output "" ""
  add_output "$(t sec_platform)" "${BLUE}$(t sec_platform)${NC}"
  case "$lib_type" in
    macos_dylib)
      add_output "   $(t platform_macos)" "   ${CYAN}$(t platform_macos)${NC}"
      if command -v otool >/dev/null 2>&1 && otool -l "$lib" 2>/dev/null | grep -q "@rpath"; then
        add_output "   $(t rpath_found)" "   ${GREEN}$(t rpath_found)${NC}"
      fi
      ;;
    linux_so)
      add_output "   $(t platform_linux)" "   ${CYAN}$(t platform_linux)${NC}"
      if command -v checksec >/dev/null 2>&1; then
        local cs
        cs=$(checksec --file="$lib" 2>/dev/null | tail -1 || true)
        add_output "   $cs" "   ${YELLOW}$cs${NC}"
      elif command -v readelf >/dev/null 2>&1; then
        add_output "   $(t readelf_hint "$lib")" "   ${YELLOW}$(t readelf_hint "$lib")${NC}"
      fi
      ;;
    *)
      add_output "   $(t platform_none)" "   ${YELLOW}$(t platform_none)${NC}"
      ;;
  esac

  # Summary
  add_output "" ""
  add_output "══════════════════════════════════════════════════════════════" \
             "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
  add_output "$(t summary_title)" "${CYAN}$(t summary_title)${NC}"
  add_output "   $(t summary_library "$lib_name")" "   ${CYAN}$(t summary_library "$lib_name")${NC}"
  add_output "   $(t summary_symbols "$symbol_count")" "   ${CYAN}$(t summary_symbols "$symbol_count")${NC}"
  add_output "   $(t summary_status "$(t summary_complete)")" "   ${CYAN}$(t summary_status "${GREEN}$(t summary_complete)${NC}")${NC}"
  add_output "══════════════════════════════════════════════════════════════" \
             "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"

  # FIX #15: guard against empty array under set -u on older bash.
  if [ "${#OUTPUT_LINES[@]}" -gt 0 ]; then
    AUDIT_PLAIN=$(printf '%s\n' "${OUTPUT_LINES[@]}")
  fi

  return 0
}

# ==============================================================================
# Save log
# ==============================================================================

ask_to_save_log() {
  [ "$FORCE" -eq 1 ] && return 0
  if [ ! -t 0 ]; then
    return 0
  fi

  echo
  IFS= read -r -p "$(echo -e "${CYAN}$(t save_prompt)${NC}")" save_choice || save_choice=""
  if [[ ! "$save_choice" =~ ^[Yy] ]]; then
    echo -e "${YELLOW}$(t not_saved)${NC}"
    return 0
  fi

  mkdir -p "./aud4sec_logs"
  local log_file
  if [ -n "$TARGET_LIB" ]; then
    local lib_name
    lib_name=$(basename "$TARGET_LIB" | sed 's/[^a-zA-Z0-9._-]/_/g')
    log_file="./aud4sec_logs/audit_${lib_name}_${TIMESTAMP}.log"
  else
    log_file="./aud4sec_logs/audit_${TIMESTAMP}.log"
  fi

  {
    echo "=================================================================="
    echo "$(t log_header)"
    echo "$(t log_timestamp "$(date)")"
    echo "$(t log_host "$(hostname 2>/dev/null || echo unknown)")"
    echo "$(t log_user "$(id -un 2>/dev/null || echo unknown)")"
    echo "$(t log_cwd "$(pwd)")"
    echo "=================================================================="
    echo
    printf '%s\n' "$AUDIT_PLAIN"
  } > "$log_file"

  echo -e "${GREEN}$(t saved_to "$log_file")${NC}"

  IFS= read -r -p "$(echo -e "${CYAN}$(t view_prompt)${NC}")" view_choice || view_choice=""
  if [[ "$view_choice" =~ ^[Yy] ]]; then
    echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}"
    cat "$log_file"
    echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}"
  fi
}

pause() {
  [ -t 0 ] || return 0
  echo
  IFS= read -r -n 1 -s -p "$(echo -e "${CYAN}$(t pause_prompt)${NC}")" || true
  echo
}

# ==============================================================================
# Main menu
# ==============================================================================

main_menu() {
  while :; do
    print_banner
    echo -e "${CYAN}$(t menu_title)${NC}"
    echo -e "  ${GREEN}1${NC}) $(t menu_scan)"
    echo -e "  ${GREEN}2${NC}) $(t menu_all)"
    echo -e "  ${GREEN}3${NC}) $(t menu_help)"
    echo -e "  ${GREEN}4${NC}) $(t menu_quit)"
    echo

    printf '%s' "$(t menu_prompt)"
    IFS= read -r choice || choice=""
    choice="${choice#"${choice%%[![:space:]]*}"}"
    choice="${choice%"${choice##*[![:space:]]}"}"

    case "$choice" in
      1)
        # FIX #5: check the return value of audit_library.
        if TARGET_LIB=$(pick_library); then
          if audit_library "$TARGET_LIB"; then
            ask_to_save_log
          else
            echo -e "${RED}$(t audit_failed "$TARGET_LIB")${NC}"
          fi
        else
          echo -e "${YELLOW}$(t no_selection)${NC}"
        fi
        pause
        ;;
      2)
        local -a libs=()
        mapfile -t libs < <(find_libraries ".")
        if [ "${#libs[@]}" -eq 0 ]; then
          echo -e "${YELLOW}$(t no_libraries "$(pwd)")${NC}"
          pause
          continue
        fi
        local batch=""
        local lib
        # FIX #6: only append AUDIT_PLAIN when the audit actually succeeded.
        for lib in "${libs[@]}"; do
          if audit_library "$lib"; then
            batch+="$AUDIT_PLAIN"$'\n\n'
          else
            batch+="$(t audit_failed "$lib")"$'\n\n'
          fi
        done
        AUDIT_PLAIN="$batch"
        ask_to_save_log
        pause
        ;;
      3)
        echo
        echo -e "$(t help_body)"
        pause
        ;;
      4|q|quit)
        echo -e "${GREEN}$(t bye)${NC}"
        exit 0
        ;;
      *)
        echo -e "${RED}$(t menu_invalid)${NC}"
        ;;
    esac
  done
}

# ==============================================================================
# Entry point
# ==============================================================================

check_message_parity

if [ -n "$TARGET_LIB" ]; then
  if audit_library "$TARGET_LIB"; then
    ask_to_save_log
    echo -e "${GREEN}✓ $(t done)${NC}"
    exit 0
  else
    echo -e "${RED}$(t audit_failed "$TARGET_LIB")${NC}" >&2
    exit 1
  fi
fi

if [ ! -t 0 ]; then
  die no_tty
fi

main_menu
