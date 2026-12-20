// Site configuration. The Turnstile site key is a public identifier; set it
// in the Cloudflare Pages environment before launch. No secrets live here.
window.BM_CONFIG = Object.freeze({
  apiBase: 'https://api.bricksmela.com/v1',
  turnstileSiteKey: document.querySelector('meta[name="bm-turnstile-site-key"]')?.content ?? '',
  playStoreUrl: 'https://play.google.com/store/apps/details?id=com.bricksmela.app',
});
