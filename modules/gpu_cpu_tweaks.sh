#!/usr/bin/env bash
# modules/gpu_cpu_tweaks.sh
# Governor de CPU, TLP para laptops, gamemode para gaming.

_gct_governor_atual() {
    cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null || echo "desconhecido"
}

_gct_governors_disponiveis() {
    cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_available_governors 2>/dev/null || echo ""
}

gct_set_governor() {
    local atual disponiveis
    atual=$(_gct_governor_atual)
    disponiveis=$(_gct_governors_disponiveis)

    ui_msg "Governor de CPU" "Governor atual: $atual\nDisponíveis: ${disponiveis:-não detectado}\n\n- performance: máximo desempenho, mais consumo/calor\n- powersave: prioriza economia de energia\n- ondemand/schedutil: equilíbrio automático"

    if [[ -z "$disponiveis" ]]; then
        ui_msg "Aviso" "Não foi possível detectar governors disponíveis (driver de cpufreq pode não estar carregado)."
        return
    fi

    local escolha
    escolha=$(ui_menu "Escolha o governor" $disponiveis "Cancelar")
    [[ "$escolha" == "Cancelar" || -z "$escolha" ]] && return

    if ! ui_confirm "Definir governor para '$escolha' em todos os núcleos?"; then
        return
    fi

    for cpu in /sys/devices/system/cpu/cpu[0-9]*/cpufreq/scaling_governor; do
        echo "$escolha" | sudo tee "$cpu" >/dev/null 2>&1
    done

    # Torna persistente via cpupower, se disponível
    if pkg_is_installed cpupower; then
        sudo cpupower frequency-set -g "$escolha" >/dev/null 2>&1
    fi

    log_action "gpu_cpu_tweaks" "governor de CPU alterado" "$atual -> $escolha"
    ui_status ok "Governor definido para '$escolha' (pode não persistir após reboot sem configuração adicional, ex: cpupower.service)."
}

gct_install_tlp() {
    if pkg_is_installed tlp; then
        ui_status ok "TLP já está instalado."
        if ui_confirm "Deseja apenas garantir que está ativo?"; then
            sudo systemctl enable --now tlp 2>&1 | tee -a "$LINUMIZER_LOG_FILE" >/dev/null
            ui_status ok "TLP ativo."
        fi
        return
    fi

    ui_msg "TLP" "TLP é uma ferramenta de gerenciamento de energia avançado, recomendada especialmente para notebooks — melhora bastante a duração da bateria com configuração mínima."

    if ! ui_confirm "Instalar e ativar o TLP agora?"; then
        return
    fi

    ui_spinner "Instalando TLP..." -- pkg_install tlp
    sudo systemctl enable --now tlp 2>&1 | tee -a "$LINUMIZER_LOG_FILE" >/dev/null
    log_action "gpu_cpu_tweaks" "TLP instalado e ativado" "ok"
    ui_status ok "TLP instalado e ativo. Configurações ficam em /etc/tlp.conf se quiser ajustar manualmente."
}

gct_install_gamemode() {
    ui_msg "GameMode (Feral Interactive)" "O GameMode aplica otimizações temporárias (governor de CPU, prioridade de processo, etc.) automaticamente enquanto um jogo está rodando, e reverte ao sair."

    if pkg_is_installed gamemoded; then
        ui_status ok "GameMode já está instalado."
        return
    fi

    if ! ui_confirm "Instalar o GameMode agora?"; then
        return
    fi

    case "$LINUMIZER_DISTRO_FAMILY" in
        arch)   ui_spinner "Instalando gamemode..." -- pkg_install gamemode ;;
        debian) ui_spinner "Instalando gamemode..." -- pkg_install gamemode ;;
        fedora) ui_spinner "Instalando gamemode..." -- pkg_install gamemode ;;
        suse)   ui_spinner "Instalando gamemode..." -- pkg_install gamemode ;;
        *)
            ui_msg "Aviso" "Distro não reconhecida para instalação automática do GameMode. Instale manualmente."
            return
            ;;
    esac

    log_action "gpu_cpu_tweaks" "GameMode instalado" "ok"
    ui_status ok "GameMode instalado. Para usar, rode os jogos com 'gamemoderun %command%' (Steam) ou 'gamemoderun ./jogo'."
}

gpu_cpu_tweaks_menu() {
    while true; do
        local escolha
        escolha=$(ui_menu "CPU / GPU" \
            "Definir governor de CPU" \
            "Instalar/ativar TLP (recomendado para laptops)" \
            "Instalar GameMode (otimização para jogos)" \
            "Voltar")

        case "$escolha" in
            "Definir governor de CPU") gct_set_governor ;;
            "Instalar/ativar TLP (recomendado para laptops)") gct_install_tlp ;;
            "Instalar GameMode (otimização para jogos)") gct_install_gamemode ;;
            "Voltar"|"") return ;;
        esac
    done
}
