#!/usr/bin/env bash
# linumizer.sh
# Painel principal do Linumizer — tweaks e otimização para Linux.
# Exclusivo da comunidade Linumizer (Discord).

set -uo pipefail  # sem -e aqui: menus interativos podem "falhar" por design (ex: cancelar)

LINUMIZER_VERSION="0.1.0"
LINUMIZER_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LINUMIZER_HOME="${LINUMIZER_HOME:-$HOME/.linumizer}"

# --- carrega libs ---
# shellcheck disable=SC1091
source "$LINUMIZER_DIR/lib/logger.sh"
# shellcheck disable=SC1091
source "$LINUMIZER_DIR/lib/detect_distro.sh"
# shellcheck disable=SC1091
source "$LINUMIZER_DIR/lib/ui.sh"
# shellcheck disable=SC1091
source "$LINUMIZER_DIR/lib/backup.sh"

# --- carrega módulos ---
# shellcheck disable=SC1091
source "$LINUMIZER_DIR/modules/kernel_tweaks.sh"
# shellcheck disable=SC1091
source "$LINUMIZER_DIR/modules/cleanup_tweaks.sh"
# shellcheck disable=SC1091
source "$LINUMIZER_DIR/modules/network_tweaks.sh"
# shellcheck disable=SC1091
source "$LINUMIZER_DIR/modules/boot_tweaks.sh"
# shellcheck disable=SC1091
source "$LINUMIZER_DIR/modules/memory_swap_tweaks.sh"
# shellcheck disable=SC1091
source "$LINUMIZER_DIR/modules/gpu_cpu_tweaks.sh"
# shellcheck disable=SC1091
source "$LINUMIZER_DIR/modules/filesystem_tweaks.sh"
# shellcheck disable=SC1091
source "$LINUMIZER_DIR/modules/desktop_tweaks.sh"

# --- checagens iniciais ---
if [[ "$EUID" -eq 0 ]]; then
    echo "Não rode o Linumizer inteiro como root. Ele vai pedir sudo apenas quando necessário."
    exit 1
fi

log_init
detect_distro
ui_detect_backend

if [[ "$LINUMIZER_UI_BACKEND" == "nenhum" ]]; then
    echo "Erro: nem 'gum' nem 'whiptail' foram encontrados. Rode install.sh primeiro."
    exit 1
fi

LINUMIZER_DISCORD="https://discord.gg/7ybacwsWMH"

show_banner() {
    ui_banner "LINUMIZER v$LINUMIZER_VERSION"
    echo ""
    echo "  Painel de tweaks para Linux — exclusivo da comunidade Linumizer"
    echo "  Distro detectada: ${LINUMIZER_DISTRO_ID} (família: ${LINUMIZER_DISTRO_FAMILY})"
    echo "  Gerenciador de pacotes: ${LINUMIZER_PKG_MANAGER}"
    echo "  Comunidade no Discord: ${LINUMIZER_DISCORD}"
    echo ""
}

main_menu() {
    while true; do
        local escolha
        escolha=$(ui_menu "Linumizer — Menu Principal" \
            "Kernel & Sysctl" \
            "Rede" \
            "Boot" \
            "Memória / Swap" \
            "CPU / GPU" \
            "Sistema de Arquivos" \
            "Desktop" \
            "Limpeza do Sistema" \
            "Ver log de ações" \
            "Comunidade no Discord" \
            "Sair")

        case "$escolha" in
            "Kernel & Sysctl") kernel_tweaks_menu ;;
            "Rede") network_tweaks_menu ;;
            "Boot") boot_tweaks_menu ;;
            "Memória / Swap") memory_swap_tweaks_menu ;;
            "CPU / GPU") gpu_cpu_tweaks_menu ;;
            "Sistema de Arquivos") filesystem_tweaks_menu ;;
            "Desktop") desktop_tweaks_menu ;;
            "Limpeza do Sistema") cleanup_tweaks_menu ;;
            "Ver log de ações") ui_msg "Últimas ações" "$(log_tail 30)" ;;
            "Comunidade no Discord") ui_msg "Comunidade Linumizer" "Entre no nosso Discord para tirar dúvidas, sugerir tweaks e acompanhar novidades:\n\n$LINUMIZER_DISCORD" ;;
            "Sair"|"")
                echo "Até a próxima! 👋"
                exit 0
                ;;
        esac
    done
}

show_banner
main_menu
