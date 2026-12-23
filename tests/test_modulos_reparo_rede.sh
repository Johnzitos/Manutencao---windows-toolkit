#!/usr/bin/env bash
# ==============================================================================
# Testes:       tests/test_modulos_reparo_rede.sh
# Descrição:    Testes unitários dos módulos lib/reparo.sh e lib/rede.sh
#               (sucesso, falha de privilégio, comando ausente e entradas).
# Uso:          Executado por tests/run_tests.sh.
# Dependências: bash (>= 4), helpers/assert.sh, helpers/mocks.sh.
# ==============================================================================

test_reparo_sfc_exige_admin_e_executa() {
    setup_mocks
    local rc=0
    IS_ADMIN=0 reparo_sfc >/dev/null 2>&1 || rc=$?
    assert_status 1 "${rc}" "reparo_sfc deve negar execução sem admin" || { teardown_mocks; return 1; }

    rc=0
    IS_ADMIN=1 reparo_sfc >/dev/null 2>&1 || rc=$?
    assert_status 0 "${rc}" "reparo_sfc com admin deve executar sfc.exe" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" "SFC /scannow" || { teardown_mocks; return 1; }
    teardown_mocks
}

test_reparo_explorer_requer_confirmacao() {
    setup_mocks
    local rc=0
    WT_SLEEP_SECONDS=0 reparo_explorer <<<$'n\n' >/dev/null 2>&1 || rc=$?
    assert_status 1 "${rc}" "reparo_explorer cancelado deve retornar 1" || { teardown_mocks; return 1; }

    rc=0
    WT_SLEEP_SECONDS=0 reparo_explorer <<<$'s\n' >/dev/null 2>&1 || rc=$?
    assert_status 0 "${rc}" "reparo_explorer confirmado deve retornar 0" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" "TASKKILL /f /im explorer.exe" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" "CMD /c start explorer.exe" || { teardown_mocks; return 1; }
    teardown_mocks
}

test_reparo_spooler_com_admin() {
    setup_mocks
    local rc=0
    IS_ADMIN=1 reparo_spooler <<<$'s\n' >/dev/null 2>&1 || rc=$?
    assert_status 0 "${rc}" "reparo_spooler deve retornar 0" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" "CMD /c net stop spooler" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" "CMD /c net start spooler" || { teardown_mocks; return 1; }
    teardown_mocks
}

test_rede_reset_completo_e_cancelamento() {
    setup_mocks
    local rc=0

    IS_ADMIN=1 rede_reset_completo <<<$'n\n' >/dev/null 2>&1 || rc=$?
    assert_status 1 "${rc}" "Cancelamento do reset de rede deve retornar 1" || { teardown_mocks; return 1; }

    rc=0
    IS_ADMIN=1 rede_reset_completo <<<$'s\n' >/dev/null 2>&1 || rc=$?
    assert_status 0 "${rc}" "Reset completo de rede deve retornar 0" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" "IPCONFIG /flushdns" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" "NETSH winsock reset" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" "NETSH int ip reset" || { teardown_mocks; return 1; }
    teardown_mocks
}

test_rede_trocar_dns_sucesso_e_adaptador_vazio() {
    setup_mocks
    local rc=0

    IS_ADMIN=1 rede_trocar_dns <<<$'\n' >/dev/null 2>&1 || rc=$?
    assert_status 1 "${rc}" "Adaptador vazio deve retornar 1" || { teardown_mocks; return 1; }

    rc=0
    IS_ADMIN=1 rede_trocar_dns <<<$'Wi-Fi\n1\n' >/dev/null 2>&1 || rc=$?
    assert_status 0 "${rc}" "Troca de DNS para Cloudflare deve retornar 0" || { teardown_mocks; return 1; }
    assert_file_contains "${MOCK_LOG_FILE}" "WT_PS_IFACE=Wi-Fi" || { teardown_mocks; return 1; }
    teardown_mocks
}

test_rede_conexoes_sem_sigpipe() {
    setup_mocks
    # Gera mais de 45 linhas para garantir ausência de SIGPIPE sob pipefail
    create_mock "netstat.exe" <<'MOCK'
for i in $(seq 1 80); do
    printf "TCP 127.0.0.1:%d LISTENING %d\n" "$i" "$i"
done
MOCK
    local saida="" rc=0 linhas=0
    saida="$(rede_conexoes 2>/dev/null)" || rc=$?
    teardown_mocks

    assert_status 0 "${rc}" "rede_conexoes não deve falhar com SIGPIPE sob pipefail" || return 1
    linhas="$(printf "%s\n" "${saida}" | wc -l | tr -d ' ')"
    # 1 linha de [INFO] + 45 linhas do netstat = 46 linhas
    assert_eq "46" "${linhas}" "rede_conexoes deve limitar saída a 45 linhas de conexões" || return 1
}
