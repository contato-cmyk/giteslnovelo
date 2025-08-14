const { GoogleGenerativeAI } = require("@google/generative-ai");

// Verifica se a chave da API do Gemini está configurada
if (!process.env.GEMINI_API_KEY) {
  console.warn("AVISO: A variável de ambiente GEMINI_API_KEY não está definida. O serviço LLM usará uma resposta mockada.");
}

// Inicializa o cliente do Google Generative AI
// O cliente só será usado se a chave da API estiver disponível
const genAI = process.env.GEMINI_API_KEY ? new GoogleGenerativeAI(process.env.GEMINI_API_KEY) : null;
const model = genAI ? genAI.getGenerativeModel({ model: "gemini-1.5-flash" }) : null;

async function getInvestmentSuggestion(data) {
  // Se a chave da API não estiver configurada, retorna uma resposta mockada
  if (!genAI) {
    return "Sugestão Mockada: A chave da API do Gemini não foi configurada no servidor. Configure a variável de ambiente GEMINI_API_KEY para obter sugestões reais.";
  }

  const {
    investmentProfile,
    state,
    distributor,
    tariffGroup,
    investmentSize,
    monthlyConsumptionKwh,
    averageTariff,
    roi,
    paybackYears,
    connectionYear,
    systemCostPerKwp,
    annualDegradationRate,
    systemLossFactor,
    annualOMCostPerKwp
  } = data;

  // Constrói o prompt para o LLM
  const prompt = `
    Aja como um consultor de investimentos em energia solar fotovoltaica no Brasil.
    Forneça uma análise concisa e objetiva para um potencial investidor com base nos seguintes dados:

    **Perfil do Investidor:**
    - **Tipo de Cliente:** ${investmentProfile}
    - **Localização:** Estado de ${state}
    - **Distribuidora de Energia:** ${distributor}
    - **Grupo Tarifário:** ${tariffGroup}
    - **Ano de Conexão (Lei 14.300):** ${connectionYear}

    **Dados Financeiros e de Consumo:**
    - **Valor do Investimento:** R$ ${investmentSize.toLocaleString('pt-BR')}
    - **Consumo Médio Mensal:** ${monthlyConsumptionKwh} kWh
    - **Tarifa Média de Energia:** R$ ${averageTariff.toFixed(4)} por kWh

    **Parâmetros Técnicos do Sistema (Considerados na Simulação):**
    - **Custo do Sistema por kWp:** R$ ${systemCostPerKwp.toLocaleString('pt-BR')}
    - **Taxa de Degradação Anual dos Módulos:** ${(annualDegradationRate * 100).toFixed(2)}%
    - **Fator de Perdas do Sistema (sujeira, cabos, etc.):** ${((1 - systemLossFactor) * 100).toFixed(1)}%
    - **Custo Anual de O&M por kWp:** R$ ${annualOMCostPerKwp.toLocaleString('pt-BR')}

    **Resultados da Simulação Financeira:**
    - **ROI (Taxa de Retorno) Anual Estimado:** ${roi.toFixed(1)}%
    - **Payback (Tempo de Retorno) Estimado:** ${paybackYears.toFixed(1)} anos

    **Sua Tarefa:**
    Com base nesses dados, gere uma sugestão de investimento em até 3 parágrafos curtos. A linguagem deve ser clara, profissional e direta.

    **Estrutura da Resposta:**
    1.  **Parágrafo 1: Análise do Cenário.** Comente brevemente a atratividade do projeto considerando o perfil (${investmentProfile}), a localização (${state}) e os resultados financeiros (ROI e Payback). Leve em conta os parâmetros técnicos para avaliar se a simulação é otimista ou conservadora.
    2.  **Parágrafo 2: Recomendações e Pontos de Atenção.** Ofereça uma recomendação clara (ex: "prosseguir com o investimento", "avaliar com cautela", "buscar otimizações"). Mencione um ponto de atenção específico, como a importância de escolher equipamentos de qualidade, a necessidade de um bom contrato de O&M (Operação e Manutenção) ou o impacto da Lei 14.300 para o ano de conexão informado.
    3.  **Parágrafo 3: Próximos Passos.** Sugira um próximo passo prático para o investidor, como "realizar um estudo de viabilidade técnico detalhado", "solicitar orçamentos de empresas instaladoras qualificadas" ou "verificar as linhas de financiamento disponíveis para o seu perfil".

    Seja objetivo e evite jargões excessivamente técnicos.
  `;

  const executeGeneration = async (modelName) => {
    try {
      const model = genAI.getGenerativeModel({ model: modelName });
      const result = await model.generateContent(prompt);
      const response = await result.response;
      return response.text();
    } catch (error) {
      // Lança o erro para ser pego pelo bloco catch externo
      throw error;
    }
  };

  try {
    // 1ª Tentativa: Usar o modelo mais rápido (flash)
    return await executeGeneration("gemini-1.5-flash");
  } catch (error) {
    // Verifica se o erro é de sobrecarga (503)
    if (error.status === 503) {
      console.warn('Modelo gemini-1.5-flash sobrecarregado. Tentando com gemini-1.5-pro...');
      try {
        // 2ª Tentativa: Usar o modelo mais robusto (pro)
        return await executeGeneration("gemini-1.5-pro");
      } catch (proError) {
        console.error("Erro ao chamar a API do Gemini com o modelo pro:", proError);
        return "Não foi possível gerar a sugestão de investimento no momento (ambos os modelos falharam). Por favor, tente novamente mais tarde.";
      }
    }
    // Para outros tipos de erro, reporta o erro original
    console.error("Erro ao chamar a API do Gemini:", error);
    return "Não foi possível gerar a sugestão de investimento no momento. Por favor, tente novamente mais tarde.";
  }
}

module.exports = { getInvestmentSuggestion };