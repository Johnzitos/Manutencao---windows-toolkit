# Vantagens Operacionais

## Padronização de atendimento
- Reúne diagnóstico, limpeza, reparo, rede, instalação de pacotes, segurança e backup em uma única interface de menu.
- Reduz variação entre atendimentos feitos por técnicos diferentes.

## Compatibilidade entre terminais Windows
- Funciona no **Git Bash**, **MSYS2**, **Cygwin**, **WSL** (com interoperabilidade Windows ativa) e **Windows Terminal** sem alterar comandos manualmente.
- Detecção de privilégios via `net.exe session` e SIDs bem conhecidos (`S-1-16-12288` / `S-1-16-16384`), independente do idioma do Windows (PT-BR, EN-US, etc.).
- Extração de perfis e senhas Wi-Fi compatível com saídas em português e inglês do `netsh.exe`.

## Segurança durante a manutenção
- Ações destrutivas ou disruptivas (limpeza de arquivos, reset de rede, reinício do Explorer, encerramento de PID, `chkdsk /f /r`, backup e energia) exigem confirmação explícita `[s/N]`.
- Valida privilégio de Administrador antes de executar tarefas elevadas, evitando falhas parciais no meio da rotina.
- Exibe avisos claros quando informações sensíveis (chave OEM, senhas Wi-Fi, relatórios em disco) são apresentadas ou salvas.

## Manutenibilidade e confiança
- Código modularizado, verificado com `bash -n` e `shellcheck -x`.
- Suíte de testes automatizados com mocks que valida cada módulo em ambiente controlado (`env -i` ou Docker) sem tocar em máquinas reais.
