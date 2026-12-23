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

    # Mocks padrão de sucesso
    create_mock "cmd.exe" '
echo "CMD $*" >> "${MOCK_LOG_FILE}"
case "$*" in
    *"%COMPUTERNAME%"*) echo "PC-TESTE" ;;
    *"%USERNAME%"*) echo "TecnicoTeste" ;;
    *) exit 0 ;;
esac
'
    create_mock "powershell.exe" '
echo "PS WT_PS_OUT=${WT_PS_OUT:-} WT_PS_DEST=${WT_PS_DEST:-} WT_PS_IFACE=${WT_PS_IFACE:-} WT_PS_DRIVE=${WT_PS_DRIVE:-} WT_PS_DESC=${WT_PS_DESC:-} WT_PS_IP_URL=${WT_PS_IP_URL:-} ARGS=$*" >> "${MOCK_LOG_FILE}"
case "$*" in
    *"GetFolderPath"*Desktop*) echo "C:\Users\TecnicoTeste\Desktop" ;;
    *) echo "PS_OK" ;;
esac
'
    create_mock "chcp.com" 'echo "CHCP $*" >> "${MOCK_LOG_FILE}"'
    create_mock "net.exe" 'echo "NET $*" >> "${MOCK_LOG_FILE}"'
    create_mock "whoami.exe" 'echo "WHOAMI $*" >> "${MOCK_LOG_FILE}"; echo "S-1-16-12288"'
    create_mock "powercfg.exe" 'echo "POWERCFG $*" >> "${MOCK_LOG_FILE}"'
    create_mock "sfc.exe" 'echo "SFC $*" >> "${MOCK_LOG_FILE}"'
    create_mock "DISM.exe" 'echo "DISM $*" >> "${MOCK_LOG_FILE}"'
    create_mock "chkdsk.exe" 'echo "CHKDSK $*" >> "${MOCK_LOG_FILE}"'
    create_mock "taskkill.exe" 'echo "TASKKILL $*" >> "${MOCK_LOG_FILE}"'
    create_mock "ipconfig.exe" 'echo "IPCONFIG $*" >> "${MOCK_LOG_FILE}"'
    create_mock "netsh.exe" 'echo "NETSH $*" >> "${MOCK_LOG_FILE}"'
    create_mock "netstat.exe" 'echo "NETSTAT $*" >> "${MOCK_LOG_FILE}"; printf "TCP 127.0.0.1:80 LISTENING 100\n"'
    create_mock "winget.exe" 'echo "WINGET $*" >> "${MOCK_LOG_FILE}"'
    create_mock "shutdown.exe" 'echo "SHUTDOWN $*" >> "${MOCK_LOG_FILE}"'
}

create_mock() {
    local nome="$1"
    local corpo="$2"
    local alvo="${MOCK_BIN_DIR}/${nome}"
    {
        printf '#!/usr/bin/env bash\n'
        printf '%s\n' "${corpo}"
    } > "${alvo}"
    chmod +x "${alvo}"
}

remove_mock() {
    local nome="$1"
    rm -f "${MOCK_BIN_DIR}/${nome}"
}

teardown_mocks() {
    export PATH="${ORIG_PATH}"
    if [[ -n "${MOCK_ROOT_DIR:-}" && -d "${MOCK_ROOT_DIR}" ]]; then
        rm -rf "${MOCK_ROOT_DIR}"
    fi
    MOCK_ROOT_DIR=""
    MOCK_BIN_DIR=""
    MOCK_LOG_FILE=""
}
