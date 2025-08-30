require('dotenv').config();
const nodemailer = require('nodemailer');

async function sendTest() {
  const transporter = nodemailer.createTransport({
    service: 'gmail',
    auth: {
      user: process.env.GMAIL_USER,
      pass: process.env.GMAIL_PASS
    }
  });

  try {
    const info = await transporter.sendMail({
      from: `"MoodApp Test" <${process.env.GMAIL_USER}>`,
      to: process.env.GMAIL_USER,   // ส่งกลับไปหาเมลคุณเองก่อน
      subject: "ทดสอบส่งเมลจาก Node.js",
      text: "สวัสดีครับ คุณ Worawut! นี่คือการทดสอบส่งอีเมลผ่าน Gmail App Password ✅",
    });

    console.log("ส่งอีเมลสำเร็จ:", info.messageId);
  } catch (err) {
    console.error("เกิดข้อผิดพลาด:", err);
  }
}

sendTest();
