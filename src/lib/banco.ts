import 'server-only';
import { Pool } from 'pg';

// Conecta com o papel politica_site, que só executa as funções do esquema "site".
const globalBanco = globalThis as typeof globalThis & { bancoPolitica?: Pool };

function banco(): Pool {
  if (!globalBanco.bancoPolitica) {
    const connectionString = process.env.SITE_DB_URL;
    if (!connectionString) throw new Error('SITE_DB_URL não definida');
    const pool = new Pool({ connectionString, max: 10, connectionTimeoutMillis: 5000, idleTimeoutMillis: 30000 });
    pool.on('error', (error) => console.error('[Banco] conexão ociosa perdida:', error.message));
    globalBanco.bancoPolitica = pool;
  }
  return globalBanco.bancoPolitica;
}

export type PerfilPublico = {
  id: string;
  nome_completo: string;
  elo_score: number | null;
  matches_count: number | null;
  genero: string | null;
  cor_raca: string | null;
  nome_social: string | null;
  idade: number | null;
};

export const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export async function buscarPerfil(id: string): Promise<PerfilPublico | null> {
  if (!UUID.test(id)) return null;
  const { rows } = await banco().query<PerfilPublico>('select * from site.perfil($1)', [id]);
  return rows[0] ?? null;
}

export type LinhaRanking = Pick<PerfilPublico, 'id' | 'nome_completo' | 'elo_score' | 'matches_count'>;

export async function buscarRanking(filtro: {
  uf: string; cargos: string[]; municipio: string; limite: number; pagina: number; destaque: string | null;
}): Promise<{ perfis: LinhaRanking[]; pagina: number; total: number }> {
  const { rows } = await banco().query(
    'select * from site.ranking($1, $2, $3, $4, $5, $6)',
    [filtro.uf, filtro.cargos, filtro.municipio, filtro.limite, filtro.pagina, filtro.destaque],
  );
  return {
    perfis: rows.map(({ id, nome_completo, elo_score, matches_count }) => ({ id, nome_completo, elo_score, matches_count })),
    pagina: rows[0]?.pagina ?? filtro.pagina,
    total: Number(rows[0]?.total ?? 0),
  };
}

export async function registrarVoto(vencedorId: string, perdedorId: string): Promise<void> {
  await banco().query('select site.registrar_voto($1, $2)', [vencedorId, perdedorId]);
}
