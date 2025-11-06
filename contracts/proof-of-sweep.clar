;; title: proof-of-sweep
;; version: 1.0.0
;; summary: Consensus protocol for broom-based contributions
;; description: A decentralized system for verifying and rewarding household cleaning tasks
;;              through cryptographic proof and consensus mechanisms

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-task-not-found (err u101))
(define-constant err-already-validated (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-task-expired (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-proof (err u106))
(define-constant err-already-claimed (err u107))
(define-constant err-not-validator (err u108))

;; Task validation threshold (3 validators required)
(define-constant validation-threshold u3)
(define-constant reward-amount u100)
(define-constant task-expiry-blocks u144) ;; ~24 hours

;; Data Variables
(define-data-var task-counter uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map tasks
  { task-id: uint }
  {
    creator: principal,
    description: (string-ascii 256),
    proof-hash: (buff 32),
    reward: uint,
    completed: bool,
    validated: bool,
    validation-count: uint,
    created-at: uint,
    completed-at: uint
  }
)

(define-map validators
  { validator: principal }
  {
    reputation: uint,
    tasks-validated: uint,
    is-active: bool
  }
)

(define-map task-validators
  { task-id: uint, validator: principal }
  { validated: bool, timestamp: uint }
)

(define-map user-stats
  { user: principal }
  {
    tasks-completed: uint,
    tasks-created: uint,
    total-rewards: uint
  }
)

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-validator (user principal))
  (match (map-get? validators { validator: user })
    validator-data (get is-active validator-data)
    false
  )
)

(define-private (increment-task-counter)
  (let ((current (var-get task-counter)))
    (var-set task-counter (+ current u1))
    current
  )
)

(define-private (update-user-stats-creation (user principal))
  (begin
    (match (map-get? user-stats { user: user })
      stats (map-set user-stats
        { user: user }
        (merge stats { tasks-created: (+ (get tasks-created stats) u1) })
      )
      (map-set user-stats
        { user: user }
        { tasks-completed: u0, tasks-created: u1, total-rewards: u0 }
      )
    )
    true
  )
)

(define-private (update-user-stats-completion (user principal) (reward uint))
  (begin
    (match (map-get? user-stats { user: user })
      stats (map-set user-stats
        { user: user }
        {
          tasks-completed: (+ (get tasks-completed stats) u1),
          tasks-created: (get tasks-created stats),
          total-rewards: (+ (get total-rewards stats) reward)
        }
      )
      (map-set user-stats
        { user: user }
        { tasks-completed: u1, tasks-created: u0, total-rewards: reward }
      )
    )
    true
  )
)

;; Public Functions
(define-public (register-validator (validator principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (map-set validators
      { validator: validator }
      { reputation: u100, tasks-validated: u0, is-active: true }
    )
    (ok true)
  )
)

(define-public (create-task (description (string-ascii 256)) (proof-hash (buff 32)))
  (let
    (
      (task-id (increment-task-counter))
      (current-block stacks-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (map-set tasks
      { task-id: task-id }
      {
        creator: tx-sender,
        description: description,
        proof-hash: proof-hash,
        reward: reward-amount,
        completed: false,
        validated: false,
        validation-count: u0,
        created-at: current-block,
        completed-at: u0
      }
    )
    (update-user-stats-creation tx-sender)
    (ok task-id)
  )
)

(define-public (complete-task (task-id uint) (proof (buff 32)))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-eq (get creator task) tx-sender) err-unauthorized)
    (asserts! (not (get completed task)) err-already-claimed)
    (asserts! (is-eq (get proof-hash task) proof) err-invalid-proof)
    (asserts! (< (- current-block (get created-at task)) task-expiry-blocks) err-task-expired)
    
    (map-set tasks
      { task-id: task-id }
      (merge task { completed: true, completed-at: current-block })
    )
    (ok true)
  )
)

(define-public (validate-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
      (validator-entry (map-get? task-validators { task-id: task-id, validator: tx-sender }))
      (current-validation-count (get validation-count task))
      (new-validation-count (+ current-validation-count u1))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-validator tx-sender) err-not-validator)
    (asserts! (get completed task) err-task-not-found)
    (asserts! (is-none validator-entry) err-already-validated)
    
    ;; Record validation
    (map-set task-validators
      { task-id: task-id, validator: tx-sender }
      { validated: true, timestamp: stacks-block-height }
    )
    
    ;; Update validator stats
    (match (map-get? validators { validator: tx-sender })
      validator-data (map-set validators
        { validator: tx-sender }
        (merge validator-data {
          tasks-validated: (+ (get tasks-validated validator-data) u1),
          reputation: (+ (get reputation validator-data) u10)
        })
      )
      false
    )
    
    ;; Update task validation count
    (map-set tasks
      { task-id: task-id }
      (merge task { validation-count: new-validation-count })
    )
    
    ;; Check if threshold reached and distribute reward
    (if (>= new-validation-count validation-threshold)
      (begin
        (map-set tasks
          { task-id: task-id }
          (merge task { validated: true, validation-count: new-validation-count })
        )
        (update-user-stats-completion (get creator task) (get reward task))
        (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) (get reward task)))
        (ok true)
      )
      (ok true)
    )
  )
)

(define-public (deactivate-validator (validator principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (match (map-get? validators { validator: validator })
      validator-data (begin
        (map-set validators
          { validator: validator }
          (merge validator-data { is-active: false })
        )
        (ok true)
      )
      err-not-validator
    )
  )
)

(define-public (toggle-pause)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

;; Read-Only Functions
(define-read-only (get-task (task-id uint))
  (map-get? tasks { task-id: task-id })
)

(define-read-only (get-validator-info (validator principal))
  (map-get? validators { validator: validator })
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

(define-read-only (get-task-validation (task-id uint) (validator principal))
  (map-get? task-validators { task-id: task-id, validator: validator })
)

(define-read-only (get-total-tasks)
  (var-get task-counter)
)

(define-read-only (get-total-rewards-distributed)
  (var-get total-rewards-distributed)
)

(define-read-only (is-paused)
  (var-get contract-paused)
)

(define-read-only (get-contract-owner)
  contract-owner
)
