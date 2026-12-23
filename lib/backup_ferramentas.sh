#!/usr/bin/env bash
# ==============================================================================
# Biblioteca: lib/backup_ferramentas.sh
# Descrição:  Módulo 7 — Backup de drivers (DISM), ponto de restauração,
#             cópia de pastas de usuário (robocopy), atalhos administrativos
#             e opções de energia/UEFI/recuperação.
# Uso:        Carregado via `source` por manutencao.sh.
# Dependências: lib/core.sh, DISM.exe, robocopy.exe, shutdown.exe, cmd.exe,
#               powershell.exe.
# Variáveis de ambiente: WT_SYSTEM_DRIVE, WT_REPORT_DIR, WIN_HOST.
# Códigos de saída: 0 = sucesso | 1 = cancelado/erro | 2 = comando ausente.
# ==============================================================================

backup_drivers() {
    exigir_admin || return 1
    verificar_comando "DISM.exe" || return 2

    local base_dir default_dir dest=""
    base_dir="$(obter_pasta_relatorios)"
    default_dir="${base_dir}\\Backup_Drivers_${WIN_HOST}"

    printf "Pasta de destino [%s]: " "${default_dir}"
    read -r dest || return 0
    dest="${dest:-${default_dir}}"

    info "Exportando drivers de terceiros para: ${dest}"
    WT_PS_DEST="${dest}" run_ps <<'PS1'
New-Item -ItemType Directory -Force -Path $env:WT_PS_DEST | Out-Null
PS1
    DISM.exe /online /export-driver "/destination:${dest}"
    ok "Backup de drivers finalizado em: ${dest}"
}

backup_ponto_restauracao() {
    exigir_admin || return 1
    local desc=""
    printf "Descrição do ponto de restauração [Manutencao_TI]: "
    read -r desc || return 0
    desc="${desc:-Manutencao_TI}"

    info "Criando ponto de restauração na unidade ${WT_SYSTEM_DRIVE}..."
    WT_PS_DRIVE="${WT_SYSTEM_DRIVE}\\" WT_PS_DESC="${desc}" run_ps <<'PS1'
Enable-ComputerRestore -Drive $env:WT_PS_DRIVE -ErrorAction SilentlyContinue
Checkpoint-Computer -Description $env:WT_PS_DESC -RestorePointType 'MODIFY_SETTINGS'
PS1
    ok "Solicitação de ponto de restauração concluída."
}

backup_pastas_usuario() {
    local dest=""
    printf "Informe o caminho Windows de destino (ex: D:\\Backup_Cliente): "
    read -r dest || return 0
    if [[ -z "${dest}" ]]; then
        aviso "Destino não informado."
        return 1
    fi
    if ! confirmar "Copiar Desktop, Documentos e Imagens do usuário atual para '${dest}'?"; then
        return 1
    fi

    # robocopy retorna códigos 0..7 em sucesso e >= 8 em falha real
    WT_PS_DEST="${dest}" run_ps <<'PS1'
$dest = $env:WT_PS_DEST
$folders = @('Desktop', 'Documents', 'Pictures')
$falhou = $false
foreach ($f in $folders) {
    $src = Join-Path $env:USERPROFILE $f
    if (Test-Path $src) {
        Write-Host "Copiando $src..." -ForegroundColor Cyan
        robocopy.exe $src (Join-Path $dest $f) /E /R:1 /W:1 /NP /NFL /NDL
        if ($LASTEXITCODE -ge 8) {
            Write-Error "Erro no robocopy ao copiar $src (código $LASTEXITCODE)."
            $falhou = $true
        }
    }
}
if ($falhou) { exit 1 }
exit 0
PS1
    ok "Backup concluído em: ${dest}"
}

menu_atalhos_windows() {
    local opt=""
    while true; do
        desenhar_cabecalho "ATALHOS RÁPIDOS DO WINDOWS"
        printf "  %s1)%s Gerenciador de Dispositivos (devmgmt.msc)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s2)%s Serviços do Windows (services.msc)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s3)%s Gerenciamento de Disco (diskmgmt.msc)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s4)%s Visualizador de Eventos (eventvwr.msc)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s5)%s Configuração do Sistema (msconfig)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s6)%s Monitor de Recursos (resmon)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s7)%s Gerenciador de Tarefas (taskmgr)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s8)%s Programas e Recursos (appwiz.cpl)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s0)%s Voltar\n" "${C_YELLOW}" "${C_RESET}"
        sublinha
        printf "Escolha: "
        read -r opt || return 0
        case "${opt}" in
            1) run_cmd "start devmgmt.msc" || true ;;
            2) run_cmd "start services.msc" || true ;;
            3) run_cmd "start diskmgmt.msc" || true ;;
            4) run_cmd "start eventvwr.msc" || true ;;
            5) run_cmd "start msconfig" || true ;;
            6) run_cmd "start resmon" || true ;;
            7) run_cmd "start taskmgr" || true ;;
            8) run_cmd "start appwiz.cpl" || true ;;
            0) return 0 ;;
            *) aviso "Opção inválida."; pausa_erro_opcao ;;
        esac
    done
}

menu_energia() {
    verificar_comando "shutdown.exe" || return 2
    local opt=""
    desenhar_cabecalho "ENERGIA E INICIALIZAÇÃO AVANÇADA"
    printf "  %s1)%s Reiniciar agora\n" "${C_CYAN}" "${C_RESET}"
    printf "  %s2)%s Reiniciar para BIOS / UEFI [Admin]\n" "${C_CYAN}" "${C_RESET}"
    printf "  %s3)%s Reiniciar para Opções Avançadas (Modo de Segurança / Recuperação)\n" "${C_CYAN}" "${C_RESET}"
    printf "  %s4)%s Desligar computador agora\n" "${C_CYAN}" "${C_RESET}"
    printf "  %s0)%s Voltar\n" "${C_YELLOW}" "${C_RESET}"
    sublinha
    printf "Escolha: "
    read -r opt || return 0
    case "${opt}" in
        1) confirmar "Reiniciar o computador agora?" && shutdown.exe /r /t 0 ;;
        2) exigir_admin && confirmar "Reiniciar direto na UEFI/BIOS?" && shutdown.exe /r /fw /t 0 ;;
        3) confirmar "Reiniciar no menu de recuperação avançada?" && shutdown.exe /r /o /t 0 ;;
        4) confirmar "Desligar o computador agora?" && shutdown.exe /s /t 0 ;;
        0) return 0 ;;
        *) aviso "Opção inválida."; return 1 ;;
    esac
}

menu_backup_ferramentas() {
    local opt=""
    while true; do
        desenhar_cabecalho "7. BACKUP, DRIVERS E FERRAMENTAS"
        printf "  %s1)%s Exportar Backup de Todos os Drivers [Admin]\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s2)%s Criar Ponto de Restauração do Sistema [Admin]\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s3)%s Backup Rápido de Pastas do Usuário (Robocopy)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s4)%s Atalhos Rápidos de Ferramentas do Windows\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s5)%s Opções de Energia / BIOS / Recuperação\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s0)%s Voltar\n" "${C_YELLOW}" "${C_RESET}"
        sublinha
        printf "Escolha: "
        read -r opt || return 0
        case "${opt}" in
            1) backup_drivers || true; pausar ;;
            2) backup_ponto_restauracao || true; pausar ;;
            3) backup_pastas_usuario || true; pausar ;;
            4) menu_atalhos_windows || true ;;
            5) menu_energia || true; pausar ;;
            0) return 0 ;;
            *) aviso "Opção inválida."; pausa_erro_opcao ;;
        esac
    done
}
