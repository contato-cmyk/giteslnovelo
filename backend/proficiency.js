const express = require('express');
const db = require('./db');
const authenticateToken = require('./middleware'); // Middleware para autenticação
const router = express.Router();

// Middleware para verificar se o usuário é admin
const authorizeAdmin = (req, res, next) => {
  if (!req.user || !req.user.isAdmin) {
    return res.status(403).json({ error: 'Acesso negado. Apenas administradores podem realizar esta ação.' });
  }
  next();
};

// Rota para o usuário submeter sua descrição de proficiência
router.post('/submit-proficiency', authenticateToken, async (req, res) => {
  const { description } = req.body;
  const userId = req.user.userId;

  if (!description || description.trim() === '') {
    return res.status(400).json({ error: 'A descrição da proficiência não pode ser vazia.' });
  }

  try {
    const queryText = `
      UPDATE Usuarios
      SET proficiency_description = $1,
          proficiency_status = 'pending_review',
          proficiency_submitted_at = NOW()
      WHERE id = $2
      RETURNING id, nome, email, proficiency_status, proficiency_description;
    `;
    const values = [description, userId];
    const { rows } = await db.query(queryText, values);

    if (rows.length === 0) {
      return res.status(404).json({ error: 'Usuário não encontrado.' });
    }

    res.status(200).json({ message: 'Descrição de proficiência enviada para revisão.', user: rows[0] });
  } catch (err) {
    console.error('Erro ao submeter proficiência:', err);
    res.status(500).json({ error: 'Erro interno do servidor ao submeter a proficiência.' });
  }
});

// Rota para listar todas as submissões de proficiência pendentes (apenas para admin)
router.get('/pending-proficiencies', authenticateToken, authorizeAdmin, async (req, res) => {
  try {
    const queryText = `
      SELECT id, nome, email, proficiency_status, proficiency_description, proficiency_submitted_at
      FROM Usuarios
      WHERE proficiency_status = 'pending_review'
      ORDER BY proficiency_submitted_at ASC;
    `;
    const { rows } = await db.query(queryText);
    res.status(200).json(rows);
  } catch (err) {
    console.error('Erro ao listar proficiências pendentes:', err);
    res.status(500).json({ error: 'Erro interno do servidor ao listar proficiências pendentes.' });
  }
});

// Rota para aprovar uma submissão de proficiência (apenas para admin)
router.post('/approve-proficiency/:userId', authenticateToken, authorizeAdmin, async (req, res) => {
  const { userId } = req.params;

  try {
    const queryText = `
      UPDATE Usuarios
      SET proficiency_status = 'approved',
          proficiency_reviewed_at = NOW()
      WHERE id = $1
      RETURNING id, nome, email, proficiency_status;
    `;
    const values = [userId];
    const { rows } = await db.query(queryText, values);

    if (rows.length === 0) {
      return res.status(404).json({ error: 'Usuário não encontrado ou proficiência não pendente.' });
    }

    res.status(200).json({ message: 'Proficiência aprovada com sucesso.', user: rows[0] });
  } catch (err) {
    console.error('Erro ao aprovar proficiência:', err);
    res.status(500).json({ error: 'Erro interno do servidor ao aprovar a proficiência.' });
  }
});

// Rota para rejeitar uma submissão de proficiência (apenas para admin)
router.post('/reject-proficiency/:userId', authenticateToken, authorizeAdmin, async (req, res) => {
  const { userId } = req.params;

  try {
    const queryText = `
      UPDATE Usuarios
      SET proficiency_status = 'rejected',
          proficiency_reviewed_at = NOW()
      WHERE id = $1
      RETURNING id, nome, email, proficiency_status;
    `;
    const values = [userId];
    const { rows } = await db.query(queryText, values);

    if (rows.length === 0) {
      return res.status(404).json({ error: 'Usuário não encontrado ou proficiência não pendente.' });
    }

    res.status(200).json({ message: 'Proficiência rejeitada.', user: rows[0] });
  } catch (err) {
    console.error('Erro ao rejeitar proficiência:', err);
    res.status(500).json({ error: 'Erro interno do servidor ao rejeitar a proficiência.' });
  }
});

module.exports = router;
