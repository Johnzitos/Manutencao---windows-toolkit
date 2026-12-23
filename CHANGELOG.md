# Changelog

Todas as mudanças relevantes deste projeto são documentadas neste arquivo.

O formato segue [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/) e este projeto adota [Versionamento Semântico (SemVer)](https://semver.org/lang/pt-BR/).

## [Não lançado]

### Planejado
- Validação em campo em Windows 10 22H2 e Windows 11 24H2 nos quatro terminais (Git Bash, MSYS2, Cygwin e WSL).
- Modo de log opcional em arquivo (`WT_LOG_FILE`) para auditoria de atendimentos.
- Exportação de lista de programas instalados para conferência pós-formatação.

## [0.1.0-beta.1] - 2026-12-23

### Adicionado
- Estrutura modular em `lib/` mantendo `manutencao.sh` como ponto de entrada.
- Interface CLI com `--help`, `--version` e `--check`.
- Configuração via variáveis de ambiente (`WT_SYSTEM_DRIVE`, `WT_WINDOWS_DIR`, `WT_REPORT_DIR`, `WT_IP_CHECK_URL`, `WT_PING_HOST`, `WT_DNS_TEST_DOMAIN`, `NO_COLOR`).
- Suíte de testes automatizados em Bash puro (`tests/run_tests.sh`) com simulação (mock) de binários Windows.
- Pipeline de CI no GitHub Actions (`.github/workflows/ci.yml`) com `bash -n`, `shellcheck -x` e testes em ambiente isolado (`env -i`).
- Documentação técnica completa em `docs/`, `README.md`, `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md` e licença `MIT`.

### Alterado
- Modo estrito `set -Eeuo pipefail` e `IFS=$'\n\t'` no ponto de entrada e no executor de testes.
- Passagem de parâmetros para PowerShell via variáveis de ambiente (`WT_PS_*`) e heredocs citados para evitar injeção de comandos e problemas de escape.
- Mensagens de erro e aviso direcionadas para `stderr`.
- Confirmação explícita adicionada ao reinício do `explorer.exe` e tratamento dos códigos de saída `0–7` do `robocopy.exe`.
- Avisos explícitos de privacidade ao exibir chave OEM, senhas Wi-Fi e ao gravar relatórios em disco.

[Não lançado]: https://github.com/Johnzitos/windows-toolkit/compare/v0.1.0-beta.1...HEAD
[0.1.0-beta.1]: https://github.com/Johnzitos/windows-toolkit/releases/tag/v0.1.0-beta.1
