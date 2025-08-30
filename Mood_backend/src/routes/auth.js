// src/routes/auth.js
const express = require('express');
const router = express.Router();
const path = require('path');
const bcrypt = require('bcryptjs');
const crypto = require('crypto');
const jwt = require('jsonwebtoken');

const pool = require('../db');
const { sendVerificationEmail } = require('../mail');
const { generateToken } = require('../utils/token');

const APP_URL = (process.env.APP_URL || 'http://localhost:3000').replace(/\/$/, '');
const JWT_SECRET = process.env.JWT_SECRET || 'dev-secret';
const TOKEN_TTL_MIN = Number(process.env.EMAIL_TOKEN_TTL_MIN || 60); // อายุโทเคนยืนยันอีเมล (นาที)

// ------------------------------------------------------------------
// POST /api/auth/register   สมัคร + ส่งอีเมลยืนยัน
// ------------------------------------------------------------------
router.post('/register', async (req, res) => {
  try {
    let { email, password, name } = req.body || {};
    if (!email || !password) {
      return res.status(400).json({ message: 'ต้องมี email และ password' });
    }
    email = String(email).trim().toLowerCase();
    name = (name ?? '').trim() || null;

    // ซ้ำ?
    const [dup] = await pool.query('SELECT id FROM users WHERE email=?', [email]);
    if (dup.length) {
      return res.status(409).json({ message: 'อีเมลนี้ถูกใช้แล้ว' });
    }

    // สร้างผู้ใช้
    const passwordHash = await bcrypt.hash(password, 10);
    const [result] = await pool.query(
      'INSERT INTO users (email, password_hash, name) VALUES (?,?,?)',
      [email, passwordHash, name]
    );
    const userId = result.insertId;

    // เคลียร์โทเคนเก่าถ้ามี แล้วออกโทเคนใหม่ (เก็บ hash)
    await pool.query('DELETE FROM email_verification_tokens WHERE user_id=?', [userId]);

    const { token, tokenHash } = generateToken(); // plain + hash
    const expiresAt = new Date(Date.now() + TOKEN_TTL_MIN * 60 * 1000);

    await pool.query(
      'INSERT INTO email_verification_tokens (user_id, token_hash, expires_at, created_at) VALUES (?,?,?,NOW())',
      [userId, tokenHash, expiresAt]
    );

    // ส่งลิงก์ยืนยัน (แนบ plain token)
    const link = `${APP_URL}/api/auth/verify?token=${token}`;
    await sendVerificationEmail(email, link);

    return res.json({ message: 'สมัครสำเร็จ! กรุณาเช็คอีเมลเพื่อยืนยันบัญชี' });
  } catch (e) {
    console.error('REGISTER ERROR:', e);
    return res.status(500).json({ message: 'Server error' });
  }
});

// ------------------------------------------------------------------
// GET /api/auth/verify?token=...   ลิงก์ยืนยันจากเมล
// ------------------------------------------------------------------
router.get('/verify', async (req, res) => {
  const { token } = req.query || {};
  if (!token) {
    return res
      .status(400)
      .sendFile(path.join(__dirname, '../views/verify_failed.html'));
  }

  const tokenHash = crypto.createHash('sha256').update(String(token)).digest('hex');

  try {
    const [rows] = await pool.query(
      'SELECT id, user_id, expires_at FROM email_verification_tokens WHERE token_hash=?',
      [tokenHash]
    );
    if (!rows.length) {
      return res
        .status(400)
        .sendFile(path.join(__dirname, '../views/verify_failed.html'));
    }

    const { id, user_id, expires_at } = rows[0];
    if (new Date(expires_at) < new Date()) {
      // หมดอายุ
      await pool.query('DELETE FROM email_verification_tokens WHERE id=?', [id]);
      return res
        .status(400)
        .sendFile(path.join(__dirname, '../views/verify_failed.html'));
    }

    // ยืนยันผู้ใช้
    await pool.query('UPDATE users SET is_verified=1 WHERE id=?', [user_id]);

    // ลบโทเคนนี้ทิ้งกัน reuse
    await pool.query('DELETE FROM email_verification_tokens WHERE id=?', [id]);

    return res.sendFile(path.join(__dirname, '../views/verify_success.html'));
  } catch (e) {
    console.error('VERIFY ERROR:', e);
    return res.status(500).send('Server error');
  }
});

// ------------------------------------------------------------------
// POST /api/auth/resend-verification   ส่งอีเมลยืนยันใหม่
// ------------------------------------------------------------------
router.post('/resend-verification', async (req, res) => {
  try {
    let { email } = req.body || {};
    if (!email) return res.status(400).json({ message: 'ต้องมี email' });
    email = String(email).trim().toLowerCase();

    const [u] = await pool.query('SELECT id, is_verified FROM users WHERE email=?', [email]);
    if (!u.length) return res.status(404).json({ message: 'ไม่พบบัญชีนี้' });
    if (u[0].is_verified) return res.status(400).json({ message: 'บัญชีนี้ยืนยันแล้ว' });

    // ลบโทเคนเก่าก่อน
    await pool.query('DELETE FROM email_verification_tokens WHERE user_id=?', [u[0].id]);

    // ออกโทเคนใหม่แบบ hash
    const { token, tokenHash } = generateToken();
    const expiresAt = new Date(Date.now() + TOKEN_TTL_MIN * 60 * 1000);

    await pool.query(
      'INSERT INTO email_verification_tokens (user_id, token_hash, expires_at, created_at) VALUES (?,?,?,NOW())',
      [u[0].id, tokenHash, expiresAt]
    );

    const link = `${APP_URL}/api/auth/verify?token=${token}`;
    await sendVerificationEmail(email, link);

    return res.json({ message: 'ส่งอีเมลยืนยันใหม่แล้ว' });
  } catch (e) {
    console.error('RESEND ERROR:', e);
    return res.status(500).json({ message: 'Server error' });
  }
});

// ------------------------------------------------------------------
// POST /api/auth/login   ล็อกอิน
// ------------------------------------------------------------------
router.post('/login', async (req, res) => {
  try {
    let { email, password } = req.body || {};
    if (!email || !password) {
      return res.status(400).json({ message: 'ต้องมี email และ password' });
    }
    email = String(email).trim().toLowerCase();

    const [rows] = await pool.query(
      'SELECT id, password_hash, is_verified, name FROM users WHERE email=?',
      [email]
    );
    if (!rows.length) {
      return res.status(401).json({ message: 'อีเมลหรือรหัสผ่านไม่ถูกต้อง' });
    }

    const user = rows[0];
    const ok = await bcrypt.compare(password, user.password_hash);
    if (!ok) {
      return res.status(401).json({ message: 'อีเมลหรือรหัสผ่านไม่ถูกต้อง' });
    }

    if (!user.is_verified) {
      return res.status(403).json({ message: 'ยังไม่ยืนยันอีเมล กรุณาตรวจอีเมลหรือกดส่งอีกครั้ง' });
    }

    const token = jwt.sign({ uid: user.id, email }, JWT_SECRET, { expiresIn: '7d' });
    return res.json({ token, user: { id: user.id, email, name: user.name } });
  } catch (e) {
    console.error('LOGIN ERROR:', e);
    return res.status(500).json({ message: 'Server error' });
  }
});

module.exports = router;
