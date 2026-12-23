#!/usr/bin/env bash
# ==============================================================================
# Biblioteca: lib/programas.sh
# Descrição:  Módulo 5 — Gerenciamento de programas e atualizações via Winget
#             e atalho para o Windows Update.
# Uso:        Carregado via `source` por manutencao.sh.
# Dependências: lib/core.sh, winget.exe, cmd.exe.
# Variáveis de ambiente: Nenhuma específica.
# Códigos de saída: 0 = sucesso | 1 = cancelado | 2 = winget ausente.
# ==============================================================================

verificar_winget() {
    if ! command -v winget.exe >/dev/null 2>&1; then
        erro "winget.exe não encontrado neste Windows. Instale o 'Instalador de Aplicativo' pela Microsoft Store."
        return 2
    fi
    return 0
}

winget_listar_atualizacoes() {
    verificar_winget || return 2
    winget.exe upgrade
}

winget_atualizar_todos() {
    verificar_winget || return 2
    if ! confirmar "Atualizar todos os aplicativos instalados via Winget?"; then
        return 1
    fi
    winget.exe upgrade --all --accept-package-agreements --accept-source-agreements
}

winget_pacote_essencial() {
    verificar_winget || return 2
    local escolha=""
    printf "Programas disponíveis para instalação rápida:\n"
    printf "  1) Google Chrome\n"
    printf "  2) Mozilla Firefox\n"
    printf "  3) 7-Zip\n"
    printf "  4) VLC Media Player\n"
    printf "  5) Adobe Acrobat Reader\n"
    printf "  6) AnyDesk\n"
    printf "  7) LibreOffice\n"
    printf "  8) Kit Básico (Chrome + 7-Zip + VLC + Adobe Reader)\n"
    printf "Escolha: "
    read -r escolha || return 0

    local ids=()
    case "${escolha}" in
        1) ids=("Google.Chrome") ;;
        2) ids=("Mozilla.Firefox") ;;
        3) ids=("7zip.7zip") ;;
        4) ids=("VideoLAN.VLC") ;;
        5) ids=("Adobe.Acrobat.Reader.64-bit") ;;
        6) ids=("AnyDeskSoftwareGmbH.AnyDesk") ;;
        7) ids=("TheDocumentFoundation.LibreOffice") ;;
        8) ids=("Google.Chrome" "7zip.7zip" "VideoLAN.VLC" "Adobe.Acrobat.Reader.64-bit") ;;
        *)
            aviso "Opção cancelada."
            return 1
            ;;
    esac

    local id
    for id in "${ids[@]}"; do
        info "Instalando ${id}..."
        winget.exe install --id "${id}" -e --accept-package-agreements --accept-source-agreements
    done
    ok "Processo de instalação finalizado."
}

winget_buscar_e_instalar() {
    verificar_winget || return 2
    local query="" inst_id=""
    printf "Nome do programa para buscar: "
    read -r query || return 0
    if [[ -z "${query}" ]]; then
        aviso "Termo de busca vazio."
        return 1
    fi

    winget.exe search "${query}"
    printf "\nInforme o ID exato para instalar (ou ENTER para cancelar): "
    read -r inst_id || return 0
    if [[ -n "${inst_id}" ]]; then
        winget.exe install --id "${inst_id}" -e --accept-package-agreements --accept-source-agreements
    fi
}

winget_desinstalar() {
    verificar_winget || return 2
    local alvo=""
    printf "Nome ou ID exato do programa para desinstalar: "
    read -r alvo || return 0
    if [[ -z "${alvo}" ]]; then
        aviso "Nenhum programa informado."
        return 1
    fi
    if confirmar "Desinstalar '${alvo}'?"; then
        winget.exe uninstall "${alvo}"
    else
        return 1
    fi
}

abrir_windows_update() {
    run_cmd "start ms-settings:windowsupdate"
    ok "Configurações do Windows Update abertas."
}

menu_programas() {
    local opt=""
    while true; do
        desenhar_cabecalho "5. PROGRAMAS E ATUALIZAÇÕES (WINGET)"
        printf "  %s1)%s Listar Atualizações Disponíveis (winget upgrade)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s2)%s Atualizar Todos os Programas (winget upgrade --all)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s3)%s Instalar Programas Essenciais (Kit Técnico)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s4)%s Buscar e Instalar Programa por Nome\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s5)%s Desinstalar Programa por Nome/ID\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s6)%s Abrir Configurações do Windows Update\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s0)%s Voltar\n" "${C_YELLOW}" "${C_RESET}"
        sublinha
        printf "Escolha: "
        read -r opt || return 0
        case "${opt}" in
            1) winget_listar_atualizacoes || true; pausar ;;
            2) winget_atualizar_todos || true; pausar ;;
            3) winget_pacote_essencial || true; pausar ;;
            4) winget_buscar_e_instalar || true; pausar ;;
            5) winget_desinstalar || true; pausar ;;
            6) abrir_windows_update || true; pausar ;;
            0) return 0 ;;
            *) aviso "Opção inválida."; pausa_erro_opcao ;;
        esac
    done
}
