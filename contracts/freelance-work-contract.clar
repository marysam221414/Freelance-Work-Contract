(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-already-exists (err u106))
(define-constant err-milestone-not-pending (err u107))
(define-constant err-contract-not-active (err u108))
(define-constant err-invalid-milestone (err u109))
(define-constant err-deadline-passed (err u110))
(define-constant err-invalid-deadline (err u111))
(define-constant err-dispute-exists (err u112))
(define-constant err-not-disputed (err u113))
(define-constant err-dispute-resolved (err u114))

(define-data-var next-contract-id uint u1)
(define-data-var next-milestone-id uint u1)
(define-data-var next-dispute-id uint u1)

(define-map contracts
  { contract-id: uint }
  {
    client: principal,
    freelancer: principal,
    total-amount: uint,
    status: (string-ascii 20),
    created-at: uint,
    completed-at: (optional uint)
  }
)

(define-map milestones
  { milestone-id: uint }
  {
    contract-id: uint,
    description: (string-ascii 200),
    amount: uint,
    status: (string-ascii 20),
    created-at: uint,
    completed-at: (optional uint),
    approved-at: (optional uint),
    deadline: uint
  }
)

(define-map escrow-balances
  { contract-id: uint }
  { balance: uint }
)

(define-map contract-milestones
  { contract-id: uint }
  { milestone-ids: (list 50 uint) }
)

(define-map disputes
  { dispute-id: uint }
  {
    milestone-id: uint,
    raised-by: principal,
    reason: (string-ascii 300),
    status: (string-ascii 20),
    arbiter: (optional principal),
    resolution: (optional (string-ascii 20)),
    created-at: uint,
    resolved-at: (optional uint)
  }
)

(define-read-only (get-contract (contract-id uint))
  (map-get? contracts { contract-id: contract-id })
)

(define-read-only (get-milestone (milestone-id uint))
  (map-get? milestones { milestone-id: milestone-id })
)

(define-read-only (get-escrow-balance (contract-id uint))
  (default-to u0 (get balance (map-get? escrow-balances { contract-id: contract-id })))
)

(define-read-only (get-contract-milestones (contract-id uint))
  (default-to (list) (get milestone-ids (map-get? contract-milestones { contract-id: contract-id })))
)

(define-read-only (get-next-contract-id)
  (var-get next-contract-id)
)

(define-read-only (get-next-milestone-id)
  (var-get next-milestone-id)
)

(define-read-only (get-dispute (dispute-id uint))
  (map-get? disputes { dispute-id: dispute-id })
)

(define-read-only (get-next-dispute-id)
  (var-get next-dispute-id)
)

(define-read-only (is-milestone-overdue (milestone-id uint))
  (match (get-milestone milestone-id)
    milestone-data (and
      (is-eq (get status milestone-data) "pending")
      (> stacks-block-height (get deadline milestone-data))
    )
    false
  )
)

(define-public (create-contract (freelancer principal) (total-amount uint))
  (let
    (
      (contract-id (var-get next-contract-id))
    )
    (asserts! (> total-amount u0) err-invalid-amount)
    (asserts! (not (is-eq tx-sender freelancer)) err-unauthorized)
    
    (map-set contracts
      { contract-id: contract-id }
      {
        client: tx-sender,
        freelancer: freelancer,
        total-amount: total-amount,
        status: "active",
        created-at: stacks-block-height,
        completed-at: none
      }
    )
    
    (map-set escrow-balances
      { contract-id: contract-id }
      { balance: u0 }
    )
    
    (map-set contract-milestones
      { contract-id: contract-id }
      { milestone-ids: (list) }
    )
    
    (var-set next-contract-id (+ contract-id u1))
    (ok contract-id)
  )
)

(define-public (add-milestone (contract-id uint) (description (string-ascii 200)) (amount uint) (deadline uint))
  (let
    (
      (contract-data (unwrap! (get-contract contract-id) err-not-found))
      (milestone-id (var-get next-milestone-id))
      (current-milestones (get-contract-milestones contract-id))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> deadline stacks-block-height) err-invalid-deadline)
    (asserts! (is-eq tx-sender (get client contract-data)) err-unauthorized)
    (asserts! (is-eq (get status contract-data) "active") err-contract-not-active)
    
    (map-set milestones
      { milestone-id: milestone-id }
      {
        contract-id: contract-id,
        description: description,
        amount: amount,
        status: "pending",
        created-at: stacks-block-height,
        completed-at: none,
        approved-at: none,
        deadline: deadline
      }
    )
    
    (map-set contract-milestones
      { contract-id: contract-id }
      { milestone-ids: (unwrap! (as-max-len? (append current-milestones milestone-id) u50) err-invalid-milestone) }
    )
    
    (var-set next-milestone-id (+ milestone-id u1))
    (ok milestone-id)
  )
)

(define-public (fund-escrow (contract-id uint) (amount uint))
  (let
    (
      (contract-data (unwrap! (get-contract contract-id) err-not-found))
      (current-balance (get-escrow-balance contract-id))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-eq tx-sender (get client contract-data)) err-unauthorized)
    (asserts! (is-eq (get status contract-data) "active") err-contract-not-active)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set escrow-balances
      { contract-id: contract-id }
      { balance: (+ current-balance amount) }
    )
    
    (ok true)
  )
)

(define-public (complete-milestone (milestone-id uint))
  (let
    (
      (milestone-data (unwrap! (get-milestone milestone-id) err-not-found))
      (contract-data (unwrap! (get-contract (get contract-id milestone-data)) err-not-found))
    )
    (asserts! (is-eq tx-sender (get freelancer contract-data)) err-unauthorized)
    (asserts! (is-eq (get status milestone-data) "pending") err-milestone-not-pending)
    (asserts! (is-eq (get status contract-data) "active") err-contract-not-active)
    (asserts! (<= stacks-block-height (get deadline milestone-data)) err-deadline-passed)
    
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone-data {
        status: "completed",
        completed-at: (some stacks-block-height)
      })
    )
    
    (ok true)
  )
)

(define-public (approve-milestone (milestone-id uint))
  (let
    (
      (milestone-data (unwrap! (get-milestone milestone-id) err-not-found))
      (contract-data (unwrap! (get-contract (get contract-id milestone-data)) err-not-found))
      (escrow-balance (get-escrow-balance (get contract-id milestone-data)))
      (milestone-amount (get amount milestone-data))
    )
    (asserts! (is-eq tx-sender (get client contract-data)) err-unauthorized)
    (asserts! (is-eq (get status milestone-data) "completed") err-invalid-status)
    (asserts! (>= escrow-balance milestone-amount) err-insufficient-funds)
    (asserts! (is-eq (get status contract-data) "active") err-contract-not-active)
    
    (try! (as-contract (stx-transfer? milestone-amount tx-sender (get freelancer contract-data))))
    
    (map-set escrow-balances
      { contract-id: (get contract-id milestone-data) }
      { balance: (- escrow-balance milestone-amount) }
    )
    
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone-data {
        status: "approved",
        approved-at: (some stacks-block-height)
      })
    )
    
    (ok true)
  )
)

(define-public (cancel-contract (contract-id uint))
  (let
    (
      (contract-data (unwrap! (get-contract contract-id) err-not-found))
      (escrow-balance (get-escrow-balance contract-id))
    )
    (asserts! (is-eq tx-sender (get client contract-data)) err-unauthorized)
    (asserts! (is-eq (get status contract-data) "active") err-contract-not-active)
    
    (if (> escrow-balance u0)
      (try! (as-contract (stx-transfer? escrow-balance tx-sender (get client contract-data))))
      true
    )
    
    (map-set contracts
      { contract-id: contract-id }
      (merge contract-data {
        status: "cancelled",
        completed-at: (some stacks-block-height)
      })
    )
    
    (map-set escrow-balances
      { contract-id: contract-id }
      { balance: u0 }
    )
    
    (ok true)
  )
)

(define-public (complete-contract (contract-id uint))
  (let
    (
      (contract-data (unwrap! (get-contract contract-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get client contract-data)) err-unauthorized)
    (asserts! (is-eq (get status contract-data) "active") err-contract-not-active)
    
    (map-set contracts
      { contract-id: contract-id }
      (merge contract-data {
        status: "completed",
        completed-at: (some stacks-block-height)
      })
    )
    
    (ok true)
  )
)

(define-public (raise-dispute (milestone-id uint) (reason (string-ascii 300)))
  (let
    (
      (milestone-data (unwrap! (get-milestone milestone-id) err-not-found))
      (contract-data (unwrap! (get-contract (get contract-id milestone-data)) err-not-found))
      (dispute-id (var-get next-dispute-id))
    )
    (asserts! (or (is-eq tx-sender (get client contract-data)) (is-eq tx-sender (get freelancer contract-data))) err-unauthorized)
    (asserts! (is-eq (get status contract-data) "active") err-contract-not-active)
    (asserts! (is-none (map-get? disputes { dispute-id: milestone-id })) err-dispute-exists)
    
    (map-set disputes
      { dispute-id: dispute-id }
      {
        milestone-id: milestone-id,
        raised-by: tx-sender,
        reason: reason,
        status: "pending",
        arbiter: none,
        resolution: none,
        created-at: stacks-block-height,
        resolved-at: none
      }
    )
    
    (var-set next-dispute-id (+ dispute-id u1))
    (ok dispute-id)
  )
)

(define-public (assign-arbiter (dispute-id uint) (arbiter principal))
  (let
    (
      (dispute-data (unwrap! (get-dispute dispute-id) err-not-found))
      (milestone-data (unwrap! (get-milestone (get milestone-id dispute-data)) err-not-found))
      (contract-data (unwrap! (get-contract (get contract-id milestone-data)) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status dispute-data) "pending") err-dispute-resolved)
    
    (map-set disputes
      { dispute-id: dispute-id }
      (merge dispute-data {
        arbiter: (some arbiter),
        status: "assigned"
      })
    )
    
    (ok true)
  )
)

(define-public (resolve-dispute (dispute-id uint) (resolution (string-ascii 20)) (award-to-freelancer bool))
  (let
    (
      (dispute-data (unwrap! (get-dispute dispute-id) err-not-found))
      (milestone-data (unwrap! (get-milestone (get milestone-id dispute-data)) err-not-found))
      (contract-data (unwrap! (get-contract (get contract-id milestone-data)) err-not-found))
      (escrow-balance (get-escrow-balance (get contract-id milestone-data)))
      (milestone-amount (get amount milestone-data))
      (arbiter (unwrap! (get arbiter dispute-data) err-unauthorized))
    )
    (asserts! (is-eq tx-sender arbiter) err-unauthorized)
    (asserts! (is-eq (get status dispute-data) "assigned") err-not-disputed)
    (asserts! (>= escrow-balance milestone-amount) err-insufficient-funds)
    
    (if award-to-freelancer
      (try! (as-contract (stx-transfer? milestone-amount tx-sender (get freelancer contract-data))))
      (try! (as-contract (stx-transfer? milestone-amount tx-sender (get client contract-data))))
    )
    
    (map-set escrow-balances
      { contract-id: (get contract-id milestone-data) }
      { balance: (- escrow-balance milestone-amount) }
    )
    
    (map-set disputes
      { dispute-id: dispute-id }
      (merge dispute-data {
        status: "resolved",
        resolution: (some resolution),
        resolved-at: (some stacks-block-height)
      })
    )
    
    (map-set milestones
      { milestone-id: (get milestone-id dispute-data) }
      (merge milestone-data {
        status: (if award-to-freelancer "approved" "disputed"),
        approved-at: (if award-to-freelancer (some stacks-block-height) none)
      })
    )
    
    (ok true)
  )
)

(define-public (extend-milestone-deadline (milestone-id uint) (new-deadline uint))
  (let
    (
      (milestone-data (unwrap! (get-milestone milestone-id) err-not-found))
      (contract-data (unwrap! (get-contract (get contract-id milestone-data)) err-not-found))
    )
    (asserts! (is-eq tx-sender (get freelancer contract-data)) err-unauthorized)
    (asserts! (is-eq (get status milestone-data) "pending") err-milestone-not-pending)
    (asserts! (is-eq (get status contract-data) "active") err-contract-not-active)
    (asserts! (> new-deadline (get deadline milestone-data)) err-invalid-deadline)
    
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone-data {
        deadline: new-deadline
      })
    )
    
    (ok true)
  )
)

(define-public (withdraw-remaining-funds (contract-id uint))
  (let
    (
      (contract-data (unwrap! (get-contract contract-id) err-not-found))
      (escrow-balance (get-escrow-balance contract-id))
    )
    (asserts! (is-eq tx-sender (get client contract-data)) err-unauthorized)
    (asserts! (or (is-eq (get status contract-data) "completed") (is-eq (get status contract-data) "cancelled")) err-invalid-status)
    (asserts! (> escrow-balance u0) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? escrow-balance tx-sender (get client contract-data))))
    
    (map-set escrow-balances
      { contract-id: contract-id }
      { balance: u0 }
    )
    
    (ok true)
  )
)