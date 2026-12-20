// Tests for the website's Cloudflare Pages Functions (WEB-02, BR-10):
//   node --test frontend/website/tests/functions.test.mjs
// fetch is replaced by a stand-in of the API; nothing goes to the network.
import assert from 'node:assert/strict';
import { afterEach, test } from 'node:test';

import { onRequestGet as sharePage } from '../functions/l/[id].js';
import { onRequestGet as sitemapIndex } from '../functions/sitemap.xml.js';
import { onRequestGet as sitemapFile } from '../functions/sitemaps/[name].js';
import { fingerprints, onRequestGet as assetLinks } from '../functions/.well-known/assetlinks.json.js';

const realFetch = globalThis.fetch;
let calls = [];

function api(routes) {
  calls = [];
  globalThis.fetch = async (url) => {
    calls.push(String(url));
    const path = new URL(url).pathname.replace('/v1', '');
    const answer = routes[path];
    if (answer instanceof Error) throw answer;
    if (answer === undefined) return new Response('{"error":{"code":"NOT_FOUND"}}', { status: 404 });
    const [status, body] = Array.isArray(answer) ? answer : [200, answer];
    return new Response(typeof body === 'string' ? body : JSON.stringify(body), { status });
  };
}

afterEach(() => {
  globalThis.fetch = realFetch;
});

const ID = '01936b2f-0000-7000-8000-000000000001';

test('the sitemap index lists the pages file and one file per 45,000 listings', async () => {
  api({ '/public/sitemap': { total: 90001, pageSize: 45000, pages: 3, lastModified: '2026-11-24T10:00:00Z' } });
  const res = await sitemapIndex({});
  assert.equal(res.status, 200);
  assert.match(res.headers.get('content-type'), /application\/xml/);
  assert.match(res.headers.get('cache-control'), /public/);
  const xml = await res.text();
  assert.match(xml, /^<\?xml version="1.0" encoding="UTF-8"\?>/);
  assert.match(xml, /<loc>https:\/\/bricksmela.com\/sitemaps\/pages.xml<\/loc>/);
  for (const n of [1, 2, 3]) assert.match(xml, new RegExp(`/sitemaps/listings-${n}.xml</loc><lastmod>2026-11-24T10:00:00Z</lastmod>`));
  assert.doesNotMatch(xml, /listings-4.xml/);
});

test('an unreachable or failing API never gives an empty sitemap (503, retry later)', async () => {
  for (const answer of [new Error('offline'), [500, '{}'], [200, 'not json']]) {
    api({ '/public/sitemap': answer, '/public/sitemap/1': answer });
    const index = await sitemapIndex({});
    assert.equal(index.status, 503);
    assert.equal(index.headers.get('retry-after'), '600');
    const file = await sitemapFile({ params: { name: 'listings-1.xml' } });
    assert.equal(file.status, 503);
  }
});

test('a listings sitemap holds share-page URLs and dates only, escaping anything odd', async () => {
  api({
    '/public/sitemap/2': {
      items: [
        { id: ID, updatedAt: '2026-11-20T08:30:00+05:30', name: 'Must not appear', address: '12 Lake Road' },
        { id: 'bad id <script>', updatedAt: '2026-11-20T00:00:00Z' },
        { id: 'abc-123', updatedAt: 'yesterday' },
      ],
    },
  });
  const res = await sitemapFile({ params: { name: 'listings-2.xml' } });
  assert.equal(res.status, 200);
  const xml = await res.text();
  assert.match(xml, new RegExp(`<url><loc>https://bricksmela.com/l/${ID}</loc><lastmod>2026-11-20</lastmod></url>`));
  assert.match(xml, /<url><loc>https:\/\/bricksmela.com\/l\/abc-123<\/loc><\/url>/);
  for (const leak of ['Must not appear', '12 Lake Road', 'script', 'bad id']) assert.ok(!xml.includes(leak), leak);
  assert.deepEqual(calls, ['https://api.bricksmela.com/v1/public/sitemap/2']);
});

test('only known sitemap names are served; a page past the end is 404', async () => {
  api({});
  for (const name of ['listings-0.xml', 'listings-01.xml', 'listings-99999.xml', 'other.xml', '../secret', '']) {
    const res = await sitemapFile({ params: { name } });
    assert.equal(res.status, 404, name);
  }
  assert.equal(calls.length, 0);
  const past = await sitemapFile({ params: { name: 'listings-9.xml' } });
  assert.equal(past.status, 404);
  const pages = await sitemapFile({ params: { name: 'pages.xml' } });
  const xml = await pages.text();
  for (const p of ['/privacy.html', '/terms.html', '/refund.html', '/grievance.html', '/delete-account.html']) assert.ok(xml.includes(p), p);
});

const preview = {
  id: ID,
  name: 'Lake View <Residency>',
  category: 'flat',
  publisherRole: 'owner',
  city: 'Kolkata',
  coverUrl: 'https://cdn.bricksmela.com/t/cover.webp',
  rentPaise: 1800000,
  rentIsFrom: false,
  ratingAvg: 4.25,
  ratingCount: 3,
  lockedPhotoCount: 4,
};

test('the share page shows exactly the free preview, escaped (BR-10)', async () => {
  // Even if the API sent more, the page uses only the free-preview fields.
  api({ [`/listings/${ID}`]: { access: 'preview', preview: { ...preview, address: '12 Lake Road', phone: '9830012345', description: 'Secret' } } });
  const res = await sharePage({ params: { id: ID }, request: new Request(`https://bricksmela.com/l/${ID}`) });
  assert.equal(res.status, 200);
  const html = await res.text();
  assert.ok(html.includes('Lake View &lt;Residency&gt;'));
  assert.ok(!html.includes('<Residency>'));
  assert.ok(html.includes('₹18,000 / month'));
  assert.ok(html.includes('Flat / Apartment'));
  assert.ok(html.includes('4.3'));
  assert.ok(html.includes(`<link rel="canonical" href="https://bricksmela.com/l/${ID}">`));
  for (const leak of ['12 Lake Road', '9830012345', 'Secret']) assert.ok(!html.includes(leak), leak);
});

test('a removed listing or a malformed ID answers 410 No longer available, not indexed', async () => {
  api({});
  for (const id of [ID, 'x'.repeat(65), '../etc', 'a b']) {
    const res = await sharePage({ params: { id }, request: new Request('https://bricksmela.com/l/x') });
    assert.equal(res.status, 410, id);
    const html = await res.text();
    assert.ok(html.includes('No longer available'));
    assert.ok(html.includes('<meta name="robots" content="noindex">'));
    assert.equal(res.headers.get('cache-control'), 'no-store');
  }
  // Malformed IDs never reach the API.
  assert.deepEqual(calls, [`https://api.bricksmela.com/v1/listings/${ID}`]);
});

test('an unreachable API gives a temporary error page, not 410', async () => {
  api({ [`/listings/${ID}`]: new Error('offline') });
  const res = await sharePage({ params: { id: ID }, request: new Request(`https://bricksmela.com/l/${ID}`) });
  assert.equal(res.status, 503);
});

test('App Links: the signing certificates the site is configured with, never a guess', async () => {
  const play = 'AB:'.repeat(31) + 'CD';
  const upload = '12:'.repeat(31) + '34';
  // Not configured yet: 404, so Android does not trust any certificate.
  for (const env of [undefined, {}, { ANDROID_CERT_SHA256: '' }, { ANDROID_CERT_SHA256: 'not-a-fingerprint' }]) {
    const res = await assetLinks({ env });
    assert.equal(res.status, 404);
  }
  const res = await assetLinks({ env: { ANDROID_CERT_SHA256: ` ${play.toLowerCase()} , junk, ${upload}` } });
  assert.equal(res.status, 200);
  assert.equal(res.headers.get('content-type'), 'application/json');
  const [entry] = await res.json();
  assert.deepEqual(entry.relation, ['delegate_permission/common.handle_all_urls']);
  assert.equal(entry.target.namespace, 'android_app');
  assert.equal(entry.target.package_name, 'com.bricksmela.app');
  assert.deepEqual(entry.target.sha256_cert_fingerprints, [play, upload]);
  assert.deepEqual(fingerprints('AB:CD'), []);
});
