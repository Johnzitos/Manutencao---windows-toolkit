#!/usr/bin/env bash
# ==============================================================================
# Biblioteca: lib/limpeza.sh
# Descrição:  Módulo 2 — Limpeza de arquivos temporários, cache do Windows
#             Update, Lixeira, otimização de disco (TRIM/Defrag) e cleanmgr.
# Uso:        Carregado via `source` por manutencao.sh.
# Dependências: lib/core.sh, powershell.exe, cmd.exe.
# Variáveis de ambiente: WT_SYSTEM_DRIVE, WT_WINDOWS_DIR.
# Códigos de saída: 0 = sucesso | 1 = cancelado/sem privilégio | != 0 = erro.
# ==============================================================================

limpeza_temporarios() {
    if ! confirmar "Remover arquivos temporários do usuário e do Windows?"; then
        return 1
    fi
    info "Limpando pastas temporárias..."
    WT_PS_WINDIR="${WT_WINDOWS_DIR}" run_ps <<'PS1'
$paths = @(
    $env:TEMP,
    "$env:LOCALAPPDATA\Temp",
    (Join-Path $env:WT_PS_WINDIR "Temp"),
    (Join-Path $env:WT_PS_WINDIR "Prefetch")
) | Where-Object { $_ } | Select-Object -Unique

foreach ($p in $paths) {
    if (Test-Path $p) {
        Write-Host "Limpando: $p" -ForegroundColor Cyan
        Get-ChildItem -Path $p -Force -ErrorAction SilentlyContinue |
            Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    }
}
PS1
    ok "Limpeza de temporários concluída (arquivos em uso foram preservados)."
}

limpeza_windows_update() {
    exigir_admin || return 1
    if ! confirmar "Parar Windows Update e limpar cache de downloads (SoftwareDistribution)?"; then
        return 1
    fi

    info "Parando serviços wuauserv e bits..."
    run_cmd "net stop wuauserv" || true
    run_cmd "net stop bits" || true

    info "Limpando ${WT_WINDOWS_DIR}\\SoftwareDistribution\\Download..."
    WT_PS_WINDIR="${WT_WINDOWS_DIR}" run_ps <<'PS1'
$target = Join-Path $env:WT_PS_WINDIR "SoftwareDistribution\Download\*"
Remove-Item -Path $target -Recurse -Force -ErrorAction SilentlyContinue
PS1

    info "Reiniciando serviços..."
    run_cmd "net start bits" || true
    run_cmd "net start wuauserv" || true
    ok "Cache do Windows Update limpo."
}

limpeza_lixeira() {
    if ! confirmar "Esvaziar a Lixeira de todas as unidades?"; then
        return 1
    fi
    run_ps <<'PS1'
Clear-RecycleBin -Force -ErrorAction SilentlyContinue
PS1
    ok "Lixeira esvaziada."
}

limpeza_otimizar_discos() {
    exigir_admin || return 1
    local drive_letter="${WT_SYSTEM_DRIVE%:}"
    if ! confirmar "Executar otimização (TRIM em SSD / Desfragmentação em HDD) na unidade ${WT_SYSTEM_DRIVE}?"; then
        return 1
    fi
    info "Otimizando unidade ${WT_SYSTEM_DRIVE}..."
    WT_PS_DRIVE="${drive_letter}" run_ps <<'PS1'
Optimize-Volume -DriveLetter $env:WT_PS_DRIVE -Verbose
PS1
    ok "Otimização concluída."
}

limpeza_abrir_cleanmgr() {
    info "Abrindo Limpeza de Disco (cleanmgr.exe)..."
    run_cmd "start cleanmgr.exe"
}

menu_limpeza() {
    local opt=""
    while true; do
        desenhar_cabecalho "2. LIMPEZA E OTIMIZAÇÃO"
        printf "  %s1)%s Limpar Arquivos Temporários (Usuário, Windows Temp, Prefetch)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s2)%s Limpar Cache do Windows Update [Admin]\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s3)%s Esvaziar Lixeira de Todas as Unidades\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s4)%s Otimizar Unidade %s (TRIM SSD / Defrag HDD) [Admin]\n" "${C_CYAN}" "${C_RESET}" "${WT_SYSTEM_DRIVE}"
        printf "  %s5)%s Abrir Limpeza de Disco do Windows (cleanmgr)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s6)%s Limpeza Rápida Completa (Opções 1 + 3)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s0)%s Voltar\n" "${C_YELLOW}" "${C_RESET}"
        sublinha
        printf "Escolha: "
        read -r opt || return 0
        case "${opt}" in
            1) limpeza_temporarios || true; pausar ;;
            2) limpeza_windows_update || true; pausar ;;
            3) limpeza_lixeira || true; pausar ;;
            4) limpeza_otimizar_discos || true; pausar ;;
            5) limpeza_abrir_cleanmgr || true; pausar ;;
            6)
                limpeza_temporarios || true
                limpeza_lixeira || true
                pausar
                ;;
            0) return 0 ;;
            *) aviso "Opção inválida."; pausa_erro_opcao ;;
        esac
    done
}
