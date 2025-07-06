const express = require('express');
const router = express.Router();
const db = require('../db/mysql');

// ✅ สมัคร
router.post('/register', (req, res) => {
  const { username, password } = req.body;

  // 👉 ตรวจสอบข้อมูลก่อน
  if (!username || !password || username.trim() === '' || password.trim() === '') {
    return res.status(400).json({ message: 'กรุณากรอกชื่อผู้ใช้และรหัสผ่าน' });
  }

  const sql = 'INSERT INTO users (username, password) VALUES (?, ?)';
  db.query(sql, [username, password], (err) => {
    if (err) return res.status(500).json({ message: 'Username already exists' });
    res.json({ message: 'Register success' });
  });
});

// ✅ ล็อกอิน
router.post('/login', (req, res) => {
  const { username, password } = req.body;

  // 👉 ตรวจสอบข้อมูลก่อน
  if (!username || !password || username.trim() === '' || password.trim() === '') {
    return res.status(400).json({ message: 'กรุณากรอกชื่อผู้ใช้และรหัสผ่าน' });
  }

  const sql = 'SELECT * FROM users WHERE username = ? AND password = ?';
  db.query(sql, [username, password], (err, result) => {
    if (err) return res.status(500).json({ message: 'Login error' });
    if (result.length > 0) {
      res.json({ message: 'Login success' });
    } else {
      res.status(401).json({ message: 'Invalid credentials' });
    }
  });
});

module.exports = router;
