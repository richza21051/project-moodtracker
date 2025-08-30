const nodemailer = require('nodemailer');

const transporter = nodemailer.createTransport({
  service: 'gmail',
  auth: { user: process.env.GMAIL_USER, pass: process.env.GMAIL_PASS },
});

// ฟังก์ชันส่งเมลยืนยัน
async function sendVerificationEmail(toEmail, link) {
  return transporter.sendMail({
    from: `"MoodApp" <${process.env.GMAIL_USER}>`,
    to: toEmail,
    subject: 'ยืนยันอีเมลของคุณ',
    html: `
      <div style="font-family:Arial,sans-serif;line-height:1.6">
        <h2>ยืนยันอีเมล</h2>
        <p>กดลิงก์ด้านล่างเพื่อยืนยันบัญชีของคุณ (ลิงก์หมดอายุใน 60 นาที)</p>
        <p><a href="${link}" style="display:inline-block;padding:10px 14px;border:1px solid #222;border-radius:6px;text-decoration:none">ยืนยันอีเมล</a></p>
        <p>หรือคัดลอกลิงก์นี้: <br>${link}</p>
      </div>
    `,
  });
}

// endpoint สำหรับทดสอบส่งเมล (ใช้ใน index.js)
async function testSendMail(req, res) {
  try {
    const info = await transporter.sendMail({
      from: `"MoodApp" <${process.env.GMAIL_USER}>`,
      to: process.env.GMAIL_USER,
      subject: 'ทดสอบส่งเมลจาก Node.js',
      text: 'ส่งสำเร็จ ✅',
    });
    res.json({ message: 'ส่งเมลแล้ว', id: info.messageId });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'ส่งเมลไม่สำเร็จ', error: String(err) });
  }
}

module.exports = { sendVerificationEmail, testSendMail };
