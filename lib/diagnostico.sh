#!/usr/bin/env bash
# ==============================================================================
# Biblioteca: lib/diagnostico.sh
# Descrição:  Módulo 1 — Diagnóstico e informações de hardware, SO, discos,
#             bateria, inicialização, Event Viewer e exportação de relatório.
# Uso:        Carregado via `source` por manutencao.sh.
# Dependências: lib/core.sh, powershell.exe, powercfg.exe, systeminfo.exe, ipconfig.exe.
# Variáveis de ambiente: WT_REPORT_DIR, WIN_HOST.
# Códigos de saída: 0 = sucesso | != 0 = falha na coleta/exportação.
# ==============================================================================

diag_resumo_sistema() {
    info "Coletando informações do sistema e hardware..."
    aviso "Atenção: caso exista chave OEM gravada na placa-mãe, ela será exibida abaixo."
    run_ps <<'PS1'
$os    = Get-CimInstance Win32_OperatingSystem
$cs    = Get-CimInstance Win32_ComputerSystem
$cpu   = Get-CimInstance Win32_Processor | Select-Object -First 1
$bios  = Get-CimInstance Win32_BIOS
$board = Get-CimInstance Win32_BaseBoard
$gpu   = (Get-CimInstance Win32_VideoController | Select-Object -ExpandProperty Name) -join ", "
$ramGB = [math]::Round($cs.TotalPhysicalMemory / 1GB, 2)
$uptime = (Get-Date) - $os.LastBootUpTime
$oemKey = (Get-CimInstance SoftwareLicensingService -ErrorAction SilentlyContinue).OA3xOriginalProductKey

Write-Host ""
Write-Host "=== SISTEMA OPERACIONAL ===" -ForegroundColor Cyan
Write-Host ("SO:            {0} ({1})" -f $os.Caption, $os.OSArchitecture)
Write-Host ("Versão/Build:  {0} (Build {1})" -f $os.Version, $os.BuildNumber)
Write-Host ("Instalação:    {0}" -f $os.InstallDate)
Write-Host ("Tempo Ligado:  {0}d {1}h {2}m" -f $uptime.Days, $uptime.Hours, $uptime.Minutes)
if ($oemKey) { Write-Host ("Chave OEM:     {0}" -f $oemKey) }

Write-Host ""
Write-Host "=== HARDWARE ===" -ForegroundColor Cyan
Write-Host ("Fabricante:    {0} | Modelo: {1}" -f $cs.Manufacturer, $cs.Model)
Write-Host ("Placa-mãe:     {0} {1}" -f $board.Manufacturer, $board.Product)
Write-Host ("BIOS/Serial:   {0} | S/N: {1}" -f $bios.SMBIOSBIOSVersion, $bios.SerialNumber)
Write-Host ("Processador:   {0} ({1}C/{2}T)" -f $cpu.Name.Trim(), $cpu.NumberOfCores, $cpu.NumberOfLogicalProcessors)
Write-Host ("Memória RAM:   {0} GB" -f $ramGB)
Write-Host ("Vídeo (GPU):   {0}" -f $gpu)
PS1
}

diag_saude_discos() {
    info "Verificando saúde dos discos físicos e espaço em partições..."
    run_ps <<'PS1'
Write-Host "`n=== DISCOS FÍSICOS (SAÚDE / TIPO) ===" -ForegroundColor Cyan
Get-PhysicalDisk | Select-Object FriendlyName, MediaType, HealthStatus, OperationalStatus,
    @{N="Tamanho(GB)";E={[math]::Round($_.Size/1GB,1)}} | Format-Table -AutoSize

Write-Host "=== PARTIÇÕES E ESPAÇO LIVRE ===" -ForegroundColor Cyan
Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3" | Select-Object DeviceID, VolumeName, FileSystem,
    @{N="Total(GB)";E={[math]::Round($_.Size/1GB,1)}},
    @{N="Livre(GB)";E={[math]::Round($_.FreeSpace/1GB,1)}},
    @{N="Livre(%)";E={if($_.Size -gt 0){[math]::Round(($_.FreeSpace/$_.Size)*100,1)}else{0}}} | Format-Table -AutoSize
PS1
}

diag_bateria() {
    verificar_comando "powercfg.exe" || return 2
    local pasta report_path timestamp
    pasta="$(obter_pasta_relatorios)"
    timestamp="$(date +%Y%m%d_%H%M%S)"
    report_path="${pasta}\\relatorio_bateria_${timestamp}.html"

    info "Gerando relatório de bateria em: ${report_path}"
    if powercfg.exe /batteryreport /output "${report_path}"; then
        ok "Relatório gerado com sucesso. Remova o arquivo após o atendimento se desejar."
        if confirmar "Deseja abrir o relatório no navegador agora?"; then
            WT_PS_REPORT="${report_path}" run_ps <<'PS1'
Start-Process -FilePath $env:WT_PS_REPORT
PS1
        fi
        return 0
    fi

    aviso "Não foi possível gerar relatório (equipamento pode ser desktop sem bateria)."
    return 1
}

diag_inicializacao() {
    info "Programas configurados para iniciar com o Windows:"
    run_ps <<'PS1'
Get-CimInstance Win32_StartupCommand |
    Select-Object Name, Location, Command |
    Format-Table -AutoSize -Wrap
PS1
}

diag_erros_criticos() {
    info "Últimos 15 erros críticos/erros no log do Sistema:"
    run_ps <<'PS1'
Get-WinEvent -LogName System -MaxEvents 15 -FilterXPath "*[System[(Level=1 or Level=2)]]" -ErrorAction SilentlyContinue |
    Select-Object TimeCreated, Id, ProviderName, @{N="Resumo";E={($_.Message -split "`n")[0]}} |
    Format-Table -AutoSize -Wrap
PS1
}

diag_exportar_relatorio() {
    local pasta out_file timestamp
    pasta="$(obter_pasta_relatorios)"
    timestamp="$(date +%Y%m%d_%H%M%S)"
    out_file="${pasta}\\diagnostico_${WIN_HOST}_${timestamp}.txt"

    info "Gerando relatório completo em: ${out_file}"
    WT_PS_OUT="${out_file}" run_ps <<'PS1'
$out = $env:WT_PS_OUT
@(
    '===================================================='
    'RELATÓRIO DE DIAGNÓSTICO TÉCNICO — WINDOWS TOOLKIT'
    'Data: ' + (Get-Date -Format 'dd/MM/yyyy HH:mm:ss')
    '===================================================='
    ''
    '--- SYSTEMINFO ---'
    (systeminfo.exe)
    ''
    '--- DISCOS FÍSICOS ---'
    (Get-PhysicalDisk | Format-Table FriendlyName, MediaType, HealthStatus, @{N='GB';E={[math]::Round($_.Size/1GB,1)}} -AutoSize | Out-String)
    ''
    '--- PARTIÇÕES ---'
    (Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | Format-Table DeviceID, VolumeName, @{N='TotalGB';E={[math]::Round($_.Size/1GB,1)}}, @{N='LivreGB';E={[math]::Round($_.FreeSpace/1GB,1)}} -AutoSize | Out-String)
    ''
    '--- REDE ---'
    (ipconfig.exe /all)
    ''
    '--- INICIALIZAÇÃO ---'
    (Get-CimInstance Win32_StartupCommand | Format-Table Name, Command -AutoSize | Out-String)
    ''
    '--- ÚLTIMOS 20 ERROS DO SISTEMA ---'
    (Get-WinEvent -LogName System -MaxEvents 20 -FilterXPath '*[System[(Level=1 or Level=2)]]' -ErrorAction SilentlyContinue | Format-Table TimeCreated, Id, ProviderName, Message -Wrap | Out-String)
) | Out-File -FilePath $out -Encoding UTF8
PS1
    ok "Relatório salvo em: ${out_file}"
    aviso "O arquivo contém dados da máquina (hostname, rede e logs). Remova-o após finalizar o atendimento."
}

menu_diagnostico() {
    local opt=""
    while true; do
        desenhar_cabecalho "1. DIAGNÓSTICO E INFORMAÇÕES DO SISTEMA"
        printf "  %s1)%s Resumo completo de Hardware, SO e Chave OEM\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s2)%s Saúde dos Discos (SMART/SSD) e Espaço Livre\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s3)%s Relatório de Saúde da Bateria (Notebook)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s4)%s Listar Programas na Inicialização do Windows\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s5)%s Últimos Erros Críticos (Event Viewer)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s6)%s Exportar Relatório Completo (.txt)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s0)%s Voltar\n" "${C_YELLOW}" "${C_RESET}"
        sublinha
        printf "Escolha: "
        read -r opt || return 0
        case "${opt}" in
            1) diag_resumo_sistema || true; pausar ;;
            2) diag_saude_discos || true; pausar ;;
            3) diag_bateria || true; pausar ;;
            4) diag_inicializacao || true; pausar ;;
            5) diag_erros_criticos || true; pausar ;;
            6) diag_exportar_relatorio || true; pausar ;;
            0) return 0 ;;
            *) aviso "Opção inválida."; pausa_erro_opcao ;;
        esac
    done
}
