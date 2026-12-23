# Problemas Comuns

Formato: **Sintoma → Causa → Solução**.

---

## 1. `Dependências obrigatórias ausentes no PATH: cmd.exe powershell.exe`
- **Sintoma:** o script encerra imediatamente com código `2` ao rodar `./manutencao.sh` ou `--check`.
- **Causa:** execução em ambiente Linux nativo (sem Windows), ou em WSL com interoperabilidade Windows desativada (`interop.enabled=false` em `/etc/wsl.conf`), ou `System32` ausente no `PATH`.
- **Solução:** execute em um terminal Windows (Git Bash, MSYS2, Cygwin ou WSL com interop ativo). No WSL, verifique `/etc/wsl.conf` e garanta que `/mnt/c/Windows/System32` e `/mnt/c/Windows/System32/WindowsPowerShell/v1.0` estejam no `PATH`.

## 2. `Esta operação requer privilégios de Administrador`
- **Sintoma:** funções marcadas com `[Admin]` (SFC, DISM, CHKDSK, cache do Windows Update, DNS, drivers, UEFI) exibem aviso e retornam sem executar.
- **Causa:** o terminal foi aberto em nível de usuário padrão (UAC não elevado).
- **Solução:** feche o terminal, clique com o botão direito no **Git Bash** / **Windows Terminal** e selecione **Executar como administrador**.

## 3. `winget.exe não encontrado neste Windows`
- **Sintoma:** opções do módulo 5 retornam código `2` informando ausência do `winget.exe`.
- **Causa:** instalações antigas do Windows 10, edições LTSC ou perfis sem o pacote *App Installer* atualizado.
- **Solução:** atualize o **Instalador de Aplicativo** pela Microsoft Store ou instale o `.msixbundle` oficial em https://github.com/microsoft/winget-cli/releases.

## 4. `erro de sintaxe` ou `\r: comando não encontrado` ao executar `.sh`
- **Sintoma:** Bash falha na primeira linha (`#!/usr/bin/env bash\r`) ou acusa erros estranhos após editar o script no Windows.
- **Causa:** o arquivo foi salvo com quebras de linha CRLF (`\r\n`) em vez de LF (`\n`).
- **Solução:** configure o Git com `git config core.autocrlf input` e converta o arquivo com `sed -i 's/\r$//' manutencao.sh lib/*.sh`. O arquivo `.editorconfig` do repositório já define `end_of_line = lf` para `*.sh`.

## 5. Caracteres acentuados corrompidos na saída de comandos nativos
- **Sintoma:** saídas de `ipconfig.exe` ou `netsh.exe` aparecem com símbolos trocados em terminais antigos (`conhost`).
- **Causa:** página de código do console herdada em CP850/CP1252 ou fonte sem suporte UTF-8.
- **Solução:** prefira o **Windows Terminal** ou **Git Bash (Mintty)** configurado para UTF-8. O script já executa `chcp.com 65001` e define `[Console]::OutputEncoding = [System.Text.Encoding]::UTF8` no PowerShell.

## 6. `diag_bateria` retorna aviso de falha
- **Sintoma:** a opção `1 → 3` informa que não foi possível gerar o relatório de bateria.
- **Causa:** o computador atendido é um desktop sem bateria ou sem driver ACPI de bateria.
- **Solução:** comportamento esperado em desktops; o relatório aplica-se apenas a notebooks/dispositivos com bateria.

## 7. `backup_ponto_restauracao` não cria ponto imediato
- **Sintoma:** o Windows informa que já existe um ponto de restauração criado nas últimas 24 horas.
- **Causa:** limitação nativa do Windows (`SystemRestorePointCreationFrequency`), que bloqueia múltiplos pontos automáticos em menos de 24 horas.
- **Solução:** comportamento nativo do Windows; verifique os pontos existentes via `sysdm.cpl` (Proteção do Sistema).
