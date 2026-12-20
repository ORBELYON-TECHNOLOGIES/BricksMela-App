// Android App Links: bricksmela.com/.well-known/assetlinks.json.
//
// The app's manifest asks Android to verify https://bricksmela.com/l/ links
// (android:autoVerify). Android checks this file once at install: when it
// lists the app's signing certificate, a shared listing link opens straight
// in the app; when it is missing or wrong, the link opens this website's
// share page instead (still working, just not in the app).
//
// The certificate fingerprints come from the Cloudflare Pages setting
// ANDROID_CERT_SHA256: the SHA-256 of the Play App Signing key, from Play
// Console > Setup > App signing, plus the upload key if needed. Several are
// separated by commas. Until it is set the answer is 404, so Android never
// trusts a wrong certificate.
const PACKAGE = 'com.bricksmela.app';
const FINGERPRINT = /^([0-9A-F]{2}:){31}[0-9A-F]{2}$/;

export function fingerprints(value) {
  return String(value ?? '')
    .split(',')
    .map((f) => f.trim().toUpperCase())
    .filter((f) => FINGERPRINT.test(f));
}

export async function onRequestGet({ env }) {
  const certs = fingerprints(env?.ANDROID_CERT_SHA256);
  if (certs.length === 0) {
    return new Response('Not configured', {
      status: 404,
      headers: { 'content-type': 'text/plain; charset=utf-8', 'cache-control': 'no-store' },
    });
  }
  const body = [
    {
      relation: ['delegate_permission/common.handle_all_urls'],
      target: { namespace: 'android_app', package_name: PACKAGE, sha256_cert_fingerprints: certs },
    },
  ];
  return new Response(JSON.stringify(body), {
    headers: { 'content-type': 'application/json', 'cache-control': 'public, max-age=3600' },
  });
}
