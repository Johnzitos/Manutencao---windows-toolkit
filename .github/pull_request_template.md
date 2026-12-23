## Resumo das alterações
Descreva brevemente o que mudou e por quê.

## Tipo de mudança
- [ ] Correção de bug (`fix`)
- [ ] Nova funcionalidade (`feat`)
- [ ] Refatoração sem mudança de comportamento (`refactor`)
- [ ] Documentação (`docs`)
- [ ] Testes ou CI (`test` / `ci`)

## Checklist obrigatório
- [ ] `bash -n` passa em todos os arquivos `.sh`
- [ ] `shellcheck -x manutencao.sh` e `shellcheck -x tests/run_tests.sh` passam sem warnings
- [ ] `./tests/run_tests.sh` passa em ambiente controlado (`env -i` ou container)
- [ ] Operações destrutivas exigem confirmação explícita
- [ ] Nenhum segredo, caminho pessoal, chave OEM, senha Wi-Fi ou log de cliente foi incluído
- [ ] Documentação (`README.md`, `docs/`, `CHANGELOG.md`) atualizada quando aplicável
