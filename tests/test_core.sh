#!/usr/bin/env bash
# ==============================================================================
# Testes:       tests/test_core.sh
# Descrição:    Testa funções centrais (lib/core.sh) e interface CLI de
#               manutencao.sh (--help, --version, --check, validações e erros).
# Uso:          Executado por tests/run_tests.sh.
# Dependências: bash (>= 4), helpers/assert.sh, helpers/mocks.sh.
# ==============================================================================

test_cli_help_e_version() {
    local saida=""
    saida="$("${REPO_ROOT}/manutencao.sh" --help)"
    assert_contains "${saida}" "Uso:" "Ajuda deve mostrar seção de uso" || return 1

    saida="$("${REPO_ROOT}/manutencao.sh" --version)"
    assert_contains "${saida}" "windows-toolkit " "Versão deve exibir nome do projeto" || return 1
}

test_cli_opcao_invalida_retorna_1() {
    local rc=0 err_out=""
    err_out="$("${REPO_ROOT}/manutencao.sh" --opcao-inexistente 2>&1)" || rc=$?
    assert_status 1 "${rc}" "Opção desconhecida deve retornar 1" || return 1
    assert_contains "${err_out}" "[ERRO]" "Erro deve ir para stderr com prefixo [ERRO]" || return 1
}

test_cli_check_sucesso_com_mocks() {
    setup_mocks
    local saida="" rc=0
    saida="$(NO_COLOR=1 "${REPO_ROOT}/manutencao.sh" --check 2>&1)" || rc=$?
    teardown_mocks

    assert_status 0 "${rc}" "--check com mocks válidos deve retornar 0" || return 1
    assert_contains "${saida}" "PC-TESTE" "Deve exibir hostname obtido via cmd.exe" || return 1
    assert_contains "${saida}" "Administrador" "Deve detectar privilégio de admin via mock" || return 1
}

test_cli_check_falha_sem_dependencias() {
    local empty_bin="" rc=0 err_out=""
    empty_bin="$(mktemp -d "${TMPDIR:-/tmp}/wt-empty-path.XXXXXX")"
    # Mantém apenas utilitários POSIX básicos, sem cmd.exe/powershell.exe
    ln -sf "$(command -v bash)" "${empty_bin}/bash"
    ln -sf "$(command -v uname)" "${empty_bin}/uname"
    ln -sf "$(command -v dirname)" "${empty_bin}/dirname"
    ln -sf "$(command -v grep)" "${empty_bin}/grep"

    err_out="$(PATH="${empty_bin}" "${REPO_ROOT}/manutencao.sh" --check 2>&1)" || rc=$?
    rm -rf "${empty_bin}"

    assert_status 2 "${rc}" "Ausência de cmd.exe/powershell.exe deve retornar código 2" || return 1
    assert_contains "${err_out}" "Dependências obrigatórias ausentes" || return 1
}

test_validar_configuracao_sucesso_e_falha() {
    WT_SYSTEM_DRIVE="D:"
    validar_configuracao || return 1

    local rc=0 err_out=""
    WT_SYSTEM_DRIVE="invalido"
    err_out="$(validar_configuracao 2>&1)" || rc=$?
    WT_SYSTEM_DRIVE="C:"

    assert_status 2 "${rc}" "WT_SYSTEM_DRIVE inválido deve retornar 2" || return 1
    assert_contains "${err_out}" "WT_SYSTEM_DRIVE inválido" || return 1
}

test_verificar_admin_padrao_e_elevado() {
    setup_mocks
    verificar_admin
    assert_eq "1" "${IS_ADMIN}" "Com net.exe session = 0 deve ser admin" || { teardown_mocks; return 1; }

    create_mock "net.exe" 'exit 1'
    create_mock "whoami.exe" 'echo "S-1-16-8192"'
    verificar_admin
    assert_eq "0" "${IS_ADMIN}" "Sem net session nem SID elevado deve ser usuário padrão" || { teardown_mocks; return 1; }

    local rc=0 err_out=""
    err_out="$(exigir_admin 2>&1)" || rc=$?
    teardown_mocks

    assert_status 1 "${rc}" "exigir_admin deve retornar 1 para usuário padrão" || return 1
    assert_contains "${err_out}" "requer privilégios de Administrador" || return 1
}

test_mensagens_erro_e_aviso_em_stderr() {
    local stdout_out="" stderr_out=""
    stdout_out="$(erro "falha teste" 2>/dev/null)"
    stderr_out="$(erro "falha teste" 2>&1 >/dev/null)"
    assert_eq "" "${stdout_out}" "erro() não deve imprimir em stdout" || return 1
    assert_contains "${stderr_out}" "falha teste" "erro() deve imprimir em stderr" || return 1

    stdout_out="$(aviso "alerta teste" 2>/dev/null)"
    stderr_out="$(aviso "alerta teste" 2>&1 >/dev/null)"
    assert_eq "" "${stdout_out}" "aviso() não deve imprimir em stdout" || return 1
    assert_contains "${stderr_out}" "alerta teste" "aviso() deve imprimir em stderr" || return 1
}

test_menu_principal_encerra_com_zero() {
    setup_mocks
    local saida="" rc=0
    saida="$(NO_COLOR=1 WT_SLEEP_SECONDS=0 "${REPO_ROOT}/manutencao.sh" <<<$'0\n' 2>&1)" || rc=$?
    teardown_mocks

    assert_status 0 "${rc}" "Escolher opção 0 no menu principal deve encerrar com 0" || return 1
    assert_contains "${saida}" "Encerrando Windows Toolkit." || return 1
}
