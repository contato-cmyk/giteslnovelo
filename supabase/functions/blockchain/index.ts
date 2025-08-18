import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { ethers } from "https://cdn.ethers.io/lib/ethers-5.7.2.esm.min.js"

// --- Configuração ---
// TODO: Mover para variáveis de ambiente do Supabase
const INFURA_PROJECT_ID = 'SEU_ID_DE_PROJETO_INFURA'; // Você precisará de um ID de projeto da Infura
const CONTRACT_ADDRESS = 'SEU_ENDERECO_DE_CONTRATO'; // O endereço do seu contrato ESLNoveloToken
const PRIVATE_KEY = 'SUA_CHAVE_PRIVADA'; // A chave privada da carteira que vai enviar os tokens

const provider = new ethers.providers.JsonRpcProvider(`https://mainnet.infura.io/v3/${INFURA_PROJECT_ID}`);
const wallet = new ethers.Wallet(PRIVATE_KEY, provider);

const contractABI = [
  // Cole a ABI do seu contrato ESLNoveloToken aqui
  // Exemplo:
  "function balanceOf(address owner) view returns (uint256)",
  "function transfer(address to, uint256 amount) returns (bool)",
  "event Transfer(address indexed from, address indexed to, uint256 value)"
];

const contract = new ethers.Contract(CONTRACT_ADDRESS, contractABI, wallet);

serve(async (req) => {
  const { url, method } = req;
  const { pathname, searchParams } = new URL(url);

  // Roteamento simples baseado no caminho da URL
  if (method === 'GET' && pathname === '/balance') {
    const userWalletAddress = searchParams.get('address');
    if (!userWalletAddress) {
      return new Response(JSON.stringify({ error: 'Endereço da carteira é obrigatório.' }), { status: 400, headers: { "Content-Type": "application/json" } });
    }
    try {
      const balance = await contract.balanceOf(userWalletAddress);
      const formattedBalance = ethers.utils.formatUnits(balance, 18); // Assumindo 18 casas decimais
      return new Response(JSON.stringify({ tokenBalance: formattedBalance }), { headers: { "Content-Type": "application/json" } });
    } catch (error) {
      return new Response(JSON.stringify({ error: `Erro ao obter saldo: ${error.message}` }), { status: 500, headers: { "Content-Type": "application/json" } });
    }
  }

  if (method === 'POST' && pathname === '/send') {
    const { recipientAddress, amount } = await req.json();
    if (!recipientAddress || !amount) {
      return new Response(JSON.stringify({ error: 'Endereço do destinatário e quantidade são obrigatórios.' }), { status: 400, headers: { "Content-Type": "application/json" } });
    }
    try {
      const amountWei = ethers.utils.parseUnits(amount, 18); // Assumindo 18 casas decimais
      const tx = await contract.transfer(recipientAddress, amountWei);
      await tx.wait();
      return new Response(JSON.stringify({ message: 'Tokens enviados com sucesso!', transactionHash: tx.hash }), { headers: { "Content-Type": "application/json" } });
    } catch (error) {
      return new Response(JSON.stringify({ error: `Erro ao enviar tokens: ${error.message}` }), { status: 500, headers: { "Content-Type": "application/json" } });
    }
  }

  if (method === 'GET' && pathname === '/history') {
    const userWalletAddress = searchParams.get('address');
    if (!userWalletAddress) {
        return new Response(JSON.stringify({ error: 'Endereço da carteira é obrigatório.' }), { status: 400, headers: { "Content-Type": "application/json" } });
    }
    try {
        const filter = contract.filters.Transfer(userWalletAddress, null);
        const events = await contract.queryFilter(filter);
        const history = events.map(event => ({
            to: event.args?.to,
            amount: ethers.utils.formatUnits(event.args?.value, 18),
            transactionHash: event.transactionHash
        }));
        return new Response(JSON.stringify({ transactionHistory: history }), { headers: { "Content-Type": "application/json" } });
    } catch (error) {
        return new Response(JSON.stringify({ error: `Erro ao obter histórico: ${error.message}` }), { status: 500, headers: { "Content-Type": "application/json" } });
    }
  }

  return new Response(JSON.stringify({ message: "Endpoint não encontrado" }), { status: 404, headers: { "Content-Type": "application/json" } });
})