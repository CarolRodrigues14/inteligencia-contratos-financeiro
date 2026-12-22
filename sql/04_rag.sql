-- 04 - Base vetorial (pgvector). Dimensão 3072 = padrão do gemini-embedding-2.
create extension if not exists vector;

create table public.contrato_chunks (
  id bigserial primary key,
  content text not null,
  metadata jsonb not null default '{}',
  embedding vector(3072),
  criado_em timestamptz not null default now()
);

alter table public.contrato_chunks enable row level security;
grant select, insert, update, delete on public.contrato_chunks to service_role;
grant usage, select on all sequences in schema public to service_role;

create or replace function public.match_contrato_chunks (
  query_embedding vector(3072),
  match_count int default null,
  filter jsonb default '{}'
) returns table (id bigint, content text, metadata jsonb, similarity float)
language plpgsql
as $$
#variable_conflict use_column
begin
  return query
  select c.id, c.content, c.metadata,
         1 - (c.embedding <=> query_embedding) as similarity
  from public.contrato_chunks c
  where c.metadata @> filter
  order by c.embedding <=> query_embedding
  limit match_count;
end;
$$;

grant execute on function public.match_contrato_chunks(vector, int, jsonb) to service_role;

-- Para recarregar a base (workflow 03), apague antes para não duplicar:
-- delete from public.contrato_chunks;
