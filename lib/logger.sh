#!/usr/bin/env bash
# lib/logger.sh
# Log de todas as ações do Linumizer em ~/.linumizer/logs/linumizer.log

LINUMIZER_HOME="${LINUMIZER_HOME:-$HOME/.linumizer}"
LINUMIZER_LOG_FILE="$LINUMIZER_HOME/logs/linumizer.log"

log_init() {
    mkdir -p "$LINUMIZER_HOME/logs" "$LINUMIZER_HOME/backups" "$LINUMIZER_HOME/config"
    touch "$LINUMIZER_LOG_FILE"
}

# log_action "modulo" "acao" "resultado"
log_action() {
    local modulo="$1" acao="$2" resultado="${3:-ok}"
    local ts
    ts=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$ts] [$modulo] $acao -> $resultado" >> "$LINUMIZER_LOG_FILE"
}

log_tail() {
    local n="${1:-20}"
    tail -n "$n" "$LINUMIZER_LOG_FILE"
}
