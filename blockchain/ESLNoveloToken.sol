// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title ESLNoveloToken
 * @dev Um token ERC20 com funcionalidades de propriedade e cunhagem (minting).
 * O proprietário do contrato (a carteira do backend) tem a capacidade de:
 * 1. Criar (mint) novos tokens para distribuição.
 * 2. Distribuir tokens para múltiplos endereços em uma única transação.
 */
contract ESLNoveloToken is ERC20, Ownable {
    /**
     * @dev O construtor inicializa o token com nome, símbolo e o proprietário inicial.
     * O proprietário inicial é a conta que faz o deploy do contrato.
     */
    constructor(address initialOwner) ERC20("ESLNovelo", "ESLN") Ownable(initialOwner) {}

    /**
     * @dev Cria (mints) uma `amount` de tokens para um endereço `to`.
     * Apenas o proprietário do contrato pode chamar esta função.
     * Essencial para gerar os tokens que serão distribuídos como recompensa.
     *
     * Requer:
     * - O chamador da função deve ser o proprietário (owner).
     */
    function mint(address to, uint256 amount) public onlyOwner {
        _mint(to, amount);
    }

    /**
     * @dev Distribui tokens para uma lista de destinatários.
     * Itera sobre os arrays `recipients` e `amounts`, transferindo o valor correspondente para cada um.
     * A função `transfer` é usada, o que significa que o contrato (ou o proprietário) deve ter um saldo suficiente de tokens.
     * O proprietário deve primeiro usar `mint` para criar os tokens para si mesmo (ou para o contrato) antes de chamar `distributeTokens`.
     *
     * Requer:
     * - O chamador da função deve ser o proprietário (owner).
     * - O comprimento do array `recipients` deve ser igual ao de `amounts`.
     * - O proprietário deve ter um saldo de tokens igual ou maior que a soma de todos os `amounts`.
     *
     * @param recipients Uma lista de endereços que receberão os tokens.
     * @param amounts Uma lista das respectivas quantidades de tokens a serem enviadas.
     */
    function distributeTokens(address[] calldata recipients, uint256[] calldata amounts) public onlyOwner {
        require(recipients.length == amounts.length, "ESLNoveloToken: recipients and amounts arrays must have the same length");

        for (uint256 i = 0; i < recipients.length; i++) {
            uint256 amount = amounts[i];
            address recipient = recipients[i];
            require(recipient != address(0), "ESLNoveloToken: transfer to the zero address");
            require(balanceOf(owner()) >= amount, "ESLNoveloToken: insufficient balance for distribution");
            
            transferFrom(owner(), recipient, amount);
        }
    }
}