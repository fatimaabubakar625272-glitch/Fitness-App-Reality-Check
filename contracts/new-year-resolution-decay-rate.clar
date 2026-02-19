;; title: new-year-resolution-decay-rate
;; version: 1.0.0
;; summary: Tracks gym membership lifecycle and measures resolution decay
;; description: Measures days until gym membership becomes expensive locker

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-no-visits (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-unauthorized (err u105))

;; Decay thresholds (in days)
(define-constant threshold-excellent u28)
(define-constant threshold-good u56)
(define-constant threshold-fair u84)
(define-constant threshold-poor u112)

;; Data Variables
(define-data-var total-memberships uint u0)
(define-data-var total-visits uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map memberships
  principal
  {
    registration-date: uint,
    last-visit-date: uint,
    total-visits: uint,
    membership-fee: uint,
    is-active: bool
  }
)

(define-map visit-history
  { user: principal, visit-index: uint }
  {
    visit-date: uint,
    block-height: uint
  }
)

(define-map decay-statistics
  principal
  {
    decay-rate: uint,
    days-since-last-visit: uint,
    decay-level: (string-ascii 20),
    last-calculated: uint
  }
)

(define-map user-achievements
  principal
  {
    consistent-visitor: bool,
    decay-survivor: bool,
    comeback-champion: bool
  }
)

;; Private Functions

(define-private (calculate-days-difference (start uint) (end uint))
  (if (> end start)
    (/ (- end start) u144)
    u0
  )
)

(define-private (get-decay-level (days uint))
  (if (<= days threshold-excellent)
    "excellent"
    (if (<= days threshold-good)
      "good"
      (if (<= days threshold-fair)
        "fair"
        (if (<= days threshold-poor)
          "poor"
          "critical"
        )
      )
    )
  )
)

(define-private (update-achievement (user principal) (visits uint) (decay-rate uint))
  (let
    (
      (consistent (>= visits u12))
      (survivor (< decay-rate threshold-good))
      (comeback (and (> visits u5) (>= decay-rate threshold-fair)))
    )
    (map-set user-achievements user {
      consistent-visitor: consistent,
      decay-survivor: survivor,
      comeback-champion: comeback
    })
    true
  )
)

;; Public Functions

(define-public (register-membership (membership-fee uint))
  (let
    (
      (sender tx-sender)
      (current-block stacks-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (> membership-fee u0) err-invalid-amount)
    (asserts! (is-none (map-get? memberships sender)) err-already-registered)
    
    (map-set memberships sender {
      registration-date: current-block,
      last-visit-date: current-block,
      total-visits: u0,
      membership-fee: membership-fee,
      is-active: true
    })
    
    (var-set total-memberships (+ (var-get total-memberships) u1))
    
    (ok true)
  )
)

(define-public (record-visit)
  (let
    (
      (sender tx-sender)
      (current-block stacks-block-height)
      (membership (unwrap! (map-get? memberships sender) err-not-found))
      (visit-count (get total-visits membership))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (get is-active membership) err-unauthorized)
    
    (map-set memberships sender
      (merge membership {
        last-visit-date: current-block,
        total-visits: (+ visit-count u1)
      })
    )
    
    (map-set visit-history { user: sender, visit-index: visit-count } {
      visit-date: current-block,
      block-height: current-block
    })
    
    (var-set total-visits (+ (var-get total-visits) u1))
    
    (ok visit-count)
  )
)

(define-public (calculate-decay-rate (user principal))
  (let
    (
      (membership (unwrap! (map-get? memberships user) err-not-found))
      (current-block stacks-block-height)
      (last-visit (get last-visit-date membership))
      (days-diff (calculate-days-difference last-visit current-block))
      (decay-level-str (get-decay-level days-diff))
      (visit-count (get total-visits membership))
    )
    (asserts! (> visit-count u0) err-no-visits)
    
    (map-set decay-statistics user {
      decay-rate: days-diff,
      days-since-last-visit: days-diff,
      decay-level: decay-level-str,
      last-calculated: current-block
    })
    
    (update-achievement user visit-count days-diff)
    
    (ok days-diff)
  )
)

(define-public (deactivate-membership)
  (let
    (
      (sender tx-sender)
      (membership (unwrap! (map-get? memberships sender) err-not-found))
    )
    (asserts! (get is-active membership) err-unauthorized)
    
    (map-set memberships sender
      (merge membership { is-active: false })
    )
    
    (ok true)
  )
)

(define-public (reactivate-membership)
  (let
    (
      (sender tx-sender)
      (membership (unwrap! (map-get? memberships sender) err-not-found))
    )
    (asserts! (not (get is-active membership)) err-unauthorized)
    
    (map-set memberships sender
      (merge membership {
        is-active: true,
        last-visit-date: stacks-block-height
      })
    )
    
    (ok true)
  )
)

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

;; Read-Only Functions

(define-read-only (get-membership (user principal))
  (ok (map-get? memberships user))
)

(define-read-only (get-decay-stats (user principal))
  (ok (map-get? decay-statistics user))
)

(define-read-only (get-visit-record (user principal) (visit-index uint))
  (ok (map-get? visit-history { user: user, visit-index: visit-index }))
)

(define-read-only (get-achievements (user principal))
  (ok (map-get? user-achievements user))
)

(define-read-only (get-total-memberships)
  (ok (var-get total-memberships))
)

(define-read-only (get-total-visits)
  (ok (var-get total-visits))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-membership-status (user principal))
  (match (map-get? memberships user)
    membership (ok (get is-active membership))
    err-not-found
  )
)

