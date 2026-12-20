// Listing share page: bricksmela.com/l/{id} (SRS WEB-02).
//
// Renders exactly the free preview (BR-10): cover photo, name, type, monthly
// rent, Owner / Broker / Tenant badge, city, rating stars and count. Nothing
// else is requested or shown. When a listing is no longer Live the page
// returns 410 'No longer available'.
const API = 'https://api.bricksmela.com/v1';
const PLAY = 'https://play.google.com/store/apps/details?id=com.bricksmela.app';

const CATEGORY = { house: 'House', villa: 'Villa', flat: 'Flat / Apartment', pg: 'PG', hostel: 'Hostel', roommate: 'Room / Roommate' };
const ROLE = { owner: 'Owner', broker: 'Broker', tenant: 'Tenant' };

const escapeHtml = (value) =>
  String(value ?? '').replace(/[&<>"']/g, (ch) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[ch]);

// Indian digit grouping: 12,000 and 1,00,000.
const rupees = (paise) => '\u20B9' + new Intl.NumberFormat('en-IN').format(Math.round(paise / 100));

function page({ title, description, canonical, image, body, status, structured }) {
  const meta = [
    `<title>${escapeHtml(title)}</title>`,
    `<meta name="description" content="${escapeHtml(description)}">`,
    `<link rel="canonical" href="${escapeHtml(canonical)}">`,
    `<meta property="og:title" content="${escapeHtml(title)}">`,
    `<meta property="og:description" content="${escapeHtml(description)}">`,
    `<meta property="og:type" content="website">`,
    `<meta property="og:url" content="${escapeHtml(canonical)}">`,
    image ? `<meta property="og:image" content="${escapeHtml(image)}">` : '',
    status === 200 ? '' : '<meta name="robots" content="noindex">',
    // Structured data matches only what is visible on the page.
    structured ? `<script type="application/ld+json">${JSON.stringify(structured).replace(/</g, '\\u003c')}</script>` : '',
  ].join('\n');
  const html = `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
${meta}
<link rel="icon" href="/assets/favicon.svg" type="image/svg+xml">
<link rel="stylesheet" href="/styles.css">
</head>
<body>
<header><img src="/assets/logo.svg" alt=""><a href="/">BricksMela</a></header>
<main>${body}</main>
<footer>Rent-only homes across India. Powered by ORBELYON TECHNOLOGIES.</footer>
</body>
</html>`;
  return new Response(html, {
    status,
    headers: {
      'content-type': 'text/html; charset=utf-8',
      // Public, same for everyone, fresh within a second (section 21.3).
      'cache-control': status === 200 ? 'public, max-age=1, s-maxage=1' : 'no-store',
    },
  });
}

const gone = (canonical) =>
  page({
    status: 410,
    title: 'No longer available | BricksMela',
    description: 'This listing is no longer available on BricksMela.',
    canonical,
    body: `<h1>No longer available</h1><p class="muted">This home is no longer listed. Search BricksMela for homes to rent across India.</p><a class="button" href="${PLAY}">Get it on Google Play</a>`,
  });

export async function onRequestGet({ params, request }) {
  const id = String(params.id ?? '');
  const canonical = `https://bricksmela.com/l/${encodeURIComponent(id)}`;
  if (!/^[A-Za-z0-9-]{1,64}$/.test(id)) return gone(canonical);

  let response;
  try {
    // Requested without credentials: the API returns the free preview only.
    response = await fetch(`${API}/listings/${encodeURIComponent(id)}`, { headers: { accept: 'application/json' } });
  } catch {
    return page({
      status: 503,
      title: 'BricksMela',
      description: 'Please try again in a moment.',
      canonical,
      body: '<h1>Please try again</h1><p class="muted">We could not load this listing just now.</p>',
    });
  }
  if (!response.ok) return gone(canonical);
  const preview = (await response.json())?.preview;
  if (!preview?.id) return gone(canonical);

  const category = CATEGORY[preview.category] ?? 'Home';
  const role = ROLE[preview.publisherRole] ?? '';
  const rent =
    preview.rentPaise == null ? '' : `${preview.rentIsFrom ? 'From ' : ''}${rupees(preview.rentPaise)} / month`;
  const rating =
    preview.ratingCount > 0 ? `${Number(preview.ratingAvg).toFixed(1)} \u2605 (${preview.ratingCount})` : 'No reviews yet';
  const title = `${preview.name} - ${category} for rent in ${preview.city} | BricksMela`;
  const description = [category, `for rent in ${preview.city}`, rent, `Listed by ${role.toLowerCase()}`].filter(Boolean).join(', ') + '.';
  const more = preview.lockedPhotoCount > 0 ? `<p class="muted">+${Number(preview.lockedPhotoCount)} photos - unlock with a tenant plan in the app.</p>` : '';
  const cover = preview.coverUrl ? `<img class="cover" src="${escapeHtml(preview.coverUrl)}" alt="Cover photo of ${escapeHtml(preview.name)}">` : '';

  return page({
    status: 200,
    title,
    description,
    canonical,
    image: preview.coverUrl,
    structured: {
      '@context': 'https://schema.org',
      '@type': 'Accommodation',
      name: preview.name,
      url: canonical,
      ...(preview.coverUrl ? { image: preview.coverUrl } : {}),
      address: { '@type': 'PostalAddress', addressLocality: preview.city, addressCountry: 'IN' },
      ...(preview.ratingCount > 0
        ? { aggregateRating: { '@type': 'AggregateRating', ratingValue: preview.ratingAvg, reviewCount: preview.ratingCount } }
        : {}),
    },
    body: `<article class="card">
${cover}
<p><span class="badge">${escapeHtml(role)}</span></p>
<h1>${escapeHtml(preview.name)}</h1>
<p class="muted">${escapeHtml(category)} &middot; ${escapeHtml(preview.city)}</p>
<p class="price">${escapeHtml(rent)}</p>
<p>${escapeHtml(rating)}</p>
${more}
<a class="button" href="${escapeHtml(canonical)}">Open in app</a>
<p class="muted spaced"><a href="${PLAY}">Get it on Google Play</a></p>
</article>`,
  });
}
