# Instalação

## 1. Instalar um terminal Bash no Windows (se ainda não houver)

No **PowerShell** ou **Prompt de Comando** do Windows, instale o Git for Windows (que já inclui o Git Bash):

```powershell
winget install --id Git.Git -e --source winget
```

Alternativamente, baixe o instalador oficial em https://git-scm.com/download/win (ou use MSYS2, Cygwin ou WSL já existentes na máquina).

## 2. Obter o Windows Toolkit

Abra o **Git Bash** (ou o terminal Bash de sua preferência) e clone o repositório:

```bash
git clone https://github.com/Johnzitos/windows-toolkit.git
cd windows-toolkit
chmod +x manutencao.sh tests/run_tests.sh
```

> **Uso portátil (pendrive de técnico):** basta copiar a pasta inteira `windows-toolkit/` (mantendo `manutencao.sh` junto da pasta `lib/`).

## 3. Validar a instalação sem alterar a máquina

Execute o modo de verificação não interativo:

```bash
./manutencao.sh --check
```

Saída esperada:
```text
[OK]    Ambiente validado com sucesso.
  Versão:    0.1.0-beta.1
  Terminal:  Git Bash / MSYS2
  Host:      NOME-DO-PC
  Usuário:   Tecnico
  Privilégio: Administrador
  Unidade:   C:
```

## 4. Executar com privilégios elevados (recomendado)

Para liberar as rotinas marcadas com `[Admin]`, clique com o botão direito no ícone do **Git Bash** ou **Windows Terminal** e selecione **Executar como administrador** antes de rodar `./manutencao.sh`.
