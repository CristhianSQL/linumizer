#!/usr/bin/env bash
# modules/desktop_tweaks.sh
# Tweaks leves para GNOME, KDE Plasma e XFCE (detecta o ambiente automaticamente).

_dt_detect_de() {
    local de="${XDG_CURRENT_DESKTOP:-${DESKTOP_SESSION:-}}"
    echo "${de,,}"  # lowercase
}

dt_gnome_disable_animations() {
    if ! command -v gsettings &>/dev/null; then
        ui_msg "Aviso" "'gsettings' não encontrado. GNOME (ou gsettings-desktop-schemas) pode não estar instalado."
        return
    fi

    local atual
    atual=$(gsettings get org.gnome.desktop.interface enable-animations 2>/dev/null)
    ui_msg "Animações do GNOME" "Estado atual: ${atual:-desconhecido}\n\nDesabilitar animações deixa a interface mais responsiva, especialmente em hardware mais fraco."

    if ! ui_confirm "Desabilitar animações do GNOME?"; then
        return
    fi

    gsettings set org.gnome.desktop.interface enable-animations false
    log_action "desktop_tweaks" "animações GNOME desabilitadas" "ok"
    ui_status ok "Animações do GNOME desabilitadas."
}

dt_gnome_restore_animations() {
    if ! command -v gsettings &>/dev/null; then
        return
    fi
    if ui_confirm "Reabilitar animações do GNOME?"; then
        gsettings set org.gnome.desktop.interface enable-animations true
        log_action "desktop_tweaks" "animações GNOME reabilitadas" "ok"
        ui_status ok "Animações do GNOME reabilitadas."
    fi
}

dt_kde_disable_animations() {
    if ! command -v kwriteconfig5 &>/dev/null && ! command -v kwriteconfig6 &>/dev/null; then
        ui_msg "Aviso" "Ferramentas de configuração do KDE (kwriteconfig5/6) não encontradas."
        return
    fi

    local kwriteconfig="kwriteconfig5"
    command -v kwriteconfig6 &>/dev/null && kwriteconfig="kwriteconfig6"

    ui_msg "Animações do KDE Plasma" "Vamos reduzir a duração das animações do KWin para deixar a interface mais ágil (não desabilita 100%, só acelera bastante)."

    if ! ui_confirm "Reduzir duração das animações do KDE Plasma?"; then
        return
    fi

    "$kwriteconfig" --file kwinrc --group Compositing --key AnimationSpeed 0

    if command -v qdbus &>/dev/null; then
        qdbus org.kde.KWin /KWin reconfigure 2>/dev/null
    fi

    log_action "desktop_tweaks" "animações KDE reduzidas" "ok"
    ui_status ok "Animações do KDE Plasma reduzidas ao mínimo."
}

dt_xfce_disable_compositing() {
    if ! command -v xfconf-query &>/dev/null; then
        ui_msg "Aviso" "'xfconf-query' não encontrado. Este tweak é específico do XFCE."
        return
    fi

    ui_msg "Compositing do XFCE" "Desabilitar o compositing (efeitos de transparência/sombra) pode melhorar a responsividade em hardware fraco, mas remove efeitos visuais."

    if ! ui_confirm "Desabilitar compositing do XFCE (xfwm4)?"; then
        return
    fi

    xfconf-query -c xfwm4 -p /general/use_compositing -s false
    log_action "desktop_tweaks" "compositing XFCE desabilitado" "ok"
    ui_status ok "Compositing do XFCE desabilitado."
}

desktop_tweaks_menu() {
    local de
    de=$(_dt_detect_de)

    while true; do
        local escolha
        case "$de" in
            *gnome*)
                escolha=$(ui_menu "Desktop (GNOME detectado)" \
                    "Desabilitar animações" \
                    "Reabilitar animações" \
                    "Voltar")
                case "$escolha" in
                    "Desabilitar animações") dt_gnome_disable_animations ;;
                    "Reabilitar animações") dt_gnome_restore_animations ;;
                    "Voltar"|"") return ;;
                esac
                ;;
            *kde*|*plasma*)
                escolha=$(ui_menu "Desktop (KDE Plasma detectado)" \
                    "Reduzir duração das animações" \
                    "Voltar")
                case "$escolha" in
                    "Reduzir duração das animações") dt_kde_disable_animations ;;
                    "Voltar"|"") return ;;
                esac
                ;;
            *xfce*)
                escolha=$(ui_menu "Desktop (XFCE detectado)" \
                    "Desabilitar compositing" \
                    "Voltar")
                case "$escolha" in
                    "Desabilitar compositing") dt_xfce_disable_compositing ;;
                    "Voltar"|"") return ;;
                esac
                ;;
            *)
                ui_msg "Ambiente não detectado" "Não foi possível identificar automaticamente seu ambiente desktop (\$XDG_CURRENT_DESKTOP = '${de:-vazio}').\n\nEscolha manualmente abaixo qual conjunto de tweaks deseja aplicar."
                escolha=$(ui_menu "Escolha manualmente o ambiente" \
                    "GNOME" "KDE Plasma" "XFCE" "Voltar")
                case "$escolha" in
                    "GNOME") de="gnome" ;;
                    "KDE Plasma") de="kde" ;;
                    "XFCE") de="xfce" ;;
                    "Voltar"|"") return ;;
                esac
                ;;
        esac
    done
}
