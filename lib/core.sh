#!/usr/bin/env bash
# ==============================================================================
# Biblioteca: lib/core.sh
# Descrição:  Funções centrais de interface, logging, validações, detecção de
#             ambiente/privilégios e wrappers seguros para PowerShell e CMD.
# Uso:        Carregado via `source` por manutencao.sh e pelos testes.
# Dependências: bash (>= 4), cmd.exe, powershell.exe, uname, grep, tr, mktemp.
# Variáveis de ambiente:
#   WT_SYSTEM_DRIVE            Unidade do sistema Windows (padrão: C:)
#   WT_WINDOWS_DIR             Diretório do Windows (padrão: <WT_SYSTEM_DRIVE>\Windows)
#   WT_REPORT_DIR              Diretório de relatórios (padrão: Área de Trabalho)
#   WT_IP_CHECK_URL            Endpoint para consulta de IP público
#   WT_PING_HOST               Host para teste de ping externo
#   WT_DNS_TEST_DOMAIN         Domínio para teste de resolução DNS
#   WT_DNS_CLOUDFLARE_PRIMARY  DNS primário Cloudflare (padrão: 1.1.1.1)
#   WT_DNS_CLOUDFLARE_SECONDARY DNS secundário Cloudflare (padrão: 1.0.0.1)
#   WT_DNS_GOOGLE_PRIMARY      DNS primário Google (padrão: 8.8.8.8)
#   WT_DNS_GOOGLE_SECONDARY    DNS secundário Google (padrão: 8.8.4.4)
#   WT_SLEEP_SECONDS           Pausa após opção inválida em segundos (padrão: 1)
#   NO_COLOR                   Quando definida (qualquer valor), desativa cores ANSI
# Códigos de saída (funções auxiliares):
#   0 = sucesso | 1 = erro genérico / permissão negada | 2 = dependência/config inválida
# ==============================================================================

# Proteção contra carregamento duplicado
if [[ -n "${_WT_CORE_LOADED:-}" ]]; then
    return 0
fi
readonly _WT_CORE_LOADED=1

export MSYS_NO_PATHCONV=1
export MSYS2_ARG_CONV_EXCL="*"

# Configurações parametrizáveis com valores padrão seguros
WT_VERSION="0.1.0-beta.1"
WT_SYSTEM_DRIVE="${WT_SYSTEM_DRIVE:-C:}"
WT_WINDOWS_DIR="${WT_WINDOWS_DIR:-${WT_SYSTEM_DRIVE}\\Windows}"
WT_REPORT_DIR="${WT_REPORT_DIR:-}"
WT_IP_CHECK_URL="${WT_IP_CHECK_URL:-https://api.ipify.org}"
WT_PING_HOST="${WT_PING_HOST:-1.1.1.1}"
WT_DNS_TEST_DOMAIN="${WT_DNS_TEST_DOMAIN:-google.com}"
WT_DNS_CLOUDFLARE_PRIMARY="${WT_DNS_CLOUDFLARE_PRIMARY:-1.1.1.1}"
WT_DNS_CLOUDFLARE_SECONDARY="${WT_DNS_CLOUDFLARE_SECONDARY:-1.0.0.1}"
WT_DNS_GOOGLE_PRIMARY="${WT_DNS_GOOGLE_PRIMARY:-8.8.8.8}"
WT_DNS_GOOGLE_SECONDARY="${WT_DNS_GOOGLE_SECONDARY:-8.8.4.4}"
WT_SLEEP_SECONDS="${WT_SLEEP_SECONDS:-1}"

# Estado em tempo de execução
ENV_NAME="${ENV_NAME:-Desconhecido}"
IS_ADMIN="${IS_ADMIN:-0}"
WIN_HOST="${WIN_HOST:-WINDOWS}"
WIN_USER="${WIN_USER:-Tecnico}"
WT_TMP_DIR="${WT_TMP_DIR:-}"

# ------------------------------------------------------------------------------
# CORES E FORMATAÇÃO
# ------------------------------------------------------------------------------
init_colors() {
    if [[ -t 1 && -z "${NO_COLOR+x}" ]]; then
        C_RESET=$'\033[0m'
        C_BOLD=$'\033[1m'
        C_DIM=$'\033[2m'
        C_RED=$'\033[1;31m'
        C_GREEN=$'\033[1;32m'
        C_YELLOW=$'\033[1;33m'
        C_CYAN=$'\033[1;36m'
        C_WHITE=$'\033[1;37m'
    else
        C_RESET=""
        C_BOLD=""
        C_DIM=""
        C_RED=""
        C_GREEN=""
        C_YELLOW=""
        C_CYAN=""
        C_WHITE=""
    fi
}

# Inicializa cores no carregamento
init_colors

# ------------------------------------------------------------------------------
# MENSAGENS PADRONIZADAS (erros e avisos enviados para stderr)
# ------------------------------------------------------------------------------
info()  { printf "%s[INFO]%s  %s\n" "${C_CYAN}" "${C_RESET}" "$*"; }
ok()    { printf "%s[OK]%s    %s\n" "${C_GREEN}" "${C_RESET}" "$*"; }
aviso() { printf "%s[AVISO]%s %s\n" "${C_YELLOW}" "${C_RESET}" "$*" >&2; }
erro()  { printf "%s[ERRO]%s  %s\n" "${C_RED}" "${C_RESET}" "$*" >&2; }

# ------------------------------------------------------------------------------
# GESTÃO DE TEMPORÁRIOS E LIMPEZA
# ------------------------------------------------------------------------------
init_tmp_dir() {
    if [[ -z "${WT_TMP_DIR}" || ! -d "${WT_TMP_DIR}" ]]; then
        WT_TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/windows-toolkit.XXXXXX")"
    fi
}

cleanup_runtime() {
    if [[ -n "${WT_TMP_DIR:-}" && -d "${WT_TMP_DIR}" ]]; then
        rm -rf "${WT_TMP_DIR}"
    fi
}

# ------------------------------------------------------------------------------
# VALIDAÇÕES DE CONFIGURAÇÃO, AMBIENTE E DEPENDÊNCIAS
# ------------------------------------------------------------------------------
validar_configuracao() {
    : "${WT_SYSTEM_DRIVE:?Defina WT_SYSTEM_DRIVE com uma unidade válida, ex.: C:}"
    if [[ ! "${WT_SYSTEM_DRIVE}" =~ ^[A-Za-z]:$ ]]; then
        erro "WT_SYSTEM_DRIVE inválido: '${WT_SYSTEM_DRIVE}'. Use o formato letra + dois-pontos (ex.: C:)."
        return 2
    fi
    return 0
}

detectar_ambiente() {
    local uname_s
    uname_s="$(uname -s 2>/dev/null || printf 'UNKNOWN')"
    if [[ -r /proc/version ]] && grep -qiE "microsoft|wsl" /proc/version 2>/dev/null; then
        ENV_NAME="WSL"
    elif [[ "${uname_s}" == MINGW* || "${uname_s}" == MSYS* ]]; then
        ENV_NAME="Git Bash / MSYS2"
    elif [[ "${uname_s}" == CYGWIN* ]]; then
        ENV_NAME="Cygwin"
    else
        ENV_NAME="${uname_s}"
    fi
}

verificar_dependencias_basicas() {
    local faltando=()
    local cmd
    for cmd in cmd.exe powershell.exe; do
        if ! command -v "${cmd}" >/dev/null 2>&1; then
            faltando+=("${cmd}")
        fi
    done

    if [[ "${#faltando[@]}" -gt 0 ]]; then
        erro "Dependências obrigatórias ausentes no PATH: ${faltando[*]}."
        erro "Execute este script em um terminal Windows (Git Bash, MSYS2, Cygwin ou WSL com interop ativo)."
        return 2
    fi
    return 0
}

verificar_comando() {
    local cmd="$1"
    if ! command -v "${cmd}" >/dev/null 2>&1; then
        erro "Comando obrigatório não encontrado no PATH: ${cmd}"
        return 2
    fi
    return 0
}

verificar_admin() {
    IS_ADMIN=0
    if command -v net.exe >/dev/null 2>&1 && net.exe session >/dev/null 2>&1; then
        IS_ADMIN=1
        return 0
    fi
    if command -v whoami.exe >/dev/null 2>&1; then
        local grupos
        grupos="$(whoami.exe /groups 2>/dev/null || true)"
        if grep -qE "S-1-16-12288|S-1-16-16384" <<<"${grupos}"; then
            IS_ADMIN=1
        fi
    fi
    return 0
}

exigir_admin() {
    if [[ "${IS_ADMIN}" -ne 1 ]]; then
        aviso "Esta operação requer privilégios de Administrador."
        printf "Feche o terminal e abra-o como %sAdministrador%s para executar esta função.\n" \
            "${C_BOLD}" "${C_RESET}" >&2
        return 1
    fi
    return 0
}

configurar_utf8_console() {
    if command -v chcp.com >/dev/null 2>&1; then
        chcp.com 65001 >/dev/null 2>&1 || true
    fi
}

carregar_identidade_windows() {
    local host_val user_val
    host_val="$(run_cmd 'echo %COMPUTERNAME%' 2>/dev/null | tr -d '\r\n' || true)"
    user_val="$(run_cmd 'echo %USERNAME%' 2>/dev/null | tr -d '\r\n' || true)"

    if [[ -z "${host_val}" || "${host_val}" == "%COMPUTERNAME%" ]]; then
        host_val="$(hostname 2>/dev/null || printf 'WINDOWS')"
    fi
    if [[ -z "${user_val}" || "${user_val}" == "%USERNAME%" ]]; then
        user_val="${USER:-Tecnico}"
    fi

    WIN_HOST="${host_val}"
    WIN_USER="${user_val}"
}

# ------------------------------------------------------------------------------
# WRAPPERS WINDOWS E UTILITÁRIOS DE INTERFACE
# ------------------------------------------------------------------------------
run_ps() {
    local script=""
    if [[ "$#" -gt 0 ]]; then
        script="$1"
    else
        script="$(cat)"
    fi
    powershell.exe -NoProfile -ExecutionPolicy Bypass -Command \
        "[Console]::OutputEncoding = [System.Text.Encoding]::UTF8; ${script}"
}

run_cmd() {
    cmd.exe /c "$1"
}

obter_pasta_relatorios() {
    if [[ -n "${WT_REPORT_DIR}" ]]; then
        printf "%s" "${WT_REPORT_DIR}"
        return 0
    fi
    local desktop
    desktop="$(run_ps "[Environment]::GetFolderPath('Desktop')" | tr -d '\r\n')"
    printf "%s" "${desktop}"
}

limpar_tela() {
    if [[ ! -t 1 ]]; then
        return 0
    fi
    if command -v clear >/dev/null 2>&1; then
        clear
    else
        printf '\033[2J\033[H'
    fi
}

linha() {
    printf "%s======================================================================%s\n" "${C_CYAN}" "${C_RESET}"
}

sublinha() {
    printf "%s----------------------------------------------------------------------%s\n" "${C_DIM}" "${C_RESET}"
}

pausar() {
    if [[ ! -t 0 ]]; then
        return 0
    fi
    printf "\n%sPressione [ENTER] para continuar...%s" "${C_DIM}" "${C_RESET}"
    local _discard
    read -r _discard || true
}

pausa_erro_opcao() {
    if [[ "${WT_SLEEP_SECONDS}" != "0" ]]; then
        sleep "${WT_SLEEP_SECONDS}"
    fi
}

confirmar() {
    local msg="$1"
    local ans=""
    printf "%s%s [s/N]: %s" "${C_YELLOW}" "${msg}" "${C_RESET}"
    if ! read -r ans; then
        return 1
    fi
    [[ "${ans}" =~ ^[sSyY]$ ]]
}

desenhar_cabecalho() {
    local titulo="${1:-MENU PRINCIPAL}"
    local admin_badge
    if [[ "${IS_ADMIN}" -eq 1 ]]; then
        admin_badge="${C_GREEN}ADMINISTRADOR${C_RESET}"
    else
        admin_badge="${C_YELLOW}USUÁRIO PADRÃO${C_RESET}"
    fi

    limpar_tela
    linha
    printf "%s  WINDOWS TOOLKIT v%s — MANUTENÇÃO WINDOWS%s\n" "${C_WHITE}" "${WT_VERSION}" "${C_RESET}"
    printf "  %s%s%s\n" "${C_CYAN}" "${titulo}" "${C_RESET}"
    linha
    printf "  Host: %s%s%s | Usuário: %s%s%s | Terminal: %s%s%s | Nível: %s\n" \
        "${C_BOLD}" "${WIN_HOST}" "${C_RESET}" \
        "${C_BOLD}" "${WIN_USER}" "${C_RESET}" \
        "${C_BOLD}" "${ENV_NAME}" "${C_RESET}" \
        "${admin_badge}"
    sublinha
}
