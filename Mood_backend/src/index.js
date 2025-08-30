require('dotenv').config();
const express = require('express');
const cors = require('cors');
const path = require('path');

const app = express();
app.use(cors());
app.use(express.json());

const requireAuth = require('./middlewares/auth');

app.get('/api/me', requireAuth, (req, res) => {
  // req.user คือ payload จาก JWT { uid, email, iat, exp }
  res.json({ user: req.user });
});

// เสิร์ฟไฟล์ HTML (หน้า success/failed) ไว้เปิดตรง ๆ ถ้าจำเป็น
app.use('/static', express.static(path.join(__dirname, 'views')));

// endpoint ทดสอบ
app.get('/', (req, res) => res.send('OK'));

// ทดสอบส่งเมล (ที่คุณใช้ไปแล้ว)
app.post('/mail/test', require('./mail').testSendMail);

// ใช้ชุด route สมัคร/ยืนยัน
app.use('/api/auth', require('./routes/auth'));

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => console.log(`Server running at ${process.env.APP_URL || 'http://localhost:'+PORT}`));
