-- 03 - Views que calculam as respostas (a IA não faz conta: só lê estas views via MCP)
create or replace view public.v_contratos_prazos
with (security_invoker = true) as
select c.id as contrato_id, c.fornecedor, c.categoria, c.valor_mensal,
       c.vigencia_fim, c.renovacao_automatica, c.prazo_cancelamento_dias,
       (c.vigencia_fim - c.prazo_cancelamento_dias) as prazo_final_cancelamento,
       ((c.vigencia_fim - c.prazo_cancelamento_dias) - current_date) as dias_para_cancelar,
       (c.vigencia_fim - current_date) as dias_para_fim
from public.contratos c
where c.status = 'ativo';

create or replace view public.v_duplicidades
with (security_invoker = true) as
select f.fornecedor, f.numero, f.competencia, f.valor,
       count(*) as ocorrencias,
       sum(f.valor) as total_cobrado,
       sum(f.valor) - min(f.valor) as valor_possivelmente_indevido
from public.faturas f
group by f.fornecedor, f.numero, f.competencia, f.valor
having count(*) > 1;

create or replace view public.v_reajustes_acima_do_teto
with (security_invoker = true) as
select f.fornecedor, f.numero, f.competencia,
       f.valor as valor_faturado,
       c.valor_mensal as valor_contratado,
       c.reajuste_max_pct,
       round(c.valor_mensal * (1 + coalesce(c.reajuste_max_pct, 0) / 100), 2) as valor_maximo_previsto,
       round((f.valor - c.valor_mensal) / c.valor_mensal * 100, 2) as variacao_pct
from public.faturas f
join public.contratos c on c.id = f.contrato_id
where f.valor > round(c.valor_mensal * (1 + coalesce(c.reajuste_max_pct, 0) / 100), 2);

create or replace view public.v_gasto_por_categoria
with (security_invoker = true) as
select coalesce(c.categoria, 'Sem contrato') as categoria,
       f.competencia,
       sum(f.valor) as total_faturado,
       count(*) as qtd_faturas,
       count(*) - count(distinct f.fornecedor || f.numero) as faturas_repetidas
from public.faturas f
left join public.contratos c on c.id = f.contrato_id
group by coalesce(c.categoria, 'Sem contrato'), f.competencia;

create or replace view public.v_faturas_sem_contrato
with (security_invoker = true) as
select f.fornecedor, f.numero, f.competencia, f.valor, f.vencimento, f.descricao
from public.faturas f
where f.contrato_id is null;

create or replace view public.v_metricas
with (security_invoker = true) as
select 'execucoes_com_sucesso' as indicador, count(*)::numeric as valor
  from public.log_execucoes where status = 'sucesso'
union all
select 'execucoes_com_erro', count(*)::numeric
  from public.log_execucoes where status = 'erro'
union all
select 'tempo_mediano_processamento_ms',
       round(percentile_cont(0.5) within group (order by duracao_ms))::numeric
  from public.log_execucoes where status = 'sucesso' and duracao_ms is not null
union all
select 'contratos_aprovados', count(*)::numeric from public.fila_revisao where status = 'aprovado'
union all
select 'contratos_rejeitados', count(*)::numeric from public.fila_revisao where status = 'rejeitado'
union all
select 'contratos_pendentes', count(*)::numeric from public.fila_revisao where status = 'pendente'
union all
select 'taxa_aprovacao_pct',
       round(100.0 * count(*) filter (where status = 'aprovado')
             / nullif(count(*) filter (where status in ('aprovado','rejeitado')), 0), 1)
  from public.fila_revisao
union all
select 'interacoes_agente_total', count(*)::numeric from public.log_agente
union all
select 'interacoes_informacao_insuficiente', count(*)::numeric
  from public.log_agente where status = 'informacao_insuficiente'
union all
select 'respostas_aprovadas', count(*)::numeric from public.log_agente where avaliacao = 'aprovada'
union all
select 'respostas_corrigidas', count(*)::numeric from public.log_agente where avaliacao = 'corrigida';

grant select on public.v_contratos_prazos, public.v_duplicidades,
  public.v_reajustes_acima_do_teto, public.v_gasto_por_categoria,
  public.v_faturas_sem_contrato, public.v_metricas to service_role;
