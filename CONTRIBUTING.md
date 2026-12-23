# Contribuindo com o Windows Toolkit

Contribuições são bem-vindas, desde correções de texto até novos utilitários de manutenção Windows.

## 1. Configuração do ambiente

Clone o repositório e torne os executáveis prontos:

```bash
git clone https://github.com/Johnzitos/windows-toolkit.git
cd windows-toolkit
chmod +x manutencao.sh tests/run_tests.sh
```

Ferramentas recomendadas para desenvolvimento:
- `bash` >= 4.0
- `shellcheck` (local ou via Docker: `docker run --rm -v "$PWD:/mnt" -w /mnt koalaman/shellcheck:stable -x manutencao.sh tests/run_tests.sh`)
- `shfmt` (opcional, para conferência de formatação)
- Ambiente Windows 10/11 (VM ou máquina física de testes) para validar comportamentos reais de binários nativos.

## 2. Padrões de código

- Shebang `#!/usr/bin/env bash` e modo estrito (`set -Eeuo pipefail`, `IFS=$'\n\t'`) em scripts executáveis.
- Todas as variáveis entre aspas duplas (`"${var}"`).
- Funções pequenas em `snake_case`, variáveis locais com `local` (sem combinar `local` com subshell na mesma linha).
- Nenhuma credencial, caminho pessoal, UUID ou letra de unidade fixa no código; use variáveis de ambiente `WT_*`.
- Passar dados dinâmicos para PowerShell via variáveis de ambiente `WT_PS_*` com heredoc citado (`<<'PS1'`), nunca interpolando strings não confiáveis.
- Operações destrutivas devem exigir confirmação com `confirmar` e, quando necessário, checar `exigir_admin`.
- Mensagens ao usuário em português do Brasil; erros e avisos sempre em `stderr` (`erro`, `aviso`).
- Zero warnings em `shellcheck -x`. Qualquer `# shellcheck disable=` precisa de justificativa explícita em comentário.

## 3. Como rodar verificações e testes

### Verificação de sintaxe
```bash
bash -n manutencao.sh lib/*.sh tests/*.sh tests/helpers/*.sh
```

### ShellCheck (local ou via Docker)
```bash
# Local
shellcheck -x manutencao.sh tests/run_tests.sh

# Via Docker (ambiente controlado)
docker run --rm -v "$PWD:/mnt" -w /mnt koalaman/shellcheck:stable -x manutencao.sh tests/run_tests.sh
```

### Testes automatizados em ambiente controlado (`env -i` ou Docker)
```bash
# Ambiente limpo local (sem herdar variáveis pessoais)
env -i PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" \
  TMPDIR="/tmp" \
  bash ./tests/run_tests.sh

# Em container Bash isolado (Docker)
docker run --rm -v "$PWD:/work" -w /work bash:5.2 bash ./tests/run_tests.sh
```

Toda nova função crítica deve incluir ao menos um teste de **sucesso** e um de **falha** em `tests/` usando os mocks de `tests/helpers/mocks.sh`.

## 4. Padrão de commits

Utilizamos [Conventional Commits](https://www.conventionalcommits.org/pt-br/v1.0.0/):

- `feat:` nova funcionalidade (ex.: `feat(rede): adicionar teste de rota com tracert`)
- `fix:` correção de bug (ex.: `fix(backup): tratar código de retorno 1 do robocopy`)
- `refactor:` refatoração sem mudança de comportamento
- `docs:` alterações de documentação
- `test:` inclusão ou ajuste de testes
- `ci:` ajustes em workflows do GitHub Actions
- `chore:` tarefas de manutenção e configuração

Mantenha commits pequenos e atômicos.

## 5. Checklist do Pull Request

Antes de abrir um PR, confirme:
- [ ] `bash -n` sem erros em todos os `.sh`
- [ ] `shellcheck -x` sem warnings
- [ ] `./tests/run_tests.sh` passando integralmente em ambiente controlado
- [ ] Documentação atualizada (`README.md`, `docs/` e `CHANGELOG.md`)
- [ ] Nenhum dado sensível ou artefato temporário versionado
