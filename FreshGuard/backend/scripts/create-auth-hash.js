const crypto = require('crypto');

if (!process.stdin.isTTY || typeof process.stdin.setRawMode !== 'function') {
  console.error('Run this command in an interactive terminal.');
  process.exit(1);
}

process.stdout.write('Enter a password (minimum 12 characters): ');
process.stdin.setRawMode(true);
process.stdin.resume();
let password = '';

process.stdin.on('data', (chunk) => {
  for (const character of chunk.toString('utf8')) {
    if (character === '\u0003') {
      process.stdout.write('\nCancelled.\n');
      process.exit(130);
    }
    if (character === '\r' || character === '\n') {
      process.stdin.setRawMode(false);
      process.stdin.pause();
      process.stdout.write('\n');
      if (password.length < 12) {
        console.error('Password must contain at least 12 characters.');
        process.exit(1);
      }
      const salt = crypto.randomBytes(16).toString('base64url');
      const hash = crypto.scryptSync(password, salt, 64).toString('base64url');
      password = '';
      process.stdout.write(`AUTH_PASSWORD_SALT=${salt}\nAUTH_PASSWORD_HASH=${hash}\n`);
      process.exit(0);
    }
    if (character === '\u007f' || character === '\b') {
      password = password.slice(0, -1);
    } else {
      password += character;
    }
  }
});
