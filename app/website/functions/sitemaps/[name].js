// Sitemaps listed by /sitemap.xml (SRS WEB-02):
//
// * /sitemaps/pages.xml: the website's own pages.
// * /sitemaps/listings-N.xml: the share pages of Live listings, 45,000 per
//   file, with the date each last changed. Only listing IDs are used: the
//   share pages themselves show the free preview only (BR-10).
const API = 'https://api.bricksmela.com/v1';
const SITE = 'https://bricksmela.com';
const PAGES = ['/', '/privacy.html', '/terms.html', '/refund.html', '/grievance.html', '/delete-account.html'];
const ID = /^[A-Za-z0-9-]{1,64}$/;

const escapeXml = (value) =>
  String(value ?? '').replace(/[&<>"']/g, (ch) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&apos;' })[ch]);

function urlset(urls, cache) {
  const xml = `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${urls.join('\n')}
</urlset>
`;
  return new Response(xml, {
    status: 200,
    headers: { 'content-type': 'application/xml; charset=utf-8', 'cache-control': cache },
  });
}

const notFound = () =>
  new Response('Not found', { status: 404, headers: { 'content-type': 'text/plain; charset=utf-8', 'cache-control': 'no-store' } });

const unavailable = () =>
  new Response('Sitemap temporarily unavailable', {
    status: 503,
    headers: { 'content-type': 'text/plain; charset=utf-8', 'retry-after': '600', 'cache-control': 'no-store' },
  });

export async function onRequestGet({ params }) {
  const name = String(params?.name ?? '');
  if (name === 'pages.xml') {
    return urlset(PAGES.map((path) => `<url><loc>${SITE}${path}</loc></url>`), 'public, max-age=86400');
  }
  const match = /^listings-([1-9][0-9]{0,3})\.xml$/.exec(name);
  if (!match) return notFound();

  let response;
  try {
    response = await fetch(`${API}/public/sitemap/${match[1]}`, { headers: { accept: 'application/json' } });
  } catch {
    return unavailable();
  }
  if (response.status === 404) return notFound();
  if (!response.ok) return unavailable();
  let body;
  try {
    body = await response.json();
  } catch {
    return unavailable();
  }
  const items = Array.isArray(body?.items) ? body.items : [];
  const urls = [];
  for (const item of items) {
    const id = String(item?.id ?? '');
    if (!ID.test(id)) continue;
    const day = typeof item.updatedAt === 'string' ? item.updatedAt.slice(0, 10) : '';
    const lastmod = /^\d{4}-\d{2}-\d{2}$/.test(day) ? `<lastmod>${day}</lastmod>` : '';
    urls.push(`<url><loc>${SITE}/l/${escapeXml(id)}</loc>${lastmod}</url>`);
  }
  return urlset(urls, 'public, max-age=3600, s-maxage=3600');
}
