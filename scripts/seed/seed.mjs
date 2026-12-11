// Fills a Piso en Común project with realistic data for the presentation:
// Paula's four flats with 4 or 5 different flatmates each, agenda, expenses,
// recurring bills, issues with photos, documents, covers and avatars.
//
// It signs in as each person and goes through the app's own API (RPCs,
// RLS, storage), the same path the app takes. The accounts must exist
// first: paste supabase/rich_data_accounts.sql in the SQL Editor.
//
//   node scripts/seed/seed.mjs --env env/profesor.json
//   node scripts/seed/seed.mjs --local            (local Supabase)
//   node scripts/seed/seed.mjs --dry-run          (plan only, no network)
//
// Photos are CC0 files from Wikimedia Commons, listed in photos.mjs and
// cached in the system temp folder.
//
// Safe to run again: a flat that already has its cover photo is skipped.

import { createHash, randomUUID } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { SEED_PASSWORD, flatmates, paula, people } from './people.mjs';
import { avatars, covers, issuePhotos, photo } from './photos.mjs';

// ---------------------------------------------------------------- target

const args = process.argv.slice(2);
const dryRun = args.includes('--dry-run');
const LOCAL = {
  SUPABASE_URL: 'http://127.0.0.1:54321',
  // The well-known anon key every local Supabase stack ships with.
  SUPABASE_PUBLISHABLE_KEY:
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZS1kZW1vIiwicm9sZSI6ImFub24iLCJleHAiOjE5ODM4MTI5OTZ9.CRXP1A7WOeoJeXxjNni43kdQwgnWNReilDMblYTn_I0',
};
const envIndex = args.indexOf('--env');
const config = args.includes('--local')
  ? LOCAL
  : envIndex >= 0
    ? JSON.parse(readFileSync(args[envIndex + 1], 'utf8'))
    : null;
if (!dryRun) {
  if (!config) {
    console.error('Pass --env env/profesor.json, --local or --dry-run.');
    process.exit(2);
  }
  // Only the professor's project or a local stack: never the Play project.
  const allowed = ['yfoswpwcjyqxyjfldfuj.supabase.co', '127.0.0.1', 'localhost'];
  const host = new URL(config.SUPABASE_URL).hostname;
  if (!allowed.includes(host)) {
    console.error(`Refusing to seed ${host}: only the professor's project or local.`);
    process.exit(2);
  }
}
const URL_BASE = config?.SUPABASE_URL;
const ANON = config?.SUPABASE_PUBLISHABLE_KEY;

// --------------------------------------------------------------- helpers

/// Seeded random numbers, so every run plans the same data.
function mulberry32(seed) {
  return () => {
    seed |= 0;
    seed = (seed + 0x6d2b79f5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
const random = mulberry32(20261209);
const between = (min, max) => min + Math.floor(random() * (max - min + 1));
const pick = (list) => list[Math.floor(random() * list.length)];
const chance = (p) => random() < p;
function shuffle(list) {
  const copy = [...list];
  for (let i = copy.length - 1; i > 0; i--) {
    const j = Math.floor(random() * (i + 1));
    [copy[i], copy[j]] = [copy[j], copy[i]];
  }
  return copy;
}

/// The same key always gives the same id, so a second run finds its rows.
function stableId(key) {
  const h = createHash('sha256').update(`piso-seed:${key}`).digest('hex');
  return `${h.slice(0, 8)}-${h.slice(8, 12)}-4${h.slice(13, 16)}-a${h.slice(17, 20)}-${h.slice(20, 32)}`;
}

const today = new Date();
today.setHours(12, 0, 0, 0);
const addDays = (date, days) => {
  const d = new Date(date);
  d.setDate(d.getDate() + days);
  return d;
};
const monthStart = (date, offset = 0) =>
  new Date(date.getFullYear(), date.getMonth() + offset, 1, 12);
const iso = (date) =>
  `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

/// Splits a total in equal parts; the leftover cents go to the first ones.
function equalSplits(total, userIds) {
  const base = Math.floor(total / userIds.length);
  let rest = total - base * userIds.length;
  return userIds.map((user_id) => ({
    user_id,
    amount_cents: base + (rest-- > 0 ? 1 : 0),
  }));
}

// ------------------------------------------------------------------ plan

// Paula's four flats, each with a different group of flatmates: two this
// year (she owns one and is an editor in the other), last year's, already
// archived, and next summer's. Then 18 flats of other people, without
// Paula, so the project has 100 users and the admin lists have volume.
const flatSpecs = [
  {
    title: 'Piso Malasaña',
    address: 'Calle del Espíritu Santo 14, 2.º izq., Madrid',
    description: 'Cuarto sin ascensor, mucha luz y bares abajo.',
    period: 'current',
    owner: 'paula',
    mates: [1, 2, 3, 4, 5],
  },
  {
    title: 'Ruzafa 3.º',
    address: 'Carrer de Sueca 41, 3a, València',
    description: 'Piso de las prácticas; el mercado de Ruzafa debajo de casa.',
    period: 'current',
    owner: 6,
    mates: [6, 7, 8, 9],
  },
  {
    title: 'Piso en Oviedo',
    address: 'Calle Uría 44, 3.º, Oviedo',
    description: 'El piso del curso pasado, ya cerrado.',
    period: 'past',
    owner: 'paula',
    mates: [10, 11, 12, 13, 14],
  },
  {
    title: 'Verano en Tarifa',
    address: 'Calle Batalla del Salado 7, Tarifa',
    description: 'Para el verano que viene, a cinco minutos de la playa.',
    period: 'future',
    owner: 'paula',
    mates: [15, 16, 17, 18],
  },
  {
    title: "Piso Gràcia",
    address: "Carrer de Verdi 32, 1r 2a, Barcelona",
    description: "Al lado de la plaza del Sol; el metro a dos calles.",
    period: 'current',
    owner: 19,
    mates: [19, 20, 21],
    withPaula: false,
  },
  {
    title: "Triana 1.º B",
    address: "Calle Pureza 58, 1.º B, Sevilla",
    description: "Con patio interior y vistas al río desde la azotea.",
    period: 'current',
    owner: 22,
    mates: [22, 23, 24, 25],
    withPaula: false,
  },
  {
    title: "Piso Centro Granada",
    address: "Calle San Jerónimo 21, 2.º, Granada",
    description: "A cinco minutos de la facultad; mucho estudiante en el edificio.",
    period: 'current',
    owner: 26,
    mates: [26, 27, 28, 29, 30],
    withPaula: false,
  },
  {
    title: "Piso Deusto",
    address: "Calle Lehendakari Aguirre 15, 4.º dcha., Bilbao",
    description: "Cerca de la universidad; la ría a un paseo.",
    period: 'current',
    owner: 31,
    mates: [31, 32, 33, 34],
    withPaula: false,
  },
  {
    title: "Ático Chamberí",
    address: "Calle de Ponzano 40, ático, Madrid",
    description: "Pequeño pero con terraza.",
    period: 'current',
    owner: 35,
    mates: [35, 36, 37],
    withPaula: false,
  },
  {
    title: "Piso Salamanca Centro",
    address: "Calle de la Rúa Mayor 12, 3.º, Salamanca",
    description: "Al lado de la Plaza Mayor.",
    period: 'current',
    owner: 38,
    mates: [38, 39, 40, 41, 42],
    withPaula: false,
  },
  {
    title: "Piso El Carmen",
    address: "Carrer de Dalt 9, 2a, València",
    description: "Barrio antiguo; el Turia a diez minutos en bici.",
    period: 'current',
    owner: 43,
    mates: [43, 44, 45, 46],
    withPaula: false,
  },
  {
    title: "Casa Delicias",
    address: "Avenida de Madrid 88, 5.º, Zaragoza",
    description: "Piso grande de seis habitaciones.",
    period: 'current',
    owner: 47,
    mates: [47, 48, 49, 50, 51, 52],
    withPaula: false,
  },
  {
    title: "Estudio La Viña",
    address: "Calle de la Palma 17, bajo, Cádiz",
    description: "Dos personas, a un paso de La Caleta.",
    period: 'current',
    owner: 53,
    mates: [53, 54],
    withPaula: false,
  },
  {
    title: "Piso Ensanche Santiago",
    address: "Rúa do Hórreo 31, 1.º, Santiago de Compostela",
    description: "El piso del curso pasado, ya cerrado.",
    period: 'past',
    owner: 55,
    mates: [55, 56, 57, 58, 59],
    withPaula: false,
  },
  {
    title: "Casco Viejo Pamplona",
    address: "Calle Estafeta 46, 2.º, Pamplona",
    description: "En pleno casco viejo; en San Fermín no se duerme.",
    period: 'current',
    owner: 60,
    mates: [60, 61, 62, 63],
    withPaula: false,
  },
  {
    title: "Verano en Alicante",
    address: "Avenida de Niza 12, 6.º, Alicante",
    description: "Para el verano que viene, enfrente de la playa de San Juan.",
    period: 'future',
    owner: 64,
    mates: [64, 65, 66],
    withPaula: false,
  },
  {
    title: "Residencia Murcia",
    address: "Calle Santa Teresa 5, Murcia",
    description: "Casa de estudiantes con ocho habitaciones y cocina compartida.",
    period: 'current',
    owner: 67,
    mates: [67, 68, 69, 70, 71, 72, 73, 74],
    withPaula: false,
  },
  {
    title: "Piso Valladolid Centro",
    address: "Calle de Santiago 19, 3.º izq., Valladolid",
    description: "Ya cerrado; quedan los recibos y el balance.",
    period: 'past',
    owner: 75,
    mates: [75, 76, 77, 78],
    withPaula: false,
  },
  {
    title: "Piso Soho Málaga",
    address: "Calle Tomás Heredia 22, 2.º, Málaga",
    description: "Entre el puerto y el centro.",
    period: 'current',
    owner: 79,
    mates: [79, 80, 81, 82, 83],
    withPaula: false,
  },
  {
    title: "Piso Judería",
    address: "Calle Deanes 8, 1.º, Córdoba",
    description: "Casa antigua con patio de macetas.",
    period: 'current',
    owner: 84,
    mates: [84, 85, 86],
    withPaula: false,
  },
  {
    title: "Verano en Santander",
    address: "Calle de Castelar 30, 4.º, Santander",
    description: "Para el verano, mirando a la bahía.",
    period: 'future',
    owner: 87,
    mates: [87, 88, 89, 90],
    withPaula: false,
  },
  {
    title: "Piso Húmedo León",
    address: "Calle Ancha 14, 2.º, León",
    description: "Al lado de la catedral.",
    period: 'current',
    owner: 91,
    mates: [91, 92, 93, 94],
    withPaula: false,
  },
];

function planFlats() {
  return flatSpecs.map((spec, index) => {
    let start;
    let end;
    if (spec.period === 'current') {
      start = monthStart(today, -between(3, 4));
      end = addDays(monthStart(start, 10), -1);
    } else if (spec.period === 'past') {
      start = monthStart(today, -16);
      end = addDays(monthStart(today, -5), -1);
    } else {
      start = monthStart(today, 6);
      end = addDays(monthStart(start, 3), -1);
    }
    const mate = (n) => flatmates[n - 1];
    const ownerPerson = spec.owner === 'paula' ? paula : mate(spec.owner);
    const others = [
      ...(spec.owner === 'paula' || spec.withPaula === false ? [] : [paula]),
      ...spec.mates.map(mate).filter((p) => p !== ownerPerson),
    ];
    // Paula can always write; the last flatmate of a big flat only reads.
    const members = [
      { ...ownerPerson, role: 'owner' },
      ...others.map((p, i) => ({
        ...p,
        role: p !== paula && i === others.length - 1 && others.length >= 4 ? 'reader' : 'editor',
      })),
    ];
    return { id: stableId(`flat:${spec.title}`), ...spec, start, end, members, cover: covers[index % covers.length] };
  });
}

// --------------------------------------------------------------- network

async function call(method, path, { token, body, headers = {}, raw } = {}) {
  for (let attempt = 0; ; attempt++) {
    const response = await fetch(`${URL_BASE}${path}`, {
      method,
      headers: {
        apikey: ANON,
        Authorization: `Bearer ${token ?? ANON}`,
        ...(raw ? {} : { 'Content-Type': 'application/json' }),
        ...headers,
      },
      body: raw ?? (body === undefined ? undefined : JSON.stringify(body)),
    });
    if (response.status === 429 && attempt < 20) {
      console.log('  rate limited, waiting 30 s…');
      await sleep(30_000);
      continue;
    }
    const text = await response.text();
    const data = text ? safeJson(text) : null;
    if (!response.ok) {
      const error = new Error(`${method} ${path} → ${response.status} ${text.slice(0, 300)}`);
      error.status = response.status;
      error.body = text;
      throw error;
    }
    return data;
  }
}
function safeJson(text) {
  try {
    return JSON.parse(text);
  } catch {
    return text;
  }
}

const sessions = new Map();
async function session(email) {
  const cached = sessions.get(email);
  if (cached && cached.expiresAt - Date.now() > 120_000) return cached;
  const data = await call('POST', '/auth/v1/token?grant_type=password', {
    body: { email, password: SEED_PASSWORD },
  });
  const fresh = {
    token: data.access_token,
    userId: data.user.id,
    expiresAt: Date.now() + data.expires_in * 1000,
  };
  sessions.set(email, fresh);
  return fresh;
}

const rpc = async (email, name, params) =>
  call('POST', `/rest/v1/rpc/${name}`, {
    token: (await session(email)).token,
    body: params,
  });

async function insertIgnoringDuplicates(email, table, rows) {
  if (rows.length === 0) return;
  await call('POST', `/rest/v1/${table}`, {
    token: (await session(email)).token,
    body: rows,
    headers: { Prefer: 'resolution=ignore-duplicates,return=minimal' },
  });
}

/// Uploads a file as [email]; an object already there counts as done.
async function upload(email, bucket, path, bytes, contentType) {
  try {
    await call('POST', `/storage/v1/object/${bucket}/${path}`, {
      token: (await session(email)).token,
      raw: bytes,
      headers: { 'Content-Type': contentType, 'x-upsert': 'false' },
    });
  } catch (error) {
    if (!/Duplicate|already exists/i.test(error.body ?? '')) throw error;
  }
}

/// Runs a write that a second run would repeat; "already done" is fine.
async function once(label, action) {
  try {
    return await action();
  } catch (error) {
    if (/duplicate key|already|_exists|run_exists/i.test(error.body ?? '')) return null;
    console.log(`  ! ${label}: ${error.message}`);
    return null;
  }
}

// ------------------------------------------------------------------ pdfs

/// A one-page PDF with a title and lines of text.
function pdf(title, lines) {
  const escape = (text) => text.replace(/[\\()]/g, (c) => `\\${c}`);
  const content = [
    'BT /F1 18 Tf 60 780 Td',
    `(${escape(title)}) Tj`,
    '/F1 11 Tf 0 -30 Td 16 TL',
    ...lines.map((line) => `(${escape(line)}) '`),
    'ET',
  ].join('\n');
  const objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>',
    `<< /Length ${Buffer.byteLength(content, 'latin1')} >>\nstream\n${content}\nendstream`,
  ];
  let out = '%PDF-1.4\n';
  const offsets = [];
  objects.forEach((body, i) => {
    offsets.push(Buffer.byteLength(out, 'latin1'));
    out += `${i + 1} 0 obj\n${body}\nendobj\n`;
  });
  const xref = Buffer.byteLength(out, 'latin1');
  out += `xref\n0 ${objects.length + 1}\n0000000000 65535 f \n`;
  out += offsets.map((o) => `${String(o).padStart(10, '0')} 00000 n \n`).join('');
  out += `trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n${xref}\n%%EOF\n`;
  return Buffer.from(out, 'latin1');
}

// ------------------------------------------------------------ the seeding

const issueCatalog = [
  ['Gotea el grifo de la cocina', 'Pierde agua aunque esté cerrado del todo.'],
  ['La lavadora no centrifuga', 'La ropa sale empapada; hace un ruido raro al final.'],
  ['Humedad en el techo del baño', 'Ha salido una mancha que va creciendo.'],
  ['Persiana del salón rota', 'La cinta se ha soltado y no sube.'],
  ['Se ha fundido la luz del pasillo', null],
  ['El radiador de mi cuarto no calienta', 'Está frío arriba; puede que haya que purgarlo.'],
  ['La cisterna no para de cargar', null],
  ['Cristal de la ventana agrietado', 'Se rajó con el portazo del viento.'],
];
const activityAreas = ['Cocina', 'Baño', 'Salón', 'Pasillo', 'Terraza'];
const groceryTitles = ['Compra del súper', 'Compra semanal', 'Fruta y verdura', 'Compra en el mercado', 'Desayunos', 'Bebidas para la cena'];
const otherTitles = ['Cena de piso', 'Plantas para el salón', 'Regalo de cumpleaños', 'Cortina del baño', 'Juego de mesa'];

const emailOf = (member) => member.email;
const writersOf = (flat) => flat.members.filter((m) => m.role !== 'reader');

async function seedFlat(flat) {
  const owner = emailOf(flat.members[0]);
  const created = await rpc(owner, 'create_flat', {
    p_id: flat.id,
    p_title: flat.title,
    p_address: flat.address,
    p_start_date: iso(flat.start),
    p_end_date: iso(flat.end),
    p_description: flat.description,
  });
  const row = Array.isArray(created) ? created[0] : created;
  if (row?.cover_path) {
    console.log(`= ${flat.title}: already seeded`);
    return;
  }
  console.log(`+ ${flat.title} (${flat.members.length} people, ${flat.period})`);

  // Members: the owner invites, each one accepts with their own account.
  for (const member of flat.members.slice(1)) {
    const invitation = await once('invite', () =>
      rpc(owner, 'create_invitation', {
        p_flat_id: flat.id,
        p_email: emailOf(member),
        p_role: member.role,
      }),
    );
    const code = (Array.isArray(invitation) ? invitation[0] : invitation)?.code;
    if (code) await once('accept', () => rpc(emailOf(member), 'accept_invitation', { p_code: code }));
  }
  const ids = [];
  for (const member of flat.members) ids.push((await session(emailOf(member))).userId);
  const writers = writersOf(flat);

  if (flat.period !== 'future') {
    await seedExpenses(flat, ids, writers);
    await seedIssues(flat, writers);
  }
  await seedActivities(flat, writers);
  await seedDocuments(flat, writers);

  // The cover goes last: it marks the flat as seeded.
  const cover = await photo(flat.cover);
  if (cover) {
    const path = `${flat.id}/${randomUUID()}`;
    await upload(owner, 'flat-covers', path, cover.bytes, cover.contentType);
    await once('cover', () => rpc(owner, 'set_flat_cover', { p_flat_id: flat.id, p_path: path }));
  }
  if (flat.period === 'past') {
    await once('archive', () => rpc(owner, 'set_flat_archived', { p_flat_id: flat.id, p_archived: true }));
  }
}

async function seedExpenses(flat, ids, writers) {
  const owner = emailOf(flat.members[0]);
  const lastDay = flat.period === 'past' ? flat.end : today;
  const months = [];
  for (let m = monthStart(flat.start); m <= lastDay; m = monthStart(m, 1)) months.push(m);

  // Recurring bills, paid by the owner and shared by everyone.
  const bills = [
    ['Internet', 'bills', 5, () => pick([3500, 3990, 4500])],
    ['Luz', 'bills', 8, () => between(3800, 11000)],
  ];
  const templates = [];
  for (const [title, category, day, amount] of bills) {
    const id = stableId(`template:${flat.id}:${title}`);
    const total = amount();
    await once('template', () =>
      rpc(owner, 'save_expense_template', {
        p_id: id,
        p_flat_id: flat.id,
        p_title: title,
        p_amount_cents: total,
        p_category: category,
        p_paid_by: ids[0],
        p_split_mode: 'equal',
        p_day_of_month: day,
        p_splits: equalSplits(total, ids),
      }),
    );
    templates.push({ id, title, day, amount });
  }
  for (const month of months) {
    const items = templates
      .filter((t) => new Date(month.getFullYear(), month.getMonth(), t.day, 12) <= lastDay)
      .map((t) => {
        const total = t.amount();
        return {
          template_id: t.id,
          expense_id: stableId(`run:${t.id}:${iso(month)}`),
          amount_cents: total,
          splits: equalSplits(total, ids),
        };
      });
    if (items.length > 0) {
      await once('month', () =>
        rpc(owner, 'generate_month_expenses', {
          p_flat_id: flat.id,
          p_month: iso(month),
          p_items: items,
        }),
      );
    }
  }

  // Everyday expenses: groceries, cleaning, now and then something else.
  let n = 0;
  for (const month of months) {
    const count = between(4, 7);
    for (let k = 0; k < count; k++) {
      const date = addDays(month, between(0, 27));
      if (date > lastDay || date < flat.start) continue;
      const roll = random();
      const [title, category, total] =
        roll < 0.6
          ? [pick(groceryTitles), 'groceries', between(1800, 9500)]
          : roll < 0.8
            ? ['Productos de limpieza', 'cleaning_supplies', between(600, 2400)]
            : roll < 0.9
              ? ['Fontanero', 'repairs', between(4000, 12000)]
              : [pick(otherTitles), 'other', between(1200, 6000)];
      // Mostly everyone; sometimes only part of the flat.
      const sharers =
        ids.length > 2 && chance(0.25) ? shuffle(ids).slice(0, between(2, ids.length - 1)) : ids;
      const custom = sharers.length >= 2 && chance(0.15);
      let splits = equalSplits(total, sharers);
      if (custom) {
        const extra = Math.min(between(100, 500), splits[1].amount_cents - 1);
        splits[0].amount_cents += extra;
        splits[1].amount_cents -= extra;
      }
      const writer = pick(writers);
      await once('expense', () =>
        rpc(emailOf(writer), 'save_expense', {
          p_id: stableId(`expense:${flat.id}:${n++}`),
          p_flat_id: flat.id,
          p_title: title,
          p_amount_cents: total,
          p_date: iso(date),
          p_category: category,
          p_paid_by: pick(sharers),
          p_split_mode: custom ? 'custom' : 'equal',
          p_splits: splits,
        }),
      );
    }
  }
}

async function seedIssues(flat, writers) {
  const chosen = shuffle(issueCatalog).slice(0, between(3, 4));
  for (const [i, [title, description]] of chosen.entries()) {
    const reporter = emailOf(pick(writers));
    const id = stableId(`issue:${flat.id}:${i}`);
    const image = await photo(issuePhotos[title]);
    if (image) {
      await upload(reporter, 'flat-issue-photos', `${flat.id}/${id}`, image.bytes, image.contentType);
    }
    const reported = await once('issue', () =>
      rpc(reporter, 'report_issue', {
        p_id: id,
        p_flat_id: flat.id,
        p_title: title,
        p_description: description,
        p_has_photo: image != null,
      }),
    );
    // The first one of a live flat stays pending, so there is always one to fix.
    if (reported !== null && (flat.period === 'past' || (i > 0 && chance(0.5)))) {
      await once('fix', () => rpc(emailOf(pick(writers)), 'set_issue_status', { p_id: id, p_fixed: true }));
    }
  }
}

async function seedActivities(flat, writers) {
  // Three weeks either side of today; the last six weeks of an old flat.
  const from =
    flat.period === 'current' ? addDays(today, -21) : flat.period === 'past' ? addDays(flat.end, -42) : flat.start;
  const to = flat.period === 'current' ? addDays(today, 21) : flat.end;
  const first = from < flat.start ? flat.start : from;
  const last = to > flat.end ? flat.end : to;
  const byCreator = new Map();
  const add = (writer, activity) => {
    const email = emailOf(writer);
    if (!byCreator.has(email)) byCreator.set(email, []);
    byCreator.get(email).push(activity);
  };
  let n = 0;
  for (let day = new Date(first); day <= last; day = addDays(day, 1)) {
    const weekday = day.getDay();
    const base = { flat_id: flat.id, date: iso(day), area: null, notes: null, end_time: null };
    if (weekday === 1) {
      const area = pick(activityAreas);
      add(pick(writers), { ...base, id: stableId(`activity:${flat.id}:${n++}`), title: `Turno de limpieza: ${area.toLowerCase()}`, category: 'cleaning', start_time: '10:00', end_time: '11:00', area });
    }
    if (weekday === 4 && chance(0.8)) {
      add(pick(writers), { ...base, id: stableId(`activity:${flat.id}:${n++}`), title: 'Compra semanal', category: 'shopping', start_time: '19:00', notes: chance(0.5) ? 'Lista en la nevera' : null });
    }
    if (day.getDate() <= 7 && weekday === 0 && chance(0.7)) {
      add(pick(writers), { ...base, id: stableId(`activity:${flat.id}:${n++}`), title: 'Reunión de piso', category: 'meeting', start_time: '21:00', end_time: '22:00', area: 'Salón' });
    }
    if (chance(0.03)) {
      add(pick(writers), { ...base, id: stableId(`activity:${flat.id}:${n++}`), title: pick(['Viene el técnico de la caldera', 'Revisión del gas', 'Viene el fontanero']), category: 'technician', start_time: '09:00', end_time: '10:00' });
    }
  }
  if (flat.period === 'future') {
    add(writersOf(flat)[0], { flat_id: flat.id, id: stableId(`activity:${flat.id}:${n++}`), title: 'Entrega de llaves', category: 'meeting', date: iso(flat.start), start_time: '12:00', end_time: null, area: 'Portal', notes: 'Traer el DNI' });
  }
  for (const [email, rows] of byCreator) {
    await once('activities', () => insertIgnoringDuplicates(email, 'activities', rows));
  }
}

async function seedDocuments(flat, writers) {
  const owner = emailOf(flat.members[0]);
  const names = flat.members.map((m) => m.displayName);
  const docs = [
    [owner, 'Contrato de alquiler', pdf('Contrato de alquiler', [
      `Vivienda: ${flat.address}`,
      `Desde el ${iso(flat.start)} hasta el ${iso(flat.end)}.`,
      `Inquilinos: ${names.join(', ')}.`,
      'La fianza equivale a una mensualidad.',
    ]), 'application/pdf'],
    [emailOf(pick(writers)), 'Normas de convivencia', pdf('Normas de convivencia', [
      '1. Silencio de 23:00 a 8:00 entre semana.',
      '2. Los platos se friegan el mismo día.',
      '3. Las visitas que se queden a dormir se avisan antes.',
      '4. La compra común se apunta en la app.',
      '5. Turnos de limpieza semanales según la agenda.',
    ]), 'application/pdf'],
  ];
  if (flat.period !== 'future') {
    const kwh = between(180, 420);
    const euros = (kwh * 0.21 + 12.4).toFixed(2).replace('.', ',');
    docs.push([emailOf(pick(writers)), 'Factura de la luz', pdf('Factura de electricidad', [
      `Suministro: ${flat.address}`,
      `Titular: ${names[0]}`,
      'Periodo facturado: último mes',
      `Consumo: ${kwh} kWh`,
      'Potencia contratada: 4,6 kW',
      `Total a pagar: ${euros} EUR`,
      'Se repartirá entre todos en la app.',
    ]), 'application/pdf']);
  }
  for (const [i, [email, title, bytes, contentType]] of docs.entries()) {
    const id = stableId(`document:${flat.id}:${i}`);
    await upload(email, 'flat-documents', `${flat.id}/${id}`, bytes, contentType);
    await once('document', () => rpc(email, 'register_document', { p_id: id, p_flat_id: flat.id, p_title: title }));
  }
}

async function seedAvatars() {
  for (const [i, person] of people.entries()) {
    if (i % 5 > 1) continue; // About two in five people have a picture.
    const me = await session(person.email);
    const profile = await call('GET', `/rest/v1/profiles?id=eq.${me.userId}&select=avatar_path`, { token: me.token });
    if (profile?.[0]?.avatar_path) continue;
    const image = await photo(avatars[(Math.floor(i / 5) * 2 + (i % 5)) % avatars.length]);
    if (!image) continue;
    const path = `${me.userId}/${randomUUID()}`;
    await upload(person.email, 'profile-photos', path, image.bytes, image.contentType);
    await once('avatar', () => rpc(person.email, 'set_profile_photo', { p_path: path }));
  }
}

// ------------------------------------------------------------------ main

const plan = planFlats();
const total = plan.reduce((sum, f) => sum + f.members.length, 0);
console.log(`${plan.length} flats, ${total} memberships, ${people.length} people.`);
if (dryRun) {
  for (const f of plan) {
    console.log(`  ${f.title.padEnd(30)} ${f.period.padEnd(8)} ${iso(f.start)}..${iso(f.end)}  ${f.members.length} (${f.members.map((m) => m.role[0]).join('')})`);
  }
  process.exit(0);
}

console.log(`Seeding ${URL_BASE}…`);
for (const flat of plan) await seedFlat(flat);
console.log('Profile pictures…');
await seedAvatars();
console.log('Done.');
