#!/usr/bin/env bash
# ==============================================================================
# Biblioteca: lib/reparo.sh
# Descrição:  Módulo 3 — Reparo de arquivos, imagem, disco, Spooler de
#             impressão e reinício do Windows Explorer.
# Uso:        Carregado via `source` por manutencao.sh.
# Dependências: lib/core.sh, sfc.exe, DISM.exe, chkdsk.exe, taskkill.exe,
#               cmd.exe, powershell.exe.
# Variáveis de ambiente: WT_SYSTEM_DRIVE, WT_WINDOWS_DIR.
# Códigos de saída: 0 = sucesso | 1 = cancelado/sem privilégio | 2 = comando ausente.
# ==============================================================================

reparo_sfc() {
    exigir_admin || return 1
    verificar_comando "sfc.exe" || return 2
    info "Executando Verificador de Arquivos do Sistema (sfc /scannow)..."
    sfc.exe /scannow
}

reparo_dism() {
    exigir_admin || return 1
    verificar_comando "DISM.exe" || return 2
    info "Verificando e reparando imagem do Windows (DISM /RestoreHealth)..."
    DISM.exe /Online /Cleanup-Image /RestoreHealth
}

reparo_combo() {
    exigir_admin || return 1
    verificar_comando "DISM.exe" || return 2
    verificar_comando "sfc.exe" || return 2
    if ! confirmar "Executar reparo completo (DISM RestoreHealth + SFC /scannow)? Pode demorar vários minutos."; then
        return 1
    fi
    DISM.exe /Online /Cleanup-Image /CheckHealth
    DISM.exe /Online /Cleanup-Image /RestoreHealth
    sfc.exe /scannow
    ok "Sequência de reparo finalizada."
}

reparo_chkdsk() {
    exigir_admin || return 1
    verificar_comando "chkdsk.exe" || return 2
    local sub=""
    printf "  1) Verificação somente leitura em %s (sem reiniciar)\n" "${WT_SYSTEM_DRIVE}"
    printf "  2) Agendar reparo completo no próximo boot (chkdsk %s /f /r)\n" "${WT_SYSTEM_DRIVE}"
    printf "Escolha: "
    read -r sub || return 0
    case "${sub}" in
        1)
            chkdsk.exe "${WT_SYSTEM_DRIVE}"
            ;;
        2)
            if confirmar "Agendar chkdsk ${WT_SYSTEM_DRIVE} /f /r no próximo reinício?"; then
                printf "S\nY\n" | chkdsk.exe "${WT_SYSTEM_DRIVE}" /f /r
            else
                return 1
            fi
            ;;
        *)
            aviso "Opção cancelada."
            return 1
            ;;
    esac
}

reparo_spooler() {
    exigir_admin || return 1
    if ! confirmar "Limpar toda a fila de impressão travada e reiniciar o Spooler?"; then
        return 1
    fi
    info "Parando Spooler de Impressão..."
    run_cmd "net stop spooler" || true
    WT_PS_WINDIR="${WT_WINDOWS_DIR}" run_ps <<'PS1'
$spoolDir = Join-Path $env:WT_PS_WINDIR "System32\spool\PRINTERS\*"
Remove-Item -Path $spoolDir -Force -ErrorAction SilentlyContinue
PS1
    info "Reiniciando Spooler..."
    run_cmd "net start spooler"
    ok "Fila de impressão limpa e serviço reiniciado."
}

reparo_explorer() {
    verificar_comando "taskkill.exe" || return 2
    if ! confirmar "Reiniciar o Windows Explorer (a barra de tarefas piscará brevemente)?"; then
        return 1
    fi
    info "Reiniciando Windows Explorer..."
    taskkill.exe /f /im explorer.exe >/dev/null 2>&1 || true
    pausa_erro_opcao
    run_cmd "start explorer.exe"
    ok "Explorer reiniciado."
}

menu_reparo() {
    local opt=""
    while true; do
        desenhar_cabecalho "3. REPARO DO SISTEMA WINDOWS"
        printf "  %s1)%s Verificar e Reparar Arquivos (SFC /scannow) [Admin]\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s2)%s Reparar Imagem do Windows (DISM /RestoreHealth) [Admin]\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s3)%s Combo Completo de Reparo (DISM + SFC) [Admin]\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s4)%s Verificar / Reparar Disco (CHKDSK %s) [Admin]\n" "${C_CYAN}" "${C_RESET}" "${WT_SYSTEM_DRIVE}"
        printf "  %s5)%s Destravar Fila de Impressão (Reset Spooler) [Admin]\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s6)%s Reiniciar Windows Explorer (explorer.exe)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s0)%s Voltar\n" "${C_YELLOW}" "${C_RESET}"
        sublinha
        printf "Escolha: "
        read -r opt || return 0
        case "${opt}" in
            1) reparo_sfc || true; pausar ;;
            2) reparo_dism || true; pausar ;;
            3) reparo_combo || true; pausar ;;
            4) reparo_chkdsk || true; pausar ;;
            5) reparo_spooler || true; pausar ;;
            6) reparo_explorer || true; pausar ;;
            0) return 0 ;;
            *) aviso "Opção inválida."; pausa_erro_opcao ;;
        esac
    done
}
