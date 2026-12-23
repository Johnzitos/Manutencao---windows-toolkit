#!/usr/bin/env bash
# ==============================================================================
# Biblioteca: lib/rede.sh
# Descrição:  Módulo 4 — Diagnóstico e manutenção de rede, DNS, Winsock/TCP-IP,
#             senhas Wi-Fi salvas e conexões ativas.
# Uso:        Carregado via `source` por manutencao.sh.
# Dependências: lib/core.sh, ipconfig.exe, netsh.exe, netstat.exe, ping.exe,
#               powershell.exe, awk.
# Variáveis de ambiente:
#   WT_IP_CHECK_URL, WT_PING_HOST, WT_DNS_TEST_DOMAIN,
#   WT_DNS_CLOUDFLARE_PRIMARY, WT_DNS_CLOUDFLARE_SECONDARY,
#   WT_DNS_GOOGLE_PRIMARY, WT_DNS_GOOGLE_SECONDARY.
# Códigos de saída: 0 = sucesso | 1 = cancelado/sem privilégio | 2 = comando ausente.
# ==============================================================================

rede_info() {
    verificar_comando "ipconfig.exe" || return 2
    info "Configurações de adaptadores de rede:"
    ipconfig.exe /all
    sublinha
    info "Consultando IP Público (${WT_IP_CHECK_URL})..."
    WT_PS_IP_URL="${WT_IP_CHECK_URL}" run_ps <<'PS1'
try {
    $ip = Invoke-RestMethod -Uri $env:WT_PS_IP_URL -TimeoutSec 5
    Write-Host "IP Público: $ip" -ForegroundColor Green
} catch {
    Write-Host "Não foi possível obter IP público (sem internet ou bloqueado)." -ForegroundColor Yellow
}
PS1
}

rede_testar() {
    info "Testando conectividade..."
    WT_PS_PING_HOST="${WT_PING_HOST}" WT_PS_DNS_DOMAIN="${WT_DNS_TEST_DOMAIN}" run_ps <<'PS1'
$gw = (Get-NetRoute -DestinationPrefix "0.0.0.0/0" -ErrorAction SilentlyContinue | Sort-Object RouteMetric | Select-Object -First 1).NextHop
if ($gw) {
    Write-Host "`n[1/3] Ping Gateway ($gw):" -ForegroundColor Cyan
    ping.exe -n 2 $gw
}
Write-Host ("`n[2/3] Ping Internet ({0}):" -f $env:WT_PS_PING_HOST) -ForegroundColor Cyan
ping.exe -n 3 $env:WT_PS_PING_HOST
Write-Host ("`n[3/3] Teste de Resolução DNS ({0}):" -f $env:WT_PS_DNS_DOMAIN) -ForegroundColor Cyan
Resolve-DnsName $env:WT_PS_DNS_DOMAIN -QuickTimeout -ErrorAction SilentlyContinue |
    Select-Object Name, Type, IPAddress | Format-Table -AutoSize
PS1
}

rede_flush_dns() {
    verificar_comando "ipconfig.exe" || return 2
    info "Limpando cache DNS..."
    ipconfig.exe /flushdns
}

rede_reset_completo() {
    exigir_admin || return 1
    verificar_comando "ipconfig.exe" || return 2
    verificar_comando "netsh.exe" || return 2
    if ! confirmar "Executar reset completo de rede (DNS, Winsock, TCP/IP)? Pode derrubar a conexão atual."; then
        return 1
    fi
    info "Limpando cache DNS..."
    ipconfig.exe /flushdns
    info "Resetando Winsock e pilha TCP/IP..."
    netsh.exe winsock reset
    netsh.exe int ip reset
    info "Renovando concessão DHCP..."
    ipconfig.exe /release >/dev/null 2>&1 || true
    ipconfig.exe /renew >/dev/null 2>&1 || true
    ok "Reset de rede concluído. Recomenda-se reiniciar o computador."
}

rede_senhas_wifi() {
    verificar_comando "netsh.exe" || return 2
    aviso "Atenção: as senhas das redes Wi-Fi salvas serão exibidas em texto claro no terminal."
    info "Recuperando perfis e senhas Wi-Fi salvas neste computador..."
    run_ps <<'PS1'
$out = netsh.exe wlan show profiles 2>&1
$profiles = $out | ForEach-Object {
    if ($_ -match ":\s+(.+)$" -and $_ -match "(All User Profile|Todos os Perfis de Usu)") {
        $matches[1].Trim()
    }
}
if (-not $profiles) {
    Write-Host "Nenhum perfil Wi-Fi encontrado ou serviço WLAN inativo." -ForegroundColor Yellow
    return
}
$results = foreach ($p in $profiles) {
    $detail = netsh.exe wlan show profile name="$p" key=clear 2>&1
    $passLine = $detail | Where-Object { $_ -match "(Key Content|Conte.do da Chave)" } | Select-Object -First 1
    $pass = if ($passLine -match ":\s*(.*)$") { $matches[1].Trim() } else { "(Aberta / Sem chave)" }
    [PSCustomObject]@{ Rede_WiFi = $p; Senha = $pass }
}
$results | Format-Table -AutoSize
PS1
}

rede_trocar_dns() {
    exigir_admin || return 1
    info "Adaptadores ativos:"
    run_ps <<'PS1'
Get-NetAdapter | Where-Object Status -eq "Up" |
    Select-Object Name, InterfaceDescription, LinkSpeed | Format-Table -AutoSize
PS1

    local iface="" dns_opt=""
    printf "Digite o nome exato do adaptador (ex: Wi-Fi ou Ethernet): "
    read -r iface || return 0
    if [[ -z "${iface}" ]]; then
        aviso "Nenhum adaptador informado."
        return 1
    fi

    printf "  1) Cloudflare (%s / %s)\n" "${WT_DNS_CLOUDFLARE_PRIMARY}" "${WT_DNS_CLOUDFLARE_SECONDARY}"
    printf "  2) Google (%s / %s)\n" "${WT_DNS_GOOGLE_PRIMARY}" "${WT_DNS_GOOGLE_SECONDARY}"
    printf "  3) Automático (DHCP)\n"
    printf "Escolha: "
    read -r dns_opt || return 0

    case "${dns_opt}" in
        1)
            WT_PS_IFACE="${iface}" \
            WT_PS_DNS1="${WT_DNS_CLOUDFLARE_PRIMARY}" \
            WT_PS_DNS2="${WT_DNS_CLOUDFLARE_SECONDARY}" \
            run_ps <<'PS1'
Set-DnsClientServerAddress -InterfaceAlias $env:WT_PS_IFACE -ServerAddresses ($env:WT_PS_DNS1, $env:WT_PS_DNS2)
PS1
            ok "DNS alterado para Cloudflare."
            ;;
        2)
            WT_PS_IFACE="${iface}" \
            WT_PS_DNS1="${WT_DNS_GOOGLE_PRIMARY}" \
            WT_PS_DNS2="${WT_DNS_GOOGLE_SECONDARY}" \
            run_ps <<'PS1'
Set-DnsClientServerAddress -InterfaceAlias $env:WT_PS_IFACE -ServerAddresses ($env:WT_PS_DNS1, $env:WT_PS_DNS2)
PS1
            ok "DNS alterado para Google."
            ;;
        3)
            WT_PS_IFACE="${iface}" run_ps <<'PS1'
Set-DnsClientServerAddress -InterfaceAlias $env:WT_PS_IFACE -ResetServerAddresses
PS1
            ok "DNS restaurado para DHCP."
            ;;
        *)
            aviso "Opção inválida."
            return 1
            ;;
    esac
}

rede_conexoes() {
    verificar_comando "netstat.exe" || return 2
    info "Primeiras 45 conexões e portas ativas (netstat -ano):"
    netstat.exe -ano | awk 'NR <= 45'
}

menu_rede() {
    local opt=""
    while true; do
        desenhar_cabecalho "4. REDE E CONECTIVIDADE"
        printf "  %s1)%s Exibir IP, MAC, DNS e IP Público\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s2)%s Testar Conectividade (Gateway, Internet e DNS)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s3)%s Limpar Cache DNS (ipconfig /flushdns)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s4)%s Reset Completo de Rede (DNS + Winsock + TCP/IP) [Admin]\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s5)%s Exibir Senhas de Redes Wi-Fi Salvas\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s6)%s Alterar DNS de um Adaptador [Admin]\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s7)%s Listar Conexões e Portas Abertas (netstat -ano)\n" "${C_CYAN}" "${C_RESET}"
        printf "  %s0)%s Voltar\n" "${C_YELLOW}" "${C_RESET}"
        sublinha
        printf "Escolha: "
        read -r opt || return 0
        case "${opt}" in
            1) rede_info || true; pausar ;;
            2) rede_testar || true; pausar ;;
            3) rede_flush_dns || true; pausar ;;
            4) rede_reset_completo || true; pausar ;;
            5) rede_senhas_wifi || true; pausar ;;
            6) rede_trocar_dns || true; pausar ;;
            7) rede_conexoes || true; pausar ;;
            0) return 0 ;;
            *) aviso "Opção inválida."; pausa_erro_opcao ;;
        esac
    done
}
