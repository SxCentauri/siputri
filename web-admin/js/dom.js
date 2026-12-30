// Pembuat elemen kecil. Teks SELALU lewat textContent, tidak pernah
// innerHTML, agar isi dari server tidak bisa menjadi HTML atau skrip.

/**
 * el('p', {class: 'catatan'}, 'teks', anakLain)
 * Atribut bernilai null atau false dilewati; true menjadi atribut kosong.
 * Anak berupa string menjadi simpul teks.
 */
export function el(tag, atribut = {}, ...anak) {
  const e = document.createElement(tag);
  for (const [nama, nilai] of Object.entries(atribut)) {
    if (nilai === null || nilai === undefined || nilai === false) continue;
    e.setAttribute(nama, nilai === true ? '' : String(nilai));
  }
  for (const a of anak) {
    if (a === null || a === undefined || a === false) continue;
    e.append(typeof a === 'string' ? document.createTextNode(a) : a);
  }
  return e;
}

/** Mengganti seluruh isi wadah dengan satu elemen. */
export function gantiIsi(wadah, elemen) {
  wadah.replaceChildren(elemen);
}

const NS_SVG = 'http://www.w3.org/2000/svg';

/**
 * Ikon garis 24 x 24 dari daftar jalur SVG tetap (bukan data server).
 * Ikon hiasan disembunyikan dari pembaca layar; artinya selalu ada di
 * tulisan di sebelahnya.
 * @param {Array<{d?: string, lingkaran?: number[], isi?: boolean}>} bentuk
 */
export function ikon(bentuk, kelas = 'ikon') {
  const svg = document.createElementNS(NS_SVG, 'svg');
  svg.setAttribute('viewBox', '0 0 24 24');
  svg.setAttribute('class', kelas);
  svg.setAttribute('aria-hidden', 'true');
  svg.setAttribute('focusable', 'false');
  for (const b of bentuk) {
    let e;
    if (b.lingkaran) {
      e = document.createElementNS(NS_SVG, 'circle');
      const [cx, cy, r] = b.lingkaran;
      e.setAttribute('cx', String(cx));
      e.setAttribute('cy', String(cy));
      e.setAttribute('r', String(r));
    } else {
      e = document.createElementNS(NS_SVG, 'path');
      e.setAttribute('d', b.d);
    }
    if (b.isi) e.setAttribute('class', 'ikon-isi');
    svg.append(e);
  }
  return svg;
}
