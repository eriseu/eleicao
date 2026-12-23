import { AVAILABLE_UFS } from '@/constants/elections';
import { CARGOS_POR_ESCOPO, RANKING_POR_PAGINA } from '@/constants/cargos';
import { buscarRanking, UUID } from '@/lib/banco';

export const dynamic = 'force-dynamic';
const semCache = { 'Cache-Control': 'no-store' };

export async function GET(request: Request) {
  const params = new URL(request.url).searchParams;
  const uf = params.get('uf')?.toUpperCase() || 'BR';
  const pagina = Number(params.get('pagina') || 0);
  const municipio = uf === 'BR' ? '' : params.get('municipio')?.trim() || '';
  const destaque = params.get('destaque') || '';
  if (!AVAILABLE_UFS.some((item) => item === uf) || !Number.isInteger(pagina) || pagina < 0 || pagina > 200000 || municipio.length > 150) {
    return Response.json({ error: 'Filtro inválido' }, { status: 400, headers: semCache });
  }
  const escopo = uf === 'BR' ? 'nacional' : municipio ? 'municipal' : 'estadual';
  try {
    const resultado = await buscarRanking({
      uf, municipio, pagina, limite: RANKING_POR_PAGINA,
      cargos: CARGOS_POR_ESCOPO[escopo],
      destaque: UUID.test(destaque) ? destaque : null,
    });
    return Response.json({
      perfis: resultado.perfis,
      pagina: resultado.pagina,
      temMais: (resultado.pagina + 1) * RANKING_POR_PAGINA < resultado.total,
    }, { headers: semCache });
  } catch (error) {
    console.error('[Ranking] banco indisponível:', error instanceof Error ? error.message : error);
    return Response.json({ error: 'Ranking indisponível' }, { status: 502, headers: semCache });
  }
}
