#!/usr/bin/env bash
# modules/cleanup_tweaks.sh
# Limpeza de cache de pacotes, journal do systemd e kernels antigos.

ct_clean_package_cache() {
    local tamanho_antes
    case "$LINUMIZER_PKG_MANAGER" in
        pacman)
            tamanho_antes=$(du -sh /var/cache/pacman/pkg 2>/dev/null | cut -f1)
            ui_msg "Cache de pacotes (pacman)" "Tamanho atual do cache: ${tamanho_antes:-desconhecido}"
            if ui_confirm "Limpar pacotes não instalados e órfãos do cache do pacman?"; then
                ui_spinner "Limpando cache..." -- sudo pacman -Sc --noconfirm
            fi
            ;;
        apt)
            tamanho_antes=$(du -sh /var/cache/apt/archives 2>/dev/null | cut -f1)
            ui_msg "Cache de pacotes (apt)" "Tamanho atual do cache: ${tamanho_antes:-desconhecido}"
            if ui_confirm "Rodar 'apt-get autoclean' e 'apt-get autoremove'?"; then
                ui_spinner "Limpando cache..." -- sudo apt-get autoclean -y
                ui_spinner "Removendo pacotes órfãos..." -- sudo apt-get autoremove -y
            fi
            ;;
        dnf)
            ui_msg "Cache de pacotes (dnf)" "Vai limpar o cache local de metadados e pacotes baixados."
            if ui_confirm "Limpar cache do dnf?"; then
                ui_spinner "Limpando cache..." -- sudo dnf clean all
                ui_spinner "Removendo dependências órfãs..." -- sudo dnf autoremove -y
            fi
            ;;
        zypper)
            ui_msg "Cache de pacotes (zypper)" "Vai limpar o cache local do zypper."
            if ui_confirm "Limpar cache do zypper?"; then
                ui_spinner "Limpando cache..." -- sudo zypper clean --all
            fi
            ;;
        *)
            ui_msg "Aviso" "Gerenciador de pacotes não suportado para limpeza automática."
            return
            ;;
    esac
    log_action "cleanup_tweaks" "limpar cache de pacotes ($LINUMIZER_PKG_MANAGER)" "ok"
    ui_status ok "Cache de pacotes limpo."
}

ct_clean_journal() {
    local tamanho_atual
    tamanho_atual=$(journalctl --disk-usage 2>/dev/null | grep -oE '[0-9.]+[MGK]' | head -1)
    ui_msg "Journal do systemd" "Uso atual de disco pelo journal: ${tamanho_atual:-desconhecido}\n\nVamos manter apenas os últimos 7 dias e limitar o tamanho total a 200MB."

    if ! ui_confirm "Limpar journal do systemd (manter últimos 7 dias, máx. 200MB)?"; then
        return
    fi

    ui_spinner "Limpando journal..." -- sudo journalctl --vacuum-time=7d
    sudo journalctl --vacuum-size=200M >/dev/null 2>&1

    log_action "cleanup_tweaks" "vacuum journal (7d / 200M)" "ok"
    ui_status ok "Journal limpo."
}

ct_remove_old_kernels() {
    local kernel_atual
    kernel_atual=$(uname -r)
    ui_msg "Remover kernels antigos" "Kernel atualmente em uso: $kernel_atual\n\nATENÇÃO: essa operação remove kernels antigos instalados. O kernel em uso NUNCA é removido, mas revise a lista com cuidado antes de confirmar."

    case "$LINUMIZER_PKG_MANAGER" in
        apt)
            echo "Kernels instalados (dpkg):"
            dpkg --list | grep -E '^ii  linux-image-[0-9]' | awk '{print $2}'
            if ui_confirm "Rodar 'apt-get autoremove --purge' para remover kernels antigos não usados?"; then
                ui_spinner "Removendo kernels antigos..." -- sudo apt-get autoremove --purge -y
                log_action "cleanup_tweaks" "remover kernels antigos (apt)" "ok"
                ui_status ok "Kernels antigos removidos (kernel atual preservado: $kernel_atual)."
            fi
            ;;
        pacman)
            echo "Use 'pacman -Q linux*' para ver kernels instalados."
            ui_msg "Aviso" "No Arch, a remoção de kernels antigos costuma ser manual, já que normalmente só existe um pacote 'linux' atualizado via pacman -Syu. Revise manualmente com 'pacman -Q linux*'."
            ;;
        dnf)
            if ui_confirm "Rodar 'dnf remove --oldinstallonly' para manter apenas os 2 kernels mais recentes?"; then
                ui_spinner "Removendo kernels antigos..." -- sudo dnf remove --oldinstallonly -y
                log_action "cleanup_tweaks" "remover kernels antigos (dnf)" "ok"
                ui_status ok "Kernels antigos removidos (kernel atual preservado: $kernel_atual)."
            fi
            ;;
        *)
            ui_msg "Aviso" "Remoção automática de kernels antigos não suportada para este gerenciador."
            ;;
    esac
}

cleanup_tweaks_menu() {
    while true; do
        local escolha
        escolha=$(ui_menu "Limpeza do Sistema" \
            "Limpar cache de pacotes" \
            "Limpar journal do systemd" \
            "Remover kernels antigos" \
            "Voltar")

        case "$escolha" in
            "Limpar cache de pacotes") ct_clean_package_cache ;;
            "Limpar journal do systemd") ct_clean_journal ;;
            "Remover kernels antigos") ct_remove_old_kernels ;;
            "Voltar"|"") return ;;
        esac
    done
}
