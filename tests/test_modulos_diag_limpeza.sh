#!/usr/bin/env bash
# ==============================================================================
# Testes:       tests/test_modulos_diag_limpeza.sh
# Descrição:    Testes unitários dos módulos lib/diagnostico.sh e lib/limpeza.sh
#               (casos de sucesso e falha/cancelamento).
# Uso:          Executado por tests/run_tests.sh.
# Dependências: bash (>= 4), helpers/assert.sh, helpers/mocks.sh.
# ==============================================================================

test_diag_bateria_sucesso_e_falha() {
    setup_mocks
    WT_REPORT_DIR='C:\Relatorios'

    local rc=0
    diag_bateria <<<$'n\n' >/dev/null 2>&1 || rc=$?
    assert_status 0 "${rc}" "diag_bateria deve retornar 0 quando powercfg tem sucesso" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" "POWERCFG /batteryreport /output C:\\Relatorios\\relatorio_bateria_" || { teardown_mocks; return 1; }

    # Caso de falha (desktop sem bateria)
    create_mock "powercfg.exe" 'exit 1'
    rc=0
    diag_bateria >/dev/null 2>&1 || rc=$?
    WT_REPORT_DIR=""
    teardown_mocks

    assert_status 1 "${rc}" "diag_bateria deve retornar 1 quando powercfg falha" || return 1
}

test_diag_exportar_relatorio_usa_env_var() {
    setup_mocks
    WT_REPORT_DIR='D:\LogsTI'
    WIN_HOST="CLIENT-01"

    local rc=0
    diag_exportar_relatorio >/dev/null 2>&1 || rc=$?
    assert_status 0 "${rc}" "diag_exportar_relatorio deve retornar 0" || { WT_REPORT_DIR=""; teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" 'WT_PS_OUT=D:\LogsTI\diagnostico_CLIENT-01_' || { WT_REPORT_DIR=""; teardown_mocks; return 1; }

    WT_REPORT_DIR=""
    teardown_mocks
}

test_limpeza_temporarios_confirmada_e_cancelada() {
    setup_mocks
    local rc=0

    limpeza_temporarios <<<$'n\n' >/dev/null 2>&1 || rc=$?
    assert_status 1 "${rc}" "Cancelamento de limpeza_temporarios deve retornar 1" || { teardown_mocks; return 1; }

    rc=0
    limpeza_temporarios <<<$'s\n' >/dev/null 2>&1 || rc=$?
    assert_status 0 "${rc}" "Confirmação de limpeza_temporarios deve retornar 0" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" "PS " || { teardown_mocks; return 1; }

    teardown_mocks
}

test_limpeza_windows_update_exige_admin_e_executa() {
    setup_mocks
    IS_ADMIN=0
    local rc=0
    limpeza_windows_update <<<$'s\n' >/dev/null 2>&1 || rc=$?
    assert_status 1 "${rc}" "limpeza_windows_update deve falhar sem privilégio de admin" || { teardown_mocks; return 1; }

    IS_ADMIN=1
    rc=0
    limpeza_windows_update <<<$'s\n' >/dev/null 2>&1 || rc=$?
    assert_status 0 "${rc}" "limpeza_windows_update com admin e confirmação deve retornar 0" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" "CMD /c net stop wuauserv" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" "CMD /c net start wuauserv" || { teardown_mocks; return 1; }

    teardown_mocks
}

test_limpeza_otimizar_discos_usa_drive_parametrizado() {
    setup_mocks
    IS_ADMIN=1
    WT_SYSTEM_DRIVE="E:"

    local rc=0
    limpeza_otimizar_discos <<<$'s\n' >/dev/null 2>&1 || rc=$?
    WT_SYSTEM_DRIVE="C:"

    assert_status 0 "${rc}" "limpeza_otimizar_discos deve retornar 0" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" "WT_PS_DRIVE=E " || { teardown_mocks; return 1; }
    teardown_mocks
}
