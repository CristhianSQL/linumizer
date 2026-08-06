#!/usr/bin/env bash
# modules/kernel_tweaks.sh
# Tweaks de kernel: swappiness, vfs_cache_pressure, BBR, zram.

SYSCTL_CONF="/etc/sysctl.d/99-linumizer.conf"

_kt_current_swappiness() {
    sysctl -n vm.swappiness 2>/dev/null || echo "?"
}

_kt_current_cache_pressure() {
    sysctl -n vm.vfs_cache_pressure 2>/dev/null || echo "?"
}

_kt_bbr_status() {
    sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo "?"
}

_kt_set_sysctl_key() {
    local key="$1" value="$2"
    backup_file "$SYSCTL_CONF" 2>/dev/null
    sudo mkdir -p "$(dirname "$SYSCTL_CONF")"
    sudo touch "$SYSCTL_CONF"

    if sudo grep -q "^${key}" "$SYSCTL_CONF" 2>/dev/null; then
        sudo sed -i "s|^${key}.*|${key} = ${value}|" "$SYSCTL_CONF"
    else
        echo "${key} = ${value}" | sudo tee -a "$SYSCTL_CONF" >/dev/null
    fi

    sudo sysctl -p "$SYSCTL_CONF" >/dev/null
    log_action "kernel_tweaks" "set $key = $value" "ok"
}

kt_tweak_swappiness() {
    local atual
    atual=$(_kt_current_swappiness)
    ui_msg "Swappiness" "Valor atual: $atual\n\nControla quanto o kernel usa swap em vez de RAM.\nValores baixos (ex: 10) fazem o sistema preferir RAM.\nRecomendado para desktop/gaming: 10\nPadrão da maioria das distros: 60"

    if ! ui_confirm "Deseja ajustar vm.swappiness para 10 (recomendado)?"; then
        return
    fi
    _kt_set_sysctl_key "vm.swappiness" "10"
    ui_status ok "vm.swappiness ajustado para 10 (era $atual)"
}

kt_tweak_cache_pressure() {
    local atual
    atual=$(_kt_current_cache_pressure)
    ui_msg "VFS Cache Pressure" "Valor atual: $atual\n\nControla a tendência do kernel de recuperar memória usada para cache de metadados de arquivos.\nValores mais baixos (ex: 50) mantêm o cache por mais tempo, o que ajuda em sistemas com bastante RAM."

    if ! ui_confirm "Deseja ajustar vm.vfs_cache_pressure para 50?"; then
        return
    fi
    _kt_set_sysctl_key "vm.vfs_cache_pressure" "50"
    ui_status ok "vm.vfs_cache_pressure ajustado para 50 (era $atual)"
}

kt_tweak_bbr() {
    local atual
    atual=$(_kt_bbr_status)
    ui_msg "TCP BBR" "Algoritmo de controle de congestionamento atual: $atual\n\nO BBR (desenvolvido pelo Google) geralmente melhora throughput e latência de rede."

    if [[ "$atual" == "bbr" ]]; then
        ui_status ok "BBR já está ativo."
        return
    fi

    if ! ui_confirm "Deseja ativar o TCP BBR?"; then
        return
    fi

    _kt_set_sysctl_key "net.core.default_qdisc" "fq"
    _kt_set_sysctl_key "net.ipv4.tcp_congestion_control" "bbr"
    ui_status ok "BBR ativado."
}

kt_tweak_zram() {
    ui_msg "ZRAM" "ZRAM cria uma área de swap comprimida na RAM, o que costuma ser mais rápido que swap em disco e reduz o uso de SSD/HD."

    if pkg_is_installed zramctl && [[ -n $(lsblk 2>/dev/null | grep zram) ]]; then
        ui_status ok "ZRAM parece já estar configurado no sistema."
        if ! ui_confirm "Deseja reconfigurar mesmo assim?"; then
            return
        fi
    fi

    if ! ui_confirm "Instalar/configurar zram-generator agora?"; then
        return
    fi

    case "$LINUMIZER_DISTRO_FAMILY" in
        arch)   ui_spinner "Instalando zram-generator..." -- pkg_install zram-generator ;;
        debian) ui_spinner "Instalando zram-tools..." -- pkg_install zram-tools ;;
        fedora) ui_spinner "Instalando zram-generator..." -- pkg_install zram-generator ;;
        suse)   ui_spinner "Instalando zram-generator..." -- pkg_install zram-generator ;;
        *)
            ui_msg "Aviso" "Distro não reconhecida para instalação automática de zram. Instale manualmente."
            return
            ;;
    esac

    local zconf="/etc/systemd/zram-generator.conf"
    backup_file "$zconf" 2>/dev/null
    printf '[zram0]\nzram-size = ram / 2\ncompression-algorithm = zstd\n' | sudo tee "$zconf" >/dev/null

    sudo systemctl daemon-reload
    sudo systemctl start /dev/zram0 2>/dev/null || true

    log_action "kernel_tweaks" "configurar zram" "ok"
    ui_status ok "ZRAM configurado (50% da RAM, compressão zstd)."
}

kt_restore_defaults() {
    if ui_confirm "Isso vai restaurar o arquivo $SYSCTL_CONF a partir do último backup. Continuar?"; then
        restore_file "$SYSCTL_CONF" && sudo sysctl -p "$SYSCTL_CONF" >/dev/null
        ui_status ok "Configurações de kernel restauradas."
    fi
}

kernel_tweaks_menu() {
    while true; do
        local escolha
        escolha=$(ui_menu "Kernel & Sysctl Tweaks" \
            "Ajustar swappiness" \
            "Ajustar vfs_cache_pressure" \
            "Ativar TCP BBR" \
            "Configurar ZRAM" \
            "Restaurar configurações originais" \
            "Voltar")

        case "$escolha" in
            "Ajustar swappiness") kt_tweak_swappiness ;;
            "Ajustar vfs_cache_pressure") kt_tweak_cache_pressure ;;
            "Ativar TCP BBR") kt_tweak_bbr ;;
            "Configurar ZRAM") kt_tweak_zram ;;
            "Restaurar configurações originais") kt_restore_defaults ;;
            "Voltar"|"") return ;;
        esac
    done
}
