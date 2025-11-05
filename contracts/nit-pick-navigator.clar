;; nit-pick-navigator
;; Routes PR feedback to the safest punctuation hills
;; Ensures critical feedback is delivered with maximum tact and minimum friction

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-severity (err u101))
(define-constant err-feedback-not-found (err u102))
(define-constant err-invalid-route (err u103))
(define-constant err-template-exists (err u104))
(define-constant err-invalid-category (err u105))

;; Severity levels for feedback routing
(define-constant severity-minor u1)
(define-constant severity-moderate u2)
(define-constant severity-major u3)
(define-constant severity-critical u4)

;; Data Variables
(define-data-var feedback-counter uint u0)
(define-data-var template-counter uint u0)
(define-data-var route-counter uint u0)
(define-data-var default-severity uint severity-moderate)

;; Data Maps
;; Store feedback entries with their routing information
(define-map feedback-entries
  { feedback-id: uint }
  {
    author: principal,
    content: (string-ascii 500),
    severity: uint,
    category: (string-ascii 50),
    routed-to: (string-ascii 100),
    timestamp: uint,
    is-active: bool
  }
)

;; Store compliment templates for wrapping feedback
(define-map compliment-templates
  { template-id: uint }
  {
    opening-praise: (string-ascii 200),
    closing-praise: (string-ascii 200),
    category: (string-ascii 50),
    usage-count: uint
  }
)

;; Store routing rules based on severity and category
(define-map routing-rules
  { rule-id: uint }
  {
    severity-level: uint,
    category: (string-ascii 50),
    route-destination: (string-ascii 100),
    priority: uint,
    is-enabled: bool
  }
)

;; Track user preferences for feedback delivery
(define-map user-preferences
  { user: principal }
  {
    preferred-severity: uint,
    enable-auto-routing: bool,
    compliment-level: uint
  }
)

;; Statistics tracking
(define-map routing-stats
  { stat-key: (string-ascii 50) }
  { count: uint }
)

;; Private Functions

;; Validate severity level
(define-private (is-valid-severity (severity uint))
  (and (>= severity severity-minor) (<= severity severity-critical))
)

;; Calculate routing priority based on severity and category
(define-private (calculate-priority (severity uint) (category (string-ascii 50)))
  (if (is-eq severity severity-critical)
    u100
    (if (is-eq severity severity-major)
      u75
      (if (is-eq severity severity-moderate)
        u50
        u25
      )
    )
  )
)

;; Increment statistics counter
(define-private (increment-stat (key (string-ascii 50)))
  (let ((current-count (default-to u0 (get count (map-get? routing-stats { stat-key: key })))))
    (map-set routing-stats { stat-key: key } { count: (+ current-count u1) })
  )
)

;; Public Functions

;; Create a new feedback entry with automatic routing
(define-public (create-feedback (content (string-ascii 500)) (severity uint) (category (string-ascii 50)))
  (let
    (
      (feedback-id (+ (var-get feedback-counter) u1))
      (route-dest (default-to "default-review-queue" 
        (get route-destination (map-get? routing-rules { rule-id: u1 }))))
    )
    (asserts! (is-valid-severity severity) err-invalid-severity)
    (map-set feedback-entries
      { feedback-id: feedback-id }
      {
        author: tx-sender,
        content: content,
        severity: severity,
        category: category,
        routed-to: route-dest,
        timestamp: stacks-block-height,
        is-active: true
      }
    )
    (var-set feedback-counter feedback-id)
    (increment-stat "total-feedback")
    (ok feedback-id)
  )
)

;; Add a new compliment template
(define-public (add-compliment-template 
  (opening (string-ascii 200)) 
  (closing (string-ascii 200)) 
  (category (string-ascii 50)))
  (let
    (
      (template-id (+ (var-get template-counter) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set compliment-templates
      { template-id: template-id }
      {
        opening-praise: opening,
        closing-praise: closing,
        category: category,
        usage-count: u0
      }
    )
    (var-set template-counter template-id)
    (ok template-id)
  )
)

;; Create a routing rule
(define-public (create-routing-rule
  (severity uint)
  (category (string-ascii 50))
  (destination (string-ascii 100))
  (priority uint))
  (let
    (
      (rule-id (+ (var-get route-counter) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-valid-severity severity) err-invalid-severity)
    (map-set routing-rules
      { rule-id: rule-id }
      {
        severity-level: severity,
        category: category,
        route-destination: destination,
        priority: priority,
        is-enabled: true
      }
    )
    (var-set route-counter rule-id)
    (increment-stat "total-rules")
    (ok rule-id)
  )
)

;; Update feedback routing
(define-public (update-feedback-route (feedback-id uint) (new-route (string-ascii 100)))
  (let
    (
      (feedback (unwrap! (map-get? feedback-entries { feedback-id: feedback-id }) err-feedback-not-found))
    )
    (asserts! (is-eq (get author feedback) tx-sender) err-owner-only)
    (map-set feedback-entries
      { feedback-id: feedback-id }
      (merge feedback { routed-to: new-route })
    )
    (increment-stat "route-updates")
    (ok true)
  )
)

;; Set user preferences
(define-public (set-user-preferences
  (preferred-severity uint)
  (auto-routing bool)
  (compliment-level uint))
  (begin
    (asserts! (is-valid-severity preferred-severity) err-invalid-severity)
    (map-set user-preferences
      { user: tx-sender }
      {
        preferred-severity: preferred-severity,
        enable-auto-routing: auto-routing,
        compliment-level: compliment-level
      }
    )
    (ok true)
  )
)

;; Deactivate feedback entry
(define-public (deactivate-feedback (feedback-id uint))
  (let
    (
      (feedback (unwrap! (map-get? feedback-entries { feedback-id: feedback-id }) err-feedback-not-found))
    )
    (asserts! (is-eq (get author feedback) tx-sender) err-owner-only)
    (map-set feedback-entries
      { feedback-id: feedback-id }
      (merge feedback { is-active: false })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get feedback details
(define-read-only (get-feedback (feedback-id uint))
  (map-get? feedback-entries { feedback-id: feedback-id })
)

;; Get compliment template
(define-read-only (get-template (template-id uint))
  (map-get? compliment-templates { template-id: template-id })
)

;; Get routing rule
(define-read-only (get-routing-rule (rule-id uint))
  (map-get? routing-rules { rule-id: rule-id })
)

;; Get user preferences
(define-read-only (get-user-prefs (user principal))
  (map-get? user-preferences { user: user })
)

;; Get total feedback count
(define-read-only (get-feedback-count)
  (ok (var-get feedback-counter))
)

;; Get statistics
(define-read-only (get-stat (key (string-ascii 50)))
  (default-to u0 (get count (map-get? routing-stats { stat-key: key })))
)

;; Get default severity
(define-read-only (get-default-severity)
  (ok (var-get default-severity))
)

;; title: nit-pick-navigator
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

