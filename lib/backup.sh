#!/usr/bin/env bash
# lib/backup.sh
# Faz snapshot de arquivos de configuração antes de qualquer tweak,
# e permite restaurá-los depois.

LINUMIZER_HOME="${LINUMIZER_HOME:-$HOME/.linumizer}"
LINUMIZER_BACKUP_DIR="$LINUMIZER_HOME/backups"

# backup_file /caminho/absoluto/do/arquivo
# Salva uma cópia com timestamp e mantém um "latest" para restore rápido.
backup_file() {
    local filepath="$1"
    [[ -f "$filepath" ]] || { echo "Arquivo não existe, nada a fazer backup: $filepath" >&2; return 0; }

    local safe_name
    safe_name=$(echo "$filepath" | sed 's/\//_/g')
    local ts
    ts=$(date '+%Y%m%d%H%M%S')

    mkdir -p "$LINUMIZER_BACKUP_DIR"
    cp -p "$filepath" "$LINUMIZER_BACKUP_DIR/${safe_name}.${ts}.bak"
    cp -p "$filepath" "$LINUMIZER_BACKUP_DIR/${safe_name}.latest.bak"

    log_action "backup" "backup de $filepath" "salvo em ${safe_name}.${ts}.bak"
}

# restore_file /caminho/absoluto/do/arquivo
# Restaura a última cópia salva (.latest.bak)
restore_file() {
    local filepath="$1"
    local safe_name
    safe_name=$(echo "$filepath" | sed 's/\//_/g')
    local latest="$LINUMIZER_BACKUP_DIR/${safe_name}.latest.bak"

    if [[ ! -f "$latest" ]]; then
        echo "Nenhum backup encontrado para $filepath" >&2
        return 1
    fi

    sudo cp -p "$latest" "$filepath"
    log_action "backup" "restore de $filepath" "restaurado a partir de ${safe_name}.latest.bak"
}

backup_list() {
    ls -1 "$LINUMIZER_BACKUP_DIR" 2>/dev/null
}
