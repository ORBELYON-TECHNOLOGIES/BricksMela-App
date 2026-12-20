// Sitemap index: bricksmela.com/sitemap.xml (SRS WEB-02).
//
// Lists the static pages' sitemap and one sitemap per 45,000 Live listings.
// The API lists Live listings only, so a listing that leaves Live drops out
// at the next refresh (cached for an hour). When the API cannot be reached
// the answer is 503 with Retry-After, never an empty index, so search
// engines keep the last good copy instead of forgetting every listing.
const API = 'https://api.bricksmela.com/v1';
const SITE = 'https://bricksmela.com';

const escapeXml = (value) =>
  String(value ?? '').replace(/[&<>"']/g, (ch) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&apos;' })[ch]);

export function unavailable() {
  return new Response('Sitemap temporarily unavailable', {
    status: 503,
    headers: { 'content-type': 'text/plain; charset=utf-8', 'retry-after': '600', 'cache-control': 'no-store' },
  });
}

export async function onRequestGet() {
  let index;
  try {
    const response = await fetch(`${API}/public/sitemap`, { headers: { accept: 'application/json' } });
    if (!response.ok) return unavailable();
    index = await response.json();
  } catch {
    return unavailable();
  }
  const pages = Number.isInteger(index?.pages) && index.pages > 0 ? Math.min(index.pages, 1000) : 1;
  const lastmod = typeof index?.lastModified === 'string' ? `<lastmod>${escapeXml(index.lastModified)}</lastmod>` : '';
  const entries = [`<sitemap><loc>${SITE}/sitemaps/pages.xml</loc></sitemap>`];
  for (let n = 1; n <= pages; n++) {
    entries.push(`<sitemap><loc>${SITE}/sitemaps/listings-${n}.xml</loc>${lastmod}</sitemap>`);
  }
  const xml = `<?xml version="1.0" encoding="UTF-8"?>
<sitemapindex xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${entries.join('\n')}
</sitemapindex>
`;
  return new Response(xml, {
    status: 200,
    headers: { 'content-type': 'application/xml; charset=utf-8', 'cache-control': 'public, max-age=3600, s-maxage=3600' },
  });
}
