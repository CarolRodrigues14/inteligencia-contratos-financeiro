-- 01 - Tabelas principais (rodar no SQL Editor do Supabase)
create table public.contratos (
  id uuid primary key default gen_random_uuid(),
  fornecedor text not null,
  categoria text not null,
  objeto text,
  valor_mensal numeric(12,2) not null,
  vigencia_inicio date not null,
  vigencia_fim date not null,
  renovacao_automatica boolean not null default false,
  prazo_cancelamento_dias integer,
  clausula_reajuste text,
  reajuste_max_pct numeric(5,2),
  multa_rescisao text,
  arquivo_nome text,
  status text not null default 'ativo'
    check (status in ('ativo','encerrado','cancelado')),
  criado_em timestamptz not null default now()
);

create table public.faturas (
  id uuid primary key default gen_random_uuid(),
  fornecedor text not null,
  contrato_id uuid references public.contratos(id) on delete set null,
  numero text,
  competencia date not null,
  valor numeric(12,2) not null,
  vencimento date,
  descricao text,
  arquivo_nome text,
  criado_em timestamptz not null default now()
);

create table public.fila_revisao (
  id uuid primary key default gen_random_uuid(),
  arquivo_nome text not null,
  dados_extraidos jsonb not null,
  status text not null default 'pendente'
    check (status in ('pendente','aprovado','corrigido','rejeitado')),
  dados_finais jsonb,
  campos_corrigidos integer not null default 0,
  revisado_em timestamptz,
  criado_em timestamptz not null default now()
);

create table public.log_execucoes (
  id uuid primary key default gen_random_uuid(),
  workflow text not null,
  etapa text,
  status text not null
    check (status in ('sucesso','erro','fallback')),
  duracao_ms integer,
  mensagem text,
  criado_em timestamptz not null default now()
);

create table public.log_agente (
  id uuid primary key default gen_random_uuid(),
  pergunta text not null,
  ferramentas_usadas text,
  resumo_resposta text,
  status text not null
    check (status in ('respondida','informacao_insuficiente','acao_pendente')),
  avaliacao text
    check (avaliacao in ('aprovada','corrigida')),
  duracao_ms integer,
  criado_em timestamptz not null default now()
);

-- RLS ligada, sem políticas: só a chave secreta (service_role), usada pelo n8n, acessa.
alter table public.contratos enable row level security;
alter table public.faturas enable row level security;
alter table public.fila_revisao enable row level security;
alter table public.log_execucoes enable row level security;
alter table public.log_agente enable row level security;

-- Tabelas novas não ficam acessíveis à API sem permissão explícita.
grant select, insert, update, delete on public.contratos     to service_role;
grant select, insert, update, delete on public.faturas       to service_role;
grant select, insert, update, delete on public.fila_revisao  to service_role;
grant select, insert, update, delete on public.log_execucoes to service_role;
grant select, insert, update, delete on public.log_agente    to service_role;
