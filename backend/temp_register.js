
const fetch = require('node-fetch');

async function registerUser() {
  try {
    const response = await fetch('http://localhost:3000/auth/register', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        email: 'igordnf@hotmail.com',
        password: 'admin',
      }),
    });

    const data = await response.json();

    if (response.ok) {
      console.log('Usuário registrado com sucesso:', data);
    } else {
      console.error('Erro ao registrar usuário:', data);
    }
  } catch (error) {
    console.error('Erro na requisição:', error);
  }
}

registerUser();
