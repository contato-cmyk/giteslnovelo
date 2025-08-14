const express = require('express');
const router = express.Router();
const db = require('./db');
const authenticateToken = require('./middleware');

// Rota para registrar um novo prestador de serviço
router.post('/register', authenticateToken, async (req, res) => {
  const { company_name, cnpj, specialties, certifications } = req.body;
  const userId = req.user.userId;

  if (!company_name) {
    return res.status(400).json({ error: 'O nome da empresa é obrigatório.' });
  }

  try {
    // Primeiro, atualize a role do usuário para 'service_provider'
    await db.query('UPDATE Usuarios SET role = $1 WHERE id = $2', ['service_provider', userId]);

    // Em seguida, insira os detalhes do prestador de serviço
    const queryText = 'INSERT INTO ServiceProviders(user_id, company_name, cnpj, specialties, certifications) VALUES($1, $2, $3, $4, $5) RETURNING *';
    const values = [userId, company_name, cnpj, specialties, certifications];
    const { rows } = await db.query(queryText, values);

    res.status(201).json(rows[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erro interno do servidor ao registrar o prestador de serviço.' });
  }
});

module.exports = router;