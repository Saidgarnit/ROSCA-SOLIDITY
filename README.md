# Daret — Smart Contract (ROSCA)

A decentralized implementation of the Moroccan "Daret" (a ROSCA — Rotating Savings and Credit Association) implemented in Solidity and tested on Remix IDE.

---

## Summary / Résumé

- English: Daret is a smart contract that lets a group of members contribute a fixed amount each round and distributes the collected pot to one member per round (rotating payout).
- Français: Daret est un contrat intelligent permettant à un groupe de membres de contribuer un montant fixe chaque tour et de distribuer le pot total à un membre par tour (paiement tournant).

---

## Contents / Contenu
- `contracts/Daret.sol` — Solidity source code (main contract).
- `README.md` — this file.
- `report/` — LaTeX / PDF project report and images (screenshots of Remix tests).
- `images/` — screenshots used in the report (createGroup, joinGroup, contributions, payout).
- `LICENSE` — project license (MIT).

---

## Features / Fonctionnalités
- Create a Daret group with configurable contribution amount and member count.
- Join a group as a member.
- Make payable contributions per round.
- Distribute payout to the next eligible member (creator action).
- Cancel a group and refund members.
- Getter functions: group details, members list, member details, contract balance, total groups.

---

## Requirements / Prérequis
- No local toolchain required to reproduce tests — Remix IDE (https://remix.ethereum.org) is sufficient.
- Optional: `solc` or a development environment (Hardhat/Foundry/Truffle) for local compilation.

---

## Quickstart: Reproduce tests in Remix (fast)
1. Open https://remix.ethereum.org.
2. Create a new file `Daret.sol` and paste the contract source.
3. In the Solidity compiler tab:
   - Select a compatible compiler (e.g. `0.8.30` or `^0.8.0`).
   - Compile `Daret.sol`.
4. In "Deploy & Run Transactions":
   - Environment: `Remix VM (JavaScript VM)`.
   - Use the provided accounts (Account 1..4).
   - Deploy the `Daret` contract.
5. Example scenario (use the UI functions in the deployed contract):
   - `createGroup(1000000000000000000, 3)`  — create group with 1 ETH contribution, 3 members.
   - Switch account to Account 2, call `joinGroup(0)`.
   - Switch to Account 3, call `joinGroup(0)`.
   - Switch to Account 4, call `joinGroup(0)` — group is now full.
   - For each member (Account 2, 3, 4): set VALUE = `1` Ether and call `makeContribution(0)`.
   - Switch to Account 1 (creator) and call `distributePayout(0)` to send the pot to the first recipient.
6. Check emitted events and the contract balance in Remix logs.

---

## Notes on security & behavior / Remarques
- Only the group creator can call `distributePayout` and `cancelGroup`.
- The contract uses checks (modifiers and custom errors) to avoid misuse (invalid amounts, double payments, non-members).
- The contract uses `.call{value: ...}("")` to transfer ETH and reverts on transfer failure.
- In production, have the code audited and consider upgradeability, withdrawal patterns, and reentrancy protections where appropriate.

---

## Files to attach for delivery / Pièces jointes à fournir
- `Daret.sol` — source code
- `Daret_Rapport_Ameliore.pdf` (or `Daret_Rapport_Ameliore.tex`) — project report (French)
- `images/` — screenshots used in the report
- Optionally a ZIP archive with all files

---

## License
This project is released under the MIT License. (Include a `LICENSE` file.)

---

## Contact
- Author / Étudiant: Said Garnit  
- Email: [your email here]  
- GitHub: https://github.com/[your-username]

---

Thank you for reviewing the project.  
Merci pour votre lecture.
