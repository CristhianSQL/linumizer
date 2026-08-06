#!/usr/bin/env bash
# modules/network_tweaks.sh
# Tweaks de rede: DNS, MTU, BBR (o toggle de BBR em si já vive em kernel_tweaks.sh,
# aqui ficam os tweaks focados especificamente em configuração de rede/DNS).

RESOLVED_CONF_DIR="/etc/systemd/resolved.conf.d"
RESOLVED_CONF="$RESOLVED_CONF_DIR/99-linumizer.conf"

_nt_current_dns() {
    if command -v resolvectl &>/dev/null; then
        resolvectl status 2>/dev/null | grep -m1 "DNS Servers" | sed 's/.*DNS Servers: //'
    else
        grep -m1 "^nameserver" /etc/resolv.conf 2>/dev/null | awk '{print $2}'
    fi
}

nt_set_dns() {
    local atual
    atual=$(_nt_current_dns)
    ui_msg "DNS" "DNS atual: ${atual:-desconhecido}"

    local escolha
    escolha=$(ui_menu "Escolha o provedor de DNS" \
        "Cloudflare (1.1.1.1)" \
        "Google (8.8.8.8)" \
        "Quad9 (9.9.9.9)" \
        "Cancelar")

    local dns=""
    case "$escolha" in
        "Cloudflare (1.1.1.1)") dns="1.1.1.1 1.0.0.1" ;;
        "Google (8.8.8.8)") dns="8.8.8.8 8.8.4.4" ;;
        "Quad9 (9.9.9.9)") dns="9.9.9.9 149.112.112.112" ;;
        *) return ;;
    esac

    if ! ui_confirm "Definir DNS para: $dns ?"; then
        return
    fi

    if command -v resolvectl &>/dev/null && systemctl is-active --quiet systemd-resolved 2>/dev/null; then
        sudo mkdir -p "$RESOLVED_CONF_DIR"
        backup_file "$RESOLVED_CONF" 2>/dev/null
        {
            echo "[Resolve]"
            echo "DNS=$dns"
            echo "FallbackDNS="
        } | sudo tee "$RESOLVED_CONF" >/dev/null
        sudo systemctl restart systemd-resolved
        log_action "network_tweaks" "definir DNS via systemd-resolved" "$dns"
    else
        backup_file "/etc/resolv.conf" 2>/dev/null
        {
            for d in $dns; do echo "nameserver $d"; done
        } | sudo tee /etc/resolv.conf >/dev/null
        log_action "network_tweaks" "definir DNS via /etc/resolv.conf" "$dns"
    fi

    ui_status ok "DNS configurado para $dns"
}

nt_tweak_mtu() {
    local iface
    iface=$(ip route 2>/dev/null | awk '/default/ {print $5; exit}')

    if [[ -z "$iface" ]]; then
        ui_msg "MTU" "Não foi possível detectar a interface de rede padrão automaticamente."
        return
    fi

    local mtu_atual
    mtu_atual=$(ip link show "$iface" 2>/dev/null | grep -oP 'mtu \K[0-9]+')

    ui_msg "MTU" "Interface detectada: $iface\nMTU atual: ${mtu_atual:-desconhecido}\n\nO padrão para Ethernet/Wi-Fi é 1500. Só altere se souber o motivo (ex: VPN, PPPoE)."

    if ! ui_confirm "Deseja definir um novo valor de MTU para $iface agora (você vai digitar o valor)?"; then
        return
    fi

    local novo_mtu
    if [[ "$LINUMIZER_UI_BACKEND" == "gum" ]]; then
        novo_mtu=$(gum input --placeholder "Ex: 1500" --header "Novo valor de MTU para $iface")
    else
        novo_mtu=$(whiptail --inputbox "Novo valor de MTU para $iface:" 10 60 "1500" 3>&1 1>&2 2>&3)
    fi

    [[ -z "$novo_mtu" ]] && return

    sudo ip link set dev "$iface" mtu "$novo_mtu"
    log_action "network_tweaks" "MTU de $iface alterado" "$mtu_atual -> $novo_mtu"
    ui_status ok "MTU de $iface alterado para $novo_mtu (não é persistente entre reboots; adicione ao NetworkManager se quiser fixar)."
}

nt_restore_dns() {
    if ui_confirm "Restaurar configuração de DNS original a partir do último backup?"; then
        if [[ -f "$RESOLVED_CONF" ]]; then
            restore_file "$RESOLVED_CONF"
            sudo systemctl restart systemd-resolved 2>/dev/null
        else
            restore_file "/etc/resolv.conf"
        fi
        ui_status ok "DNS restaurado."
    fi
}

network_tweaks_menu() {
    while true; do
        local escolha
        escolha=$(ui_menu "Rede" \
            "Trocar DNS (Cloudflare/Google/Quad9)" \
            "Ajustar MTU" \
            "Restaurar DNS original" \
            "Voltar")

        case "$escolha" in
            "Trocar DNS (Cloudflare/Google/Quad9)") nt_set_dns ;;
            "Ajustar MTU") nt_tweak_mtu ;;
            "Restaurar DNS original") nt_restore_dns ;;
            "Voltar"|"") return ;;
        esac
    done
}
