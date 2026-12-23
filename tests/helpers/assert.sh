#!/usr/bin/env bash
# ==============================================================================
# Helper de Testes: tests/helpers/assert.sh
# Descrição:        Funções de asserção e contabilização para a suíte de testes.
# Uso:              Carregado via `source` por tests/run_tests.sh.
# Dependências:     bash (>= 4), grep.
# Variáveis de ambiente: Nenhuma obrigatória.
# Códigos de saída: 0 = asserção válida | 1 = asserção falhou.
# ==============================================================================

TESTS_TOTAL=0
TESTS_PASSED=0
TESTS_FAILED=0

CURRENT_TEST_FAILED=0

run_test() {
    local nome="$1"
    local fn="$2"
    TESTS_TOTAL=$((TESTS_TOTAL + 1))
    CURRENT_TEST_FAILED=0

    if "${fn}" && [[ "${CURRENT_TEST_FAILED}" -eq 0 ]]; then
        TESTS_PASSED=$((TESTS_PASSED + 1))
        printf "  [PASS] %s\n" "${nome}"
    else
        TESTS_FAILED=$((TESTS_FAILED + 1))
        printf "  [FAIL] %s\n" "${nome}" >&2
    fi
}

fail_assert() {
    printf "         -> %s\n" "$*" >&2
    CURRENT_TEST_FAILED=1
    return 1
}

assert_eq() {
    local esperado="$1"
    local obtido="$2"
    local msg="${3:-Valores diferentes}"
    if [[ "${esperado}" != "${obtido}" ]]; then
        fail_assert "${msg}: esperado='${esperado}', obtido='${obtido}'"
        return 1
    fi
    return 0
}

assert_contains() {
    local texto="$1"
    local trecho="$2"
    local msg="${3:-Trecho não encontrado}"
    if ! grep -Fq -- "${trecho}" <<<"${texto}"; then
        fail_assert "${msg}: '${trecho}' não encontrado em '${texto}'"
        return 1
    fi
    return 0
}

assert_file_contains() {
    local arquivo="$1"
    local trecho="$2"
    local msg="${3:-Trecho não encontrado no arquivo}"
    if [[ ! -f "${arquivo}" ]] || ! grep -Fq -- "${trecho}" "${arquivo}"; then
        fail_assert "${msg}: '${trecho}' não encontrado em '${arquivo}'"
        return 1
    fi
    return 0
}

assert_status() {
    local esperado="$1"
    local obtido="$2"
    local msg="${3:-Código de saída inesperado}"
    assert_eq "${esperado}" "${obtido}" "${msg}"
}
