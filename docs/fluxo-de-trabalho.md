# Fluxo de Trabalho

O diagrama abaixo reflete o fluxo real de execução implementado em `manutencao.sh` e `lib/*.sh`:

```mermaid
flowchart TD
    A["Execucao: ./manutencao.sh [args]"] --> B{"Argumento CLI?"}
    B -- "-h / --help" --> H["mostrar_ajuda() -> exit 0"]
    B -- "-v / --version" --> V["Exibir WT_VERSION -> exit 0"]
    B -- "--check" --> CHK["executar_check_ambiente()"]
    B -- "Invalido" --> E1["erro() em stderr -> exit 1"]
    B -- "Nenhum" --> INIT["Registrar traps (EXIT, INT)"]

    CHK --> CHKV{"Config e dependencias OK?"}
    CHKV -- "Nao" --> E2["erro() em stderr -> exit 2"]
    CHKV -- "Sim" --> CHKOUT["Exibir resumo de ambiente -> exit 0"]

    INIT --> VAL["validar_configuracao() + configurar_utf8_console()"]
    VAL --> ENV["detectar_ambiente() + verificar_dependencias_basicas()"]
    ENV -- "Ausente (cmd/ps)" --> E2
    ENV -- "OK" --> ID["verificar_admin() + carregar_identidade_windows() + init_tmp_dir()"]
    ID --> MENU["loop_menu_principal()"]

    MENU --> OPT{"Opcao [0-7]"}
    OPT -- "0 ou EOF" --> FIM["cleanup_runtime() -> exit 0"]
    OPT -- "1" --> M1["lib/diagnostico.sh: menu_diagnostico()"]
    OPT -- "2" --> M2["lib/limpeza.sh: menu_limpeza()"]
    OPT -- "3" --> M3["lib/reparo.sh: menu_reparo()"]
    OPT -- "4" --> M4["lib/rede.sh: menu_rede()"]
    OPT -- "5" --> M5["lib/programas.sh: menu_programas()"]
    OPT -- "6" --> M6["lib/seguranca.sh: menu_seguranca()"]
    OPT -- "7" --> M7["lib/backup_ferramentas.sh: menu_backup_ferramentas()"]
    OPT -- "Outra" --> INV["aviso() -> pausa_erro_opcao()"]

    M1 --> MENU
    M2 --> GUARD["Operacoes sensiveis: exigir_admin() / confirmar()"]
    M3 --> GUARD
    M4 --> GUARD
    M5 --> GUARD
    M6 --> GUARD
    M7 --> GUARD
    GUARD --> MENU
    INV --> MENU
```

## Ciclo de vida de temporários e sinais
- Ao entrar no modo interativo, `manutencao.sh` registra `trap cleanup_runtime EXIT` e `trap tratar_sigint INT`.
- Qualquer saída normal, erro ou `Ctrl+C` (`exit 130`) aciona `cleanup_runtime`, removendo o diretório temporário criado por `mktemp -d`.
