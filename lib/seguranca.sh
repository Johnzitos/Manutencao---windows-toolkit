#!/usr/bin/env bash
# ==============================================================================
# Biblioteca: lib/seguranca.sh
# Descrição:  Módulo 6 — Status/varredura do Windows Defender, processos com
#             maior uso de memória/CPU, contas locais e serviços parados.
# Uso:        Carregado via `source` por manutencao.sh.
# Dependências: lib/core.sh, powershell.exe, taskkill.exe, net.exe.
# Variáveis de ambiente: Nenhuma específica.
# Códigos de saída: 0 = sucesso | 1 = cancelado/entrada inválida | 2 = comando ausente.
# ==============================================================================

seg_defender_status() {
    info "Status do Windows Defender:"
    run_ps <<'PS1'
Get-MpComputerStatus | Select-Object AntivirusEnabled, RealTimeProtectionEnabled,
    AntivirusSignatureVersion, AntivirusSignatureLastUpdated, QuickScanEndTime | Format-List
PS1
}

seg_defender_scan() {
    local tipo=""
    printf "  1) Atualizar definições + Verificação Rápida\n"
    printf "  2) Atualizar definições + Verificação Completa\n"
    printf "Escolha: "
    read -r tipo || return 0

    case "${tipo}" in
        1)
            info "Atualizando assinaturas e executando verificação rápida..."
            run_ps <<'PS1'
Update-MpSignature -ErrorAction SilentlyContinue
Start-MpScan -ScanType QuickScan
PS1
            ok "Verificação rápida finalizada."
            ;;
        2)
            info "Atualizando assinaturas e executando verificação completa..."
            run_ps <<'PS1'
Update-MpSignature -ErrorAction SilentlyContinue
Start-MpScan -ScanType FullScan
PS1
            ok "Verificação completa finalizada."
            ;;
        *)
            aviso "Operação cancelada."
            return 1
            ;;
    esac
}

seg_top_processos() {
    info "Top 15 processos por consumo de Memória RAM:"
    run_ps <<'PS1'
Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 15 `
    Id, ProcessName, @{N="RAM(MB)";E={[math]::Round($_.WorkingSet64/1MB,1)}}, @{N="CPU(s)";E={[math]::Round($_.CPU,1)}} |
    Format-Table -AutoSize
PS1

    if confirmar "Deseja encerrar algum processo por PID?"; then
        verificar_comando "taskkill.exe" || return 2
        local pid=""
        printf "Informe o PID: "
        read -r pid || return 0
        if [[ "${pid}" =~ ^[0-9]+$ ]]; then
            if confirmar "Confirma encerrar o processo PID ${pid} de forma forçada?"; then
                taskkill.exe /f /pid "${pid}"
            else
                return 1
            fi
        else
            aviso "PID inválido: '${pid}'."
            return 1
        fi
    fi
}

seg_usuarios() {
    info "Contas de usuário locais:"
    if ! run_ps <<'PS1'
Get-LocalUser -ErrorAction Stop | Select-Object Name, Enabled, LastLogon, PasswordRequired | Format-Table -AutoSize
PS1
    then
        if command -v net.exe >/dev/null 2>&1; then
            net.exe user
        fi
    fi

    info "Membros do grupo Administradores:"
    run_ps <<'PS1'
Get-LocalGroupMember -SID "S-1-5-32-544" -ErrorAction SilentlyContinue |
    Select-Object Name, ObjectClass, PrincipalSource | Format-Table -AutoSize
PS1
}

seg_servicos_parados() {
    info "Serviços configurados como Automático que estão parados:"
    run_ps <<'PS1'
Get-CimInstance Win32_Service -Filter "StartMode='Auto' AND State!='Running'" |
    Select-Object Name, DisplayName, State | Format-Table -AutoSize
PS1
}

menu_seguranca() {
    local opt=""
    while true; do
        desenhar_cabecalho "6. SEGURANÇA, PROCESSOS E USUÁRIOS"
        printf "  %s1)%s Status do Windows Defender\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s2)%s Atualizar Definições e Executar Varredura (Defender)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s3)%s Top 15 Processos (RAM/CPU) + Encerrar PID\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s4)%s Listar Usuários Locais e Administradores\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s5)%s Verificar Serviços Automáticos Parados\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s0)%s Voltar\n" "${C_YELLOW}" "${C_RESET}"
        sublinha
        printf "Escolha: "
        read -r opt || return 0
        case "${opt}" in
            1) seg_defender_status || true; pausar ;;
            2) seg_defender_scan || true; pausar ;;
            3) seg_top_processos || true; pausar ;;
            4) seg_usuarios || true; pausar ;;
            5) seg_servicos_parados || true; pausar ;;
            0) return 0 ;;
            *) aviso "Opção inválida."; pausa_erro_opcao ;;
        esac
    done
}
