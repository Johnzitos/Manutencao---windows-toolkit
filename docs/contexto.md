# Contexto do Projeto

## Problema resolvido

Durante atendimentos presenciais ou remotos em máquinas Windows 10/11, o técnico de informática repete uma sequência extensa de comandos em ferramentas dispersas (`sfc`, `DISM`, `chkdsk`, `ipconfig`, `netsh`, `powercfg`, `winget`, `robocopy`, PowerShell CIM e consoles `.msc`). Digitar esses comandos manualmente aumenta o tempo de atendimento e o risco de erro de sintaxe ou esquecimento de etapas.

## Proposta do Windows Toolkit

O **Windows Toolkit** centraliza essas rotinas em um menu interativo em **Bash** (`manutencao.sh`), modularizado em `lib/`, projetado exclusivamente para manutenção de sistemas **Windows 10 e Windows 11** a partir de qualquer terminal compatível com Bash no Windows (Git Bash, MSYS2, Cygwin, WSL ou Windows Terminal).

## Decisões arquiteturais

- **Foco exclusivo em Windows:** todos os comandos operam sobre binários nativos do Windows (`.exe`) e cmdlets CIM/PowerShell do sistema, sem tentar emular manutenção Linux.
- **Portabilidade entre terminais Bash no Windows:** exportação explícita de `MSYS_NO_PATHCONV=1` e `MSYS2_ARG_CONV_EXCL="*"` impede que Git Bash/MSYS2 convertam flags como `/scannow` ou `/Online` em caminhos POSIX; uso sistemático da extensão `.exe` garante compatibilidade com WSL.
- **Modularização em `lib/`:** separa núcleo reutilizável (`lib/core.sh`) dos 7 domínios de manutenção, viabilizando testes automatizados isolados com mocks.
- **Segurança por padrão:** parâmetros dinâmicos são passados ao PowerShell via variáveis de ambiente `WT_PS_*` com heredocs citados (`<<'PS1'`), eliminando injeção de código via aspas ou metacaracteres.
