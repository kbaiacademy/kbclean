// KBClean - Worker Cloudflare
// Les fichiers de public/ sont servis par Cloudflare ; ce code ne traite que /api/*.

const MAX_BODY = 20 * 1024;
const EMAIL_RE = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;

const json = (status, body, headers = {}) =>
  Response.json(body, {
    status,
    headers: {
      'Cache-Control': 'no-store',
      'X-Content-Type-Options': 'nosniff',
      'Referrer-Policy': 'strict-origin-when-cross-origin',
      ...headers,
    },
  });

const fail = (status, error, headers) => json(status, { ok: false, error }, headers);

// Retire les caractères de contrôle et limite la longueur
const clean = (value, max) =>
  String(value ?? '').replace(/[\x00-\x08\x0B\x0C\x0E-\x1F]/g, '').trim().slice(0, max);

// Lit le corps sans jamais garder plus de MAX_BODY octets ; null si trop long
async function readBody(request) {
  if (Number(request.headers.get('Content-Length')) > MAX_BODY) return null;
  if (!request.body) return '';
  const decoder = new TextDecoder();
  let size = 0;
  let text = '';
  for await (const chunk of request.body) {
    size += chunk.byteLength;
    if (size > MAX_BODY) return null;
    text += decoder.decode(chunk, { stream: true });
  }
  return text + decoder.decode();
}

async function saveMessage(request, env) {
  const raw = await readBody(request);
  if (raw === null) return fail(413, 'Message trop long.');

  let d;
  try { d = JSON.parse(raw); } catch { /* traité ci-dessous */ }
  if (!d || typeof d !== 'object') return fail(400, 'Requête invalide.');

  // Piège à robots : champ caché qui doit rester vide
  if (d.website) return json(200, { ok: true });

  // Validation et longueurs : garder en phase avec public/js/main.js et index.html
  const m = {
    name: clean(d.name, 120),
    company: clean(d.company, 160),
    email: clean(d.email, 160),
    phone: clean(d.phone, 40),
    service: clean(d.service, 80),
    message: clean(d.message, 4000),
  };
  const errors = [];
  if (m.name.length < 2) errors.push('Indiquez votre nom.');
  if (!EMAIL_RE.test(m.email)) errors.push('Courriel invalide.');
  if (m.message.length < 5) errors.push('Écrivez un court message.');
  if (!d.consent) errors.push('Le consentement est requis.');
  if (errors.length) return fail(422, errors.join(' '));

  await env.DB.prepare(
    `INSERT INTO messages (name, company, email, phone, service, message, consent)
     VALUES (?, ?, ?, ?, ?, ?, 1)`
  ).bind(m.name, m.company, m.email, m.phone, m.service, m.message).run();

  return json(200, { ok: true });
}

export default {
  async fetch(request, env) {
    const { pathname } = new URL(request.url);
    if (pathname !== '/api/contact') return env.ASSETS.fetch(request);
    if (request.method !== 'POST') return fail(405, 'Méthode non permise.', { Allow: 'POST' });
    try {
      return await saveMessage(request, env);
    } catch (err) {
      console.error('Erreur /api/contact :', err.message);
      return fail(500, 'Erreur serveur.');
    }
  },
};
