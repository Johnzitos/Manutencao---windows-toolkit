#!/usr/bin/env bash
# ==============================================================================
# Testes:       tests/test_modulos_prog_seg_bkp.sh
# Descrição:    Testes unitários dos módulos lib/programas.sh, lib/seguranca.sh
#               e lib/backup_ferramentas.sh (sucesso e falha).
# Uso:          Executado por tests/run_tests.sh.
# Dependências: bash (>= 4), helpers/assert.sh, helpers/mocks.sh.
# ==============================================================================

test_winget_pacote_essencial_sucesso_e_ausente() {
    setup_mocks
    local rc=0

    winget_pacote_essencial <<<$'3\n' >/dev/null 2>&1 || rc=$?
    assert_status 0 "${rc}" "Instalação de 7-Zip via winget deve retornar 0" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" "WINGET install --id 7zip.7zip -e" || { teardown_mocks; return 1; }

    # Sem winget no PATH
    remove_mock "winget.exe"
    rc=0
    winget_listar_atualizacoes >/dev/null 2>&1 || rc=$?
    teardown_mocks
    assert_status 2 "${rc}" "Ausência de winget.exe deve retornar 2" || return 1
}

test_seg_top_processos_pid_invalido_e_valido() {
    setup_mocks
    local rc=0

    seg_top_processos <<<$'s\nabc\n' >/dev/null 2>&1 || rc=$?
    assert_status 1 "${rc}" "PID não numérico deve retornar 1" || { teardown_mocks; return 1; }

    rc=0
    seg_top_processos <<<$'s\n4321\ns\n' >/dev/null 2>&1 || rc=$?
    assert_status 0 "${rc}" "Encerramento de PID numérico confirmado deve retornar 0" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" "TASKKILL /f /pid 4321" || { teardown_mocks; return 1; }
    teardown_mocks
}

test_backup_drivers_exige_admin_e_exporta() {
    setup_mocks
    IS_ADMIN=0
    local rc=0
    backup_drivers >/dev/null 2>&1 || rc=$?
    assert_status 1 "${rc}" "backup_drivers deve negar execução sem admin" || { teardown_mocks; return 1; }

    IS_ADMIN=1
    rc=0
    backup_drivers <<<$'D:\\DriversBackup\n' >/dev/null 2>&1 || rc=$?
    assert_status 0 "${rc}" "backup_drivers com admin deve retornar 0" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" 'DISM /online /export-driver /destination:D:\DriversBackup' || { teardown_mocks; return 1; }
    teardown_mocks
}

test_backup_pastas_usuario_destino_vazio_e_sucesso() {
    setup_mocks
    local rc=0

    backup_pastas_usuario <<<$'\n' >/dev/null 2>&1 || rc=$?
    assert_status 1 "${rc}" "Destino vazio em backup_pastas_usuario deve retornar 1" || { teardown_mocks; return 1; }

    rc=0
    backup_pastas_usuario <<<$'E:\\BkpCliente\ns\n' >/dev/null 2>&1 || rc=$?
    assert_status 0 "${rc}" "backup_pastas_usuario confirmado deve retornar 0" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" 'WT_PS_DEST=E:\BkpCliente' || { teardown_mocks; return 1; }
    teardown_mocks
}

test_menu_energia_uefi_exige_admin_e_confirma() {
    setup_mocks
    IS_ADMIN=0
    local rc=0
    menu_energia <<<$'2\n' >/dev/null 2>&1 || rc=$?
    assert_status 1 "${rc}" "Reiniciar para UEFI sem admin deve retornar 1" || { teardown_mocks; return 1; }

    IS_ADMIN=1
    rc=0
    menu_energia <<<$'2\ns\n' >/dev/null 2>&1 || rc=$?
    assert_status 0 "${rc}" "Reiniciar para UEFI com admin e confirmação deve retornar 0" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" "SHUTDOWN /r /fw /t 0" || { teardown_mocks; return 1; }
    teardown_mocks
}
