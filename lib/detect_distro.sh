#!/usr/bin/env bash
# lib/detect_distro.sh
# Detecta a distribuição Linux e o gerenciador de pacotes correspondente.
# Exporta: LINUMIZER_DISTRO_ID, LINUMIZER_DISTRO_FAMILY, LINUMIZER_PKG_MANAGER

detect_distro() {
    if [[ ! -f /etc/os-release ]]; then
        LINUMIZER_DISTRO_ID="desconhecida"
        LINUMIZER_DISTRO_FAMILY="generico"
        LINUMIZER_PKG_MANAGER="nenhum"
        export LINUMIZER_DISTRO_ID LINUMIZER_DISTRO_FAMILY LINUMIZER_PKG_MANAGER
        return 1
    fi

    # shellcheck disable=SC1091
    source /etc/os-release

    local id="${ID:-desconhecida}"
    local id_like="${ID_LIKE:-}"

    LINUMIZER_DISTRO_ID="$id"

    case "$id $id_like" in
        *arch*|*manjaro*|*endeavouros*)
            LINUMIZER_DISTRO_FAMILY="arch"
            LINUMIZER_PKG_MANAGER="pacman"
            ;;
        *debian*|*ubuntu*|*mint*|*pop*)
            LINUMIZER_DISTRO_FAMILY="debian"
            LINUMIZER_PKG_MANAGER="apt"
            ;;
        *fedora*|*rhel*|*centos*|*nobara*)
            LINUMIZER_DISTRO_FAMILY="fedora"
            LINUMIZER_PKG_MANAGER="dnf"
            ;;
        *suse*|*opensuse*)
            LINUMIZER_DISTRO_FAMILY="suse"
            LINUMIZER_PKG_MANAGER="zypper"
            ;;
        *)
            LINUMIZER_DISTRO_FAMILY="generico"
            LINUMIZER_PKG_MANAGER="nenhum"
            ;;
    esac

    export LINUMIZER_DISTRO_ID LINUMIZER_DISTRO_FAMILY LINUMIZER_PKG_MANAGER

    if [[ "$LINUMIZER_PKG_MANAGER" == "nenhum" ]]; then
        return 1
    fi
    return 0
}

# Instala um pacote usando o gerenciador detectado.
# Uso: pkg_install nome-do-pacote [nome-alternativo-para-outra-distro...]
pkg_install() {
    local pkg="$1"
    case "$LINUMIZER_PKG_MANAGER" in
        pacman) sudo pacman -S --noconfirm --needed "$pkg" ;;
        apt)    sudo apt-get install -y "$pkg" ;;
        dnf)    sudo dnf install -y "$pkg" ;;
        zypper) sudo zypper install -y "$pkg" ;;
        *)
            echo "Gerenciador de pacotes não suportado para instalar: $pkg" >&2
            return 1
            ;;
    esac
}

# Verifica se um pacote/comando já está disponível no sistema.
pkg_is_installed() {
    command -v "$1" &>/dev/null
}
