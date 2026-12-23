const api = new URL(process.env.NEXT_PUBLIC_VPS_API_URL || '');
if (api.protocol !== 'https:' || api.hostname === 'api-candidaturas') {
  throw new Error('NEXT_PUBLIC_VPS_API_URL deve ser uma URL HTTPS acessível pelo navegador.');
}
