// 零依赖纯前端 ISO/IEC 18004 标准 QR Code（Version 5 · EC-L · Byte 模式）SVG 生成器。

const VERSION = 5;
const SIZE = 17 + VERSION * 4; // 37x37
const TOTAL_CODEWORDS = 134;
const DATA_CODEWORDS = 108;
const EC_CODEWORDS = 26;

const GF_EXP = new Uint8Array(512);
const GF_LOG = new Uint8Array(256);
(() => {
  let x = 1;
  for (let i = 0; i < 255; i += 1) {
    GF_EXP[i] = x;
    GF_LOG[x] = i;
    x <<= 1;
    if (x & 0x100) x ^= 0x11d;
  }
  for (let i = 255; i < 512; i += 1) GF_EXP[i] = GF_EXP[i - 255];
})();

function gfMul(a, b) {
  return a === 0 || b === 0 ? 0 : GF_EXP[GF_LOG[a] + GF_LOG[b]];
}

function buildRsGenerator(degree) {
  let poly = [1];
  for (let i = 0; i < degree; i += 1) {
    const next = new Array(poly.length + 1).fill(0);
    const root = GF_EXP[i];
    for (let j = 0; j < poly.length; j += 1) {
      next[j] ^= poly[j];
      next[j + 1] ^= gfMul(poly[j], root);
    }
    poly = next;
  }
  return poly;
}

function computeEcBytes(data, ecCount) {
  const gen = buildRsGenerator(ecCount);
  const work = new Uint8Array(data.length + ecCount);
  work.set(data);
  for (let i = 0; i < data.length; i += 1) {
    const factor = work[i];
    if (factor === 0) continue;
    for (let j = 0; j < gen.length; j += 1) {
      work[i + j] ^= gfMul(gen[j], factor);
    }
  }
  return work.slice(data.length);
}

function encodeDataBytes(text) {
  const utf8 = new TextEncoder().encode(String(text || ''));
  const bytes = utf8.slice(0, DATA_CODEWORDS - 2);
  const bits = [];
  const pushBits = (val, len) => {
    for (let i = len - 1; i >= 0; i -= 1) bits.push((val >> i) & 1);
  };
  pushBits(0b0100, 4); // Byte 模式
  pushBits(bytes.length, 8); // Version 1-9 使用 8-bit 长度
  for (const b of bytes) pushBits(b, 8);
  for (let i = 0; i < 4 && bits.length < DATA_CODEWORDS * 8; i += 1) bits.push(0);
  while (bits.length % 8 !== 0) bits.push(0);

  const out = new Uint8Array(DATA_CODEWORDS);
  let idx = 0;
  for (let i = 0; i < bits.length && idx < DATA_CODEWORDS; i += 8) {
    let v = 0;
    for (let b = 0; b < 8; b += 1) v = (v << 1) | (bits[i + b] || 0);
    out[idx++] = v;
  }
  const pads = [0xec, 0x11];
  for (let p = 0; idx < DATA_CODEWORDS; idx += 1, p += 1) out[idx] = pads[p & 1];
  return out;
}

function placeFinder(grid, fixed, r0, c0) {
  for (let dr = -1; dr <= 7; dr += 1) {
    for (let dc = -1; dc <= 7; dc += 1) {
      const r = r0 + dr;
      const c = c0 + dc;
      if (r < 0 || r >= SIZE || c < 0 || c >= SIZE) continue;
      const inOuter = dr >= 0 && dr <= 6 && dc >= 0 && dc <= 6;
      const dark =
        inOuter && (dr === 0 || dr === 6 || dc === 0 || dc === 6 || (dr >= 2 && dr <= 4 && dc >= 2 && dc <= 4));
      grid[r][c] = dark ? 1 : 0;
      fixed[r][c] = 1;
    }
  }
}

function placeAlignment(grid, fixed, r0, c0) {
  for (let dr = -2; dr <= 2; dr += 1) {
    for (let dc = -2; dc <= 2; dc += 1) {
      const r = r0 + dr;
      const c = c0 + dc;
      const dark = Math.max(Math.abs(dr), Math.abs(dc)) !== 1;
      grid[r][c] = dark ? 1 : 0;
      fixed[r][c] = 1;
    }
  }
}

function formatBitsForMask(maskId) {
  // EC-L = 01
  const data = (0b01 << 3) | maskId;
  let rem = data << 10;
  const poly = 0x537;
  for (let i = 4; i >= 0; i -= 1) {
    if ((rem >> (i + 10)) & 1) rem ^= poly << i;
  }
  return ((data << 10) | rem) ^ 0x5412;
}

function applyFormat(grid, maskId) {
  const fmt = formatBitsForMask(maskId);
  for (let i = 0; i < 15; i += 1) {
    const bit = (fmt >> i) & 1;
    if (i < 6) grid[8][i] = bit;
    else if (i < 8) grid[8][i + 1] = bit;
    else grid[14 - i][8] = bit;

    if (i < 8) grid[SIZE - 1 - i][8] = bit;
    else grid[8][SIZE - 15 + i] = bit;
  }
}

function buildQrMatrix(text) {
  const data = encodeDataBytes(text);
  const ec = computeEcBytes(data, EC_CODEWORDS);
  const stream = new Uint8Array(TOTAL_CODEWORDS);
  stream.set(data);
  stream.set(ec, data.length);

  const grid = Array.from({ length: SIZE }, () => new Uint8Array(SIZE));
  const fixed = Array.from({ length: SIZE }, () => new Uint8Array(SIZE));

  placeFinder(grid, fixed, 0, 0);
  placeFinder(grid, fixed, 0, SIZE - 7);
  placeFinder(grid, fixed, SIZE - 7, 0);
  placeAlignment(grid, fixed, 30, 30); // Version 5 对齐坐标 [6, 30]（仅 (30,30) 不与 Finder 重叠）

  for (let i = 8; i < SIZE - 8; i += 1) {
    const bit = i % 2 === 0 ? 1 : 0;
    if (!fixed[6][i]) {
      grid[6][i] = bit;
      fixed[6][i] = 1;
    }
    if (!fixed[i][6]) {
      grid[i][6] = bit;
      fixed[i][6] = 1;
    }
  }
  grid[SIZE - 8][8] = 1;
  fixed[SIZE - 8][8] = 1;

  for (let i = 0; i < 9; i += 1) {
    fixed[8][i] = 1;
    fixed[i][8] = 1;
  }
  for (let i = 0; i < 8; i += 1) {
    fixed[8][SIZE - 1 - i] = 1;
    fixed[SIZE - 1 - i][8] = 1;
  }

  // 采用 Mask 0 ((r + c) % 2 === 0)，放置全部 134 字节 + 7 个 Version-5 余数 0 bit
  const totalBits = TOTAL_CODEWORDS * 8;
  let bitIndex = 0;
  let dir = -1;
  for (let col = SIZE - 1; col > 0; col -= 2) {
    if (col === 6) col -= 1;
    for (let step = 0; step < SIZE; step += 1) {
      const row = dir === -1 ? SIZE - 1 - step : step;
      for (let offset = 0; offset < 2; offset += 1) {
        const c = col - offset;
        if (fixed[row][c]) continue;
        let bit = 0;
        if (bitIndex < totalBits) {
          const byteVal = stream[bitIndex >> 3];
          bit = (byteVal >> (7 - (bitIndex & 7))) & 1;
          bitIndex += 1;
        }
        if ((row + c) % 2 === 0) bit ^= 1;
        grid[row][c] = bit;
      }
    }
    dir = -dir;
  }

  applyFormat(grid, 0);
  return grid;
}

/** 将网址编码为带静音边界的标准黑白 SVG QR 码元素（零外链，遵守严苛 CSP）。 */
export function createQrSvgElement(text, { className = 'downloads-qr-svg', ariaLabel = 'QR Code' } = {}) {
  const grid = buildQrMatrix(text);
  const quiet = 3;
  const dim = SIZE + quiet * 2;
  let d = '';
  for (let r = 0; r < SIZE; r += 1) {
    for (let c = 0; c < SIZE; c += 1) {
      if (grid[r][c]) {
        d += `M${c + quiet},${r + quiet}h1v1h-1z`;
      }
    }
  }
  const svgNS = 'http://www.w3.org/2000/svg';
  const svg = document.createElementNS(svgNS, 'svg');
  svg.setAttribute('viewBox', `0 0 ${dim} ${dim}`);
  svg.setAttribute('class', className);
  svg.setAttribute('role', 'img');
  svg.setAttribute('aria-label', ariaLabel);

  const bg = document.createElementNS(svgNS, 'rect');
  bg.setAttribute('width', String(dim));
  bg.setAttribute('height', String(dim));
  bg.setAttribute('rx', '3');
  bg.setAttribute('fill', '#ffffff');

  const path = document.createElementNS(svgNS, 'path');
  path.setAttribute('d', d);
  path.setAttribute('fill', '#0f1722');

  svg.append(bg, path);
  return svg;
}
