;; title: comment-accuracy-degradation-rate
;; version: 1.0.0
;; summary: Measures how quickly inline comments become misleading after code changes
;; description: This contract tracks code sections with their associated comments and calculates
;;              degradation rates based on time elapsed and code modifications. It provides
;;              a scoring system to identify when documentation becomes outdated.

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-COMMENT-NOT-FOUND (err u101))
(define-constant ERR-INVALID-SCORE (err u102))
(define-constant ERR-SECTION-EXISTS (err u103))
(define-constant ERR-INVALID-INPUT (err u104))
(define-constant ERR-CALCULATION-ERROR (err u105))

;; Constants for scoring
(define-constant MAX-ACCURACY-SCORE u100)
(define-constant MIN-ACCURACY-SCORE u0)
(define-constant ALERT-THRESHOLD u60)
(define-constant DEGRADATION-FACTOR u5)
(define-constant TIME-WEIGHT u2)
(define-constant CHANGE-WEIGHT u3)

;; Data structure for tracking code sections with comments
(define-map code-sections
  { section-id: (string-ascii 128) }
  {
    owner: principal,
    comment-text: (string-utf8 500),
    comment-created-at: uint,
    last-code-update: uint,
    accuracy-score: uint,
    total-updates: uint,
    is-active: bool
  }
)

;; Map to track degradation history for analytics
(define-map degradation-history
  { section-id: (string-ascii 128), update-number: uint }
  {
    timestamp: uint,
    score-before: uint,
    score-after: uint,
    time-elapsed: uint
  }
)

;; Counter for tracking total sections
(define-data-var total-sections uint u0)

;; Counter for sections below threshold
(define-data-var critical-sections uint u0)

;; Register a new code section with its associated comment
(define-public (register-comment (section-id (string-ascii 128)) 
                                  (comment-text (string-utf8 500))
                                  (initial-score uint))
  (let
    (
      (existing (map-get? code-sections { section-id: section-id }))
    )
    ;; Validate inputs
    (asserts! (is-none existing) ERR-SECTION-EXISTS)
    (asserts! (<= initial-score MAX-ACCURACY-SCORE) ERR-INVALID-SCORE)
    (asserts! (> (len section-id) u0) ERR-INVALID-INPUT)
    (asserts! (> (len comment-text) u0) ERR-INVALID-INPUT)
    
    ;; Store the section
    (map-set code-sections
      { section-id: section-id }
      {
        owner: tx-sender,
        comment-text: comment-text,
        comment-created-at: stacks-block-height,
        last-code-update: stacks-block-height,
        accuracy-score: initial-score,
        total-updates: u0,
        is-active: true
      }
    )
    
    ;; Increment total sections counter
    (var-set total-sections (+ (var-get total-sections) u1))
    
    (ok true)
  )
)

;; Update code section and recalculate degradation
(define-public (update-code-section (section-id (string-ascii 128))
                                     (new-accuracy uint))
  (let
    (
      (section (unwrap! (map-get? code-sections { section-id: section-id }) ERR-COMMENT-NOT-FOUND))
      (time-elapsed (- stacks-block-height (get last-code-update section)))
      (old-score (get accuracy-score section))
      (update-count (+ (get total-updates section) u1))
    )
    ;; Validate authorization and inputs
    (asserts! (is-eq tx-sender (get owner section)) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active section) ERR-INVALID-INPUT)
    (asserts! (<= new-accuracy MAX-ACCURACY-SCORE) ERR-INVALID-SCORE)
    
    ;; Calculate new degradation score
    (let
      (
        (calculated-score (calculate-degradation-score old-score time-elapsed new-accuracy))
      )
      ;; Update section data
      (map-set code-sections
        { section-id: section-id }
        (merge section {
          last-code-update: stacks-block-height,
          accuracy-score: calculated-score,
          total-updates: update-count
        })
      )
      
      ;; Record history
      (map-set degradation-history
        { section-id: section-id, update-number: update-count }
        {
          timestamp: stacks-block-height,
          score-before: old-score,
          score-after: calculated-score,
          time-elapsed: time-elapsed
        }
      )
      
      ;; Update critical sections counter if needed
      (if (< calculated-score ALERT-THRESHOLD)
        (var-set critical-sections (+ (var-get critical-sections) u1))
        true
      )
      
      (ok calculated-score)
    )
  )
)

;; Manually adjust accuracy score (owner only)
(define-public (adjust-accuracy-score (section-id (string-ascii 128))
                                       (new-score uint))
  (let
    (
      (section (unwrap! (map-get? code-sections { section-id: section-id }) ERR-COMMENT-NOT-FOUND))
    )
    ;; Validate authorization and score
    (asserts! (is-eq tx-sender (get owner section)) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-score MAX-ACCURACY-SCORE) ERR-INVALID-SCORE)
    
    ;; Update score
    (map-set code-sections
      { section-id: section-id }
      (merge section { accuracy-score: new-score })
    )
    
    (ok true)
  )
)

;; Deactivate a code section
(define-public (deactivate-section (section-id (string-ascii 128)))
  (let
    (
      (section (unwrap! (map-get? code-sections { section-id: section-id }) ERR-COMMENT-NOT-FOUND))
    )
    ;; Validate authorization
    (asserts! (is-eq tx-sender (get owner section)) ERR-NOT-AUTHORIZED)
    
    ;; Deactivate
    (map-set code-sections
      { section-id: section-id }
      (merge section { is-active: false })
    )
    
    (ok true)
  )
)

;; Get accuracy score for a section
(define-read-only (get-accuracy-score (section-id (string-ascii 128)))
  (match (map-get? code-sections { section-id: section-id })
    section (ok (get accuracy-score section))
    ERR-COMMENT-NOT-FOUND
  )
)

;; Get complete section information
(define-read-only (get-section-info (section-id (string-ascii 128)))
  (ok (map-get? code-sections { section-id: section-id }))
)

;; Get degradation history for a specific update
(define-read-only (get-history-entry (section-id (string-ascii 128)) (update-number uint))
  (ok (map-get? degradation-history { section-id: section-id, update-number: update-number }))
)

;; Check if section is below alert threshold
(define-read-only (is-below-threshold (section-id (string-ascii 128)))
  (match (map-get? code-sections { section-id: section-id })
    section (ok (< (get accuracy-score section) ALERT-THRESHOLD))
    ERR-COMMENT-NOT-FOUND
  )
)

;; Get total sections count
(define-read-only (get-total-sections)
  (ok (var-get total-sections))
)

;; Get critical sections count
(define-read-only (get-critical-sections-count)
  (ok (var-get critical-sections))
)

;; Private function to calculate degradation score
(define-private (calculate-degradation-score (current-score uint) 
                                              (time-elapsed uint)
                                              (manual-adjustment uint))
  (let
    (
      ;; Calculate time-based degradation
      (time-degradation (/ (* time-elapsed TIME-WEIGHT) u10))
      ;; Calculate change-based degradation
      (change-impact (/ (* CHANGE-WEIGHT DEGRADATION-FACTOR) u2))
      ;; Combine degradations
      (total-degradation (+ time-degradation change-impact))
      ;; Apply manual adjustment factor
      (adjusted-degradation (/ (* total-degradation manual-adjustment) MAX-ACCURACY-SCORE))
      ;; Calculate new score
      (new-score (if (> current-score adjusted-degradation)
                     (- current-score adjusted-degradation)
                     MIN-ACCURACY-SCORE))
    )
    ;; Ensure score stays within bounds
    (if (> new-score MAX-ACCURACY-SCORE)
        MAX-ACCURACY-SCORE
        new-score)
  )
)

