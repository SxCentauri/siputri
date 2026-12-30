// Pemeriksaan aturan keamanan website admin
// langsung pada isi berkas, agar pelanggaran tertangkap sebelum commit.

import assert from 'node:assert/strict';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { describe, it } from 'node:test';

const akar = new URL('../', import.meta.url);
const baca = (jalur) => readFileSync(new URL(jalur, akar), 'utf8');
const berkasJs = readdirSync(new URL('js/', akar)).filter((n) => n.endsWith('.js'));

// Komentar dibuang agar penjelasan seperti "jangan innerHTML" tidak ikut
// terhitung sebagai pemakaian.
const tanpaKomentar = (s) => s.replace(/\/\*[\s\S]*?\*\//g, '').replace(/^\s*\/\/.*$/gm, '');

describe('aturan JavaScript', () => {
  for (const nama of berkasJs) {
    const isi = tanpaKomentar(baca(`js/${nama}`));
    it(`${nama}: tanpa innerHTML, outerHTML, insertAdjacentHTML, document.write, eval`, () => {
      assert.doesNotMatch(isi, /\b(innerHTML|outerHTML|insertAdjacentHTML|document\.write|eval\s*\(|new Function)\b/);
    });
    it(`${nama}: tanpa console (data dan token tidak boleh masuk konsol)`, () => {
      assert.doesNotMatch(isi, /\bconsole\./);
    });
    it(`${nama}: tanpa localStorage`, () => {
      assert.doesNotMatch(isi, /\blocalStorage\b/);
    });
    it(`${nama}: tanpa alamat pihak ketiga`, () => {
      // Ruang nama SVG hanyalah pengenal, tidak pernah diunduh.
      assert.doesNotMatch(isi, /https?:\/\/(?!192\.168\.|localhost|www\.w3\.org\/2000\/svg')/);
    });
  }

  it('alamat API produksi kosong (satu domain lewat Caddy)', () => {
    assert.match(baca('js/konfigurasi.js'), /export const ALAMAT_API = '';/);
  });
});

describe('aturan index.html', () => {
  const html = baca('index.html');
  const csp = html.match(/http-equiv="Content-Security-Policy" content="([^"]+)"/)?.[1] ?? '';

  it('memasang Content-Security-Policy yang ketat', () => {
    for (const bagian of [
      "default-src 'none'",
      "script-src 'self'",
      "style-src 'self'",
      "font-src 'self'",
      "base-uri 'none'",
      "form-action 'none'",
      "object-src 'none'",
    ]) {
      assert.ok(csp.includes(bagian), `CSP tidak memuat ${bagian}`);
    }
    assert.doesNotMatch(csp, /unsafe-inline|unsafe-eval|\*\s|data:|https:\s/);
  });

  it('tanpa skrip atau gaya inline dan tanpa sumber pihak ketiga', () => {
    assert.doesNotMatch(html, /<script(?![^>]*\bsrc=)[^>]*>/);
    assert.doesNotMatch(html, /<style\b/);
    assert.doesNotMatch(html, /\sstyle="/);
    assert.doesNotMatch(html, /\son[a-z]+="/);
    assert.doesNotMatch(html, /(src|href)="https?:/);
  });

  it('ikon dari asal sendiri dan diizinkan CSP', () => {
    assert.ok(csp.includes("img-src 'self'"), "CSP tidak memuat img-src 'self'");
    for (const [rel, berkas] of [
      ['icon', 'aset/favicon-32.png'],
      ['icon', 'aset/ikon-192.png'],
      ['apple-touch-icon', 'aset/apple-touch-icon.png'],
    ]) {
      assert.ok(html.includes(`<link rel="${rel}" href="${berkas}"`), `tautan ${berkas} tidak ada`);
      assert.ok(existsSync(new URL(berkas, akar)), `berkas ${berkas} tidak ada`);
    }
  });

  it('gaya hanya memuat huruf lokal', () => {
    const css = baca('css/gaya.css');
    assert.doesNotMatch(css, /@import|url\(['"]?https?:/);
  });
});
