const crypto = require('crypto');
const express = require('express');
const cors = require('cors');
const fetch = require('node-fetch');
const db = require('./db');
const authRoutes = require('./auth');
const proficiencyRoutes = require('./proficiency');
const serviceProvidersRoutes = require('./serviceProviders');
const recoveryRoutes = require('./recovery');
const authenticateToken = require('./middleware');
const llmService = require('./llmService');
const blockchainService = require('./blockchainService');
const reportService = require('./reportService'); // Serviço para gerar relatórios em PDF

const app = express();
app.use(cors());
const port = 3000;

app.use(express.json());

// Padronizando todas as rotas para usar o prefixo /api
app.use('/api/auth', authRoutes);
app.use('/api/proficiency', proficiencyRoutes);
app.use('/api/service-providers', serviceProvidersRoutes);

app.get('/', (req, res) => {
  res.send('API do ESL - NOVELO funcionando!');
});

// --- NOVOS ENDPOINTS DE TARIFA (consultando o banco de dados) ---

/**
 * Endpoint para buscar a tarifa mais relevante da ANEEL no banco de dados.
 */
app.get('/api/aneel-tariff', async (req, res) => {
  const { state, investmentProfile, distributor, tariffGroup } = req.query;

  if (!state || !investmentProfile) {
    return res.status(400).json({ error: 'Estado (state) e Perfil de Investimento (investmentProfile) são obrigatórios.' });
  }

  try {
    let query = 'SELECT tarifa_total, tarifa_te, tarifa_tusd FROM TarifasANEEL WHERE estado = $1 AND perfil_investimento = $2 AND NOW() BETWEEN inicio_vigencia AND fim_vigencia';
    const params = [state.toUpperCase(), investmentProfile];

    if (distributor) {
      params.push(distributor);
      query += ` AND distribuidora = ${params.length}`;
    }
    if (tariffGroup) {
      params.push(tariffGroup);
      query += ` AND classe = ${params.length}`;
    }

    query += ' ORDER BY id DESC LIMIT 1'; // Pega o registro mais recente que corresponde

    const { rows } = await db.query(query, params);

    if (rows.length > 0) {
      const tariff = rows[0];
      res.status(200).json({ te: tariff.tarifa_te, tusd: tariff.tarifa_tusd });
    } else {
      res.status(404).json({ error: 'Nenhuma tarifa ativa encontrada com os critérios fornecidos.' });
    }
  } catch (err) {
    console.error('Erro ao buscar tarifa no banco de dados:', err);
    res.status(500).json({ error: 'Erro interno do servidor.' });
  }
});

/**
 * Endpoint para obter a lista de distribuidoras para um dado estado e perfil, do banco de dados.
 */
app.get('/api/aneel-tariffs/distributors', async (req, res) => {
  const { state, investmentProfile } = req.query;

  if (!state || !investmentProfile) {
    return res.status(400).json({ error: 'Estado (state) e Perfil de Investimento (investmentProfile) são obrigatórios.' });
  }

  try {
    const query = 'SELECT DISTINCT distribuidora FROM TarifasANEEL WHERE estado = $1 AND perfil_investimento = $2 ORDER BY distribuidora ASC';
    const { rows } = await db.query(query, [state.toUpperCase(), investmentProfile]);
    const distributors = rows.map(r => r.distribuidora);
    res.status(200).json({ distributors });
  } catch (err) {
    console.error('Erro ao listar distribuidoras do banco de dados:', err);
    res.status(500).json({ error: 'Erro interno do servidor.' });
  }
});

/**
 * Endpoint para obter a lista de grupos tarifários para um dado estado, perfil e distribuidora, do banco de dados.
 */
app.get('/api/aneel-tariffs/tariff-groups', async (req, res) => {
  const { state, investmentProfile, distributor } = req.query;

  if (!state || !investmentProfile || !distributor) {
    return res.status(400).json({ error: 'Estado (state), Perfil de Investimento (investmentProfile) e Distribuidora (distributor) são obrigatórios.' });
  }

  try {
    const query = 'SELECT DISTINCT classe FROM TarifasANEEL WHERE estado = $1 AND perfil_investimento = $2 AND distribuidora = $3 ORDER BY classe ASC';
    const { rows } = await db.query(query, [state.toUpperCase(), investmentProfile, distributor]);
    const tariffGroups = rows.map(r => r.classe);
    res.status(200).json({ tariffGroups });
  } catch (err) {
    console.error('Erro ao listar grupos tarifários do banco de dados:', err);
    res.status(500).json({ error: 'Erro interno do servidor.' });
  }
});

/**
 * Endpoint para registrar uma nova usina fotovoltaica.
 */
app.post('/api/usinas', authenticateToken, async (req, res) => {
  const {
    nome_usina,
    capacidade_kwp,
    latitude,
    longitude,
    data_instalacao,
    fabricante_modulo,
    modelo_modulo,
    quantidade_modulos,
    potencia_modulo_unitario_wp,
    fabricante_inversor,
    modelo_inversor,
    quantidade_inversores,
    resultados_comissionamento, // This is expected to be a JSON string
    data_comissionamento
  } = req.body;
  
  const proprietario_id = req.user.userId;

  if (!nome_usina || !capacidade_kwp || !latitude || !longitude) {
    return res.status(400).json({ error: 'Todos os campos obrigatórios devem ser fornecidos.' });
  }

  let comissionamento_hash = null;
  if (resultados_comissionamento) {
    try {
      const parsedJson = JSON.parse(resultados_comissionamento);
      const canonicalJson = JSON.stringify(parsedJson, Object.keys(parsedJson).sort());
      comissionamento_hash = crypto.createHash('sha256').update(canonicalJson).digest('hex');
    } catch (e) {
      return res.status(400).json({ error: 'Resultados do comissionamento não é um JSON válido.' });
    }
  }

  try {
    const queryText = `INSERT INTO UsinaFotovoltaica(
      proprietario_id, nome_usina, capacidade_kwp, latitude, longitude, data_instalacao,
      fabricante_modulo, modelo_modulo, quantidade_modulos, potencia_modulo_unitario_wp,
      fabricante_inversor, modelo_inversor, quantidade_inversores,
      resultados_comissionamento, data_comissionamento, comissionamento_hash
    ) VALUES($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16) RETURNING *`;
    const values = [
      proprietario_id, nome_usina, capacidade_kwp, latitude, longitude, data_instalacao,
      fabricante_modulo, modelo_modulo, quantidade_modulos, potencia_modulo_unitario_wp,
      fabricante_inversor, modelo_inversor, quantidade_inversores,
      resultados_comissionamento, data_comissionamento, comissionamento_hash
    ];
    const { rows } = await db.query(queryText, values);
    res.status(201).json(rows[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erro interno do servidor ao registrar a usina.' });
  }
});

/**
 * Endpoint para listar as usinas de um usuário autenticado.
 */
app.get('/api/usinas', authenticateToken, async (req, res) => {
  try {
    const { rows } = await db.query('SELECT id, nome_usina FROM UsinaFotovoltaica WHERE proprietario_id = $1 ORDER BY nome_usina ASC', [req.user.userId]);
    res.status(200).json(rows);
  } catch (err) {
    console.error('Erro ao listar usinas:', err);
    res.status(500).json({ error: 'Erro interno do servidor.' });
  }
});

/**
* Endpoint para atualizar o Databook de uma usina fotovoltaica existente.
*/
app.put('/api/usinas/:id/databook', authenticateToken, async (req, res) => {
  const { id } = req.params;
  const { documentos_databook, pontuacao_databook } = req.body;

  if (!documentos_databook || pontuacao_databook === undefined) {
    return res.status(400).json({ error: 'Dados do databook e pontuação são obrigatórios.' });
  }

  try {
    const usinaResult = await db.query('SELECT proprietario_id FROM UsinaFotovoltaica WHERE id = $1', [id]);
    if (usinaResult.rows.length === 0) {
      return res.status(404).json({ error: 'Usina não encontrada.' });
    }
    if (usinaResult.rows[0].proprietario_id !== req.user.userId) {
      return res.status(403).json({ error: 'Acesso negado. Você não é o proprietário desta usina.' });
    }

    const queryText = 'UPDATE UsinaFotovoltaica SET documentos_databook = $1, pontuacao_databook = $2, updated_at = NOW() WHERE id = $3 RETURNING *';
    const values = [documentos_databook, pontuacao_databook, id];
    const { rows } = await db.query(queryText, values);

    res.status(200).json(rows[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erro interno do servidor ao atualizar o databook da usina.' });
  }
});

/**
 * Endpoint para um usuário solicitar a recuperação de um ativo (usina).
 */
app.post('/api/usinas/:id/solicitar-recuperacao', authenticateToken, async (req, res) => {
  const { id: usina_id } = req.params;
  const usuario_solicitante_id = req.user.userId;

  try {
    const usinaResult = await db.query('SELECT proprietario_id FROM UsinaFotovoltaica WHERE id = $1', [usina_id]);
    if (usinaResult.rows.length === 0) {
      return res.status(404).json({ error: 'Usina não encontrada.' });
    }
    if (usinaResult.rows[0].proprietario_id !== usuario_solicitante_id) {
      return res.status(403).json({ error: 'Acesso negado. Você não é o proprietário desta usina.' });
    }

    const existingRequest = await db.query(
      "SELECT id FROM SolicitacoesRecuperacao WHERE usina_id = $1 AND status IN ('Pendente de Análise', 'Em Análise', 'Aguardando Financiamento')",
      [usina_id]
    );

    if (existingRequest.rows.length > 0) {
      return res.status(409).json({ error: 'Já existe uma solicitação de recuperação ativa para esta usina.' });
    }

    const queryText = 'INSERT INTO SolicitacoesRecuperacao(usina_id, usuario_solicitante_id) VALUES($1, $2) RETURNING *';
    const values = [usina_id, usuario_solicitante_id];
    const { rows } = await db.query(queryText, values);

    res.status(201).json(rows[0]);
  } catch (err) {
    console.error('Erro ao solicitar recuperação de usina:', err);
    res.status(500).json({ error: 'Erro interno do servidor ao processar a solicitação.' });
  }
});

/**
 * Endpoint para listar todos os planos de recuperação abertos para investimento.
 */
app.get('/api/recuperacao/planos', async (req, res) => {
  try {
    const queryText = `
      SELECT 
        p.id, p.descricao_servicos, p.valor_estimado, p.valor_arrecadado, p.prazo_execucao_dias, p.status,
        u.nome_usina, u.capacidade_kwp, u.latitude, u.longitude
      FROM PlanosRecuperacao p
      JOIN SolicitacoesRecuperacao s ON p.solicitacao_id = s.id
      JOIN UsinaFotovoltaica u ON s.usina_id = u.id
      WHERE p.status = 'Aberto para Investimento'
      ORDER BY u.created_at ASC;
    `;
    const { rows } = await db.query(queryText);
    res.status(200).json(rows);
  } catch (err) {
    console.error('Erro ao listar planos de recuperação:', err);
    res.status(500).json({ error: 'Erro interno do servidor.' });
  }
});

/**
 * Endpoint para um investidor aplicar fundos em um plano de recuperação.
 */
app.post('/api/recuperacao/planos/:id/investir', authenticateToken, async (req, res) => {
  const { id: plano_id } = req.params;
  const investidor_id = req.user.userId;
  const { valor_investido } = req.body;

  if (!valor_investido || valor_investido <= 0) {
    return res.status(400).json({ error: 'O valor do investimento deve ser positivo.' });
  }

  try {
    await db.query('BEGIN');

    const planoResult = await db.query('SELECT * FROM PlanosRecuperacao WHERE id = $1 FOR UPDATE', [plano_id]);
    if (planoResult.rows.length === 0) {
      await db.query('ROLLBACK');
      return res.status(404).json({ error: 'Plano de recuperação não encontrado.' });
    }

    const plano = planoResult.rows[0];

    if (plano.status !== 'Aberto para Investimento') {
      await db.query('ROLLBACK');
      return res.status(409).json({ error: 'Este plano não está mais aberto para investimentos.' });
    }

    const novoValorArrecadado = parseFloat(plano.valor_arrecadado) + parseFloat(valor_investido);

    if (novoValorArrecadado > parseFloat(plano.valor_estimado)) {
      await db.query('ROLLBACK');
      return res.status(400).json({ error: 'O valor do investimento ultrapassa a meta do plano.' });
    }

    const investimentoQuery = 'INSERT INTO InvestimentosRecuperacao(plano_id, investidor_id, valor_investido) VALUES($1, $2, $3) RETURNING *';
    await db.query(investimentoQuery, [plano_id, investidor_id, valor_investido]);

    const updatePlanoQuery = 'UPDATE PlanosRecuperacao SET valor_arrecadado = $1 WHERE id = $2';
    await db.query(updatePlanoQuery, [novoValorArrecadado, plano_id]);

    if (novoValorArrecadado >= parseFloat(plano.valor_estimado)) {
      const updateStatusQuery = 'UPDATE PlanosRecuperacao SET status = $1 WHERE id = $2';
      await db.query(updateStatusQuery, ['Meta Atingida', plano_id]);
    }

    await db.query('COMMIT');

    res.status(201).json({ message: 'Investimento realizado com sucesso!', novoValorArrecadado });

  } catch (err) {
    await db.query('ROLLBACK');
    console.error('Erro ao investir no plano de recuperação:', err);
    res.status(500).json({ error: 'Erro interno do servidor ao processar o investimento.' });
  }
});

/**
 * Endpoint para obter um resumo das usinas fotovoltaicas.
 */
app.get('/api/usinas/summary', authenticateToken, async (req, res) => {
  try {
    const countResult = await db.query('SELECT COUNT(*) FROM UsinaFotovoltaica WHERE proprietario_id = $1', [req.user.userId]);
    const totalKwpResult = await db.query('SELECT SUM(capacidade_kwp) FROM UsinaFotovoltaica WHERE proprietario_id = $1', [req.user.userId]);

    const totalUsinas = parseInt(countResult.rows[0].count, 10);
    const totalKwp = parseFloat(totalKwpResult.rows[0].sum || 0);

    const valuation = totalKwp * 1000;

    res.status(200).json({
      totalUsinas,
      valuation,
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erro interno do servidor ao obter o resumo das usinas.' });
  }
});

/**
 * Endpoint para registrar a produção de energia de uma usina.
 * Protegido por autenticação.
 */
app.post('/api/usinas/:id/producao', authenticateToken, async (req, res) => {
  const { id: usina_id } = req.params;
  const { producao_kwh, data_leitura } = req.body;
  const proprietario_id = req.user.userId;

  if (!producao_kwh || !data_leitura) {
    return res.status(400).json({ error: 'Produção em kWh e data da leitura são obrigatórios.' });
  }

  try {
    // 1. Verificar se o usuário é o dono da usina
    const usinaResult = await db.query('SELECT proprietario_id FROM UsinaFotovoltaica WHERE id = $1', [usina_id]);
    if (usinaResult.rows.length === 0) {
      return res.status(404).json({ error: 'Usina não encontrada.' });
    }
    if (usinaResult.rows[0].proprietario_id !== proprietario_id) {
      return res.status(403).json({ error: 'Acesso negado. Você não é o proprietário desta usina.' });
    }

    // 2. Inserir o registro de produção
    const queryText = 'INSERT INTO ProducaoEnergia(usina_id, producao_kwh, data_hora_leitura) VALUES($1, $2, $3) RETURNING *';
    const values = [usina_id, producao_kwh, data_leitura];
    const { rows } = await db.query(queryText, values);
    const novoRegistro = rows[0];

    // 3. TODO: Chamar o serviço de blockchain para tokenizar esta produção
    // Exemplo: blockchainService.mintTokens(proprietario_id, novoRegistro.producao_kwh, novoRegistro.id);
    console.log(`Produção registrada. Disparar tokenização para ${novoRegistro.producao_kwh} kWh.`);

    res.status(201).json(novoRegistro);
  } catch (err) {
    console.error('Erro ao registrar produção de energia:', err);
    res.status(500).json({ error: 'Erro interno do servidor.' });
  }
});

/**
 * Endpoint para obter sugestões de investimento via LLM.
 */
app.post('/api/llm/suggest-investment', authenticateToken, async (req, res) => {
  console.log('Dados recebidos para sugestão:', req.body); // Linha de depuração
  try {
    const suggestion = await llmService.getInvestmentSuggestion(req.body);
    res.status(200).json({ suggestion });
  } catch (error) {
    console.error("Erro no endpoint /llm/suggest-investment:", error);
    res.status(500).json({ error: "Erro ao gerar sugestão de investimento." });
  }
});

/**
 * Endpoint para buscar dados de irradiação solar.
 */
app.get('/api/solar-radiation', async (req, res) => {
  console.log(`Recebida requisição para /api/solar-radiation com lat: ${req.query.lat}, lon: ${req.query.lon}`); // Log de depuração
  const { lat, lon } = req.query;

  if (!lat || !lon) {
    return res.status(400).json({ error: 'Latitude (lat) e Longitude (lon) são obrigatórias.' });
  }

  const apiUrl = `https://api.open-meteo.com/v1/forecast?latitude=${lat}&longitude=${lon}&daily=shortwave_radiation_sum&timezone=America/Sao_Paulo`;

  try {
    const response = await fetch(apiUrl);
    const data = await response.json();

    if (response.ok) {
      const dailyRadiation = data.daily.shortwave_radiation_sum;
      const averageRadiationMJ = dailyRadiation.reduce((a, b) => a + b, 0) / dailyRadiation.length;
      const averageRadiationKWh = averageRadiationMJ * 0.277778;

      res.status(200).json({ 
        average_daily_radiation_kwh: parseFloat(averageRadiationKWh.toFixed(2))
      });
    } else {
      res.status(response.status).json({ error: 'Erro ao buscar dados de irradiação solar.', details: data });
    }
  } catch (error) {
    console.error('Erro ao conectar com a API de irradiação solar:', error);
    res.status(500).json({ error: 'Erro interno do servidor.' });
  }
});

/**
 * Endpoint para obter o saldo do ESLNoveloToken para o usuário autenticado.
 */
app.get('/api/token-balance', authenticateToken, async (req, res) => {
  const userWalletAddress = "0x70997970C51812dc3A0108C7d47860e07cdBdC58"; // Exemplo de endereço de carteira para teste

  try {
    const balance = await blockchainService.getESLNoveloTokenBalance(userWalletAddress);
    if (balance !== null) {
      res.status(200).json({ tokenBalance: balance });
    } else {
      res.status(500).json({ error: "Não foi possível obter o saldo do token." });
    }
  } catch (error) {
    console.error("Erro no endpoint /api/token-balance:", error);
    res.status(500).json({ error: "Erro interno do servidor ao obter o saldo do token." });
  }
});

/**
 * Endpoint para enviar ESLNoveloTokens para outro endereço.
 */
app.post('/api/send-token', authenticateToken, async (req, res) => {
  const { recipientAddress, amount } = req.body;

  if (!recipientAddress || !amount) {
    return res.status(400).json({ error: 'Endereço do destinatário e quantidade são obrigatórios.' });
  }

  try {
    const transactionHash = await blockchainService.sendESLNoveloToken(recipientAddress, amount);
    res.status(200).json({ message: 'Tokens enviados com sucesso!', transactionHash });
  } catch (error) {
    console.error("Erro no endpoint /api/send-token:", error);
    res.status(500).json({ error: `Erro ao enviar tokens: ${error.message}` });
  }
});

/**
 * Endpoint para obter o histórico de transações do ESLNoveloToken para o usuário autenticado.
 */
app.get('/api/transaction-history', authenticateToken, async (req, res) => {
  const userWalletAddress = "0x70997970C51812dc3A0108C7d47860e07cdBdC58"; // Exemplo de endereço de carteira para teste

  try {
    const history = await blockchainService.getTransactionHistory(userWalletAddress);
    res.status(200).json({ transactionHistory: history });
  } catch (error) {
    console.error("Erro no endpoint /api/transaction-history:", error);
    res.status(500).json({ error: "Erro interno do servidor ao obter o histórico de transações." });
  }
});

/**
 * Endpoint para gerar e baixar um relatório de simulação em PDF.
 */
app.post('/api/report', async (req, res) => {
  try {
    const simulationData = req.body;
    const pdfBuffer = await reportService.generateReport(simulationData);

    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', 'attachment; filename=relatorio-simulacao.pdf');
    res.send(pdfBuffer);

  } catch (error) {
    console.error("Erro ao gerar o relatório em PDF:", error);
    res.status(500).json({ error: "Erro interno do servidor ao gerar o relatório." });
  }
});

app.listen(port, () => {
  console.log(`Servidor da API rodando em http://localhost:${port}`);
});