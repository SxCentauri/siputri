// DOM tiruan yang sangat kecil untuk menguji halaman tanpa peramban dan
// tanpa pustaka. Hanya mendukung yang dipakai js/dom.js dan halaman:
// createElement(NS), createTextNode, atribut, anak, textContent, value,
// dan kejadian. Bukan pengganti uji di peramban.

class SimpulTeks {
  constructor(teks) {
    this.nodeType = 3;
    this.data = String(teks);
    this.parentNode = null;
  }
  get textContent() {
    return this.data;
  }
}

export class ElemenTiruan {
  constructor(tag) {
    this.nodeType = 1;
    this.tagName = String(tag).toUpperCase();
    this.atribut = new Map();
    this.childNodes = [];
    this.parentNode = null;
    this.pendengar = new Map();
    this.disabled = false;
    this.value = '';
  }

  setAttribute(nama, nilai) {
    this.atribut.set(nama, String(nilai));
    if (nama === 'value') this.value = String(nilai);
    if (nama === 'disabled') this.disabled = true;
  }
  getAttribute(nama) {
    return this.atribut.has(nama) ? this.atribut.get(nama) : null;
  }
  hasAttribute(nama) {
    return this.atribut.has(nama);
  }
  removeAttribute(nama) {
    this.atribut.delete(nama);
  }
  get id() {
    return this.getAttribute('id') ?? '';
  }
  get className() {
    return this.getAttribute('class') ?? '';
  }

  append(...anak) {
    for (const a of anak) {
      const simpul = typeof a === 'string' ? new SimpulTeks(a) : a;
      simpul.parentNode = this;
      this.childNodes.push(simpul);
    }
  }
  replaceChildren(...anak) {
    this.childNodes = [];
    this.append(...anak);
  }
  get children() {
    return this.childNodes.filter((n) => n.nodeType === 1);
  }

  get textContent() {
    return this.childNodes.map((n) => n.textContent).join('');
  }
  set textContent(teks) {
    this.childNodes = [];
    if (teks !== '' && teks !== null && teks !== undefined) this.append(String(teks));
  }

  addEventListener(jenis, f) {
    if (!this.pendengar.has(jenis)) this.pendengar.set(jenis, []);
    this.pendengar.get(jenis).push(f);
  }
  removeEventListener(jenis, f) {
    this.pendengar.set(jenis, (this.pendengar.get(jenis) ?? []).filter((g) => g !== f));
  }
  /** Menjalankan pendengar; mengembalikan kejadian untuk diperiksa. */
  picu(jenis, tambahan = {}) {
    const kejadian = { type: jenis, target: this, dicegah: false, preventDefault() { this.dicegah = true; }, ...tambahan };
    for (const f of this.pendengar.get(jenis) ?? []) f(kejadian);
    return kejadian;
  }
  click() {
    if (!this.disabled) this.picu('click');
  }
  focus() {}
}

/** Memasang document tiruan di globalThis. Mengembalikan fungsi pelepas. */
export function pasangDomTiruan() {
  const sebelumnya = globalThis.document;
  globalThis.document = {
    createElement: (tag) => new ElemenTiruan(tag),
    createElementNS: (_ns, tag) => new ElemenTiruan(tag),
    createTextNode: (teks) => new SimpulTeks(teks),
  };
  return () => {
    globalThis.document = sebelumnya;
  };
}

/** Semua elemen turunan (termasuk akar) yang memenuhi syarat. */
export function semua(akar, syarat) {
  const hasil = [];
  const jelajah = (e) => {
    if (e.nodeType !== 1) return;
    if (syarat(e)) hasil.push(e);
    for (const a of e.childNodes) jelajah(a);
  };
  jelajah(akar);
  return hasil;
}

export const cariId = (akar, id) => semua(akar, (e) => e.id === id)[0] ?? null;
export const cariKelas = (akar, kelas) =>
  semua(akar, (e) => e.className.split(/\s+/).includes(kelas));
export const cariTag = (akar, tag) => semua(akar, (e) => e.tagName === tag.toUpperCase());

/** Menunggu semua janji yang sedang berjalan selesai. */
export const tunggu = (ms = 0) => new Promise((r) => setTimeout(r, ms));
