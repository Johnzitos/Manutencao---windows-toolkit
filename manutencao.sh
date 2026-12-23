#!/usr/bin/env bash
# ==============================================================================
# Script:      manutencao.sh
# Projeto:     Windows Toolkit
# Descrição:   Canivete suíço em formato de menu interativo para manutenção de
#              máquinas Windows 10/11 a partir de terminais Bash (Git Bash,
#              MSYS2, Cygwin, WSL ou Windows Terminal).
# Uso:         ./manutencao.sh [--help | --version | --check]
# Dependências:
#   Obrigatórias: bash (>= 4), cmd.exe, powershell.exe
#   Sob demanda:  sfc.exe, DISM.exe, chkdsk.exe, ipconfig.exe, netsh.exe,
#                 netstat.exe, ping.exe, powercfg.exe, winget.exe, taskkill.exe,
#                 robocopy.exe, shutdown.exe, net.exe, whoami.exe
# Variáveis de ambiente:
#   WT_SYSTEM_DRIVE            Unidade do sistema (padrão: C:)
#   WT_WINDOWS_DIR             Diretório do Windows (padrão: <WT_SYSTEM_DRIVE>\Windows)
#   WT_REPORT_DIR              Diretório de relatórios (padrão: Área de Trabalho)
#   WT_IP_CHECK_URL            Endpoint de IP público (padrão: https://api.ipify.org)
#   WT_PING_HOST               Host para teste de ping (padrão: 1.1.1.1)
#   WT_DNS_TEST_DOMAIN         Domínio para teste de DNS (padrão: google.com)
#   WT_SLEEP_SECONDS           Pausa em opções inválidas (padrão: 1)
#   NO_COLOR                   Desativa cores ANSI quando definida
# Códigos de saída:
#   0 = encerramento normal
#   1 = erro de execução ou opção de CLI inválida
#   2 = dependência obrigatória ausente ou configuração inválida
#   130 = interrompido pelo usuário (SIGINT)
# ==============================================================================

set -Eeuo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=lib/core.sh
source "${SCRIPT_DIR}/lib/core.sh"
# shellcheck source=lib/diagnostico.sh
source "${SCRIPT_DIR}/lib/diagnostico.sh"
# shellcheck source=lib/limpeza.sh
source "${SCRIPT_DIR}/lib/limpeza.sh"
# shellcheck source=lib/reparo.sh
source "${SCRIPT_DIR}/lib/reparo.sh"
# shellcheck source=lib/rede.sh
source "${SCRIPT_DIR}/lib/rede.sh"
# shellcheck source=lib/programas.sh
source "${SCRIPT_DIR}/lib/programas.sh"
# shellcheck source=lib/seguranca.sh
source "${SCRIPT_DIR}/lib/seguranca.sh"
# shellcheck source=lib/backup_ferramentas.sh
source "${SCRIPT_DIR}/lib/backup_ferramentas.sh"

mostrar_ajuda() {
    cat <<EOF
Windows Toolkit v${WT_VERSION} — Ferramenta de manutenção para máquinas Windows

Uso:
  ./manutencao.sh [opção]

Opções:
  -h, --help      Exibe esta ajuda e encerra
  -v, --version   Exibe a versão atual e encerra
      --check     Valida ambiente, dependências e nível de privilégio sem abrir o menu

Variáveis de ambiente principais:
  WT_SYSTEM_DRIVE     Unidade alvo do Windows (padrão: C:)
  WT_REPORT_DIR       Pasta para relatórios e backups de driver (padrão: Área de Trabalho)
  WT_IP_CHECK_URL     Serviço de consulta de IP público (padrão: https://api.ipify.org)
  WT_PING_HOST        Alvo do teste de ping (padrão: 1.1.1.1)
  WT_DNS_TEST_DOMAIN  Domínio para teste DNS (padrão: google.com)
  NO_COLOR            Quando definida, desativa cores ANSI

Códigos de saída:
  0    Sucesso
  1    Erro de uso ou execução
  2    Dependência obrigatória ausente ou configuração inválida
  130  Interrompido pelo técnico (Ctrl+C)
EOF
}

executar_check_ambiente() {
    validar_configuracao || return 2
    detectar_ambiente
    verificar_dependencias_basicas || return 2
    verificar_admin
    carregar_identidade_windows

    local nivel="Usuário padrão"
    if [[ "${IS_ADMIN}" -eq 1 ]]; then
        nivel="Administrador"
    fi

    ok "Ambiente validado com sucesso."
    printf "  Versão:    %s\n" "${WT_VERSION}"
    printf "  Terminal:  %s\n" "${ENV_NAME}"
    printf "  Host:      %s\n" "${WIN_HOST}"
    printf "  Usuário:   %s\n" "${WIN_USER}"
    printf "  Privilégio:%s\n" " ${nivel}"
    printf "  Unidade:   %s\n" "${WT_SYSTEM_DRIVE}"
    return 0
}

loop_menu_principal() {
    local opcao=""
    while true; do
        desenhar_cabecalho "MENU PRINCIPAL"
        printf "  %s1)%s Diagnóstico e Informações do Sistema\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s2)%s Limpeza e Otimização\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s3)%s Reparo do Sistema Windows (SFC / DISM / CHKDSK / Spooler)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s4)%s Rede e Conectividade (IP / Reset / Senhas Wi-Fi / DNS)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s5)%s Programas e Atualizações (Winget / Kit Técnico)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s6)%s Segurança, Processos e Usuários (Defender / Top RAM)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s7)%s Backup, Drivers, Atalhos e Energia\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s0)%s Sair\n" "${C_RED}" "${C_RESET}"
        sublinha
        printf "Escolha uma opção [0-7]: "
        read -r opcao || break

        case "${opcao}" in
            1) menu_diagnostico ;;
            2) menu_limpeza ;;
            3) menu_reparo ;;
            4) menu_rede ;;
            5) menu_programas ;;
            6) menu_seguranca ;;
            7) menu_backup_ferramentas ;;
            0)
                printf "\n%sEncerrando Windows Toolkit.%s\n" "${C_GREEN}" "${C_RESET}"
                return 0
                ;;
            *)
                aviso "Opção inválida."
                pausa_erro_opcao
                ;;
        esac
    done
    return 0
}

tratar_sigint() {
    printf "\n%sOperação interrompida pelo técnico.%s\n" "${C_YELLOW}" "${C_RESET}" >&2
    exit 130
}

main() {
    case "${1:-}" in
        -h|--help)
            mostrar_ajuda
            return 0
            ;;
        -v|--version)
            printf "windows-toolkit %s\n" "${WT_VERSION}"
            return 0
            ;;
        --check)
            executar_check_ambiente
            return $?
            ;;
        "")
            ;;
        *)
            erro "Opção desconhecida: '$1'. Use --help para ver as opções válidas."
            return 1
            ;;
    esac

    trap cleanup_runtime EXIT
    trap tratar_sigint INT

    validar_configuracao || return 2
    configurar_utf8_console
    detectar_ambiente
    verificar_dependencias_basicas || return 2
    verificar_admin
    carregar_identidade_windows
    init_tmp_dir

    loop_menu_principal
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi
