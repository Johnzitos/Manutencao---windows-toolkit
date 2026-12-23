#!/usr/bin/env bash
# ==============================================================================
# Helper de Testes: tests/helpers/mocks.sh
# Descrição:        Cria e limpa um diretório temporário de binários simulados
#                   (mocks) para execução de testes sem Windows ou rede real.
# Uso:              Carregado via `source` por tests/run_tests.sh.
# Dependências:     bash (>= 4), mktemp, chmod, rm.
# Variáveis de ambiente:
#   MOCK_BIN_DIR  Diretório temporário com mocks (definido por setup_mocks)
#   MOCK_LOG_FILE Arquivo que registra chamadas feitas aos mocks
# Códigos de saída: 0 = sucesso.
# ==============================================================================

ORIG_PATH="${PATH}"
MOCK_ROOT_DIR=""
MOCK_BIN_DIR=""
MOCK_LOG_FILE=""

setup_mocks() {
    teardown_mocks
    MOCK_ROOT_DIR="$(mktemp -d "${TMPDIR:-/tmp}/wt-test-mocks.XXXXXX")"
    MOCK_BIN_DIR="${MOCK_ROOT_DIR}/bin"
    MOCK_LOG_FILE="${MOCK_ROOT_DIR}/calls.log"
    mkdir -p "${MOCK_BIN_DIR}"
    : > "${MOCK_LOG_FILE}"

    export MOCK_BIN_DIR MOCK_LOG_FILE
    export PATH="${MOCK_BIN_DIR}:${ORIG_PATH}"
    hash -r

    # Mocks padrão de sucesso
    create_mock "cmd.exe" <<'MOCK'
echo "CMD $*" >> "${MOCK_LOG_FILE}"
case "$*" in
    *"%COMPUTERNAME%"*) echo "PC-TESTE" ;;
    *"%USERNAME%"*) echo "TecnicoTeste" ;;
    *) exit 0 ;;
esac
MOCK
    create_mock "powershell.exe" <<'MOCK'
echo "PS WT_PS_OUT=${WT_PS_OUT:-} WT_PS_DEST=${WT_PS_DEST:-} WT_PS_IFACE=${WT_PS_IFACE:-} WT_PS_DRIVE=${WT_PS_DRIVE:-} WT_PS_DESC=${WT_PS_DESC:-} WT_PS_IP_URL=${WT_PS_IP_URL:-} ARGS=$*" >> "${MOCK_LOG_FILE}"
case "$*" in
    *"GetFolderPath"*Desktop*) echo "C:\Users\TecnicoTeste\Desktop" ;;
    *) echo "PS_OK" ;;
esac
MOCK
    create_log_mock "chcp.com" "CHCP"
    create_log_mock "net.exe" "NET"
    create_mock "whoami.exe" <<'MOCK'
echo "WHOAMI $*" >> "${MOCK_LOG_FILE}"
echo "S-1-16-12288"
MOCK
    create_log_mock "powercfg.exe" "POWERCFG"
    create_log_mock "sfc.exe" "SFC"
    create_log_mock "DISM.exe" "DISM"
    create_log_mock "chkdsk.exe" "CHKDSK"
    create_log_mock "taskkill.exe" "TASKKILL"
    create_log_mock "ipconfig.exe" "IPCONFIG"
    create_log_mock "netsh.exe" "NETSH"
    create_mock "netstat.exe" <<'MOCK'
echo "NETSTAT $*" >> "${MOCK_LOG_FILE}"
printf "TCP 127.0.0.1:80 LISTENING 100\n"
MOCK
    create_log_mock "winget.exe" "WINGET"
    create_log_mock "shutdown.exe" "SHUTDOWN"
}

create_log_mock() {
    local nome="$1"
    local prefixo="$2"
    local alvo="${MOCK_BIN_DIR}/${nome}"
    {
        printf '#!/usr/bin/env bash\n'
        printf 'MOCK_PREFIX=%q\n' "${prefixo}"
        cat <<'MOCK'
echo "${MOCK_PREFIX} $*" >> "${MOCK_LOG_FILE}"
MOCK
    } > "${alvo}"
    chmod +x "${alvo}"
    hash -r
}

create_mock() {
    local nome="$1"
    local corpo=""
    if [[ "$#" -ge 2 ]]; then
        corpo="$2"
    else
        corpo="$(cat)"
    fi
    local alvo="${MOCK_BIN_DIR}/${nome}"
    {
        printf '#!/usr/bin/env bash\n'
        printf '%s\n' "${corpo}"
    } > "${alvo}"
    chmod +x "${alvo}"
    hash -r
}

remove_mock() {
    local nome="$1"
    rm -f "${MOCK_BIN_DIR}/${nome}"
    hash -r
}

teardown_mocks() {
    export PATH="${ORIG_PATH}"
    hash -r
    if [[ -n "${MOCK_ROOT_DIR:-}" && -d "${MOCK_ROOT_DIR}" ]]; then
        rm -rf "${MOCK_ROOT_DIR}"
    fi
    MOCK_ROOT_DIR=""
    MOCK_BIN_DIR=""
    MOCK_LOG_FILE=""
}
