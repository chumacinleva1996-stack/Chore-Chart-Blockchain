;; title: laundry-smart-contract
;; version: 1.0.0
;; summary: Auto-liquidates socks that lose their pair
;; description: A smart contract system for managing laundry items with automated
;;              liquidation of unpaired socks and cycle tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-item-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-not-orphaned (err u204))
(define-constant err-already-liquidated (err u205))
(define-constant err-cycle-in-progress (err u206))
(define-constant err-no-active-cycle (err u207))
(define-constant err-invalid-pair (err u208))

;; Liquidation occurs after 30 days (~4320 blocks assuming 10 min blocks)
(define-constant liquidation-period u4320)
(define-constant community-pool-address contract-owner)

;; Data Variables
(define-data-var item-counter uint u0)
(define-data-var cycle-counter uint u0)
(define-data-var total-liquidated uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map laundry-items
  { item-id: uint }
  {
    owner: principal,
    item-type: (string-ascii 64),
    color: (string-ascii 32),
    size: (string-ascii 16),
    pair-id: (optional uint),
    status: (string-ascii 32),
    created-at: uint,
    orphaned-at: uint,
    liquidated-at: uint
  }
)

(define-map sock-pairs
  { pair-id: uint }
  {
    sock-one: uint,
    sock-two: uint,
    owner: principal,
    is-complete: bool,
    created-at: uint
  }
)

(define-map laundry-cycles
  { cycle-id: uint }
  {
    owner: principal,
    item-count: uint,
    status: (string-ascii 32),
    started-at: uint,
    completed-at: uint
  }
)

(define-map cycle-items
  { cycle-id: uint, item-id: uint }
  { added: bool }
)

(define-map user-inventory
  { owner: principal }
  {
    total-items: uint,
    active-items: uint,
    liquidated-items: uint,
    cycles-completed: uint
  }
)

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (increment-item-counter)
  (let ((current (var-get item-counter)))
    (var-set item-counter (+ current u1))
    current
  )
)

(define-private (increment-cycle-counter)
  (let ((current (var-get cycle-counter)))
    (var-set cycle-counter (+ current u1))
    current
  )
)

(define-private (update-inventory-addition (owner principal))
  (begin
    (match (map-get? user-inventory { owner: owner })
      inventory (map-set user-inventory
        { owner: owner }
        (merge inventory {
          total-items: (+ (get total-items inventory) u1),
          active-items: (+ (get active-items inventory) u1)
        })
      )
      (map-set user-inventory
        { owner: owner }
        { total-items: u1, active-items: u1, liquidated-items: u0, cycles-completed: u0 }
      )
    )
    true
  )
)

(define-private (update-inventory-liquidation (owner principal))
  (begin
    (match (map-get? user-inventory { owner: owner })
      inventory (map-set user-inventory
        { owner: owner }
        (merge inventory {
          active-items: (- (get active-items inventory) u1),
          liquidated-items: (+ (get liquidated-items inventory) u1)
        })
      )
      false
    )
    true
  )
)

;; Public Functions
(define-public (register-sock (color (string-ascii 32)) (size (string-ascii 16)))
  (let
    (
      (item-id (increment-item-counter))
      (current-block stacks-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (map-set laundry-items
      { item-id: item-id }
      {
        owner: tx-sender,
        item-type: "sock",
        color: color,
        size: size,
        pair-id: none,
        status: "orphaned",
        created-at: current-block,
        orphaned-at: current-block,
        liquidated-at: u0
      }
    )
    (update-inventory-addition tx-sender)
    (ok item-id)
  )
)

(define-public (register-item (item-type (string-ascii 64)) (color (string-ascii 32)) (size (string-ascii 16)))
  (let
    (
      (item-id (increment-item-counter))
      (current-block stacks-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (map-set laundry-items
      { item-id: item-id }
      {
        owner: tx-sender,
        item-type: item-type,
        color: color,
        size: size,
        pair-id: none,
        status: "paired",
        created-at: current-block,
        orphaned-at: u0,
        liquidated-at: u0
      }
    )
    (update-inventory-addition tx-sender)
    (ok item-id)
  )
)

(define-public (pair-socks (sock-one-id uint) (sock-two-id uint))
  (let
    (
      (sock-one (unwrap! (map-get? laundry-items { item-id: sock-one-id }) err-item-not-found))
      (sock-two (unwrap! (map-get? laundry-items { item-id: sock-two-id }) err-item-not-found))
      (pair-id (increment-cycle-counter))
      (current-block stacks-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-eq (get owner sock-one) tx-sender) err-unauthorized)
    (asserts! (is-eq (get owner sock-two) tx-sender) err-unauthorized)
    (asserts! (is-eq (get item-type sock-one) "sock") err-invalid-pair)
    (asserts! (is-eq (get item-type sock-two) "sock") err-invalid-pair)
    (asserts! (is-eq (get color sock-one) (get color sock-two)) err-invalid-pair)
    (asserts! (is-eq (get size sock-one) (get size sock-two)) err-invalid-pair)
    (asserts! (is-none (get pair-id sock-one)) err-already-exists)
    (asserts! (is-none (get pair-id sock-two)) err-already-exists)
    
    (map-set sock-pairs
      { pair-id: pair-id }
      {
        sock-one: sock-one-id,
        sock-two: sock-two-id,
        owner: tx-sender,
        is-complete: true,
        created-at: current-block
      }
    )
    
    (map-set laundry-items
      { item-id: sock-one-id }
      (merge sock-one { pair-id: (some pair-id), status: "paired", orphaned-at: u0 })
    )
    (map-set laundry-items
      { item-id: sock-two-id }
      (merge sock-two { pair-id: (some pair-id), status: "paired", orphaned-at: u0 })
    )
    (ok pair-id)
  )
)

(define-public (unpair-socks (pair-id uint))
  (let
    (
      (pair (unwrap! (map-get? sock-pairs { pair-id: pair-id }) err-item-not-found))
      (sock-one (unwrap! (map-get? laundry-items { item-id: (get sock-one pair) }) err-item-not-found))
      (sock-two (unwrap! (map-get? laundry-items { item-id: (get sock-two pair) }) err-item-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-eq (get owner pair) tx-sender) err-unauthorized)
    (asserts! (get is-complete pair) err-not-orphaned)
    
    (map-set sock-pairs
      { pair-id: pair-id }
      (merge pair { is-complete: false })
    )
    
    (map-set laundry-items
      { item-id: (get sock-one pair) }
      (merge sock-one { status: "orphaned", orphaned-at: current-block, pair-id: none })
    )
    (map-set laundry-items
      { item-id: (get sock-two pair) }
      (merge sock-two { status: "orphaned", orphaned-at: current-block, pair-id: none })
    )
    (ok true)
  )
)

(define-public (liquidate-orphaned-sock (item-id uint))
  (let
    (
      (item (unwrap! (map-get? laundry-items { item-id: item-id }) err-item-not-found))
      (current-block stacks-block-height)
      (blocks-orphaned (- current-block (get orphaned-at item)))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-eq (get status item) "orphaned") err-not-orphaned)
    (asserts! (>= blocks-orphaned liquidation-period) err-not-orphaned)
    (asserts! (is-eq (get liquidated-at item) u0) err-already-liquidated)
    
    (map-set laundry-items
      { item-id: item-id }
      (merge item { status: "liquidated", liquidated-at: current-block })
    )
    
    (update-inventory-liquidation (get owner item))
    (var-set total-liquidated (+ (var-get total-liquidated) u1))
    (ok true)
  )
)

(define-public (start-laundry-cycle)
  (let
    (
      (cycle-id (increment-cycle-counter))
      (current-block stacks-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (map-set laundry-cycles
      { cycle-id: cycle-id }
      {
        owner: tx-sender,
        item-count: u0,
        status: "active",
        started-at: current-block,
        completed-at: u0
      }
    )
    (ok cycle-id)
  )
)

(define-public (add-item-to-cycle (cycle-id uint) (item-id uint))
  (let
    (
      (cycle (unwrap! (map-get? laundry-cycles { cycle-id: cycle-id }) err-no-active-cycle))
      (item (unwrap! (map-get? laundry-items { item-id: item-id }) err-item-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-eq (get owner cycle) tx-sender) err-unauthorized)
    (asserts! (is-eq (get owner item) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status cycle) "active") err-cycle-in-progress)
    
    (map-set cycle-items
      { cycle-id: cycle-id, item-id: item-id }
      { added: true }
    )
    
    (map-set laundry-cycles
      { cycle-id: cycle-id }
      (merge cycle { item-count: (+ (get item-count cycle) u1) })
    )
    
    (map-set laundry-items
      { item-id: item-id }
      (merge item { status: "washing" })
    )
    (ok true)
  )
)

(define-public (complete-laundry-cycle (cycle-id uint))
  (let
    (
      (cycle (unwrap! (map-get? laundry-cycles { cycle-id: cycle-id }) err-no-active-cycle))
      (current-block stacks-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-eq (get owner cycle) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status cycle) "active") err-no-active-cycle)
    
    (map-set laundry-cycles
      { cycle-id: cycle-id }
      (merge cycle { status: "completed", completed-at: current-block })
    )
    
    (match (map-get? user-inventory { owner: tx-sender })
      inventory (map-set user-inventory
        { owner: tx-sender }
        (merge inventory { cycles-completed: (+ (get cycles-completed inventory) u1) })
      )
      false
    )
    (ok true)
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
(define-read-only (get-item (item-id uint))
  (map-get? laundry-items { item-id: item-id })
)

(define-read-only (get-sock-pair (pair-id uint))
  (map-get? sock-pairs { pair-id: pair-id })
)

(define-read-only (get-cycle (cycle-id uint))
  (map-get? laundry-cycles { cycle-id: cycle-id })
)

(define-read-only (get-user-inventory (owner principal))
  (map-get? user-inventory { owner: owner })
)

(define-read-only (is-item-in-cycle (cycle-id uint) (item-id uint))
  (map-get? cycle-items { cycle-id: cycle-id, item-id: item-id })
)

(define-read-only (get-total-items)
  (var-get item-counter)
)

(define-read-only (get-total-cycles)
  (var-get cycle-counter)
)

(define-read-only (get-total-liquidated)
  (var-get total-liquidated)
)

(define-read-only (is-paused)
  (var-get contract-paused)
)

(define-read-only (get-contract-owner)
  contract-owner
)

(define-read-only (get-liquidation-period)
  liquidation-period
)
