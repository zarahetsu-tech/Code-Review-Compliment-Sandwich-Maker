;; LGTM-latency-predictor
;; Forecasts approval times based on lunch schedules and other temporal patterns
;; Uses statistical modeling to predict when approvals are most likely to occur

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-time (err u201))
(define-constant err-prediction-not-found (err u202))
(define-constant err-invalid-weekday (err u203))
(define-constant err-approval-not-found (err u204))
(define-constant err-invalid-confidence (err u205))

;; Time constants (hour of day in 24-hour format)
(define-constant morning-start u8)
(define-constant lunch-start u12)
(define-constant lunch-end u14)
(define-constant afternoon-end u17)
(define-constant evening-end u22)

;; Weekday constants
(define-constant monday u1)
(define-constant tuesday u2)
(define-constant wednesday u3)
(define-constant thursday u4)
(define-constant friday u5)
(define-constant saturday u6)
(define-constant sunday u7)

;; Data Variables
(define-data-var prediction-counter uint u0)
(define-data-var approval-counter uint u0)
(define-data-var total-predictions uint u0)
(define-data-var accurate-predictions uint u0)

;; Data Maps
;; Store approval records with timestamps
(define-map approval-records
  { approval-id: uint }
  {
    reviewer: principal,
    pr-id: (string-ascii 100),
    approved-at-block: uint,
    weekday: uint,
    hour-of-day: uint,
    response-time: uint
  }
)

;; Store predictions for approval timing
(define-map approval-predictions
  { prediction-id: uint }
  {
    requester: principal,
    pr-id: (string-ascii 100),
    predicted-hour: uint,
    predicted-weekday: uint,
    confidence-level: uint,
    created-at: uint,
    is-fulfilled: bool
  }
)

;; Store time-slot statistics for pattern analysis
(define-map time-slot-stats
  { weekday: uint, hour: uint }
  {
    approval-count: uint,
    total-response-time: uint,
    average-response-time: uint
  }
)

;; Store reviewer statistics
(define-map reviewer-stats
  { reviewer: principal }
  {
    total-approvals: uint,
    average-response-time: uint,
    preferred-time-slot: uint,
    preferred-weekday: uint,
    fastest-approval: uint,
    slowest-approval: uint
  }
)

;; Store lunch schedule preferences
(define-map lunch-schedules
  { reviewer: principal }
  {
    lunch-start-hour: uint,
    lunch-end-hour: uint,
    is-active: bool
  }
)

;; Prediction accuracy metrics
(define-map accuracy-metrics
  { metric-key: (string-ascii 50) }
  { value: uint }
)

;; Private Functions

;; Validate hour of day (0-23)
(define-private (is-valid-hour (hour uint))
  (and (>= hour u0) (< hour u24))
)

;; Validate weekday (1-7)
(define-private (is-valid-weekday (day uint))
  (and (>= day monday) (<= day sunday))
)

;; Calculate time slot score based on historical data
(define-private (calculate-time-slot-score (weekday uint) (hour uint))
  (let
    (
      (stats (map-get? time-slot-stats { weekday: weekday, hour: hour }))
      (approval-count (default-to u0 (get approval-count stats)))
    )
    (if (> approval-count u0)
      (/ (* approval-count u100) (+ approval-count u1))
      u10
    )
  )
)

;; Check if hour is during lunch time
(define-private (is-lunch-time (hour uint))
  (and (>= hour lunch-start) (< hour lunch-end))
)

;; Calculate confidence level based on data availability
(define-private (calculate-confidence (data-points uint))
  (if (>= data-points u50)
    u95
    (if (>= data-points u20)
      u80
      (if (>= data-points u10)
        u65
        u40
      )
    )
  )
)

;; Update time slot statistics
(define-private (update-time-slot-stats (weekday uint) (hour uint) (response-time uint))
  (let
    (
      (current-stats (map-get? time-slot-stats { weekday: weekday, hour: hour }))
      (current-count (default-to u0 (get approval-count current-stats)))
      (current-total-time (default-to u0 (get total-response-time current-stats)))
      (new-count (+ current-count u1))
      (new-total-time (+ current-total-time response-time))
      (new-average (/ new-total-time new-count))
    )
    (map-set time-slot-stats
      { weekday: weekday, hour: hour }
      {
        approval-count: new-count,
        total-response-time: new-total-time,
        average-response-time: new-average
      }
    )
  )
)

;; Public Functions

;; Record a new approval
(define-public (record-approval
  (pr-id (string-ascii 100))
  (weekday uint)
  (hour uint)
  (response-time uint))
  (let
    (
      (approval-id (+ (var-get approval-counter) u1))
    )
    (asserts! (is-valid-weekday weekday) err-invalid-weekday)
    (asserts! (is-valid-hour hour) err-invalid-time)
    (map-set approval-records
      { approval-id: approval-id }
      {
        reviewer: tx-sender,
        pr-id: pr-id,
        approved-at-block: stacks-block-height,
        weekday: weekday,
        hour-of-day: hour,
        response-time: response-time
      }
    )
    (var-set approval-counter approval-id)
    (update-time-slot-stats weekday hour response-time)
    (ok approval-id)
  )
)

;; Create a prediction for approval timing
(define-public (create-prediction
  (pr-id (string-ascii 100))
  (predicted-hour uint)
  (predicted-weekday uint))
  (let
    (
      (prediction-id (+ (var-get prediction-counter) u1))
      (time-slot-score (calculate-time-slot-score predicted-weekday predicted-hour))
      (confidence (calculate-confidence time-slot-score))
    )
    (asserts! (is-valid-hour predicted-hour) err-invalid-time)
    (asserts! (is-valid-weekday predicted-weekday) err-invalid-weekday)
    (map-set approval-predictions
      { prediction-id: prediction-id }
      {
        requester: tx-sender,
        pr-id: pr-id,
        predicted-hour: predicted-hour,
        predicted-weekday: predicted-weekday,
        confidence-level: confidence,
        created-at: stacks-block-height,
        is-fulfilled: false
      }
    )
    (var-set prediction-counter prediction-id)
    (var-set total-predictions (+ (var-get total-predictions) u1))
    (ok prediction-id)
  )
)

;; Set lunch schedule for a reviewer
(define-public (set-lunch-schedule (start-hour uint) (end-hour uint))
  (begin
    (asserts! (is-valid-hour start-hour) err-invalid-time)
    (asserts! (is-valid-hour end-hour) err-invalid-time)
    (asserts! (< start-hour end-hour) err-invalid-time)
    (map-set lunch-schedules
      { reviewer: tx-sender }
      {
        lunch-start-hour: start-hour,
        lunch-end-hour: end-hour,
        is-active: true
      }
    )
    (ok true)
  )
)

;; Update reviewer statistics
(define-public (update-reviewer-stats
  (total-approvals uint)
  (avg-response-time uint)
  (preferred-hour uint)
  (preferred-day uint))
  (begin
    (asserts! (is-valid-hour preferred-hour) err-invalid-time)
    (asserts! (is-valid-weekday preferred-day) err-invalid-weekday)
    (map-set reviewer-stats
      { reviewer: tx-sender }
      {
        total-approvals: total-approvals,
        average-response-time: avg-response-time,
        preferred-time-slot: preferred-hour,
        preferred-weekday: preferred-day,
        fastest-approval: u0,
        slowest-approval: u0
      }
    )
    (ok true)
  )
)

;; Mark prediction as fulfilled
(define-public (fulfill-prediction (prediction-id uint) (was-accurate bool))
  (let
    (
      (prediction (unwrap! (map-get? approval-predictions { prediction-id: prediction-id }) err-prediction-not-found))
    )
    (asserts! (is-eq (get requester prediction) tx-sender) err-owner-only)
    (map-set approval-predictions
      { prediction-id: prediction-id }
      (merge prediction { is-fulfilled: true })
    )
    (if was-accurate
      (var-set accurate-predictions (+ (var-get accurate-predictions) u1))
      true
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get approval record
(define-read-only (get-approval (approval-id uint))
  (map-get? approval-records { approval-id: approval-id })
)

;; Get prediction details
(define-read-only (get-prediction (prediction-id uint))
  (map-get? approval-predictions { prediction-id: prediction-id })
)

;; Get time slot statistics
(define-read-only (get-time-slot-stats (weekday uint) (hour uint))
  (map-get? time-slot-stats { weekday: weekday, hour: hour })
)

;; Get reviewer statistics
(define-read-only (get-reviewer-stats (reviewer principal))
  (map-get? reviewer-stats { reviewer: reviewer })
)

;; Get lunch schedule
(define-read-only (get-lunch-schedule (reviewer principal))
  (map-get? lunch-schedules { reviewer: reviewer })
)

;; Get prediction accuracy rate
(define-read-only (get-accuracy-rate)
  (let
    (
      (total (var-get total-predictions))
      (accurate (var-get accurate-predictions))
    )
    (if (> total u0)
      (ok (/ (* accurate u100) total))
      (ok u0)
    )
  )
)

;; Get total approval count
(define-read-only (get-approval-count)
  (ok (var-get approval-counter))
)

;; Get total prediction count
(define-read-only (get-prediction-count)
  (ok (var-get prediction-counter))
)

;; Check if time is optimal for approval
(define-read-only (is-optimal-time (weekday uint) (hour uint))
  (let
    (
      (score (calculate-time-slot-score weekday hour))
    )
    (ok (> score u70))
  )
)

;; Get best time slot for a given weekday
(define-read-only (get-best-time-slot (weekday uint))
  (ok morning-start) ;; Simplified - returns morning start as default best time
)

;; title: LGTM-latency-predictor
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

