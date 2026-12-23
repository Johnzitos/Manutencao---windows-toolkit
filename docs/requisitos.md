# Requisitos

## Sistema operacional alvo
- **Windows 10** (recomendado 22H2 ou superior) ou **Windows 11**.

## Terminal Bash compatível no Windows (escolha um)
- **Git for Windows (Git Bash)** — opção mais rápida para pendrive/kit de técnico.
- **MSYS2** (`bash` >= 4.0).
- **Cygwin** (`bash` >= 4.0).
- **WSL / WSL2** com interoperabilidade de binários Windows habilitada (padrão no WSL).

## Dependências de execução

### Obrigatórias (validadas na inicialização)
- `bash` >= 4.0
- `cmd.exe` (nativo do Windows)
- `powershell.exe` — Windows PowerShell 5.1+ (nativo do Windows)
- Utilitários POSIX básicos do terminal: `uname`, `grep`, `tr`, `date`, `awk`, `mktemp`.

### Sob demanda (nativas do Windows, verificadas por módulo)
- **Diagnóstico:** `powercfg.exe`, `systeminfo.exe`, `ipconfig.exe`
- **Reparo:** `sfc.exe`, `DISM.exe`, `chkdsk.exe`, `taskkill.exe`
- **Rede:** `ipconfig.exe`, `netsh.exe`, `netstat.exe`, `ping.exe`
- **Programas:** `winget.exe` (Instalador de Aplicativo da Microsoft Store)
- **Segurança e Backup:** `net.exe`, `whoami.exe`, `robocopy.exe`, `shutdown.exe`

## Privilégios
- **Usuário padrão:** diagnóstico geral, limpeza de temporários do usuário, Lixeira, testes de rede, listagem Winget, status do Defender e atalhos de visualização.
- **Administrador (terminal aberto com "Executar como administrador"):** cache do Windows Update, otimização de disco (`Optimize-Volume`), `SFC`, `DISM`, `CHKDSK`, reset de Spooler, reset completo de rede, alteração de DNS, backup de drivers, ponto de restauração e reinício para UEFI/BIOS.

## Dependências de desenvolvimento e testes (ambiente controlado)
- `bash` >= 4.0 (para `./tests/run_tests.sh`)
- `shellcheck` (local ou via container Docker `koalaman/shellcheck:stable`)
- `docker` (opcional, para executar lint e testes em containers isolados)
