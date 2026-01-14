;; title: InitiDerivs
;; version: 1.0.0
;; summary: Decentralized voting protocol for citizen-initiated legislation
;; description: A stake-weighted voting system for policy proposals with treasury-funded initiative execution

;; ========================================
;; TRAITS
;; ========================================

;; ========================================
;; TOKEN DEFINITIONS
;; ========================================

;; Governance token for stake-weighted voting
(define-fungible-token governance-token)

;; ========================================
;; CONSTANTS
;; ========================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INITIATIVE-NOT-FOUND (err u101))
(define-constant ERR-INITIATIVE-NOT-ACTIVE (err u102))
(define-constant ERR-ALREADY-VOTED (err u103))
(define-constant ERR-INSUFFICIENT-STAKE (err u104))
(define-constant ERR-VOTING-ENDED (err u105))
(define-constant ERR-VOTING-NOT-ENDED (err u106))
(define-constant ERR-INITIATIVE-NOT-PASSED (err u107))
(define-constant ERR-ALREADY-EXECUTED (err u108))
(define-constant ERR-INSUFFICIENT-TREASURY (err u109))
(define-constant ERR-INVALID-AMOUNT (err u110))
(define-constant ERR-TRANSFER-FAILED (err u111))
(define-constant ERR-INITIATIVE-EXISTS (err u112))

;; Protocol parameters
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-STAKE-TO-PROPOSE u1000000) ;; Minimum tokens to create proposal (1M micro-tokens)
(define-constant MIN-STAKE-TO-VOTE u100000) ;; Minimum tokens to vote (100K micro-tokens)
(define-constant VOTING-PERIOD u1440) ;; ~10 days in blocks (assuming ~10 min blocks)
(define-constant QUORUM-PERCENTAGE u20) ;; 20% of total supply must vote
(define-constant PASS-THRESHOLD u51) ;; 51% approval needed to pass

;; ========================================
;; DATA VARIABLES
;; ========================================

;; Initiative counter
(define-data-var initiative-counter uint u0)

;; Treasury balance tracked internally
(define-data-var treasury-balance uint u0)

;; Total staked tokens
(define-data-var total-staked uint u0)

;; Protocol active status
(define-data-var protocol-active bool true)

;; ========================================
;; DATA MAPS
;; ========================================

;; Initiative storage
(define-map initiatives
  { initiative-id: uint }
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    requested-amount: uint,
    recipient: principal,
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    total-voters: uint,
    status: (string-ascii 20),
    executed: bool
  }
)

;; Vote tracking per initiative per voter
(define-map votes
  { initiative-id: uint, voter: principal }
  {
    vote-weight: uint,
    vote-for: bool
  }
)

;; User stakes
(define-map user-stakes
  { user: principal }
  { amount: uint }
)

;; Delegation map
(define-map delegations
  { delegator: principal }
  { delegate: principal }
)

;; Delegated voting power
(define-map delegated-power
  { delegate: principal }
  { total-power: uint }
)

;; ========================================
;; PRIVATE FUNCTIONS
;; ========================================

;; Calculate voting power including delegations
(define-private (get-voting-power (voter principal))
  (let
    (
      (own-stake (default-to { amount: u0 } (map-get? user-stakes { user: voter })))
      (delegated (default-to { total-power: u0 } (map-get? delegated-power { delegate: voter })))
    )
    (+ (get amount own-stake) (get total-power delegated))
  )
)

;; Check if user has delegated their vote
(define-private (has-delegated (user principal))
  (is-some (map-get? delegations { delegator: user }))
)

;; ========================================
;; PUBLIC FUNCTIONS
;; ========================================

;; Stake tokens to participate in governance
(define-public (stake-tokens (amount uint))
  (let
    (
      (current-stake (default-to { amount: u0 } (map-get? user-stakes { user: tx-sender })))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (ft-transfer? governance-token amount tx-sender (as-contract tx-sender)))
    (map-set user-stakes
      { user: tx-sender }
      { amount: (+ (get amount current-stake) amount) }
    )
    (var-set total-staked (+ (var-get total-staked) amount))
    (ok true)
  )
)

;; Unstake tokens
(define-public (unstake-tokens (amount uint))
  (let
    (
      (current-stake (default-to { amount: u0 } (map-get? user-stakes { user: tx-sender })))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= (get amount current-stake) amount) ERR-INSUFFICIENT-STAKE)
    (try! (as-contract (ft-transfer? governance-token amount tx-sender tx-sender)))
    (map-set user-stakes
      { user: tx-sender }
      { amount: (- (get amount current-stake) amount) }
    )
    (var-set total-staked (- (var-get total-staked) amount))
    (ok true)
  )
)

;; Delegate voting power to another address
(define-public (delegate-vote (delegate principal))
  (let
    (
      (delegator-stake (default-to { amount: u0 } (map-get? user-stakes { user: tx-sender })))
      (current-delegated (default-to { total-power: u0 } (map-get? delegated-power { delegate: delegate })))
    )
    (asserts! (> (get amount delegator-stake) u0) ERR-INSUFFICIENT-STAKE)
    (asserts! (not (has-delegated tx-sender)) ERR-ALREADY-VOTED)
    (map-set delegations
      { delegator: tx-sender }
      { delegate: delegate }
    )
    (map-set delegated-power
      { delegate: delegate }
      { total-power: (+ (get total-power current-delegated) (get amount delegator-stake)) }
    )
    (ok true)
  )
)

;; Remove delegation
(define-public (undelegate-vote)
  (let
    (
      (delegation (unwrap! (map-get? delegations { delegator: tx-sender }) ERR-NOT-AUTHORIZED))
      (delegate (get delegate delegation))
      (delegator-stake (default-to { amount: u0 } (map-get? user-stakes { user: tx-sender })))
      (current-delegated (default-to { total-power: u0 } (map-get? delegated-power { delegate: delegate })))
    )
    (map-delete delegations { delegator: tx-sender })
    (map-set delegated-power
      { delegate: delegate }
      { total-power: (- (get total-power current-delegated) (get amount delegator-stake)) }
    )
    (ok true)
  )
)

;; Create a new initiative proposal
(define-public (create-initiative
  (title (string-ascii 100))
  (description (string-ascii 500))
  (requested-amount uint)
  (recipient principal))
  (let
    (
      (initiative-id (+ (var-get initiative-counter) u1))
      (proposer-stake (get-voting-power tx-sender))
    )
    (asserts! (var-get protocol-active) ERR-NOT-AUTHORIZED)
    (asserts! (>= proposer-stake MIN-STAKE-TO-PROPOSE) ERR-INSUFFICIENT-STAKE)
    (asserts! (not (has-delegated tx-sender)) ERR-NOT-AUTHORIZED)

    (map-set initiatives
      { initiative-id: initiative-id }
      {
        proposer: tx-sender,
        title: title,
        description: description,
        requested-amount: requested-amount,
        recipient: recipient,
        start-block: stacks-block-height,
        end-block: (+ stacks-block-height VOTING-PERIOD),
        votes-for: u0,
        votes-against: u0,
        total-voters: u0,
        status: "active",
        executed: false
      }
    )
    (var-set initiative-counter initiative-id)
    (ok initiative-id)
  )
)

;; Vote on an initiative
(define-public (vote (initiative-id uint) (vote-for bool))
  (let
    (
      (initiative (unwrap! (map-get? initiatives { initiative-id: initiative-id }) ERR-INITIATIVE-NOT-FOUND))
      (voter-power (get-voting-power tx-sender))
    )
    (asserts! (var-get protocol-active) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status initiative) "active") ERR-INITIATIVE-NOT-ACTIVE)
    (asserts! (<= stacks-block-height (get end-block initiative)) ERR-VOTING-ENDED)
    (asserts! (>= voter-power MIN-STAKE-TO-VOTE) ERR-INSUFFICIENT-STAKE)
    (asserts! (not (has-delegated tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? votes { initiative-id: initiative-id, voter: tx-sender })) ERR-ALREADY-VOTED)

    ;; Record the vote
    (map-set votes
      { initiative-id: initiative-id, voter: tx-sender }
      { vote-weight: voter-power, vote-for: vote-for }
    )

    ;; Update initiative vote counts
    (if vote-for
      (map-set initiatives
        { initiative-id: initiative-id }
        (merge initiative {
          votes-for: (+ (get votes-for initiative) voter-power),
          total-voters: (+ (get total-voters initiative) u1)
        })
      )
      (map-set initiatives
        { initiative-id: initiative-id }
        (merge initiative {
          votes-against: (+ (get votes-against initiative) voter-power),
          total-voters: (+ (get total-voters initiative) u1)
        })
      )
    )
    (ok true)
  )
)

;; Finalize voting and determine outcome
(define-public (finalize-initiative (initiative-id uint))
  (let
    (
      (initiative (unwrap! (map-get? initiatives { initiative-id: initiative-id }) ERR-INITIATIVE-NOT-FOUND))
      (total-votes (+ (get votes-for initiative) (get votes-against initiative)))
      (total-supply (ft-get-supply governance-token))
      (quorum-required (/ (* total-supply QUORUM-PERCENTAGE) u100))
      (approval-percentage (if (> total-votes u0)
                             (/ (* (get votes-for initiative) u100) total-votes)
                             u0))
    )
    (asserts! (is-eq (get status initiative) "active") ERR-INITIATIVE-NOT-ACTIVE)
    (asserts! (> stacks-block-height (get end-block initiative)) ERR-VOTING-NOT-ENDED)

    ;; Check if quorum met and threshold passed
    (if (and (>= total-votes quorum-required) (>= approval-percentage PASS-THRESHOLD))
      (map-set initiatives
        { initiative-id: initiative-id }
        (merge initiative { status: "passed" })
      )
      (map-set initiatives
        { initiative-id: initiative-id }
        (merge initiative { status: "failed" })
      )
    )
    (ok true)
  )
)

;; Execute a passed initiative (transfer funds from treasury)
(define-public (execute-initiative (initiative-id uint))
  (let
    (
      (initiative (unwrap! (map-get? initiatives { initiative-id: initiative-id }) ERR-INITIATIVE-NOT-FOUND))
    )
    (asserts! (is-eq (get status initiative) "passed") ERR-INITIATIVE-NOT-PASSED)
    (asserts! (not (get executed initiative)) ERR-ALREADY-EXECUTED)
    (asserts! (>= (var-get treasury-balance) (get requested-amount initiative)) ERR-INSUFFICIENT-TREASURY)

    ;; Transfer funds from contract to recipient
    (try! (as-contract (stx-transfer? (get requested-amount initiative) tx-sender (get recipient initiative))))

    ;; Update treasury balance and mark as executed
    (var-set treasury-balance (- (var-get treasury-balance) (get requested-amount initiative)))
    (map-set initiatives
      { initiative-id: initiative-id }
      (merge initiative { executed: true })
    )
    (ok true)
  )
)

;; Contribute STX to the treasury
(define-public (fund-treasury (amount uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (ok true)
  )
)

;; Mint governance tokens (admin only - for initial distribution)
(define-public (mint-tokens (recipient principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (ft-mint? governance-token amount recipient)
  )
)

;; Emergency pause (admin only)
(define-public (toggle-protocol-status)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set protocol-active (not (var-get protocol-active)))
    (ok true)
  )
)

;; ========================================
;; READ ONLY FUNCTIONS
;; ========================================

;; Get initiative details
(define-read-only (get-initiative (initiative-id uint))
  (map-get? initiatives { initiative-id: initiative-id })
)

;; Get user's vote on an initiative
(define-read-only (get-vote (initiative-id uint) (voter principal))
  (map-get? votes { initiative-id: initiative-id, voter: voter })
)

;; Get user's stake
(define-read-only (get-user-stake (user principal))
  (default-to { amount: u0 } (map-get? user-stakes { user: user }))
)

;; Get user's voting power (including delegations)
(define-read-only (get-user-voting-power (user principal))
  (get-voting-power user)
)

;; Get user's delegation
(define-read-only (get-delegation (user principal))
  (map-get? delegations { delegator: user })
)

;; Get total initiatives created
(define-read-only (get-initiative-count)
  (var-get initiative-counter)
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
  (var-get treasury-balance)
)

;; Get total staked tokens
(define-read-only (get-total-staked)
  (var-get total-staked)
)

;; Get protocol status
(define-read-only (get-protocol-status)
  (var-get protocol-active)
)

;; Check if initiative voting is active
(define-read-only (is-voting-active (initiative-id uint))
  (let
    (
      (initiative (map-get? initiatives { initiative-id: initiative-id }))
    )
    (match initiative
      init (and
        (is-eq (get status init) "active")
        (<= stacks-block-height (get end-block init))
      )
      false
    )
  )
)

;; Get governance token balance
(define-read-only (get-token-balance (user principal))
  (ft-get-balance governance-token user)
)

;; Get total token supply
(define-read-only (get-total-supply)
  (ft-get-supply governance-token)
)
