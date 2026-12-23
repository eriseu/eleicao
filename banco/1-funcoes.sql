-- Funções e acesso restrito do site no Postgres do VPS.
-- O site (politica_site) só executa estas funções: não lê nem altera tabelas diretamente.
begin;
do $$ begin
  if not exists (select 1 from pg_roles where rolname='politica_dono') then create role politica_dono nologin; end if;
  if not exists (select 1 from pg_roles where rolname='politica_site') then create role politica_site nologin; end if;
end $$;
alter role politica_site set statement_timeout='8s';
create schema if not exists site;
revoke all on schema site from public;
grant usage on schema site to politica_site, politica_dono;
grant usage on schema public to politica_dono;
grant select (id,nome_completo,elo_score,matches_count,genero,cor_raca,nome_social,data_nascimento),
      update (elo_score,matches_count) on public.perfis_candidatos to politica_dono;
grant select (perfil_id,uf,cargo,municipio) on public.candidaturas to politica_dono;

-- Uma página do ranking da região. Com destaque presente na lista, devolve a página dele.
create or replace function site.ranking(p_uf text, p_cargos text[], p_municipio text, p_limite int, p_pagina int, p_destaque uuid default null)
returns table (id uuid, nome_completo text, elo_score int, matches_count int, pagina int, total bigint)
language plpgsql stable security definer set search_path = ''
set plan_cache_mode = force_custom_plan set random_page_cost = 1.1 set jit = off as $$
#variable_conflict use_column
begin return query
  with ids as materialized (
    select distinct c.perfil_id::uuid as id from public.candidaturas c
    where (upper(p_uf)='BR' or c.uf=upper(p_uf)) and c.cargo = any(p_cargos)
      and (coalesce(trim(p_municipio),'')='' or trim(upper(c.municipio))=trim(upper(p_municipio)))
  ), ordenado as materialized (
    select p.id, p.nome_completo, p.elo_score, p.matches_count,
      row_number() over (order by p.elo_score desc nulls last, p.matches_count desc nulls last, p.id) - 1 as pos,
      count(*) over () as total
    from ids join public.perfis_candidatos p using (id)
  ), pag as (
    select coalesce((select o.pos/p_limite from ordenado o where o.id=p_destaque), greatest(p_pagina,0))::int as n
  )
  select o.id, o.nome_completo, o.elo_score, o.matches_count, pag.n, o.total
  from ordenado o cross join pag
  where o.pos >= pag.n::bigint*p_limite and o.pos < (pag.n::bigint+1)*p_limite order by o.pos;
end $$;

-- Idade já calculada; a data de nascimento nunca sai do banco.
create or replace function site.perfil(p_id uuid)
returns table (id uuid, nome_completo text, elo_score int, matches_count int, genero text, cor_raca text, nome_social text, idade int)
language sql stable security definer set search_path = '' as $$
  select p.id, p.nome_completo, p.elo_score, p.matches_count, p.genero::text, p.cor_raca::text, p.nome_social::text,
         extract(year from age(current_date, p.data_nascimento))::int
  from public.perfis_candidatos p where p.id = p_id
$$;

-- Mesmo cálculo do Supabase. Única diferença: trava as duas linhas, para votos simultâneos não se anularem.
create or replace function site.registrar_voto(p_vencedor uuid, p_perdedor uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare k int := 32; ra int; rb int; ea float; eb float;
begin
  if p_vencedor = p_perdedor then raise exception 'Um candidato não pode duelar contra si mesmo.'; end if;
  perform 1 from public.perfis_candidatos where id in (p_vencedor,p_perdedor) order by id for update;
  select elo_score into ra from public.perfis_candidatos where id=p_vencedor;
  select elo_score into rb from public.perfis_candidatos where id=p_perdedor;
  if ra is null or rb is null then raise exception 'Candidato não encontrado.'; end if;
  ea := 1.0/(1.0+pow(10.0,(rb-ra)::float/400.0));
  eb := 1.0/(1.0+pow(10.0,(ra-rb)::float/400.0));
  update public.perfis_candidatos set elo_score=round(ra+k*(1.0-ea)), matches_count=matches_count+1 where id=p_vencedor;
  update public.perfis_candidatos set elo_score=round(rb+k*(0.0-eb)), matches_count=matches_count+1 where id=p_perdedor;
end $$;

grant create on schema site to politica_dono;
alter function site.ranking(text,text[],text,int,int,uuid) owner to politica_dono;
alter function site.perfil(uuid) owner to politica_dono;
alter function site.registrar_voto(uuid,uuid) owner to politica_dono;
revoke create on schema site from politica_dono;
revoke all on all functions in schema site from public;
grant execute on all functions in schema site to politica_site;
commit;
