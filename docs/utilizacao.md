# Utilização

## Opções de linha de comando

```bash
./manutencao.sh              # Abre o menu interativo completo
./manutencao.sh --check      # Valida ambiente, dependências e privilégios sem abrir o menu
./manutencao.sh --help       # Exibe ajuda, variáveis de ambiente e códigos de saída
./manutencao.sh --version    # Exibe a versão atual
```

## Códigos de saída

| Código | Significado |
| :---: | :--- |
| `0` | Encerramento normal |
| `1` | Opção CLI inválida ou erro em execução |
| `2` | Dependência obrigatória ausente (`cmd.exe`/`powershell.exe`) ou configuração inválida |
| `130` | Execução interrompida pelo técnico (`Ctrl+C`) |

## Variáveis de ambiente suportadas

Todas são opcionais e possuem padrões seguros:

| Variável | Padrão | Finalidade |
| :--- | :--- | :--- |
| `WT_SYSTEM_DRIVE` | `C:` | Unidade alvo para `CHKDSK`, `Optimize-Volume` e ponto de restauração |
| `WT_WINDOWS_DIR` | `<WT_SYSTEM_DRIVE>\Windows` | Pasta base do Windows para limpeza de Temp, Prefetch, WU e Spooler |
| `WT_REPORT_DIR` | Área de Trabalho do Windows | Diretório onde relatórios `.txt`/`.html` e drivers são salvos |
| `WT_IP_CHECK_URL` | `https://api.ipify.org` | Endpoint HTTPS para consulta de IP público |
| `WT_PING_HOST` | `1.1.1.1` | Host externo usado no teste de conectividade |
| `WT_DNS_TEST_DOMAIN` | `google.com` | Domínio usado no teste de resolução DNS |
| `WT_DNS_CLOUDFLARE_PRIMARY` | `1.1.1.1` | DNS primário na opção Cloudflare |
| `WT_DNS_CLOUDFLARE_SECONDARY` | `1.0.0.1` | DNS secundário na opção Cloudflare |
| `WT_DNS_GOOGLE_PRIMARY` | `8.8.8.8` | DNS primário na opção Google |
| `WT_DNS_GOOGLE_SECONDARY` | `8.8.4.4` | DNS secundário na opção Google |
| `WT_SLEEP_SECONDS` | `1` | Pausa em segundos após opção inválida |
| `NO_COLOR` | *(não definida)* | Quando definida, remove códigos ANSI de cor da saída |

### Exemplo com personalização

```bash
WT_SYSTEM_DRIVE="D:" WT_REPORT_DIR='E:\Atendimentos' ./manutencao.sh
```

## Visão geral dos 7 módulos

1. **Diagnóstico e Informações do Sistema:** resumo de hardware/SO/OEM, saúde de discos e partições, relatório de bateria, inicialização, últimos 15 erros críticos do Event Viewer e exportação completa em `.txt`.
2. **Limpeza e Otimização:** temporários, cache do Windows Update (`[Admin]`), Lixeira, TRIM/Defrag (`[Admin]`), `cleanmgr` e limpeza rápida combinada.
3. **Reparo do Sistema Windows:** `SFC /scannow`, `DISM /RestoreHealth`, combo `DISM + SFC`, `CHKDSK` (somente leitura ou `/f /r` no boot), reset do Spooler de impressão e reinício do `explorer.exe`.
4. **Rede e Conectividade:** `ipconfig /all` + IP público, teste de gateway/ping/DNS, flush DNS, reset completo (Winsock + TCP/IP + DHCP), exibição de senhas Wi-Fi salvas, troca rápida de DNS e `netstat -ano`.
5. **Programas e Atualizações (Winget):** listar atualizações, atualizar tudo, instalar kit técnico, buscar e instalar por nome/ID, desinstalar e abrir Windows Update.
6. **Segurança, Processos e Usuários:** status do Defender, atualização + varredura rápida/completa, top 15 processos por RAM/CPU com encerramento por PID, usuários/admins locais e serviços automáticos parados.
7. **Backup, Drivers e Ferramentas:** exportação de drivers (`DISM`), ponto de restauração, backup `robocopy` de pastas do usuário, atalhos administrativos (`.msc`/`.cpl`) e reinício/UEFI/recuperação/desligamento.
