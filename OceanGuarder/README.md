# OceanGuard - Marine Conservation Initiative Funding
## 🌊 Overview

OceanGuard is a decentralized crowdfunding platform built on the Stacks blockchain for marine conservation initiatives. The smart contract enables conservation organizations to launch projects, raise funds from supporters, and transparently track milestone achievements in protecting our oceans.

## 🎯 Key Features

- **Decentralized Funding**: No intermediaries between supporters and conservation projects
- **Milestone-Based Releases**: Funds released progressively as conservation goals are achieved
- **Time-Bound Projects**: Built-in deadline management to ensure timely action
- **Automatic Refunds**: Supporters automatically reclaim contributions from failed initiatives
- **Transparent Tracking**: All conservation activities recorded on-chain
- **Supporter Protection**: Funds returned if milestones aren't achieved by deadline

## 🔄 How It Works

### For Initiative Leads (Conservation Organizations)

1. **Launch Initiative**: Create a conservation project with funding goal and milestones
2. **Receive Contributions**: Accept STX tokens from supporters worldwide
3. **Achieve Milestones**: Complete conservation activities and mark milestones
4. **Release Funds**: Access funds proportionally as milestones are completed

### For Supporters (Contributors)

1. **Browse Initiatives**: Review active marine conservation projects
2. **Contribute Funds**: Send STX tokens to support ocean protection
3. **Track Progress**: Monitor milestone achievements
4. **Automatic Refunds**: Receive funds back if initiative fails or expires

## 📖 Smart Contract Functions

### Public Functions

#### `launch-initiative`
Creates a new marine conservation initiative.

```clarity
(launch-initiative (funding-goal uint) (total-milestones uint) (duration uint))
```

**Parameters:**
- `funding-goal`: Total STX tokens required (must be > 0)
- `total-milestones`: Number of conservation milestones (1-10)
- `duration`: Project deadline in blocks (max 52,560 blocks ≈ 1 year)

**Returns:** `(ok initiative-id)` on success

**Example:**
```clarity
;; Launch initiative requiring 1000 STX, 5 milestones, 10,000 block duration
(launch-initiative u1000 u5 u10000)
```

---

#### `contribute-to-initiative`
Support a conservation initiative with STX tokens.

```clarity
(contribute-to-initiative (initiative-id uint) (contribution uint))
```

**Parameters:**
- `initiative-id`: ID of the initiative to support
- `contribution`: Amount of STX to contribute (must be > 0)

**Returns:** `(ok true)` if contribution accepted, `(ok false)` if funding goal reached

**Requirements:**
- Initiative must be in RESEARCH status
- Initiative must not be expired
- Contribution must be > 0

---

#### `achieve-milestone`
Mark a conservation milestone as complete (Initiative Lead only).

```clarity
(achieve-milestone (initiative-id uint))
```

**Parameters:**
- `initiative-id`: ID of the initiative

**Returns:** `(ok true)` on successful milestone completion

**Requirements:**
- Caller must be initiative lead
- Initiative must be in RESEARCH status
- Initiative must not be expired
- Milestones remaining to complete

---

#### `release-conservation-funds`
Withdraw funds after all milestones are achieved (Initiative Lead only).

```clarity
(release-conservation-funds (initiative-id uint))
```

**Parameters:**
- `initiative-id`: ID of the initiative

**Returns:** `(ok true)` if funds transferred successfully

**Requirements:**
- Caller must be initiative lead
- Initiative must be in PROTECTING status
- Funding goal must be reached
- Initiative must not be expired

---

#### `withdraw-contribution`
Reclaim contribution from failed or expired initiative (Supporter only).

```clarity
(withdraw-contribution (initiative-id uint))
```

**Parameters:**
- `initiative-id`: ID of the initiative

**Returns:** `(ok true)` if refund processed successfully

**Requirements:**
- Initiative must be in RESEARCH status
- Initiative failed to complete milestones OR expired

---

### Read-Only Functions

The contract uses standard map getters to query data:

```clarity
;; Get initiative details
(map-get? conservation-initiatives initiative-id)

;; Get supporter contribution
(map-get? supporter-contributions {initiative-id: u1, supporter: 'SP123...})
```

## 📊 Status States

| State | Value | Description |
|-------|-------|-------------|
| `STATUS-RESEARCH` | u1 | Active funding and milestone completion phase |
| `STATUS-PROTECTING` | u2 | All milestones achieved, conservation operational |
| `STATUS-ABANDONED` | u3 | Initiative cancelled or failed |
| `STATUS-EXPIRED` | u4 | Deadline passed without completion |

## ⚠️ Error Codes

| Error | Code | Description |
|-------|------|-------------|
| `ERR_INITIATIVE_NOT_FOUND` | u400 | Initiative ID does not exist |
| `ERR_FUNDING_LIMIT_REACHED` | u401 | Initiative has reached funding goal |
| `ERR_INITIATIVE_FAILED` | u402 | Initiative failed or was abandoned |
| `ERR_NOT_INITIATIVE_LEAD` | u403 | Caller is not the initiative lead |
| `ERR_MILESTONES_INCOMPLETE` | u404 | Not all milestones completed |
| `ERR_INVALID_FUNDING_GOAL` | u405 | Funding goal must be > 0 |
| `ERR_INVALID_MILESTONES` | u406 | Milestones must be 1-10 |
| `ERR_INVALID_CONTRIBUTION` | u407 | Contribution must be > 0 |
| `ERR_INVALID_INITIATIVE_ID` | u408 | Initiative ID is invalid |
| `ERR_INVALID_STATUS` | u409 | Operation not allowed in current status |
| `ERR_INITIATIVE_EXPIRED` | u410 | Initiative deadline has passed |
| `ERR_INVALID_DURATION` | u411 | Duration must be 1-52,560 blocks |

## 💡 Usage Examples

### Example 1: Complete Initiative Lifecycle

```clarity
;; 1. Conservation org launches coral reef restoration initiative
(contract-call? .oceanguard launch-initiative u5000 u4 u15000)
;; Returns: (ok u0) - Initiative ID is 0

;; 2. Supporters contribute funds
(contract-call? .oceanguard contribute-to-initiative u0 u1000)
(contract-call? .oceanguard contribute-to-initiative u0 u2000)
(contract-call? .oceanguard contribute-to-initiative u0 u2000)
;; Total: 5000 STX contributed

;; 3. Initiative lead completes milestones
(contract-call? .oceanguard achieve-milestone u0)
(contract-call? .oceanguard achieve-milestone u0)
(contract-call? .oceanguard achieve-milestone u0)
(contract-call? .oceanguard achieve-milestone u0)
;; All 4 milestones completed - status changes to PROTECTING

;; 4. Lead withdraws funds
(contract-call? .oceanguard release-conservation-funds u0)
;; Funds transferred to initiative lead
```

### Example 2: Failed Initiative with Refund

```clarity
;; 1. Launch initiative
(contract-call? .oceanguard launch-initiative u3000 u3 u5000)
;; Returns: (ok u1)

;; 2. Partial funding received
(contract-call? .oceanguard contribute-to-initiative u1 u500)

;; 3. Time passes and deadline expires (block-height > deadline)

;; 4. Supporter reclaims contribution
(contract-call? .oceanguard withdraw-contribution u1)
;; Returns: (ok true) - 500 STX refunded
```

## 🔒 Security Features

### Input Validation
- All numeric inputs validated for positive values
- Milestone count limited to reasonable range (1-10)
- Duration capped at ~1 year of blocks
- Initiative IDs verified against counter

### Authorization
- Only initiative leads can achieve milestones
- Only initiative leads can withdraw funds
- Only contributors can reclaim their specific contributions

### State Management
- Status transitions enforced logically
- Deadline checks prevent operations on expired initiatives
- Milestone completion verified before fund release

### Fund Safety
- STX transfers use `try!` for atomic operations
- Refunds only process for failed/expired initiatives
- Proportional fund release based on milestone completion

##  Testing

### Unit Tests

```clarity
;; Test initiative creation
(define-public (test-launch-initiative)
  (let ((result (contract-call? .oceanguard launch-initiative u1000 u5 u10000)))
    (asserts! (is-ok result) (err "Launch failed"))
    (ok true)))

;; Test contribution
(define-public (test-contribute)
  (begin
    (contract-call? .oceanguard launch-initiative u1000 u5 u10000)
    (let ((result (contract-call? .oceanguard contribute-to-initiative u0 u500)))
      (asserts! (is-ok result) (err "Contribution failed"))
      (ok true))))

;; Test milestone achievement
(define-public (test-achieve-milestone)
  (begin
    (contract-call? .oceanguard launch-initiative u1000 u5 u10000)
    (let ((result (contract-call? .oceanguard achieve-milestone u0)))
      (asserts! (is-ok result) (err "Milestone failed"))
      (ok true))))
```

### Integration Test Scenarios

1. **Full Success Path**: Launch → Fund → Complete Milestones → Withdraw
2. **Partial Funding Expiry**: Launch → Partial Fund → Expire → Refund
3. **Multiple Initiatives**: Create and manage concurrent projects
4. **Edge Cases**: Test boundary values for all parameters

##  Deployment

### Prerequisites
- Stacks blockchain node access
- Clarity CLI tools installed
- Testnet/Mainnet STX tokens for deployment

### Deployment Steps

1. **Deploy to Testnet**
```bash
clarinet contract deploy oceanguard --testnet
```

2. **Verify Deployment**
```bash
clarinet contract call oceanguard launch-initiative u1000 u3 u5000 --testnet
```

3. **Test All Functions**
- Create test initiatives
- Make test contributions
- Complete test milestones
- Verify refund mechanism

4. **Deploy to Mainnet**
```bash
clarinet contract deploy oceanguard --mainnet
```

## Future Enhancements

- Multi-token support (beyond STX)
- Initiative categories and tagging
- Reputation system for initiative leads
- Geographic filtering for local conservation
- Integration with real-world conservation metrics
- NFT rewards for top supporters

## Contributing

Contributions welcome! Please ensure:
- All tests pass
- Code follows Clarity best practices
- Security considerations documented
- No new compiler warnings
