const { ethers } = require('ethers');

// Carrega as variáveis de ambiente (ex: de um arquivo .env)
// require('dotenv').config();

const RPC_URL = process.env.RPC_URL;
const BACKEND_WALLET_PRIVATE_KEY = process.env.BACKEND_WALLET_PRIVATE_KEY;
const TOKEN_CONTRACT_ADDRESS = process.env.TOKEN_CONTRACT_ADDRESS;

// ABI (Application Binary Interface) do nosso Smart Contract ESLNoveloToken
// Esta é a representação JSON do nosso contrato, que o ethers.js usa para saber como interagir com ele.
const tokenAbi = [
  "constructor(address initialOwner)",
  "event Approval(address indexed owner, address indexed spender, uint256 value)",
  "event OwnershipTransferred(address indexed previousOwner, address indexed newOwner)",
  "event Transfer(address indexed from, address indexed to, uint256 value)",
  "function allowance(address owner, address spender) view returns (uint256)",
  "function approve(address spender, uint256 value) returns (bool)",
  "function balanceOf(address account) view returns (uint256)",
  "function decimals() view returns (uint8)",
  "function distributeTokens(address[] recipients, uint256[] amounts)",
  "function mint(address to, uint256 amount)",
  "function name() view returns (string)",
  "function owner() view returns (address)",
  "function renounceOwnership()",
  "function symbol() view returns (string)",
  "function totalSupply() view returns (uint256)",
  "function transfer(address to, uint256 value) returns (bool)",
  "function transferFrom(address from, address to, uint256 value) returns (bool)",
  "function transferOwnership(address newOwner)"
];

let provider, wallet, contract;

// Função de inicialização para configurar a conexão com o blockchain
function initialize() {
  // Verifica se as variáveis de ambiente essenciais estão configuradas
  if (!RPC_URL || !BACKEND_WALLET_PRIVATE_KEY || !TOKEN_CONTRACT_ADDRESS) {
    console.warn('\n*** AVISO: Variáveis de ambiente do Blockchain não configuradas (RPC_URL, BACKEND_WALLET_PRIVATE_KEY, TOKEN_CONTRACT_ADDRESS) ***');
    console.warn('O blockchainService operará em modo MOCK. Nenhuma transação real será feita.\n');
    return false; // Indica que a inicialização falhou
  }

  try {
    // 1. Conecta-se ao nó Ethereum
    provider = new ethers.JsonRpcProvider(RPC_URL);

    // 2. Cria uma instância da carteira do backend
    wallet = new ethers.Wallet(BACKEND_WALLET_PRIVATE_KEY, provider);

    // 3. Cria uma instância do contrato, conectada à nossa carteira
    contract = new ethers.Contract(TOKEN_CONTRACT_ADDRESS, tokenAbi, wallet);

    console.log('✅ blockchainService conectado com sucesso à rede Ethereum.');
    console.log(`   - Endereço do Contrato: ${TOKEN_CONTRACT_ADDRESS}`);
    console.log(`   - Carteira do Backend: ${wallet.address}`);
    return true; // Indica sucesso
  } catch (error) {
    console.error('❌ Erro ao inicializar o blockchainService:', error);
    return false;
  }
}

const isInitialized = initialize();

/**
 * Distribui as recompensas de um plano de recuperação de ativos.
 * Esta função chama o método `distributeTokens` do smart contract.
 *
 * @param {Array<Object>} investors - Uma lista de objetos, onde cada objeto contém `walletAddress` e `tokenAmount`.
 * @returns {Promise<string>} O hash da transação se for bem-sucedida.
 */
async function distributeRecoveryRewards(investors) {
  if (!isInitialized) {
    console.log('MODO MOCK: Simulando distribuição de tokens...');
    const mockDistribution = investors.map(inv => `   - Enviando ${inv.tokenAmount} tokens para ${inv.walletAddress}`).join('\n');
    console.log(mockDistribution);
    return `mock_tx_${Date.now()}`; // Retorna um hash de transação mockado
  }

  try {
    const recipients = investors.map(inv => inv.walletAddress);
    // Os valores de token precisam ser convertidos para a menor unidade do token (wei-like)
    // Nosso ERC20 padrão tem 18 casas decimais.
    const amounts = investors.map(inv => ethers.parseUnits(inv.tokenAmount.toString(), 18));

    // Primeiro, o proprietário precisa ter os tokens. Vamos criar (mint) a quantidade total para a carteira do backend.
    const totalAmountToDistribute = amounts.reduce((acc, amount) => acc + amount, 0n); // 0n é a sintaxe para BigInt zero
    
    console.log(`Criando (minting) ${ethers.formatUnits(totalAmountToDistribute, 18)} tokens para a carteira do backend...`);
    const mintTx = await contract.mint(wallet.address, totalAmountToDistribute);
    await mintTx.wait(); // Espera a transação de mint ser confirmada
    console.log(`   - Transação de Mint confirmada: ${mintTx.hash}`);

    // Agora, distribui os tokens
    console.log('Distribuindo tokens para os investidores...');
    const distributeTx = await contract.distributeTokens(recipients, amounts);
    await distributeTx.wait(); // Espera a transação de distribuição ser confirmada
    console.log(`   - Transação de Distribuição confirmada: ${distributeTx.hash}`);

    return distributeTx.hash;

  } catch (error) {
    console.error('Erro ao distribuir recompensas no blockchain:', error);
    // Lança o erro para que a camada de serviço que chamou possa tratá-lo
    throw new Error('Falha ao executar a transação de distribuição de tokens.');
  }
}

// --- Funções Mockadas Adicionadas para Compatibilidade ---

async function getESLNoveloTokenBalance(address) {
  console.log(`MODO MOCK: Chamada a getESLNoveloTokenBalance para o endereço ${address}`);
  if (!isInitialized) {
    // Retorna um valor fixo em modo mock
    return '1234.56';
  }
  try {
    const balance = await contract.balanceOf(address);
    // Formata o saldo de wei para a unidade principal (ex: ether)
    return ethers.formatUnits(balance, 18);
  } catch (error) {
    console.error(`Erro ao buscar saldo para o endereço ${address}:`, error);
    return '0.00'; // Retorna 0 em caso de erro
  }
}

async function getTransactionHistory(address) {
  console.log(`MODO MOCK: Chamada a getTransactionHistory para o endereço ${address}`);
  // Retorna um histórico de transações de exemplo
  return [
    {
      hash: '0xmock_tx_1...',
      type: 'Recebimento',
      amount: '50.75 ESLN',
      date: new Date(Date.now() - 2 * 24 * 60 * 60 * 1000).toISOString(), // 2 dias atrás
    },
    {
      hash: '0xmock_tx_2...',
      type: 'Envio',
      amount: '20.00 ESLN',
      date: new Date(Date.now() - 5 * 24 * 60 * 60 * 1000).toISOString(), // 5 dias atrás
    },
    {
      hash: '0xmock_tx_3...',
      type: 'Recompensa de Recuperação',
      amount: '150.00 ESLN',
      date: new Date(Date.now() - 10 * 24 * 60 * 60 * 1000).toISOString(), // 10 dias atrás
    },
  ];
}

module.exports = { 
  distributeRecoveryRewards,
  getESLNoveloTokenBalance, // Exporta a nova função
  getTransactionHistory,    // Exporta a nova função
};