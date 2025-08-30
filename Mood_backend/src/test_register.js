const axios = require('axios');

async function run() {
  try {
    const res = await axios.post('http://localhost:3000/api/auth/register', {
      email: "worawut.096512@gmail.com",
      password: "123456",
      name: "Worawut"
    });
    console.log(res.data);
  } catch (e) {
    console.error(e.response ? e.response.data : e.message);
  }
}

run();
