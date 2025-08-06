;; DBP - Decentralized Builder Protocol
;; A decentralized protocol for recognizing and rewarding open-source contributors

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED_ACCESS (err u400))
(define-constant ERR_INVALID_INPUT (err u401))
(define-constant ERR_REWARD_ALREADY_CLAIMED (err u402))
(define-constant ERR_ROUND_NOT_ACTIVE (err u403))
(define-constant ERR_INSUFFICIENT_FUNDS (err u404))
(define-constant ERR_CONTRIBUTOR_NOT_ELIGIBLE (err u405))
(define-constant ERR_ROUND_NOT_EXISTS (err u406))
(define-constant ERR_CONTRACT_UNDERFUNDED (err u407))
(define-constant ERR_INVALID_ROUND_STATE (err u408))

;; Data Variables
(define-data-var protocol-admin principal CONTRACT_OWNER)
(define-data-var current-round uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var protocol-fee-rate uint u250) ;; 2.5% in basis points
(define-data-var minimum-reward-threshold uint u50000) ;; 0.05 STX minimum

;; Data Maps
(define-map reward-rounds 
  uint 
  {
    round-title: (string-ascii 80),
    total-allocation: uint,
    amount-awarded: uint,
    round-start-height: uint,
    round-end-height: uint,
    round-status: (string-ascii 20),
    submission-deadline: uint
  }
)

(define-map contributor-rewards 
  {round-id: uint, contributor: principal} 
  {
    reward-amount: uint,
    status: (string-ascii 20),
    project-category: (string-ascii 150),
    contribution-details: (string-ascii 1200),
    validation-height: uint,
    distribution-height: (optional uint)
  }
)

(define-map contributor-profiles
  principal
  {
    lifetime-earnings: uint,
    rounds-participated: uint,
    last-interaction-height: uint,
    reputation-score: uint,
    total-contributions: uint
  }
)

(define-map round-validators
  {round-id: uint, validator: principal}
  {
    is-authorized: bool,
    validations-performed: uint
  }
)

(define-map reward-validations
  {round-id: uint, contributor: principal, validator: principal}
  {
    is-approved: bool,
    validation-comments: (string-ascii 500),
    validation-timestamp: uint
  }
)

;; Helper functions
(define-private (min-uint (a uint) (b uint))
  (if (<= a b) a b)
)

;; Read-only functions
(define-read-only (get-protocol-admin)
  (var-get protocol-admin)
)

(define-read-only (get-current-round)
  (var-get current-round)
)

(define-read-only (get-round-details (round-id uint))
  (map-get? reward-rounds round-id)
)

(define-read-only (get-contributor-reward (round-id uint) (contributor principal))
  (map-get? contributor-rewards {round-id: round-id, contributor: contributor})
)

(define-read-only (get-contributor-profile (contributor principal))
  (default-to 
    {lifetime-earnings: u0, rounds-participated: u0, last-interaction-height: u0, reputation-score: u0, total-contributions: u0}
    (map-get? contributor-profiles contributor)
  )
)

(define-read-only (get-total-rewards-distributed)
  (var-get total-rewards-distributed)
)

(define-read-only (get-protocol-fee-rate)
  (var-get protocol-fee-rate)
)

(define-read-only (get-minimum-reward-threshold)
  (var-get minimum-reward-threshold)
)

(define-read-only (is-round-active-for-claims (round-id uint))
  (match (map-get? reward-rounds round-id)
    round-data (and 
      (is-eq (get round-status round-data) "distributing")
      (>= block-height (get round-start-height round-data))
      (<= block-height (get round-end-height round-data))
    )
    false
  )
)

(define-read-only (is-round-accepting-submissions (round-id uint))
  (match (map-get? reward-rounds round-id)
    round-data (and 
      (is-eq (get round-status round-data) "open")
      (<= block-height (get submission-deadline round-data))
    )
    false
  )
)

(define-read-only (calculate-protocol-fee (amount uint))
  (/ (* amount (var-get protocol-fee-rate)) u10000)
)

(define-read-only (get-net-reward-amount (amount uint))
  (- amount (calculate-protocol-fee amount))
)

(define-read-only (is-validator-authorized (round-id uint) (validator principal))
  (match (map-get? round-validators {round-id: round-id, validator: validator})
    validator-data (get is-authorized validator-data)
    false
  )
)

(define-read-only (get-contract-stx-balance)
  (stx-get-balance (as-contract tx-sender))
)

;; Private functions
(define-private (update-contributor-stats (contributor principal) (reward-amount uint))
  (let ((current-profile (get-contributor-profile contributor)))
    (map-set contributor-profiles contributor {
      lifetime-earnings: (+ (get lifetime-earnings current-profile) reward-amount),
      rounds-participated: (+ (get rounds-participated current-profile) u1),
      last-interaction-height: block-height,
      reputation-score: (min-uint (+ (get reputation-score current-profile) (/ reward-amount u25000)) u1500), ;; Cap at 1500
      total-contributions: (+ (get total-contributions current-profile) u1)
    })
  )
)

(define-private (transfer-protocol-fee (fee-amount uint))
  (if (> fee-amount u0)
    (as-contract (stx-transfer? fee-amount tx-sender (var-get protocol-admin)))
    (ok true)
  )
)

(define-private (validate-reward-amount (amount uint))
  (and 
    (>= amount (var-get minimum-reward-threshold))
    (<= amount u75000000) ;; Max 75 STX per reward
  )
)

;; Public functions
(define-public (initialize-reward-round 
  (round-title (string-ascii 80))
  (total-allocation uint)
  (duration-blocks uint)
  (submission-period-blocks uint)
)
  (let ((round-id (+ (var-get current-round) u1)))
    (asserts! (is-eq tx-sender (var-get protocol-admin)) ERR_UNAUTHORIZED_ACCESS)
    (asserts! (> total-allocation u0) ERR_INVALID_INPUT)
    (asserts! (> duration-blocks u0) ERR_INVALID_INPUT)
    (asserts! (< submission-period-blocks duration-blocks) ERR_INVALID_INPUT)
    
    (map-set reward-rounds round-id {
      round-title: round-title,
      total-allocation: total-allocation,
      amount-awarded: u0,
      round-start-height: block-height,
      round-end-height: (+ block-height duration-blocks),
      round-status: "open",
      submission-deadline: (+ block-height submission-period-blocks)
    })
    
    (var-set current-round round-id)
    (ok round-id)
  )
)

(define-public (submit-contribution-proposal
  (round-id uint)
  (reward-amount uint)
  (project-category (string-ascii 150))
  (contribution-details (string-ascii 1200))
)
  (let ((round-data (unwrap! (map-get? reward-rounds round-id) ERR_ROUND_NOT_EXISTS)))
    (asserts! (is-round-accepting-submissions round-id) ERR_ROUND_NOT_ACTIVE)
    (asserts! (validate-reward-amount reward-amount) ERR_INVALID_INPUT)
    (asserts! (<= (+ (get amount-awarded round-data) reward-amount) (get total-allocation round-data)) ERR_INSUFFICIENT_FUNDS)
    
    ;; Check if contributor already has a proposal for this round
    (asserts! (is-none (map-get? contributor-rewards {round-id: round-id, contributor: tx-sender})) ERR_REWARD_ALREADY_CLAIMED)
    
    ;; Create reward proposal
    (map-set contributor-rewards {round-id: round-id, contributor: tx-sender} {
      reward-amount: reward-amount,
      status: "submitted",
      project-category: project-category,
      contribution-details: contribution-details,
      validation-height: u0,
      distribution-height: none
    })
    
    (ok true)
  )
)

(define-public (validate-contribution
  (round-id uint)
  (contributor principal)
  (validation-comments (string-ascii 500))
)
  (let (
    (round-data (unwrap! (map-get? reward-rounds round-id) ERR_ROUND_NOT_EXISTS))
    (reward-data (unwrap! (map-get? contributor-rewards {round-id: round-id, contributor: contributor}) ERR_CONTRIBUTOR_NOT_ELIGIBLE))
  )
    (asserts! (is-validator-authorized round-id tx-sender) ERR_UNAUTHORIZED_ACCESS)
    (asserts! (is-eq (get status reward-data) "submitted") ERR_INVALID_ROUND_STATE)
    
    ;; Record validation
    (map-set reward-validations {round-id: round-id, contributor: contributor, validator: tx-sender} {
      is-approved: true,
      validation-comments: validation-comments,
      validation-timestamp: block-height
    })
    
    ;; Update reward status
    (map-set contributor-rewards {round-id: round-id, contributor: contributor} (merge reward-data {
      status: "validated",
      validation-height: block-height
    }))
    
    ;; Update round awarded amount
    (map-set reward-rounds round-id (merge round-data {
      amount-awarded: (+ (get amount-awarded round-data) (get reward-amount reward-data))
    }))
    
    (ok true)
  )
)

(define-public (claim-reward (round-id uint))
  (let (
    (reward-data (unwrap! (map-get? contributor-rewards {round-id: round-id, contributor: tx-sender}) ERR_CONTRIBUTOR_NOT_ELIGIBLE))
    (gross-amount (get reward-amount reward-data))
    (protocol-fee (calculate-protocol-fee gross-amount))
    (net-amount (get-net-reward-amount gross-amount))
  )
    (asserts! (is-eq (get status reward-data) "validated") ERR_REWARD_ALREADY_CLAIMED)
    (asserts! (is-round-active-for-claims round-id) ERR_ROUND_NOT_ACTIVE)
    (asserts! (>= (get-contract-stx-balance) gross-amount) ERR_CONTRACT_UNDERFUNDED)
    
    ;; Mark as distributed
    (map-set contributor-rewards {round-id: round-id, contributor: tx-sender} (merge reward-data {
      status: "distributed",
      distribution-height: (some block-height)
    }))
    
    ;; Update contributor statistics
    (update-contributor-stats tx-sender net-amount)
    
    ;; Update total rewards distributed
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) gross-amount))
    
    ;; Process protocol fee
    (try! (transfer-protocol-fee protocol-fee))
    
    ;; Transfer net reward to contributor
    (as-contract (stx-transfer? net-amount tx-sender (var-get protocol-admin)))
  )
)

(define-public (fund-protocol-treasury (amount uint))
  (stx-transfer? amount tx-sender (as-contract tx-sender))
)

(define-public (activate-reward-distribution (round-id uint))
  (let ((round-data (unwrap! (map-get? reward-rounds round-id) ERR_ROUND_NOT_EXISTS)))
    (asserts! (is-eq tx-sender (var-get protocol-admin)) ERR_UNAUTHORIZED_ACCESS)
    (asserts! (is-eq (get round-status round-data) "open") ERR_INVALID_ROUND_STATE)
    
    (map-set reward-rounds round-id (merge round-data {round-status: "distributing"}))
    (ok true)
  )
)

(define-public (finalize-round (round-id uint))
  (let ((round-data (unwrap! (map-get? reward-rounds round-id) ERR_ROUND_NOT_EXISTS)))
    (asserts! (is-eq tx-sender (var-get protocol-admin)) ERR_UNAUTHORIZED_ACCESS)
    (asserts! (is-eq (get round-status round-data) "distributing") ERR_INVALID_ROUND_STATE)
    
    (map-set reward-rounds round-id (merge round-data {round-status: "completed"}))
    (ok true)
  )
)

(define-public (authorize-validator (round-id uint) (validator principal))
  (begin
    (asserts! (is-eq tx-sender (var-get protocol-admin)) ERR_UNAUTHORIZED_ACCESS)
    (map-set round-validators {round-id: round-id, validator: validator} {
      is-authorized: true,
      validations-performed: u0
    })
    (ok true)
  )
)

(define-public (revoke-validator-authorization (round-id uint) (validator principal))
  (begin
    (asserts! (is-eq tx-sender (var-get protocol-admin)) ERR_UNAUTHORIZED_ACCESS)
    (map-set round-validators {round-id: round-id, validator: validator} {
      is-authorized: false,
      validations-performed: u0
    })
    (ok true)
  )
)

(define-public (update-protocol-fee-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender (var-get protocol-admin)) ERR_UNAUTHORIZED_ACCESS)
    (asserts! (<= new-rate u500) ERR_INVALID_INPUT) ;; Max 5%
    (var-set protocol-fee-rate new-rate)
    (ok true)
  )
)

(define-public (update-minimum-reward-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender (var-get protocol-admin)) ERR_UNAUTHORIZED_ACCESS)
    (asserts! (and (> new-threshold u0) (<= new-threshold u500000)) ERR_INVALID_INPUT) ;; Between 0 and 0.5 STX
    (var-set minimum-reward-threshold new-threshold)
    (ok true)
  )
)

(define-public (transfer-admin-rights (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get protocol-admin)) ERR_UNAUTHORIZED_ACCESS)
    (var-set protocol-admin new-admin)
    (ok true)
  )
)

(define-public (emergency-treasury-withdrawal (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender (var-get protocol-admin)) ERR_UNAUTHORIZED_ACCESS)
    (asserts! (<= amount (get-contract-stx-balance)) ERR_CONTRACT_UNDERFUNDED)
    (as-contract (stx-transfer? amount tx-sender recipient))
  )
)

;; Batch operations for efficiency
(define-public (batch-validate-contributions 
  (round-id uint)
  (validations (list 15 {contributor: principal, comments: (string-ascii 500)}))
)
  (begin
    (asserts! (is-validator-authorized round-id tx-sender) ERR_UNAUTHORIZED_ACCESS)
    (fold batch-validation-helper validations (ok round-id))
  )
)

(define-private (batch-validation-helper 
  (validation-data {contributor: principal, comments: (string-ascii 500)})
  (prev-result (response uint uint))
)
  (match prev-result
    round-id (match (validate-contribution 
                      round-id 
                      (get contributor validation-data)
                      (get comments validation-data))
               success (ok round-id)
               error-val (err error-val)
             )
    error-val (err error-val)
  )
)

;; Utility functions
(define-public (reject-contribution-proposal
  (round-id uint)
  (contributor principal)
  (rejection-reason (string-ascii 500))
)
  (let (
    (reward-data (unwrap! (map-get? contributor-rewards {round-id: round-id, contributor: contributor}) ERR_CONTRIBUTOR_NOT_ELIGIBLE))
  )
    (asserts! (is-validator-authorized round-id tx-sender) ERR_UNAUTHORIZED_ACCESS)
    (asserts! (is-eq (get status reward-data) "submitted") ERR_INVALID_ROUND_STATE)
    
    ;; Record rejection
    (map-set reward-validations {round-id: round-id, contributor: contributor, validator: tx-sender} {
      is-approved: false,
      validation-comments: rejection-reason,
      validation-timestamp: block-height
    })
    
    ;; Update reward status
    (map-set contributor-rewards {round-id: round-id, contributor: contributor} (merge reward-data {
      status: "rejected"
    }))
    
    (ok true)
  )
)