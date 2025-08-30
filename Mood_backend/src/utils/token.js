const crypto = require('crypto');

function generateToken() {
  const token = crypto.randomBytes(32).toString('hex'); // ส่งให้ผู้ใช้
  const tokenHash = crypto.createHash('sha256').update(token).digest('hex'); // เก็บใน DB
  return { token, tokenHash };
}

module.exports = { generateToken };
