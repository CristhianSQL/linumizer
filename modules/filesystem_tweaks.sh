#!/usr/bin/env bash
# modules/filesystem_tweaks.sh
# Tweaks de sistema de arquivos: noatime/relatime no fstab, TRIM automático.

FSTAB="/etc/fstab"

fst_tweak_atime() {
    ui_msg "noatime / relatime" "Por padrão, o Linux atualiza o timestamp de acesso (atime) toda vez que um arquivo é lido, o que gera escritas extras em disco.\n\n'relatime' (padrão na maioria das distros modernas) já é um bom meio-termo. 'noatime' é mais agressivo e desativa isso completamente — pequeno ganho de performance, especialmente em SSDs/HDs antigos."

    echo "--- /etc/fstab atual ---"
    cat "$FSTAB"
    echo "------------------------"

    if ! ui_confirm "Deseja adicionar 'noatime' às partições principais (/, /home) no fstab? ATENÇÃO: revise o fstab acima com cuidado antes de confirmar."; then
        return
    fi

    backup_file "$FSTAB"

    # Adiciona noatime apenas em linhas de / e /home que ainda não têm noatime/relatime
    sudo awk '
        BEGIN { OFS="\t" }
        /^[^#]/ && ($2 == "/" || $2 == "/home") && $4 !~ /noatime|relatime/ {
            $4 = $4 ",noatime"
        }
        { print }
    ' "$FSTAB" | sudo tee "${FSTAB}.linumizer.tmp" >/dev/null

    sudo mv "${FSTAB}.linumizer.tmp" "$FSTAB"

    log_action "filesystem_tweaks" "noatime adicionado em / e /home no fstab" "ok"
    ui_status ok "fstab atualizado. As mudanças valem a partir da próxima montagem (reboot) ou rode 'sudo mount -o remount /' manualmente."
    ui_msg "Importante" "Se algo der errado no próximo boot, use a opção 'Restaurar fstab original' aqui no Linumizer (a partir de outro terminal/live CD se necessário)."
}

fst_restore_fstab() {
    if ui_confirm "Restaurar /etc/fstab a partir do último backup salvo pelo Linumizer?"; then
        restore_file "$FSTAB"
        ui_status ok "fstab restaurado. Mudanças valem no próximo boot ou remount."
    fi
}

fst_enable_trim() {
    if ! command -v fstrim &>/dev/null; then
        ui_msg "Aviso" "'fstrim' não encontrado. Instale o pacote 'util-linux' (geralmente já vem por padrão)."
        return
    fi

    ui_msg "TRIM automático (SSD)" "TRIM informa ao SSD quais blocos não estão mais em uso, mantendo a performance e vida útil do disco ao longo do tempo.\n\nVamos ativar o timer 'fstrim.timer' do systemd, que roda TRIM automaticamente uma vez por semana (mais seguro que TRIM contínuo via mount option)."

    if systemctl is-enabled --quiet fstrim.timer 2>/dev/null; then
        ui_status ok "fstrim.timer já está ativo."
        return
    fi

    if ! ui_confirm "Ativar fstrim.timer (TRIM semanal automático)?"; then
        return
    fi

    sudo systemctl enable --now fstrim.timer 2>&1 | tee -a "$LINUMIZER_LOG_FILE" >/dev/null
    log_action "filesystem_tweaks" "fstrim.timer ativado" "ok"
    ui_status ok "fstrim.timer ativado. TRIM vai rodar automaticamente toda semana."
}

filesystem_tweaks_menu() {
    while true; do
        local escolha
        escolha=$(ui_menu "Sistema de Arquivos" \
            "Adicionar noatime (/ e /home)" \
            "Restaurar fstab original" \
            "Ativar TRIM automático (SSD)" \
            "Voltar")

        case "$escolha" in
            "Adicionar noatime (/ e /home)") fst_tweak_atime ;;
            "Restaurar fstab original") fst_restore_fstab ;;
            "Ativar TRIM automático (SSD)") fst_enable_trim ;;
            "Voltar"|"") return ;;
        esac
    done
}
