// Tests for the website's stylesheet:
//   node --test frontend/website/tests/styles.test.mjs
// A declaration the browser cannot parse is dropped without any error, and a
// font file that is not there falls back to a system font just as quietly.
import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import { test } from 'node:test';

const root = new URL('../', import.meta.url);
const css = readFileSync(new URL('styles.css', root), 'utf8');
const headers = readFileSync(new URL('_headers', root), 'utf8');

test('every file the stylesheet names is in the site, and comes from the site itself', () => {
  const urls = [...css.matchAll(/url\(\s*['"]?([^'")]+)['"]?\s*\)/g)].map((m) => m[1]);
  assert.ok(urls.length >= 4, 'the four brand font files are declared');
  for (const url of urls) {
    assert.match(url, /^\/[^/]/, `${url} is served by this site, as the content security policy requires`);
    assert.ok(existsSync(new URL('.' + url, root)), `${url} exists`);
  }
});

test('both typefaces of the brand are declared, with their licences beside the files', () => {
  for (const family of ['Inter', "'Cormorant Garamond'"]) {
    assert.match(css, new RegExp(`@font-face\\s*{[^}]*font-family:\\s*${family}`));
  }
  for (const weight of [400, 500, 600]) {
    assert.match(css, new RegExp(`font-family:\\s*Inter;\\s*font-weight:\\s*${weight}`));
  }
  assert.ok(existsSync(new URL('assets/fonts/Inter-OFL.txt', root)));
  assert.ok(existsSync(new URL('assets/fonts/CormorantGaramond-OFL.txt', root)));
  // Fonts are covered by default-src 'self'; no other font source is allowed.
  assert.match(headers, /default-src 'self'/);
  assert.doesNotMatch(headers, /font-src/);
});

test('no font shorthand uses inherit as its family: browsers drop the whole declaration', () => {
  const shorthands = [...css.matchAll(/(?:^|[;{\s])font:\s*([^;}]+)/g)].map((m) => m[1].trim());
  assert.ok(shorthands.length > 0);
  for (const value of shorthands) {
    assert.ok(value === 'inherit' || !/\binherit\b/.test(value), `font: ${value}`);
  }
});
