const express = require('express');
const router = express.Router();
const db = require('./db');
const authenticateToken = require('./middleware');

// Rota para um usuário criar uma nova solicitação de recuperação
router.post('/requests', authenticateToken, async (req, res) => {
  const { usina_id } = req.body;
  const requesterId = req.user.userId;

  if (!usina_id) {
    return res.status(400).json({ error: 'O ID da usina é obrigatório.' });
  }

  try {
    // Verificar se a usina pertence ao usuário
    const usinaResult = await db.query('SELECT proprietario_id FROM UsinaFotovoltaica WHERE id = $1', [usina_id]);
    if (usinaResult.rows.length === 0) {
      return res.status(404).json({ error: 'Usina não encontrada.' });
    }
    if (usinaResult.rows[0].proprietario_id !== requesterId) {
      return res.status(403).json({ error: 'Acesso negado. Você não é o proprietário desta usina.' });
    }

    const queryText = 'INSERT INTO RecoveryRequests(usina_id, requester_id) VALUES($1, $2) RETURNING *';
    const values = [usina_id, requesterId];
    const { rows } = await db.query(queryText, values);

    res.status(201).json(rows[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erro interno do servidor ao criar a solicitação de recuperação.' });
  }
});

// Rota para prestadores de serviço obterem uma lista de solicitações de recuperação abertas
router.get('/requests', authenticateToken, async (req, res) => {
  // Adicionar verificação de role para garantir que apenas prestadores de serviço possam acessar
  const userRole = req.user.role;
  // if (userRole !== 'service_provider') {
  //   return res.status(403).json({ error: 'Acesso negado.' });
  // }

  try {
    const queryText = `
      SELECT r.id, r.status, u.nome_usina, u.capacidade_kwp, u.latitude, u.longitude
      FROM RecoveryRequests r
      JOIN UsinaFotovoltaica u ON r.usina_id = u.id
      WHERE r.status = 'open'
      ORDER BY r.created_at DESC;
    `;
    const { rows } = await db.query(queryText);
    res.status(200).json(rows);
  } catch (err) {
    console.error('Erro ao listar solicitações de recuperação:', err);
    res.status(500).json({ error: 'Erro interno do servidor.' });
  }
});

// Rota para um prestador de serviço submeter uma proposta
router.post('/requests/:id/proposals', authenticateToken, async (req, res) => {
  const { description, estimated_value } = req.body;
  const requestId = req.params.id;
  const providerId = req.user.userId; // Assuming the user is a service provider

  if (!description) {
    return res.status(400).json({ error: 'A descrição da proposta é obrigatória.' });
  }

  try {
    // Find the service provider id from the user id
    const providerResult = await db.query('SELECT id FROM ServiceProviders WHERE user_id = $1', [providerId]);
    if (providerResult.rows.length === 0) {
        return res.status(403).json({ error: 'Acesso negado. Você não é um prestador de serviço.' });
    }
    const serviceProviderId = providerResult.rows[0].id;


    const queryText = 'INSERT INTO Proposals(request_id, provider_id, description, estimated_value) VALUES($1, $2, $3, $4) RETURNING *';
    const values = [requestId, serviceProviderId, description, estimated_value];
    const { rows } = await db.query(queryText, values);

    res.status(201).json(rows[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erro interno do servidor ao submeter a proposta.' });
  }
});

// Rota para um usuário obter as propostas para sua solicitação de recuperação
router.get('/requests/:id/proposals', authenticateToken, async (req, res) => {
    const requestId = req.params.id;
    const userId = req.user.userId;

    try {
        // Verify if the user is the owner of the request
        const requestResult = await db.query('SELECT requester_id FROM RecoveryRequests WHERE id = $1', [requestId]);
        if (requestResult.rows.length === 0) {
            return res.status(404).json({ error: 'Solicitação de recuperação não encontrada.' });
        }
        if (requestResult.rows[0].requester_id !== userId) {
            return res.status(403).json({ error: 'Acesso negado. Você não é o proprietário desta solicitação.' });
        }

        const queryText = `
            SELECT p.id, p.description, p.estimated_value, p.status, sp.company_name
            FROM Proposals p
            JOIN ServiceProviders sp ON p.provider_id = sp.id
            WHERE p.request_id = $1
            ORDER BY p.created_at DESC;
        `;
        const { rows } = await db.query(queryText, [requestId]);
        res.status(200).json(rows);
    } catch (err) {
        console.error('Erro ao listar propostas:', err);
        res.status(500).json({ error: 'Erro interno do servidor.' });
    }
});

// Rota para um usuário aceitar uma proposta
"""const express = require('express');
const router = express.Router();
const db = require('./db');
const authenticateToken = require('./middleware');

// Rota para um usuário criar uma nova solicitação de recuperação
router.post('/requests', authenticateToken, async (req, res) => {
  const { usina_id, investment_needed, loss_justification } = req.body;
  const requesterId = req.user.userId;

  if (!usina_id || !investment_needed || !loss_justification) {
    return res.status(400).json({ error: 'O ID da usina, o investimento necessário e a justificativa são obrigatórios.' });
  }

  try {
    // Verificar se a usina pertence ao usuário
    const usinaResult = await db.query('SELECT proprietario_id FROM UsinaFotovoltaica WHERE id = $1', [usina_id]);
    if (usinaResult.rows.length === 0) {
      return res.status(404).json({ error: 'Usina não encontrada.' });
    }
    if (usinaResult.rows[0].proprietario_id !== requesterId) {
      return res.status(403).json({ error: 'Acesso negado. Você não é o proprietário desta usina.' });
    }

    const queryText = 'INSERT INTO RecoveryRequests(usina_id, requester_id, investment_needed, loss_justification) VALUES($1, $2, $3, $4) RETURNING *';
    const values = [usina_id, requesterId, investment_needed, loss_justification];
    const { rows } = await db.query(queryText, values);

    res.status(201).json(rows[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erro interno do servidor ao criar a solicitação de recuperação.' });
  }
});

// Rota para prestadores de serviço obterem uma lista de solicitações de recuperação abertas
router.get('/requests', authenticateToken, async (req, res) => {
  // Adicionar verificação de role para garantir que apenas prestadores de serviço possam acessar
  const userRole = req.user.role;
  // if (userRole !== 'service_provider') {
  //   return res.status(403).json({ error: 'Acesso negado.' });
  // }

  try {
    const queryText = `
      SELECT r.id, r.status, r.investment_needed, r.loss_justification, u.nome_usina, u.capacidade_kwp, u.latitude, u.longitude
      FROM RecoveryRequests r
      JOIN UsinaFotovoltaica u ON r.usina_id = u.id
      WHERE r.status = 'open'
      ORDER BY r.created_at DESC;
    `;
    const { rows } = await db.query(queryText);
    res.status(200).json(rows);
  } catch (err) {
    console.error('Erro ao listar solicitações de recuperação:', err);
    res.status(500).json({ error: 'Erro interno do servidor.' });
  }
});

// Rota para um prestador de serviço submeter uma proposta
router.post('/requests/:id/proposals', authenticateToken, async (req, res) => {
  const { description, estimated_value } = req.body;
  const requestId = req.params.id;
  const providerId = req.user.userId; // Assuming the user is a service provider

  if (!description) {
    return res.status(400).json({ error: 'A descrição da proposta é obrigatória.' });
  }

  try {
    // Find the service provider id from the user id
    const providerResult = await db.query('SELECT id FROM ServiceProviders WHERE user_id = $1', [providerId]);
    if (providerResult.rows.length === 0) {
        return res.status(403).json({ error: 'Acesso negado. Você não é um prestador de serviço.' });
    }
    const serviceProviderId = providerResult.rows[0].id;


    const queryText = 'INSERT INTO Proposals(request_id, provider_id, description, estimated_value) VALUES($1, $2, $3, $4) RETURNING *';
    const values = [requestId, serviceProviderId, description, estimated_value];
    const { rows } = await db.query(queryText, values);

    res.status(201).json(rows[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erro interno do servidor ao submeter a proposta.' });
  }
});

// Rota para um usuário obter as propostas para sua solicitação de recuperação
router.get('/requests/:id/proposals', authenticateToken, async (req, res) => {
    const requestId = req.params.id;
    const userId = req.user.userId;

    try {
        // Verify if the user is the owner of the request
        const requestResult = await db.query('SELECT requester_id FROM RecoveryRequests WHERE id = $1', [requestId]);
        if (requestResult.rows.length === 0) {
            return res.status(404).json({ error: 'Solicitação de recuperação não encontrada.' });
        }
        if (requestResult.rows[0].requester_id !== userId) {
            return res.status(403).json({ error: 'Acesso negado. Você não é o proprietário desta solicitação.' });
        }

        const queryText = `
            SELECT p.id, p.description, p.estimated_value, p.status, sp.company_name
            FROM Proposals p
            JOIN ServiceProviders sp ON p.provider_id = sp.id
            WHERE p.request_id = $1
            ORDER BY p.created_at DESC;
        `;
        const { rows } = await db.query(queryText, [requestId]);
        res.status(200).json(rows);
    } catch (err) {
        console.error('Erro ao listar propostas:', err);
        res.status(500).json({ error: 'Erro interno do servidor.' });
    }
});

// Rota para um usuário aceitar uma proposta
"""// Rota para um usuário aceitar uma proposta
router.post('/proposals/:id/accept', authenticateToken, async (req, res) => {
    const proposalId = req.params.id;
    const userId = req.user.userId;

    try {
        // Verify if the user is the owner of the request associated with the proposal
        const proposalResult = await db.query(`
            SELECT r.requester_id, p.request_id, p.estimated_value
            FROM Proposals p
            JOIN RecoveryRequests r ON p.request_id = r.id
            WHERE p.id = $1
        `, [proposalId]);

        if (proposalResult.rows.length === 0) {
            return res.status(404).json({ error: 'Proposta não encontrada.' });
        }

        const proposal = proposalResult.rows[0];
        if (proposal.requester_id !== userId) {
            return res.status(403).json({ error: 'Acesso negado. Você não é o proprietário desta solicitação.' });
        }

        // Start a transaction
        await db.query('BEGIN');

        // Update the proposal status to 'accepted'
        await db.query('UPDATE Proposals SET status = $1 WHERE id = $2', ['accepted', proposalId]);

        // Update the recovery request status to 'in_progress'
        await db.query('UPDATE RecoveryRequests SET status = $1 WHERE id = $2', ['in_progress', proposal.request_id]);

        // Reject all other proposals for the same request
        await db.query('UPDATE Proposals SET status = $1 WHERE request_id = $2 AND id != $3', ['rejected', proposal.request_id, proposalId]);

        // Create the RecoveryPlan
        const targetValue = proposal.estimated_value;
        const recoveryPlanQuery = 'INSERT INTO RecoveryPlans(proposal_id, target_value, status) VALUES($1, $2, $3) RETURNING *';
        await db.query(recoveryPlanQuery, [proposalId, targetValue, 'funding']);

        // TODO: Call blockchainService here to register the plan in the Smart Contract

        // Commit the transaction
        await db.query('COMMIT');

        res.status(200).json({ message: 'Proposta aceita e plano de recuperação criado com sucesso.' });
    } catch (err) {
        await db.query('ROLLBACK');
        console.error('Erro ao aceitar proposta:', err);
        res.status(500).json({ error: 'Erro interno do servidor.' });
    }
});

// Rota para investidores listarem os planos de recuperação disponíveis para investir
router.get('/plans', authenticateToken, async (req, res) => {
    try {
        const queryText = `
            SELECT
                rp.id,
                rp.target_value,
                rp.current_value,
                rp.status,
                rr.investment_needed,
                rr.loss_justification,
                u.nome_usina,
                u.cidade,
                u.estado,
                sp.company_name as service_provider
            FROM RecoveryPlans rp
            JOIN Proposals p ON rp.proposal_id = p.id
            JOIN RecoveryRequests rr ON p.request_id = rr.id
            JOIN UsinaFotovoltaica u ON rr.usina_id = u.id
            JOIN ServiceProviders sp ON p.provider_id = sp.id
            WHERE rp.status = 'funding'
            ORDER BY rp.created_at DESC;
        `;
        const { rows } = await db.query(queryText);
        res.status(200).json(rows);
    } catch (err) {
        console.error('Erro ao listar planos de recuperação:', err);
        res.status(500).json({ error: 'Erro interno do servidor.' });
    }
});

module.exports = router;"""

// Rota para investidores listarem os planos de recuperação disponíveis para investir
router.get('/plans', authenticateToken, async (req, res) => {
    try {
        const queryText = `
            SELECT
                rp.id,
                rp.target_value,
                rp.current_value,
                rp.status,
                u.nome_usina,
                u.cidade,
                u.estado,
                sp.company_name as service_provider
            FROM RecoveryPlans rp
            JOIN Proposals p ON rp.proposal_id = p.id
            JOIN RecoveryRequests rr ON p.request_id = rr.id
            JOIN UsinaFotovoltaica u ON rr.usina_id = u.id
            JOIN ServiceProviders sp ON p.provider_id = sp.id
            WHERE rp.status = 'funding'
            ORDER BY rp.created_at DESC;
        `;
        const { rows } = await db.query(queryText);
        res.status(200).json(rows);
    } catch (err) {
        console.error('Erro ao listar planos de recuperação:', err);
        res.status(500).json({ error: 'Erro interno do servidor.' });
    }
});

module.exports = router;""