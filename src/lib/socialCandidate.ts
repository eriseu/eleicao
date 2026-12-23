import { cache } from 'react';
import { buscarPerfil } from './banco';
import { fetchCandidaturasFromVPS } from './vpsClient';

export const getSocialCandidate = cache(async (id: string) => {
  const [profile, candidacies] = await Promise.all([
    buscarPerfil(id).catch((error) => {
      console.error('[Social] perfil indisponível:', error);
      return null;
    }),
    fetchCandidaturasFromVPS([id]),
  ]);
  const candidaturas = [...candidacies].sort((a, b) => Number(b.ano_eleicao) - Number(a.ano_eleicao));
  if (!profile && !candidaturas.length) return null;
  return { nome_completo: profile?.nome_completo, id, nome_urna: candidaturas[0]?.nome_urna, candidacy: candidaturas[0], candidaturas };
});
