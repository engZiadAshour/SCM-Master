const crypto = require('crypto');

const TOKEN_LIFETIME_SECONDS = 8 * 60 * 60;

function sign(payload) {
  const secret = process.env.AUTH_JWT_SECRET;
  if (!secret || secret.length < 32) {
    throw new Error('AUTH_JWT_SECRET must contain at least 32 characters');
  }
  const header = Buffer.from(JSON.stringify({ alg: 'HS256', typ: 'JWT' })).toString('base64url');
  const body = Buffer.from(JSON.stringify(payload)).toString('base64url');
  const unsigned = `${header}.${body}`;
  const signature = crypto.createHmac('sha256', secret).update(unsigned).digest('base64url');
  return `${unsigned}.${signature}`;
}

function verify(token) {
  const secret = process.env.AUTH_JWT_SECRET;
  if (!secret || secret.length < 32 || typeof token !== 'string') return null;
  const parts = token.split('.');
  if (parts.length !== 3) return null;
  const unsigned = `${parts[0]}.${parts[1]}`;
  const expected = crypto.createHmac('sha256', secret).update(unsigned).digest();
  let actual;
  try {
    actual = Buffer.from(parts[2], 'base64url');
    const header = JSON.parse(Buffer.from(parts[0], 'base64url').toString('utf8'));
    const payload = JSON.parse(Buffer.from(parts[1], 'base64url').toString('utf8'));
    if (header.alg !== 'HS256' || header.typ !== 'JWT') return null;
    if (actual.length !== expected.length || !crypto.timingSafeEqual(actual, expected)) return null;
    if (!Number.isInteger(payload.exp) || payload.exp <= Math.floor(Date.now() / 1000)) return null;
    return payload;
  } catch (_) {
    return null;
  }
}

function issue({ email, role, facility }) {
  const now = Math.floor(Date.now() / 1000);
  return sign({
    sub: email,
    role,
    facility,
    iat: now,
    exp: now + TOKEN_LIFETIME_SECONDS
  });
}

module.exports = { issue, verify, TOKEN_LIFETIME_SECONDS };
