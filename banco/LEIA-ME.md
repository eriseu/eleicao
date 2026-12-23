# Site usando o Postgres do VPS (sem Supabase)

Virada feita em 22/12/2026, 23:03 (-04). Votos pausados por cerca de 1 minuto. Originais em `/root/politica-troca-20261222`, no VPS; imagem anterior `antes-banco-vps`.

Passos seguidos:
1. Cópia de segurança de `tinder_politico`; bloquear `POST /api/duelo/votar` por alguns minutos.
2. Atualizar `migracao.perfis_supabase` com os perfis que mudaram no Supabase depois de 22/12/2026 22:27 (-04). Conferir totais.
3. `0-trocar-tabela.sql` (a tabela antiga vira `perfis_candidatos_antiga`) e `1-funcoes.sql`.
4. Religar o login de `politica_site` (senha em `/root/politica-site-db.senha`, no VPS) e pôr no `.env` do servidor `SITE_DB_URL` e `DUELO_COOKIE_SECRET`.
5. Tirar a exigência de `NEXT_PUBLIC_SUPABASE_*` de `Dockerfile`, compose e `scripts/validate-docker-env.mjs`, respeitando as versões pendentes desses arquivos em `../frontend`.
6. Publicar, conferir ranking, perfil e duelo, e liberar os votos.

Voltar atrás: imagem anterior do site, que usa o Supabase. Votos feitos depois da virada ficam só no VPS.

Depois: `api/populate_supabase_vps3.py`, no VPS, ainda grava perfis no Supabase e precisa apontar para o Postgres local.
