-- Coloca a cópia nova no lugar da antiga. A antiga fica guardada como perfis_candidatos_antiga.
begin;
alter table public.perfis_candidatos rename to perfis_candidatos_antiga;
alter table public.perfis_candidatos_antiga rename constraint perfis_candidatos_pkey to perfis_candidatos_antiga_pkey;
alter table migracao.perfis_supabase set schema public;
alter table public.perfis_supabase rename to perfis_candidatos;
drop index public.perfis_supabase_id_idx;
alter table public.perfis_candidatos add constraint perfis_candidatos_pkey primary key (id);
create unique index perfis_candidatos_titulo_key on public.perfis_candidatos (titulo_eleitoral);
create index perfis_candidatos_ranking_idx on public.perfis_candidatos (elo_score desc nulls last, matches_count desc nulls last, id);
commit;
analyze public.perfis_candidatos;
