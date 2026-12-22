const crypto = require('crypto');
const { AppError } = require('../middleware/validate');
const tokens = require('../services/authTokenService');

const SUPPORTED_ROLES = new Set([
  'quality_inspector',
  'quality_manager',
  'company_manager'
]);

function configuredUsers() {
  if (process.env.AUTH_USERS_JSON) {
    let users;
    try {
      users = JSON.parse(process.env.AUTH_USERS_JSON);
    } catch {
      throw new AppError(503, 'AUTH_USERS_JSON must contain valid JSON');
    }
    if (!Array.isArray(users) || users.length === 0) {
      throw new AppError(503, 'AUTH_USERS_JSON must contain at least one user');
    }

    const seenEmails = new Set();
    return users.map((user) => {
      if (!user || typeof user !== 'object' || Array.isArray(user)) {
        throw new AppError(503, 'AUTH_USERS_JSON contains an invalid user');
      }
      const email = typeof user.email === 'string'
        ? user.email.trim().toLowerCase()
        : '';
      const salt = typeof user.salt === 'string' ? user.salt : '';
      const hash = typeof user.hash === 'string' ? user.hash : '';
      const role = typeof user.role === 'string' ? user.role : '';
      const facility = typeof user.facility === 'string'
        ? user.facility
        : process.env.AUTH_FACILITY || 'FreshGuard';
      const fullName = typeof user.full_name === 'string' && user.full_name.trim()
        ? user.full_name.trim()
        : email;

      if (!email || email.length > 254 || !salt || !hash ||
          !SUPPORTED_ROLES.has(role) || Buffer.from(hash, 'base64url').length !== 64) {
        throw new AppError(503, 'AUTH_USERS_JSON contains incomplete credentials');
      }
      if (seenEmails.has(email)) {
        throw new AppError(503, 'AUTH_USERS_JSON contains duplicate email addresses');
      }
      seenEmails.add(email);
      return { email, salt, hash, role, facility, fullName };
    });
  }

  const email = (process.env.AUTH_EMAIL || '').trim().toLowerCase();
  const salt = process.env.AUTH_PASSWORD_SALT || '';
  const hash = process.env.AUTH_PASSWORD_HASH || '';
  const role = process.env.AUTH_ROLE || 'quality_inspector';
  if (!email || !salt || !hash) return [];
  if (!SUPPORTED_ROLES.has(role) || Buffer.from(hash, 'base64url').length !== 64) {
    throw new AppError(503, 'Legacy authentication credentials are misconfigured');
  }
  return [{
    email,
    salt,
    hash,
    role,
    facility: process.env.AUTH_FACILITY || 'FreshGuard',
    fullName: email
  }];
}

function login(req, res) {
  const email = typeof req.body?.email === 'string' ? req.body.email.trim().toLowerCase() : '';
  const password = typeof req.body?.password === 'string' ? req.body.password : '';
  const users = configuredUsers();

  if (users.length === 0 || !process.env.AUTH_JWT_SECRET) {
    throw new AppError(503, 'Authentication is not configured on this server');
  }
  if (!email || password.length === 0) {
    throw new AppError(400, 'email and password are required');
  }
  if (email.length > 254 || password.length > 128) {
    throw new AppError(400, 'email or password is too long');
  }

  const user = users.find((candidate) => candidate.email === email);
  const credentialUser = user || users[0];
  const actualHash = crypto.scryptSync(password, credentialUser.salt, 64);
  const expected = Buffer.from(credentialUser.hash, 'base64url');
  if (!user || expected.length !== actualHash.length ||
      !crypto.timingSafeEqual(actualHash, expected)) {
    throw new AppError(401, 'Invalid email or password');
  }

  const token = tokens.issue({ email: user.email, role: user.role, facility: user.facility });
  res.json({
    token,
    expires_in: tokens.TOKEN_LIFETIME_SECONDS,
    user: {
      id: user.email,
      full_name: user.fullName,
      role: user.role,
      facility: user.facility
    }
  });
}

module.exports = { login };
