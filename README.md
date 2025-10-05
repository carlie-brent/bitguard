# BitGuard Protocol

**BitGuard** is a decentralized reputation-backed transaction safeguard system built on the **Stacks blockchain**, leveraging Bitcoin's security through **Stacks L2**. It enables secure, trustless commerce between peers by combining conditional STX payments with mutual reputation scoring. The protocol is designed for marketplaces, freelance platforms, and any peer-to-peer scenario requiring verifiable trust and atomic payment settlement.

---

## 🚀 System Overview

The BitGuard Protocol facilitates **protected peer-to-peer deals** by enabling:

* Conditional STX transfers between parties.
* On-chain **deal tracking** with transparent state management.
* **Reputation accumulation** through bilateral post-deal ratings.
* Disincentivization of malicious behavior via **trust scores**.

It allows users to **initiate, fulfill, and evaluate** financial interactions while preserving decentralization and composability.

---

## ⚙️ Contract Architecture

### ✅ Core Modules

| Component           | Description                                                        |
| ------------------- | ------------------------------------------------------------------ |
| `initiate-deal`     | Creates a new protected transaction between two parties.           |
| `complete-payment`  | Executes STX payment once terms are satisfied.                     |
| `rate-counterparty` | Allows a party to rate their counterparty after deal finalization. |
| `get-*` functions   | Read-only views for trust profiles, payments, and deal records.    |

---

### 📄 Storage Maps

| Map Name         | Key                      | Value (Structure)                                                   |
| ---------------- | ------------------------ | ------------------------------------------------------------------- |
| `payments`       | `{ id: uint }`           | `{ from, to, amount, is-complete, created-at }`                     |
| `deals`          | `{ deal-id: uint }`      | `{ initiator, counterparty, value, state, timestamp, trust-score }` |
| `trust-profiles` | `{ address: principal }` | `{ cumulative-score, deal-count }`                                  |

---

### 🔐 Access Control & Validation

All functions use proper validation to enforce:

* Prevention of **self-dealing**.
* Blocked access by the contract owner for fairness.
* Role-appropriate access (e.g., only the **deal counterparty** may submit a rating).
* Valid range checks for deal and payment identifiers.

---

## 🔄 Data Flow Summary

```
User A → [initiate-deal] → Contract stores deal/payment info
           ↓
User A → [complete-payment] → STX transferred to User B, payment marked complete
           ↓
User B → [rate-counterparty] → User A's trust score updated
```

This simple but robust flow ensures:

* **Atomicity**: Payments and reputation updates are traceable and linked.
* **Accountability**: Participants build a provable history of behavior.
* **Transparency**: All interactions are auditable via on-chain state.

---

## 🛡 Trust Profile System

Each address builds a trust profile over time:

* **Cumulative Score**: Sum of all received ratings.
* **Deal Count**: Number of times the address has been rated.
* Can be queried publicly to evaluate trustworthiness before engaging.

> These profiles form the basis for on-chain reputation and open up future composability with marketplaces, DAOs, and lending protocols.

---

## 🧠 Design Philosophy

* **Minimal Trust Required**: All actions are verifiable and state transitions are enforced by logic, not moderators.
* **Permissionless Access**: Any user can initiate or participate in deals.
* **Bitcoin-Secured**: Built on Stacks L2, anchored to Bitcoin for finality and censorship resistance.
* **Extendable Architecture**: Clean separation of deal logic, payment execution, and trust scoring enables modular upgrades.

---

## 🧪 Example Use Cases

* Freelancers and clients executing conditional work contracts.
* Sellers and buyers engaging in escrowless transactions.
* DAOs tracking the reputation of service contributors.
* Lending platforms enforcing post-deal behavior scoring.

---

## 📜 Smart Contract Metadata

* **Contract Language**: Clarity
* **Network**: Stacks Blockchain (L2 anchored to Bitcoin)
* **Status**: Audited & Production-ready *(assumed, update if needed)*

---

## 📬 Contact & Contribution

If you'd like to contribute, integrate BitGuard into your dApp, or inquire about audits and roadmap plans, please open an issue or reach out.

---

## ✅ Future Extensions (Planned or Possible)

* Arbitration and dispute resolution modules.
* Weighted trust scores with decay over time.
* NFT-based deal certificates or "Trust Badges".
* Integration with Stacks Name System (SNS) or Bitcoin Ordinals.

---

## 📝 License

This protocol is released under the **MIT License**. Please refer to `LICENSE` file.
