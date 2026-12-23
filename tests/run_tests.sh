#!/usr/bin/env bash
# ==============================================================================
# Script:      tests/run_tests.sh
# Descrição:   Executor da suíte de testes automatizados do Windows Toolkit
#              com simulação (mock) de binários Windows. Não toca em dados do
#              usuário e não exige privilégios administrativos.
# Uso:         ./tests/run_tests.sh
# Dependências: bash (>= 4), mktemp, grep, awk, wc, tr, seq.
# Variáveis de ambiente:
#   TMPDIR  Diretório base para temporários (padrão: /tmp)
# Códigos de saída:
#   0 = todos os testes passaram
#   1 = um ou mais testes falharam
# ==============================================================================

set -Eeuo pipefail
IFS=$'\n\t'

TESTS_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${TESTS_DIR}/.." && pwd)"
export REPO_ROOT

# Garante limpeza de mocks em qualquer saída
trap 'teardown_mocks' EXIT

# Carrega helpers e módulos sob teste (sem disparar o menu principal)
# shellcheck source=tests/helpers/assert.sh
source "${TESTS_DIR}/helpers/assert.sh"
# shellcheck source=tests/helpers/mocks.sh
source "${TESTS_DIR}/helpers/mocks.sh"
# shellcheck source=manutencao.sh
source "${REPO_ROOT}/manutencao.sh"

# Carrega arquivos de teste
# shellcheck source=tests/test_core.sh
source "${TESTS_DIR}/test_core.sh"
# shellcheck source=tests/test_modulos_diag_limpeza.sh
source "${TESTS_DIR}/test_modulos_diag_limpeza.sh"
# shellcheck source=tests/test_modulos_reparo_rede.sh
source "${TESTS_DIR}/test_modulos_reparo_rede.sh"
# shellcheck source=tests/test_modulos_prog_seg_bkp.sh
source "${TESTS_DIR}/test_modulos_prog_seg_bkp.sh"

main() {
    printf "=== Executando suíte de testes — Windows Toolkit ===\n"

    printf "\n[Core e CLI]\n"
    run_test "CLI --help e --version" test_cli_help_e_version
    run_test "CLI opção inválida retorna 1 e escreve em stderr" test_cli_opcao_invalida_retorna_1
    run_test "CLI --check funciona com mocks" test_cli_check_sucesso_com_mocks
    run_test "CLI --check falha com código 2 sem dependências Windows" test_cli_check_falha_sem_dependencias
    run_test "validar_configuracao aceita unidade válida e rejeita inválida" test_validar_configuracao_sucesso_e_falha
    run_test "verificar_admin e exigir_admin diferenciam usuário padrão e admin" test_verificar_admin_padrao_e_elevado
    run_test "erro() e aviso() enviam mensagens para stderr" test_mensagens_erro_e_aviso_em_stderr
    run_test "Menu principal encerra com código 0 na opção 0" test_menu_principal_encerra_com_zero

    printf "\n[Módulos 1 e 2: Diagnóstico e Limpeza]\n"
    run_test "diag_bateria cobre sucesso e falha em desktop sem bateria" test_diag_bateria_sucesso_e_falha
    run_test "diag_exportar_relatorio respeita WT_REPORT_DIR" test_diag_exportar_relatorio_usa_env_var
    run_test "limpeza_temporarios respeita cancelamento e confirmação" test_limpeza_temporarios_confirmada_e_cancelada
    run_test "limpeza_windows_update exige admin e gerencia serviços" test_limpeza_windows_update_exige_admin_e_executa
    run_test "limpeza_otimizar_discos respeita WT_SYSTEM_DRIVE" test_limpeza_otimizar_discos_usa_drive_parametrizado

    printf "\n[Módulos 3 e 4: Reparo e Rede]\n"
    run_test "reparo_sfc exige admin e chama sfc.exe /scannow" test_reparo_sfc_exige_admin_e_executa
    run_test "reparo_explorer exige confirmação explícita" test_reparo_explorer_requer_confirmacao
    run_test "reparo_spooler para, limpa e reinicia Spooler" test_reparo_spooler_com_admin
    run_test "rede_reset_completo respeita cancelamento e executa sequência" test_rede_reset_completo_e_cancelamento
    run_test "rede_trocar_dns rejeita adaptador vazio e aplica DNS" test_rede_trocar_dns_sucesso_e_adaptador_vazio
    run_test "rede_conexoes limita linhas sem SIGPIPE sob pipefail" test_rede_conexoes_sem_sigpipe

    printf "\n[Módulos 5, 6 e 7: Programas, Segurança e Backup]\n"
    run_test "winget_pacote_essencial instala pacote e falha se winget ausente" test_winget_pacote_essencial_sucesso_e_ausente
    run_test "seg_top_processos valida PID numérico e exige confirmação" test_seg_top_processos_pid_invalido_e_valido
    run_test "backup_drivers exige admin e exporta via DISM" test_backup_drivers_exige_admin_e_exporta
    run_test "backup_pastas_usuario rejeita destino vazio e envia destino via env" test_backup_pastas_usuario_destino_vazio_e_sucesso
    run_test "menu_energia UEFI exige admin e confirmação" test_menu_energia_uefi_exige_admin_e_confirma

    printf "\n=== Resultado: %d/%d passaram (%d falharam) ===\n" \
        "${TESTS_PASSED}" "${TESTS_TOTAL}" "${TESTS_FAILED}"

    if [[ "${TESTS_FAILED}" -ne 0 ]]; then
        return 1
    fi
    return 0
}

main "$@"
