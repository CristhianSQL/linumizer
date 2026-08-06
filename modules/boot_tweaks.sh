#!/usr/bin/env bash
# modules/boot_tweaks.sh
# Tweaks de boot: timeout do GRUB, plymouth, análise de serviços lentos.

GRUB_CONF="/etc/default/grub"

_bt_grub_timeout_atual() {
    grep -oP '^GRUB_TIMEOUT=\K[0-9]+' "$GRUB_CONF" 2>/dev/null || echo "?"
}

_bt_update_grub() {
    if command -v update-grub &>/dev/null; then
        sudo update-grub
    elif command -v grub-mkconfig &>/dev/null; then
        local out="/boot/grub/grub.cfg"
        [[ -d /boot/grub2 ]] && out="/boot/grub2/grub.cfg"
        sudo grub-mkconfig -o "$out"
    elif command -v grub2-mkconfig &>/dev/null; then
        sudo grub2-mkconfig -o /boot/grub2/grub.cfg
    else
        ui_msg "Aviso" "Não foi possível encontrar update-grub/grub-mkconfig. Atualize o GRUB manualmente."
        return 1
    fi
}

bt_tweak_grub_timeout() {
    if [[ ! -f "$GRUB_CONF" ]]; then
        ui_msg "GRUB não encontrado" "Este sistema não parece usar GRUB (ou o arquivo $GRUB_CONF não existe). Pulando este tweak."
        return
    fi

    local atual
    atual=$(_bt_grub_timeout_atual)
    ui_msg "Timeout do GRUB" "Valor atual: ${atual}s\n\nReduzir o timeout faz o boot avançar mais rápido para o menu padrão. Recomendado: 2s (ainda dá tempo de segurar Shift/Esc para acessar o menu se precisar)."

    if ! ui_confirm "Definir GRUB_TIMEOUT=2?"; then
        return
    fi

    backup_file "$GRUB_CONF"
    if sudo grep -q '^GRUB_TIMEOUT=' "$GRUB_CONF"; then
        sudo sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=2/' "$GRUB_CONF"
    else
        echo 'GRUB_TIMEOUT=2' | sudo tee -a "$GRUB_CONF" >/dev/null
    fi

    ui_spinner "Atualizando configuração do GRUB..." -- bash -c "$(declare -f _bt_update_grub); _bt_update_grub"
    log_action "boot_tweaks" "GRUB_TIMEOUT alterado" "$atual -> 2"
    ui_status ok "Timeout do GRUB definido para 2s."
}

bt_toggle_plymouth() {
    if ! pkg_is_installed plymouth; then
        ui_msg "Plymouth" "Plymouth (splash screen gráfica de boot) não está instalado.\n\nDesabilitá-lo geralmente acelera o boot removendo a tela gráfica de carregamento em troca de logs de texto."
        if ui_confirm "Plymouth não detectado — nada a fazer aqui. Voltar ao menu?"; then
            return
        fi
        return
    fi

    ui_msg "Plymouth" "O Plymouth mostra uma tela gráfica bonita durante o boot, mas adiciona um pequeno overhead.\n\nDesabilitá-lo pode acelerar o boot em sistemas mais simples/servidores."

    local escolha
    escolha=$(ui_menu "O que deseja fazer com o Plymouth?" \
        "Desabilitar (boot em modo texto)" \
        "Reabilitar" \
        "Cancelar")

    case "$escolha" in
        "Desabilitar (boot em modo texto)")
            if ! ui_confirm "Remover 'splash' e 'quiet' da linha de kernel no GRUB?"; then
                return
            fi
            backup_file "$GRUB_CONF"
            sudo sed -i 's/\bsplash\b//g; s/\bquiet\b//g' "$GRUB_CONF"
            ui_spinner "Atualizando GRUB..." -- bash -c "$(declare -f _bt_update_grub); _bt_update_grub"
            log_action "boot_tweaks" "plymouth desabilitado (removido splash/quiet)" "ok"
            ui_status ok "Plymouth desabilitado. Boot vai mostrar logs de texto a partir de agora."
            ;;
        "Reabilitar")
            restore_file "$GRUB_CONF" && ui_spinner "Atualizando GRUB..." -- bash -c "$(declare -f _bt_update_grub); _bt_update_grub"
            log_action "boot_tweaks" "plymouth reabilitado via restore" "ok"
            ui_status ok "Configuração original do GRUB restaurada."
            ;;
        *) return ;;
    esac
}

bt_analyze_boot() {
    if ! command -v systemd-analyze &>/dev/null; then
        ui_msg "Aviso" "systemd-analyze não disponível neste sistema (talvez não use systemd)."
        return
    fi

    local resumo
    resumo=$(systemd-analyze 2>/dev/null)
    local blame
    blame=$(systemd-analyze blame 2>/dev/null | head -15)

    ui_msg "Análise de Boot" "$resumo\n\nServiços que mais demoram (top 15):\n$blame\n\nServiços com mais de alguns segundos podem ser candidatos a desabilitar se você não precisa deles (ex: bluetooth em desktop sem bluetooth, impressoras se não usa impressora)."

    if ui_confirm "Deseja desabilitar algum serviço específico agora (você vai digitar o nome)?"; then
        local servico
        if [[ "$LINUMIZER_UI_BACKEND" == "gum" ]]; then
            servico=$(gum input --placeholder "ex: bluetooth.service" --header "Nome do serviço para desabilitar")
        else
            servico=$(whiptail --inputbox "Nome do serviço para desabilitar:" 10 60 "" 3>&1 1>&2 2>&3)
        fi

        [[ -z "$servico" ]] && return

        if ui_confirm "Confirma desabilitar '$servico'? Isso vai rodar 'systemctl disable $servico'."; then
            sudo systemctl disable "$servico" 2>&1 | tee -a "$LINUMIZER_LOG_FILE" >/dev/null
            log_action "boot_tweaks" "desabilitado serviço" "$servico"
            ui_status ok "Serviço '$servico' desabilitado. Reative com 'systemctl enable $servico' se algo quebrar."
        fi
    fi
}

boot_tweaks_menu() {
    while true; do
        local escolha
        escolha=$(ui_menu "Boot" \
            "Reduzir timeout do GRUB" \
            "Habilitar/Desabilitar Plymouth" \
            "Analisar tempo de boot (systemd-analyze)" \
            "Voltar")

        case "$escolha" in
            "Reduzir timeout do GRUB") bt_tweak_grub_timeout ;;
            "Habilitar/Desabilitar Plymouth") bt_toggle_plymouth ;;
            "Analisar tempo de boot (systemd-analyze)") bt_analyze_boot ;;
            "Voltar"|"") return ;;
        esac
    done
}
