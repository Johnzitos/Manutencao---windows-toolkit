# Windows Toolkit

[![CI](https://github.com/Johnzitos/windows-toolkit/actions/workflows/ci.yml/badge.svg)](https://github.com/Johnzitos/windows-toolkit/actions/workflows/ci.yml)
[![Licença: MIT](https://img.shields.io/badge/Licen%C3%A7a-MIT-blue.svg)](LICENSE)
[![Linguagem: Bash](https://img.shields.io/badge/Linguagem-Bash-4EAA25.svg)](https://www.gnu.org/software/bash/)
[![Plataforma: Windows 10/11](https://img.shields.io/badge/Plataforma-Windows%2010%2F11-0078D6.svg)](docs/requisitos.md)

Canivete suíço em Bash, em formato de menu interativo, para técnicos de informática executarem diagnóstico, limpeza, reparo, rede, gerenciamento de programas, verificação de segurança e backup em máquinas Windows 10 e 11.

> **Estado do projeto:** **Beta (em testes)** — versão `0.1.0-beta.1`. A arquitetura modular, validações e testes automatizados com mocks estão implementados; validação em campo em diferentes builds do Windows 10/11 está em andamento.

## Funcionalidades

- **Diagnóstico do sistema:** resumo de hardware/SO/chave OEM, saúde de discos (SMART/SSD), espaço em partições, relatório de bateria, programas na inicialização, erros críticos do Event Viewer e exportação de relatório `.txt`.
- **Limpeza e otimização:** arquivos temporários, cache do Windows Update (`SoftwareDistribution`), Lixeira, otimização de disco (TRIM/Defrag) e `cleanmgr`.
- **Reparo do Windows:** `SFC /scannow`, `DISM /RestoreHealth`, combo completo, `CHKDSK`, destravamento de fila de impressão (Spooler) e reinício do `explorer.exe`.
- **Rede e conectividade:** `ipconfig /all` + IP público, teste de gateway/ping/DNS, flush DNS, reset completo (Winsock + TCP/IP + DHCP), exibição de senhas Wi-Fi salvas, troca rápida de DNS e `netstat -ano`.
- **Programas e atualizações (`winget`):** listar e atualizar pacotes, kit técnico essencial, busca/instalação, desinstalação e atalho para Windows Update.
- **Segurança, processos e usuários:** status e varredura do Windows Defender, top 15 processos por RAM/CPU com encerramento por PID, usuários/administradores locais e serviços automáticos parados.
- **Backup, drivers e atalhos:** exportação de drivers (`DISM`), ponto de restauração, cópia de pastas do usuário (`robocopy`), atalhos administrativos (`.msc`/`.cpl`) e opções de energia/UEFI/recuperação.

## Requisitos

- **Windows 10 ou Windows 11** com um terminal Bash compatível (**Git Bash**, **MSYS2**, **Cygwin** ou **WSL** com interop ativo).
- `bash` >= 4.0, `cmd.exe` e `powershell.exe` (nativos do Windows).

Para instalar o Git Bash rapidamente no Windows via Winget:

```powershell
winget install --id Git.Git -e --source winget
```

Detalhes completos de binários nativos e privilégios em [docs/requisitos.md](docs/requisitos.md).

## Início rápido

No **Git Bash** (preferencialmente aberto como **Administrador**):

```bash
git clone https://github.com/Johnzitos/windows-toolkit.git
cd windows-toolkit
chmod +x manutencao.sh tests/run_tests.sh
./manutencao.sh --check
./manutencao.sh
```

Para personalizar unidade ou pasta de relatórios sem editar código:

```bash
WT_SYSTEM_DRIVE="C:" WT_REPORT_DIR='D:\Atendimento' ./manutencao.sh
```

## Estrutura do repositório

```text
.
├── manutencao.sh                     # Ponto de entrada (CLI e menu principal)
├── lib/                              # Módulos reutilizáveis por domínio
│   ├── core.sh                       # Interface, logs, validações e wrappers Windows
│   ├── diagnostico.sh                # Módulo 1: hardware, discos, bateria e relatórios
│   ├── limpeza.sh                    # Módulo 2: temporários, Windows Update, Lixeira e TRIM
│   ├── reparo.sh                     # Módulo 3: SFC, DISM, CHKDSK, Spooler e Explorer
│   ├── rede.sh                       # Módulo 4: IP, conectividade, reset, Wi-Fi e DNS
│   ├── programas.sh                  # Módulo 5: Winget e Windows Update
│   ├── seguranca.sh                  # Módulo 6: Defender, processos, usuários e serviços
│   └── backup_ferramentas.sh         # Módulo 7: drivers, restauração, robocopy e atalhos
├── docs/                             # Documentação detalhada em português
├── tests/                            # Testes automatizados com mocks (sem Windows real)
├── .github/                          # Workflow de CI e templates de Issue/PR
├── CHANGELOG.md                      # Histórico de versões (Keep a Changelog + SemVer)
├── CONTRIBUTING.md                   # Guia de contribuição e padrões
├── SECURITY.md                       # Política de segurança e privacidade de dados
├── CODE_OF_CONDUCT.md                # Código de conduta
└── LICENSE                           # Licença MIT
```

## Documentação detalhada

- [Contexto e arquitetura](docs/contexto.md)
- [Vantagens operacionais](docs/vantagens.md)
- [Requisitos completos](docs/requisitos.md)
- [Guia de instalação](docs/instalacao.md)
- [Guia de utilização, flags e variáveis](docs/utilizacao.md)
- [Fluxo de trabalho (Mermaid)](docs/fluxo-de-trabalho.md)
- [Problemas comuns (sintoma → causa → solução)](docs/problemas-comuns.md)

## Testes

A suíte de testes simula (`mock`) todos os binários Windows em diretórios temporários (`mktemp`), não altera dados do usuário e não requer privilégios.

### Execução local em ambiente controlado (`env -i`)

```bash
env -i PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" \
  TMPDIR="/tmp" \
  bash ./tests/run_tests.sh
```

### Execução isolada via Docker

```bash
# Testes automatizados em container Bash limpo
docker run --rm -v "$PWD:/work" -w /work bash:5.2 bash ./tests/run_tests.sh

# Análise estática com ShellCheck
docker run --rm -v "$PWD:/mnt" -w /mnt koalaman/shellcheck:stable -x manutencao.sh tests/run_tests.sh
```

### O que o CI executa (`.github/workflows/ci.yml`)
A cada `push` e `pull request` na branch `main`, o GitHub Actions valida:
1. Sintaxe de todos os scripts (`bash -n`).
2. Análise estática sem warnings (`shellcheck -x manutencao.sh` e `shellcheck -x tests/run_tests.sh`).
3. Suíte completa `./tests/run_tests.sh` em ambiente limpo (`env -i`).

## Segurança e privacidade

- O projeto não coleta telemetria nem mantém banco de dados próprio.
- Algumas rotinas exibem dados sensíveis da máquina atendida (chave OEM e senhas Wi-Fi em tela) ou gravam relatórios (`diagnostico_*.txt`, `relatorio_bateria_*.html`) na pasta configurada. **Nunca publique** relatórios, backups, chaves, logs ou capturas de tela de clientes no repositório.
- O `.gitignore` bloqueia relatórios, backups, `.env`, chaves privadas, bancos e temporários.
- Consulte [SECURITY.md](SECURITY.md) para o mapeamento completo de dados, remoção pós-atendimento e reporte de vulnerabilidades.

## Roteiro

- [x] Modularização em `lib/` mantendo `manutencao.sh` como entrypoint
- [x] Interface CLI (`--help`, `--version`, `--check`) e parametrização via `WT_*`
- [x] Suíte de testes automatizados com mocks e pipeline de CI
- [ ] Validação em campo em Windows 10 22H2 e Windows 11 24H2 (Git Bash, MSYS2, Cygwin, WSL)
- [ ] Modo de log opcional em arquivo (`WT_LOG_FILE`) para registro de atendimentos
- [ ] Exportação de inventário de aplicativos instalados (`winget export`)

## Como contribuir e licença

Veja as diretrizes de ambiente, testes, Conventional Commits e checklist de PR em [CONTRIBUTING.md](CONTRIBUTING.md).

Distribuído sob a licença **MIT**. Consulte [LICENSE](LICENSE) para detalhes.
# Manutencao---windows-toolkit
