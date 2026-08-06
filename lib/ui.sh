#!/usr/bin/env bash
# lib/ui.sh
# Wrapper de interface: usa `gum` se disponível, senão cai para `whiptail`.
# Define LINUMIZER_UI_BACKEND = "gum" | "whiptail"

# Paleta de cores (usada apenas no backend gum)
LZ_COLOR_PRIMARY="99"   # roxo
LZ_COLOR_ACCENT="45"    # ciano
LZ_COLOR_OK="42"        # verde
LZ_COLOR_WARN="214"     # laranja
LZ_COLOR_ERR="196"      # vermelho

ui_detect_backend() {
    if command -v gum &>/dev/null; then
        LINUMIZER_UI_BACKEND="gum"
    elif command -v whiptail &>/dev/null; then
        LINUMIZER_UI_BACKEND="whiptail"
    else
        LINUMIZER_UI_BACKEND="nenhum"
    fi
    export LINUMIZER_UI_BACKEND
}

# ui_msg "titulo" "mensagem"
ui_msg() {
    local title="$1" msg="$2"
    if [[ "$LINUMIZER_UI_BACKEND" == "gum" ]]; then
        gum style --border rounded --border-foreground "$LZ_COLOR_ACCENT" \
            --padding "1 2" --bold "$title"$'\n\n'"$msg"
    else
        whiptail --title "$title" --msgbox "$msg" 15 70
    fi
}

# ui_confirm "pergunta" -> retorna 0 (sim) ou 1 (não)
ui_confirm() {
    local question="$1"
    if [[ "$LINUMIZER_UI_BACKEND" == "gum" ]]; then
        gum confirm "$question"
        return $?
    else
        whiptail --title "Confirmação" --yesno "$question" 10 70
        return $?
    fi
}

# ui_menu "titulo" "opcao1" "opcao2" ... -> imprime a opção escolhida no stdout
ui_menu() {
    local title="$1"
    shift
    local opts=("$@")

    if [[ "$LINUMIZER_UI_BACKEND" == "gum" ]]; then
        printf '%s\n' "${opts[@]}" | gum choose --header "$title" --height 20
    else
        local wt_args=()
        local i=1
        for o in "${opts[@]}"; do
            wt_args+=("$i" "$o")
            i=$((i + 1))
        done
        local choice
        choice=$(whiptail --title "$title" --menu "Escolha uma opção:" 25 78 16 \
            "${wt_args[@]}" 3>&1 1>&2 2>&3) || { echo ""; return 1; }
        echo "${opts[$((choice - 1))]}"
    fi
}

# ui_spinner "mensagem" -- comando args...
# Uso: ui_spinner "Instalando..." -- sudo apt-get install -y gum
ui_spinner() {
    local msg="$1"
    shift
    [[ "$1" == "--" ]] && shift

    if [[ "$LINUMIZER_UI_BACKEND" == "gum" ]]; then
        gum spin --spinner dot --title "$msg" -- "$@"
    else
        echo ">> $msg"
        "$@"
    fi
}

# ui_status "ok|warn|err" "texto"
ui_status() {
    local kind="$1" text="$2"
    local icon color
    case "$kind" in
        ok)   icon="[ATIVO]" ;;
        warn) icon="[ATENÇÃO]" ;;
        err)  icon="[INATIVO]" ;;
        *)    icon="[?]" ;;
    esac

    if [[ "$LINUMIZER_UI_BACKEND" == "gum" ]]; then
        case "$kind" in
            ok)   color="$LZ_COLOR_OK" ;;
            warn) color="$LZ_COLOR_WARN" ;;
            err)  color="$LZ_COLOR_ERR" ;;
            *)    color="$LZ_COLOR_PRIMARY" ;;
        esac
        gum style --foreground "$color" "$icon $text"
    else
        echo "$icon $text"
    fi
}

ui_banner() {
    local text="$1"
    if [[ "$LINUMIZER_UI_BACKEND" == "gum" ]]; then
        gum style --border double --border-foreground "$LZ_COLOR_PRIMARY" \
            --padding "1 4" --align center --bold "$text"
    else
        echo "=============================="
        echo "$text"
        echo "=============================="
    fi
}
