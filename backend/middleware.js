
const jwt = require('jsonwebtoken');
const db = require('./db'); // Importar o módulo do banco de dados

const authenticateToken = (req, res, next) => {
  const authHeader = req.headers['authorization'];
  const token = authHeader && authHeader.split(' ')[1];

  if (token == null) return res.sendStatus(401); // se não há token, não autorizado

  jwt.verify(token, 'seuSegredoJWT', async (err, user) => {
    if (err) return res.sendStatus(403); // se o token não for válido, proibido

    try {
      // Buscar informações adicionais do usuário, incluindo is_admin
      const { rows } = await db.query('SELECT id, nome, email, is_admin, proficiency_status FROM Usuarios WHERE id = $1', [user.userId]);
      if (rows.length === 0) {
        return res.sendStatus(403); // Usuário não encontrado
      }
      req.user = { ...user, isAdmin: rows[0].is_admin, proficiencyStatus: rows[0].proficiency_status };
      next();
    } catch (dbErr) {
      console.error('Erro ao buscar usuário no banco de dados durante a autenticação:', dbErr);
      res.sendStatus(500); // Erro interno do servidor
    }
  });
};

module.exports = authenticateToken;
