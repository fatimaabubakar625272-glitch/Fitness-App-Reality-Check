;; title: step-counter-gaming-detector
;; version: 1.0.0
;; summary: Identifies when phone shaking replaces actual walking
;; description: Detects suspicious step count patterns and gaming behavior

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-steps (err u202))
(define-constant err-already-submitted (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-flagged-user (err u205))

;; Detection thresholds
(define-constant max-daily-steps u50000)
(define-constant suspicious-spike-threshold u30000)
(define-constant min-time-between-submissions u6)
(define-constant gaming-score-threshold u75)

;; Fraud detection scores
(define-constant score-normal u0)
(define-constant score-suspicious u25)
(define-constant score-likely-gaming u50)
(define-constant score-confirmed-gaming u100)

;; Data Variables
(define-data-var total-submissions uint u0)
(define-data-var total-flagged-users uint u0)
(define-data-var system-active bool true)

;; Data Maps
(define-map user-profiles
  principal
  {
    total-steps: uint,
    submission-count: uint,
    last-submission-block: uint,
    gaming-score: uint,
    is-flagged: bool,
    average-daily-steps: uint
  }
)

(define-map daily-submissions
  { user: principal, day-index: uint }
  {
    steps: uint,
    submission-time: uint,
    block-height: uint,
    flagged: bool
  }
)

(define-map gaming-detections
  principal
  {
    detection-count: uint,
    last-detection-block: uint,
    detection-reason: (string-ascii 50),
    cumulative-score: uint
  }
)

(define-map user-patterns
  principal
  {
    max-steps-recorded: uint,
    min-steps-recorded: uint,
    variance-score: uint,
    consistency-rating: uint
  }
)

(define-map whitelist
  principal
  bool
)

;; Private Functions

(define-private (calculate-average (total uint) (count uint))
  (if (> count u0)
    (/ total count)
    u0
  )
)

(define-private (is-suspicious-spike (current-steps uint) (average-steps uint))
  (and
    (> current-steps average-steps)
    (> (- current-steps average-steps) suspicious-spike-threshold)
  )
)

(define-private (calculate-gaming-score (steps uint) (time-diff uint) (spike bool))
  (let
    (
      (base-score (if (> steps max-daily-steps) score-suspicious u0))
      (time-score (if (< time-diff min-time-between-submissions) score-suspicious u0))
      (spike-score (if spike score-likely-gaming u0))
    )
    (+ base-score (+ time-score spike-score))
  )
)

(define-private (update-user-patterns (user principal) (steps uint))
  (let
    (
      (current-pattern (default-to
        { max-steps-recorded: u0, min-steps-recorded: u999999, variance-score: u0, consistency-rating: u100 }
        (map-get? user-patterns user)
      ))
      (new-max (if (> steps (get max-steps-recorded current-pattern)) steps (get max-steps-recorded current-pattern)))
      (new-min (if (< steps (get min-steps-recorded current-pattern)) steps (get min-steps-recorded current-pattern)))
    )
    (map-set user-patterns user {
      max-steps-recorded: new-max,
      min-steps-recorded: new-min,
      variance-score: (if (> new-max u0) (/ (* (- new-max new-min) u100) new-max) u0),
      consistency-rating: (get consistency-rating current-pattern)
    })
    true
  )
)

(define-private (record-detection (user principal) (reason (string-ascii 50)) (score uint))
  (let
    (
      (current-detection (default-to
        { detection-count: u0, last-detection-block: u0, detection-reason: "", cumulative-score: u0 }
        (map-get? gaming-detections user)
      ))
    )
    (map-set gaming-detections user {
      detection-count: (+ (get detection-count current-detection) u1),
      last-detection-block: stacks-block-height,
      detection-reason: reason,
      cumulative-score: (+ (get cumulative-score current-detection) score)
    })
    true
  )
)

;; Public Functions

(define-public (register-user)
  (let
    (
      (sender tx-sender)
    )
    (asserts! (var-get system-active) err-unauthorized)
    (asserts! (is-none (map-get? user-profiles sender)) err-already-submitted)
    
    (map-set user-profiles sender {
      total-steps: u0,
      submission-count: u0,
      last-submission-block: u0,
      gaming-score: u0,
      is-flagged: false,
      average-daily-steps: u0
    })
    
    (ok true)
  )
)

(define-public (submit-steps (steps uint))
  (let
    (
      (sender tx-sender)
      (current-block stacks-block-height)
      (profile (unwrap! (map-get? user-profiles sender) err-not-found))
      (submission-index (get submission-count profile))
      (time-diff (if (> (get last-submission-block profile) u0)
                   (- current-block (get last-submission-block profile))
                   u999))
      (avg-steps (get average-daily-steps profile))
      (is-spike (is-suspicious-spike steps avg-steps))
      (gaming-score-calc (calculate-gaming-score steps time-diff is-spike))
      (is-whitelisted (default-to false (map-get? whitelist sender)))
    )
    (asserts! (var-get system-active) err-unauthorized)
    (asserts! (> steps u0) err-invalid-steps)
    (asserts! (not (get is-flagged profile)) err-flagged-user)
    (asserts! (<= steps u100000) err-invalid-steps)
    
    (let
      (
        (new-total-steps (+ (get total-steps profile) steps))
        (new-count (+ submission-index u1))
        (new-average (calculate-average new-total-steps new-count))
        (new-gaming-score (if is-whitelisted u0 (+ (get gaming-score profile) gaming-score-calc)))
        (should-flag (and (not is-whitelisted) (>= new-gaming-score gaming-score-threshold)))
      )
      
      (map-set user-profiles sender {
        total-steps: new-total-steps,
        submission-count: new-count,
        last-submission-block: current-block,
        gaming-score: new-gaming-score,
        is-flagged: should-flag,
        average-daily-steps: new-average
      })
      
      (map-set daily-submissions { user: sender, day-index: submission-index } {
        steps: steps,
        submission-time: current-block,
        block-height: current-block,
        flagged: should-flag
      })
      
      (if should-flag
        (begin
          (var-set total-flagged-users (+ (var-get total-flagged-users) u1))
          (record-detection sender "Suspicious gaming pattern detected" gaming-score-calc)
        )
        true
      )
      
      (update-user-patterns sender steps)
      
      (var-set total-submissions (+ (var-get total-submissions) u1))
      
      (ok new-count)
    )
  )
)

(define-public (flag-user (user principal) (reason (string-ascii 50)))
  (let
    (
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set user-profiles user
      (merge profile {
        is-flagged: true,
        gaming-score: score-confirmed-gaming
      })
    )
    
    (record-detection user reason score-confirmed-gaming)
    (var-set total-flagged-users (+ (var-get total-flagged-users) u1))
    
    (ok true)
  )
)

(define-public (unflag-user (user principal))
  (let
    (
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set user-profiles user
      (merge profile {
        is-flagged: false,
        gaming-score: u0
      })
    )
    
    (ok true)
  )
)

(define-public (add-to-whitelist (user principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set whitelist user true)
    (ok true)
  )
)

(define-public (remove-from-whitelist (user principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-delete whitelist user)
    (ok true)
  )
)

(define-public (toggle-system)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set system-active (not (var-get system-active)))
    (ok (var-get system-active))
  )
)

;; Read-Only Functions

(define-read-only (get-user-profile (user principal))
  (ok (map-get? user-profiles user))
)

(define-read-only (get-submission (user principal) (day-index uint))
  (ok (map-get? daily-submissions { user: user, day-index: day-index }))
)

(define-read-only (get-gaming-detection (user principal))
  (ok (map-get? gaming-detections user))
)

(define-read-only (get-user-pattern (user principal))
  (ok (map-get? user-patterns user))
)

(define-read-only (is-whitelisted (user principal))
  (ok (default-to false (map-get? whitelist user)))
)

(define-read-only (get-total-submissions)
  (ok (var-get total-submissions))
)

(define-read-only (get-total-flagged-users)
  (ok (var-get total-flagged-users))
)

(define-read-only (is-system-active)
  (ok (var-get system-active))
)

(define-read-only (check-gaming-status (user principal))
  (match (map-get? user-profiles user)
    profile (ok {
      is-flagged: (get is-flagged profile),
      gaming-score: (get gaming-score profile),
      status: (if (get is-flagged profile) "FLAGGED" "ACTIVE")
    })
    err-not-found
  )
)

