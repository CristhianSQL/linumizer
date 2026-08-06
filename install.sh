#!/usr/bin/env bash
# install.sh
# Instalador do Linumizer. Uso recomendado:
#   curl -fsSL https://linumizer.exemplo/install.sh | bash
#
# ATENÇÃO: ajuste LINUMIZER_REPO abaixo para a URL real do seu repositório
# antes de publicar/distribuir este instalador.

set -euo pipefail

LINUMIZER_REPO="https://github.com/SEU_USUARIO/linumizer.git"
LINUMIZER_INSTALL_DIR="$HOME/.local/share/linumizer"
LINUMIZER_BIN_DIR="$HOME/.local/bin"
LINUMIZER_HOME="$HOME/.linumizer"

echo "==> Instalando Linumizer..."

if [[ "$EUID" -eq 0 ]]; then
    echo "Não rode o instalador como root/sudo. Ele vai pedir sudo apenas quando precisar."
    exit 1
fi

# --- 1. Detecta gerenciador de pacotes para poder instalar dependências ---
if [[ -f /etc/os-release ]]; then
    # shellcheck disable=SC1091
    source /etc/os-release
    case "${ID:-} ${ID_LIKE:-}" in
        *arch*|*manjaro*|*endeavouros*) PKG_MGR="pacman" ;;
        *debian*|*ubuntu*|*mint*|*pop*)  PKG_MGR="apt" ;;
        *fedora*|*rhel*|*centos*|*nobara*) PKG_MGR="dnf" ;;
        *suse*|*opensuse*) PKG_MGR="zypper" ;;
        *) PKG_MGR="nenhum" ;;
    esac
else
    PKG_MGR="nenhum"
fi

echo "==> Distro detectada, gerenciador de pacotes: $PKG_MGR"

# --- 2. Verifica dependências básicas ---
check_or_install() {
    local cmd="$1" pkg_pacman="$2" pkg_apt="$3" pkg_dnf="$4" pkg_zypper="$5"

    if command -v "$cmd" &>/dev/null; then
        echo "==> $cmd já está instalado."
        return 0
    fi

    echo "==> $cmd não encontrado, tentando instalar..."
    case "$PKG_MGR" in
        pacman) sudo pacman -S --noconfirm --needed "$pkg_pacman" ;;
        apt)    sudo apt-get update -qq && sudo apt-get install -y "$pkg_apt" ;;
        dnf)    sudo dnf install -y "$pkg_dnf" ;;
        zypper) sudo zypper install -y "$pkg_zypper" ;;
        *)
            echo "AVISO: não foi possível instalar $cmd automaticamente. Instale manualmente."
            return 1
            ;;
    esac
}

check_or_install "curl" "curl" "curl" "curl" "curl" || true
check_or_install "git" "git" "git" "git" "git" || true

# gum é opcional (fallback é whiptail), então não falha se não conseguir
if ! command -v gum &>/dev/null; then
    echo "==> Tentando instalar 'gum' (interface moderna)..."
    case "$PKG_MGR" in
        pacman) sudo pacman -S --noconfirm --needed gum 2>/dev/null || true ;;
        apt)
            # gum não está nos repositórios padrão do apt; instala via repositório da Charm
            (
                sudo mkdir -p /etc/apt/keyrings
                curl -fsSL https://repo.charm.sh/apt/gpg.key | sudo gpg --dearmor -o /etc/apt/keyrings/charm.gpg 2>/dev/null
                echo "deb [signed-by=/etc/apt/keyrings/charm.gpg] https://repo.charm.sh/apt/ * *" | sudo tee /etc/apt/sources.list.d/charm.list >/dev/null
                sudo apt-get update -qq
                sudo apt-get install -y gum
            ) 2>/dev/null || echo "==> Não foi possível instalar 'gum' automaticamente, usando 'whiptail' como fallback."
            ;;
        dnf)
            sudo dnf install -y gum 2>/dev/null || echo "==> 'gum' indisponível via dnf, usando 'whiptail' como fallback."
            ;;
        *)
            echo "==> 'gum' não pôde ser instalado automaticamente, usando 'whiptail' como fallback."
            ;;
    esac
fi

if ! command -v gum &>/dev/null && ! command -v whiptail &>/dev/null; then
    echo "==> Instalando 'whiptail' (fallback obrigatório de interface)..."
    case "$PKG_MGR" in
        pacman) sudo pacman -S --noconfirm --needed libnewt ;;
        apt)    sudo apt-get install -y whiptail ;;
        dnf)    sudo dnf install -y newt ;;
        zypper) sudo zypper install -y newt ;;
        *)
            echo "ERRO: não há gum nem whiptail disponíveis, e não foi possível instalar automaticamente."
            echo "Instale um dos dois manualmente e rode este instalador novamente."
            exit 1
            ;;
    esac
fi

# --- 3. Baixa/atualiza o Linumizer ---
mkdir -p "$(dirname "$LINUMIZER_INSTALL_DIR")"

if [[ -d "$LINUMIZER_INSTALL_DIR/.git" ]]; then
    echo "==> Atualizando instalação existente..."
    git -C "$LINUMIZER_INSTALL_DIR" pull --quiet
else
    echo "==> Clonando repositório..."
    git clone --quiet "$LINUMIZER_REPO" "$LINUMIZER_INSTALL_DIR"
fi

chmod +x "$LINUMIZER_INSTALL_DIR/linumizer.sh"
chmod +x "$LINUMIZER_INSTALL_DIR"/lib/*.sh 2>/dev/null || true
chmod +x "$LINUMIZER_INSTALL_DIR"/modules/*.sh 2>/dev/null || true

# --- 4. Cria diretório de dados do usuário ---
mkdir -p "$LINUMIZER_HOME/logs" "$LINUMIZER_HOME/backups" "$LINUMIZER_HOME/config"

# --- 5. Cria comando global `linumizer` ---
mkdir -p "$LINUMIZER_BIN_DIR"
cat > "$LINUMIZER_BIN_DIR/linumizer" <<EOF
#!/usr/bin/env bash
exec "$LINUMIZER_INSTALL_DIR/linumizer.sh" "\$@"
EOF
chmod +x "$LINUMIZER_BIN_DIR/linumizer"

if [[ ":$PATH:" != *":$LINUMIZER_BIN_DIR:"* ]]; then
    echo ""
    echo "==> AVISO: $LINUMIZER_BIN_DIR não está no seu PATH."
    echo "    Adicione a linha abaixo ao seu ~/.bashrc ou ~/.zshrc:"
    echo "    export PATH=\"\$PATH:$LINUMIZER_BIN_DIR\""
    echo ""
fi

echo "==> Instalação concluída!"
echo "==> Rode 'linumizer' para abrir o painel (ou reabra o terminal se o PATH não estiver atualizado)."
echo ""

read -rp "Deseja abrir o Linumizer agora? [S/n] " resposta
resposta="${resposta:-S}"
if [[ "$resposta" =~ ^[Ss]$ ]]; then
    exec "$LINUMIZER_INSTALL_DIR/linumizer.sh"
fi
