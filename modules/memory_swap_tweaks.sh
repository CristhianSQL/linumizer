#!/usr/bin/env bash
# modules/memory_swap_tweaks.sh
# Configuração de swapfile e proteção contra OOM (earlyoom / systemd-oomd).
# ZRAM em si já vive em kernel_tweaks.sh; aqui ficam swapfile e OOM killer.

SWAPFILE="/swapfile"

_mst_swap_atual() {
    swapon --show 2>/dev/null
}

mst_configure_swapfile() {
    local atual
    atual=$(_mst_swap_atual)
    ui_msg "Swap atual" "${atual:-Nenhum swap ativo no momento.}"

    if [[ -f "$SWAPFILE" ]]; then
        ui_status warn "Já existe um $SWAPFILE. Se continuar, ele será substituído."
        if ! ui_confirm "Deseja recriar o swapfile em $SWAPFILE?"; then
            return
        fi
    fi

    local tamanho
    if [[ "$LINUMIZER_UI_BACKEND" == "gum" ]]; then
        tamanho=$(gum input --placeholder "Ex: 4G" --header "Tamanho do swapfile (ex: 2G, 4G, 8G)")
    else
        tamanho=$(whiptail --inputbox "Tamanho do swapfile (ex: 2G, 4G, 8G):" 10 60 "4G" 3>&1 1>&2 2>&3)
    fi
    [[ -z "$tamanho" ]] && return

    if ! ui_confirm "Criar swapfile de $tamanho em $SWAPFILE e ativá-lo?"; then
        return
    fi

    sudo swapoff "$SWAPFILE" 2>/dev/null || true

    ui_spinner "Alocando swapfile de $tamanho..." -- sudo fallocate -l "$tamanho" "$SWAPFILE" \
        || ui_spinner "Alocando swapfile (fallback dd)..." -- sudo dd if=/dev/zero of="$SWAPFILE" bs=1M count="$(echo "$tamanho" | sed 's/G/000/;s/M//')" status=none

    sudo chmod 600 "$SWAPFILE"
    sudo mkswap "$SWAPFILE" >/dev/null
    sudo swapon "$SWAPFILE"

    backup_file "/etc/fstab"
    if ! grep -q "$SWAPFILE" /etc/fstab 2>/dev/null; then
        echo "$SWAPFILE none swap sw 0 0" | sudo tee -a /etc/fstab >/dev/null
    fi

    log_action "memory_swap_tweaks" "swapfile criado/ativado" "$tamanho em $SWAPFILE"
    ui_status ok "Swapfile de $tamanho criado e ativado (persistente via /etc/fstab)."
}

mst_remove_swapfile() {
    if [[ ! -f "$SWAPFILE" ]]; then
        ui_msg "Swapfile" "Nenhum swapfile encontrado em $SWAPFILE."
        return
    fi

    if ! ui_confirm "Remover o swapfile $SWAPFILE? Isso vai desativá-lo e apagar o arquivo."; then
        return
    fi

    sudo swapoff "$SWAPFILE" 2>/dev/null || true
    sudo rm -f "$SWAPFILE"

    backup_file "/etc/fstab"
    sudo sed -i "\|$SWAPFILE|d" /etc/fstab

    log_action "memory_swap_tweaks" "swapfile removido" "$SWAPFILE"
    ui_status ok "Swapfile removido."
}

mst_configure_oom_protection() {
    ui_msg "Proteção contra falta de memória (OOM)" "Ferramentas que matam processos de forma mais inteligente quando a memória está acabando, evitando travamentos do sistema todo.\n\nOpções: earlyoom (leve, funciona em qualquer distro) ou systemd-oomd (nativo do systemd, se disponível)."

    local escolha
    escolha=$(ui_menu "Escolha a ferramenta" \
        "Instalar e ativar earlyoom" \
        "Ativar systemd-oomd (se disponível)" \
        "Cancelar")

    case "$escolha" in
        "Instalar e ativar earlyoom")
            if ! ui_confirm "Instalar e ativar o earlyoom agora?"; then
                return
            fi
            ui_spinner "Instalando earlyoom..." -- pkg_install earlyoom
            sudo systemctl enable --now earlyoom 2>&1 | tee -a "$LINUMIZER_LOG_FILE" >/dev/null
            log_action "memory_swap_tweaks" "earlyoom instalado e ativado" "ok"
            ui_status ok "earlyoom instalado e rodando."
            ;;
        "Ativar systemd-oomd (se disponível)")
            if ! systemctl list-unit-files 2>/dev/null | grep -q systemd-oomd; then
                ui_msg "Aviso" "systemd-oomd não está disponível nesta instalação do systemd."
                return
            fi
            if ! ui_confirm "Ativar systemd-oomd?"; then
                return
            fi
            sudo systemctl enable --now systemd-oomd 2>&1 | tee -a "$LINUMIZER_LOG_FILE" >/dev/null
            log_action "memory_swap_tweaks" "systemd-oomd ativado" "ok"
            ui_status ok "systemd-oomd ativado."
            ;;
        *) return ;;
    esac
}

memory_swap_tweaks_menu() {
    while true; do
        local escolha
        escolha=$(ui_menu "Memória / Swap" \
            "Configurar swapfile" \
            "Remover swapfile" \
            "Proteção contra OOM (earlyoom / systemd-oomd)" \
            "Voltar")

        case "$escolha" in
            "Configurar swapfile") mst_configure_swapfile ;;
            "Remover swapfile") mst_remove_swapfile ;;
            "Proteção contra OOM (earlyoom / systemd-oomd)") mst_configure_oom_protection ;;
            "Voltar"|"") return ;;
        esac
    done
}
