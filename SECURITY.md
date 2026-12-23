# Política de Segurança e Privacidade

## Escopo

Esta política cobre todos os scripts do repositório **Windows Toolkit** (`manutencao.sh` e módulos em `lib/`).

Por atuar diretamente sobre máquinas Windows — frequentemente com privilégios de Administrador —, vulnerabilidades de injeção de comandos, escalonamento indevido, manipulação insegura de caminhos ou vazamento de dados do cliente são tratadas com prioridade.

## Como reportar uma vulnerabilidade

**Não abra uma Issue pública** para falhas de segurança.

1. Utilize o recurso **Private Vulnerability Reporting** na aba **Security → Advisories** do repositório no GitHub (ou contate diretamente o mantenedor pelo perfil GitHub `Johnzitos`).
2. Inclua na descrição:
   - Arquivo e função afetados;
   - Passos mínimos para reprodução (sem dados reais de clientes);
   - Impacto estimado e, se possível, sugestão de correção.
3. Prazo alvo de resposta inicial: até **5 dias úteis**.

## Dados do usuário/cliente: onde ficam, formato e como remover

O Windows Toolkit **não envia telemetria** e **não armazena banco de dados próprio**. Ainda assim, algumas funções exibem ou gravam dados locais da máquina atendida:

| Função | Dado manipulado | Onde fica | Formato | Como remover |
| :--- | :--- | :--- | :--- | :--- |
| `diag_resumo_sistema` | Hardware, SO e chave OEM | Apenas em tela (`stdout`) | Texto | Limpar terminal (`clear`) |
| `rede_senhas_wifi` | Perfis e senhas Wi-Fi salvas | Apenas em tela (`stdout`) | Texto | Limpar terminal (`clear`) |
| `diag_exportar_relatorio` | `systeminfo`, discos, `ipconfig`, logs | `WT_REPORT_DIR` ou Área de Trabalho (`diagnostico_<HOST>_<DATA>.txt`) | Texto UTF-8 (`.txt`) | Apagar o arquivo manualmente após o atendimento |
| `diag_bateria` | Histórico de ciclos e capacidade | `WT_REPORT_DIR` ou Área de Trabalho (`relatorio_bateria_<DATA>.html`) | HTML | Apagar o arquivo manualmente após o atendimento |
| `backup_drivers` | Drivers exportados da máquina | Pasta escolhida (padrão: `Backup_Drivers_<HOST>`) | `.inf`/`.sys` | Mover para mídia externa e remover cópia temporária |
| `backup_pastas_usuario` | Desktop, Documentos e Imagens | Pasta escolhida pelo técnico | Arquivos originais | Gerenciado pelo técnico na mídia de destino |

### Consulta externa de rede
- A opção `4 → 1` (`rede_info`) faz uma requisição HTTPS de leitura para `WT_IP_CHECK_URL` (padrão: `https://api.ipify.org`) apenas para exibir o IP público. Nenhuma informação local é enviada no corpo da requisição.

### O que nunca publicar no repositório
- Relatórios `diagnostico_*.txt` ou `relatorio_bateria_*.html`
- Backups de drivers ou arquivos de clientes
- Capturas de tela contendo chave OEM, senhas Wi-Fi, IPs públicos ou nomes de clientes
- Arquivos `.env`, chaves privadas (`.key`, `.pem`, `.pfx`) ou logs de atendimento
