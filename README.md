# Inteligência para Contratos e Compromissos Financeiros

Monitoramento com RAG, MCP e agentes de IA, construído no n8n.
Projeto da disciplina Métricas e Monitoramento de Aplicações Low Code (UniFECAF). Autora: Caroline Rodrigues.
Vídeo de apresentação: [inserir link público ou não listado]

Todos os dados são fictícios: empresas, CNPJs, contratos e faturas foram inventados.

## Problema e solução

Uma distribuidora fictícia, com cerca de 80 funcionários e um financeiro de 3 pessoas, guarda contratos em PDF e faturas em lugares diferentes. Renovações automáticas, reajustes acima do contratado, cobranças duplicadas e faturas sem contrato costumam ser percebidos tarde.

A solução:

1. Um contrato novo cai numa pasta do Google Drive.
2. O n8n extrai o texto e o Gemini devolve 11 campos estruturados.
3. O resultado vai para uma **fila de revisão**; uma pessoa aprova ou rejeita pelo Telegram. Só depois de aprovado o contrato entra no inventário.
4. Um **agente** responde ao financeiro: busca cláusulas nos contratos (RAG) e consulta valores, datas e totais no banco (MCP), sempre dizendo a fonte. Sem base suficiente, responde "Informação insuficiente para responder com segurança."
5. Cada execução e cada pergunta do agente são registradas em tabelas de log, e as falhas acionam um workflow de erro.

Regra central: **a IA não faz conta**. Totais, datas e variações saem de views em SQL; o modelo só interpreta e explica.

## Arquitetura

```
PDF no Drive ─► [01] extrai texto ─► Gemini (11 campos) ─► fila_revisao ─► Telegram (aprovar/rejeitar)
                                                                              │ aprovado
                                                                              ▼
                                                                         contratos ─► vínculo com faturas
                                                                              │
PDFs ─► [03] trechos por cláusula ─► embeddings ─► contrato_chunks (pgvector) ─┤
                                                                              ▼
Chat do n8n ─► [06] Agente (Gemini) ─┬─ busca_em_contratos (RAG) ─► contrato_chunks
                                     └─ MCP Client ─► [05] Servidor MCP ─► 6 views SQL ─► Supabase

[02] Tratamento de erros: dispara quando o 01 falha, grava em log_execucoes e avisa no Telegram.
```

| # | Workflow | Função | Principais nós |
|---|---|---|---|
| 01 | Entrada e extração de contratos | Lê o PDF novo, extrai com IA, pede aprovação, grava no inventário | Google Drive Trigger, Extract From File, Information Extractor, Supabase, Telegram (enviar e esperar resposta), If |
| 02 | Tratamento de erros | Registra e avisa quando o 01 falha | Error Trigger, Supabase, Telegram |
| 03 | Ingestão RAG | Divide os contratos por cláusula e grava os embeddings | Google Drive, Extract From File, Code, Embeddings Google Gemini, Supabase Vector Store |
| 04 | Teste de busca RAG | Executa perguntas de teste na base vetorial | Code, Supabase Vector Store |
| 05 | Servidor MCP | Expõe 6 ferramentas de consulta | MCP Server Trigger (Bearer), Supabase como ferramenta |
| 06 | Agente financeiro | Responde no chat, com RAG e MCP, e grava o log | Chat Trigger, AI Agent, Gemini Chat Model, MCP Client Tool, Supabase Vector Store como ferramenta, Supabase |

Ferramentas do servidor MCP: `prazos_dos_contratos`, `duplicidades_de_faturas`, `reajustes_acima_do_teto`, `gasto_por_categoria`, `faturas_sem_contrato` e `metricas_do_sistema`. Cada uma lê uma view do Supabase (`sql/03_views.sql`).

## Tecnologias, modelos e fontes de conhecimento

- **n8n Cloud** (workflows, MCP Server e Client).
- **Gemini 3.5 Flash Lite**: extração dos campos e agente (o contrato 06 foi extraído antes, com o Gemini 3.5 Flash).
- **gemini-embedding-2**, 3072 dimensões: embeddings dos trechos.
- **Supabase** (PostgreSQL com pgvector): dados, logs, views e base vetorial.
- **Google Drive**: entrada dos PDFs. **Telegram**: aprovação e alertas.
- Prompts: extrator em `prompts/extrator.md` e agente em `prompts/agente_v1_v2.md`.
- **Fontes de conhecimento:** 7 contratos em PDF (`data/contratos`), divididos em 49 trechos (7 cláusulas por contrato), e 30 faturas de agosto a novembro de 2026 (`sql/02_faturas_ficticias.sql`).
- Casos plantados: renovação automática perto do prazo (NuvemGest), reajuste acima do teto (TeleNet), fatura duplicada (ClimaFrio) e fatura sem contrato (Gráfica Expressa Rápido).

## Como configurar e executar

**1. Supabase.** Crie um projeto novo e rode no SQL Editor, nesta ordem: `sql/01_tabelas.sql`, `sql/02_faturas_ficticias.sql`, `sql/04_rag.sql` e `sql/03_views.sql`. O `update` no final do `02` só vincula as faturas depois que os contratos forem aprovados; rode-o de novo nessa hora.

**2. Credenciais no n8n** (todas no cofre de credenciais, nunca no código):

| Credencial | O que preencher |
|---|---|
| Supabase | Host = URL do projeto, **sem** `/rest/v1`; chave = secret key |
| Google Drive | conta Google com a pasta dos contratos |
| Google Gemini (PaLM) API | chave de API do Google AI Studio |
| Telegram | token do bot (criado no BotFather) |
| Bearer Auth | token inventado por você, longo e aleatório (protege o servidor MCP) |

**3. Importar os workflows** de `workflows/` (menu do workflow > Import from File), nesta ordem: `02`, `05`, `06`, `01`, `03`, `04`.
- Em cada nó, escolha a credencial e confira o Table Name.
- Nos nós do Telegram, informe o seu Chat ID.
- No `01`, em Settings, escolha o `02` como Error workflow.
- No `05`, troque o campo **Path** do MCP Server Trigger por um valor longo e aleatório (o JSON traz o marcador `SEU_CAMINHO_MCP`).
- No `01` e no `03`, escolha de novo a pasta do Drive (o JSON traz o marcador `ID_DA_PASTA_DO_DRIVE`).
- Publique o `02` e o `05`. Copie a Production URL do MCP Server Trigger para o MCP Client Tool do `06`.
- Em todos os nós do Gemini com modelo de embeddings, use `models/gemini-embedding-2` (campo em modo Expression).

**4. Carregar contratos.** Publique o `01`, suba **um PDF por vez** na pasta do Drive, aprove cada mensagem no Telegram e despublique o `01` ao terminar. O gatilho consulta o Drive a cada 5 minutos.

**5. Montar a base vetorial.** Com os contratos na pasta, rode o `03` uma vez. Para repetir, apague antes: `delete from public.contrato_chunks;`. Confira: `select count(*), count(embedding) from public.contrato_chunks;` deve dar 49 e 49.

**6. Perguntar.** Abra o chat do `06` e use as perguntas de `prompts/agente_v1_v2.md`.

**Cuidados**
- Telegram: sublinhados no texto quebram a formatação; o nome do arquivo é exibido com espaços.
- Gemini: o plano gratuito limita as requisições por dia e por minuto (verifique os limites do seu projeto no AI Studio).
- Google Drive: o gatilho já excedeu o limite de requisições por minuto da API; mantenha o `01` despublicado quando não estiver em uso.

## Evidências

Os prints estão em `docs/prints/`. Os dados são fictícios; os prints foram tirados sem o Chat ID, tokens ou URLs do servidor MCP.

**Exemplo de entrada e saída (workflow 01).** Entrada: `data/contratos/contrato_06_vigiamax.pdf`. Saída extraída pelo Gemini e conferida por uma pessoa:

```json
{
  "fornecedor": "VigiaMax Segurança Eletrônica Ltda.",
  "categoria": "Segurança",
  "valor_mensal": 980,
  "vigencia_inicio": "2026-05-01",
  "vigencia_fim": "2027-04-30",
  "renovacao_automatica": false,
  "prazo_cancelamento_dias": 30,
  "clausula_reajuste": "O valor mensal é fixo durante a vigência, sem reajuste.",
  "multa_rescisao": "Na rescisão antecipada, será devida multa de 2 (duas) mensalidades."
}
```

**Exemplo de pergunta e resposta (workflow 06).** "Há faturas duplicadas?" → ferramenta `duplicidades_de_faturas`: ClimaFrio, fatura `CF-2026-10`, 2 ocorrências, total cobrado R$ 4.400, valor possivelmente indevido R$ 2.200.

![P1 - Canvas do workflow 01](docs/prints/P01-canvas-workflow-01.png)
*P1. Workflow 01: entrada e extração.*

![P2 - Canvas do workflow 02](docs/prints/P02-canvas-workflow-02.png)
*P2. Workflow 02: tratamento de erros.*

![P3 - Canvas do workflow 05](docs/prints/P03-canvas-workflow-05.png)
*P3. Workflow 05: servidor MCP com as 6 ferramentas.*

![P4 - Canvas do workflow 03](docs/prints/P04-canvas-workflow-03.png)
*P4. Workflow 03: ingestão RAG.*

![P5 - Canvas do workflow 06](docs/prints/P05-canvas-workflow-06.png)
*P5. Workflow 06: agente com modelo, MCP Client e busca em contratos.*

![P6 - Mensagem de aprovação](docs/prints/P06-telegram-aprovacao.png)
*P6. Mensagem de aprovação no Telegram, com os campos extraídos.*

![P7 - Fila e contratos](docs/prints/P07-supabase-fila-e-contratos.png)
*P7. Tabelas fila_revisao e contratos no Supabase.*

![P8 - Trechos vetorizados](docs/prints/P08-supabase-contrato-chunks.png)
*P8. Tabela contrato_chunks: 49 trechos com embedding.*

![P9 - Teste de busca](docs/prints/P09-teste-busca-rag.png)
*P9. Saída do workflow 04, com trechos e scores.*

![P10 - Agente: duplicidades](docs/prints/P10-agente-duplicidades.png)
*P10. Agente respondendo sobre duplicidades, com a ferramenta chamada no log.*

![P11 - Agente: fora da base](docs/prints/P11-agente-fora-da-base.png)
*P11. Pergunta fora da base: "Informação insuficiente para responder com segurança."*

![P12 - Agente: métricas](docs/prints/P12-agente-metricas.png)
*P12. Resposta do agente a "Mostre as métricas do sistema."*

![P13 - Log do agente](docs/prints/P13-supabase-log-agente.png)
*P13. Tabela log_agente, com status e avaliação.*

![P14 - Erro](docs/prints/P14-erro-telegram-e-log.png)
*P14. Aviso de erro no Telegram e a linha correspondente em log_execucoes.*

## Indicadores

Saem da view `v_metricas` e valem para 17/12/2026. O agente também os devolve pela ferramenta `metricas_do_sistema`.

| Indicador | Valor |
|---|---|
| Execuções com sucesso (registradas antes do envio ao Telegram) | 9 |
| Execuções com erro | 3 |
| Tempo mediano de processamento | 3.480 ms |
| Contratos aprovados, rejeitados e pendentes | 7, 0 e 0 |
| Taxa de aprovação | 100% (sem rejeições, não mede qualidade) |
| Interações do agente registradas | 24, das quais 12 avaliadas |
| Respostas aprovadas e corrigidas | 10 e 2 |

**Teste do agente (prompt v2, 12 perguntas):** 10 aprovadas e 2 corrigidas. As duas corrigidas: a frase sobre aditivo assinado foi omitida na resposta sobre o teto da TeleNet, e o pedido de cancelar um contrato recebeu só "informação insuficiente", sem explicar que o agente apenas consulta. A avaliação foi feita pela autora, em base pequena e sintética.

**Teste de busca no RAG (5 perguntas):** nas 4 com resposta na base, o trecho esperado veio em 1º lugar, com scores de 0,71 a 0,75; na pergunta fora da base, os scores foram de 0,56 a 0,58.

## Segurança

- Chaves e tokens ficam só no cofre de credenciais do n8n. Antes de publicar um workflow exportado, remova dados fixados (`pinData`) e o Chat ID, e confirme que não há chaves: `grep -n -iE "chatId|pinData|apikey|secret|bearer" workflows/*.json`.
- O banco tem RLS ligada e nenhuma política para usuários anônimos; só a chave secreta (papel `service_role`) lê e grava.
- O servidor MCP exige token Bearer. A URL de produção não deve ser publicada.
- O agente só consulta: não tem permissão de escrita no banco.
- Nenhum contrato entra no inventário sem aprovação humana.

## Limitações conhecidas

- Enviar dois PDFs de uma vez deixou o segundo na fila sem mensagem de aprovação: envie um arquivo por vez.
- A base vetorial é recarregada manualmente (apagar `contrato_chunks` e rodar o `03`).
- A revisão só permite aprovar ou rejeitar; a taxa de correção da extração não é medida. O ramo de rejeição foi montado, mas não foi testado.
- O agente roda no chat do n8n, não no Telegram.
- O cálculo de reajuste acima do teto compara a fatura com o valor mensal do contrato e não considera o mês de aniversário. As views usam a data do servidor do banco, em UTC.
- O registro de erros de gatilho do Drive foi corrigido depois de 116 falhas e não foi testado de novo com uma falha real.
- Não foram feitos testes de injeção de prompt.

## Estrutura do repositório

```
README.md
data/contratos/     7 contratos fictícios em PDF + 1 de demonstração
sql/                tabelas, faturas, views e base vetorial
prompts/            prompt do extrator; System Message do agente (v1 e v2) e perguntas de teste
workflows/          JSON dos workflows 01 a 06, sem dados fixados nem chaves
docs/prints/        evidências (P01 a P14)
```