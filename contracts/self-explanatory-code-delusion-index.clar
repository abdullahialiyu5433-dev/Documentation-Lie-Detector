;; title: self-explanatory-code-delusion-index
;; version: 1.0.0
;; summary: Scores how 'self-documenting' code really is when revisited months later
;; description: This contract evaluates the gap between claimed code clarity and actual understanding.
;;              It tracks comprehension decay over time and calculates delusion indices to reveal
;;              the reality of self-documenting code practices.

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-CODE-NOT-FOUND (err u201))
(define-constant ERR-INVALID-SCORE (err u202))
(define-constant ERR-CODE-EXISTS (err u203))
(define-constant ERR-INVALID-INPUT (err u204))
(define-constant ERR-NO-HISTORY (err u205))
(define-constant ERR-CALCULATION-ERROR (err u206))

;; Constants for delusion index calculation
(define-constant MAX-CONFIDENCE-SCORE u100)
(define-constant MIN-CONFIDENCE-SCORE u0)
(define-constant THREE-MONTH-BLOCKS u4320) ;; Approximate blocks in 3 months
(define-constant DELUSION-MULTIPLIER u10)
(define-constant HIGH-DELUSION-THRESHOLD u70)
(define-constant MEDIUM-DELUSION-THRESHOLD u40)
(define-constant TIME-DECAY-FACTOR u15)
(define-constant CLARITY-WEIGHT u4)

;; Data structure for tracking code submissions
(define-map code-entries
  { code-id: (string-ascii 128) }
  {
    author: principal,
    description: (string-utf8 500),
    initial-confidence: uint,
    created-at: uint,
    last-review-at: uint,
    current-comprehension: uint,
    review-count: uint,
    is-active: bool
  }
)

;; Map to track comprehension over time
(define-map comprehension-timeline
  { code-id: (string-ascii 128), review-number: uint }
  {
    timestamp: uint,
    comprehension-score: uint,
    time-since-creation: uint,
    delusion-index: uint
  }
)

;; Map to store calculated delusion metrics
(define-map delusion-metrics
  { code-id: (string-ascii 128) }
  {
    total-delusion-score: uint,
    average-comprehension-loss: uint,
    max-delusion-recorded: uint,
    last-calculated: uint
  }
)

;; Counter for total code entries
(define-data-var total-code-entries uint u0)

;; Counter for high delusion cases
(define-data-var high-delusion-count uint u0)

;; Submit a new code snippet for self-documentation evaluation
(define-public (submit-code (code-id (string-ascii 128))
                            (description (string-utf8 500))
                            (initial-confidence uint))
  (let
    (
      (existing (map-get? code-entries { code-id: code-id }))
    )
    ;; Validate inputs
    (asserts! (is-none existing) ERR-CODE-EXISTS)
    (asserts! (<= initial-confidence MAX-CONFIDENCE-SCORE) ERR-INVALID-SCORE)
    (asserts! (>= initial-confidence MIN-CONFIDENCE-SCORE) ERR-INVALID-SCORE)
    (asserts! (> (len code-id) u0) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    
    ;; Store the code entry
    (map-set code-entries
      { code-id: code-id }
      {
        author: tx-sender,
        description: description,
        initial-confidence: initial-confidence,
        created-at: stacks-block-height,
        last-review-at: stacks-block-height,
        current-comprehension: initial-confidence,
        review-count: u0,
        is-active: true
      }
    )
    
    ;; Initialize metrics
    (map-set delusion-metrics
      { code-id: code-id }
      {
        total-delusion-score: u0,
        average-comprehension-loss: u0,
        max-delusion-recorded: u0,
        last-calculated: stacks-block-height
      }
    )
    
    ;; Increment total entries counter
    (var-set total-code-entries (+ (var-get total-code-entries) u1))
    
    (ok true)
  )
)

;; Update comprehension score after time has passed
(define-public (update-comprehension (code-id (string-ascii 128))
                                      (new-comprehension uint))
  (let
    (
      (entry (unwrap! (map-get? code-entries { code-id: code-id }) ERR-CODE-NOT-FOUND))
      (time-elapsed (- stacks-block-height (get created-at entry)))
      (review-count (+ (get review-count entry) u1))
    )
    ;; Validate authorization and inputs
    (asserts! (is-eq tx-sender (get author entry)) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active entry) ERR-INVALID-INPUT)
    (asserts! (<= new-comprehension MAX-CONFIDENCE-SCORE) ERR-INVALID-SCORE)
    
    ;; Calculate delusion index
    (let
      (
        (delusion-idx (calculate-delusion-index-value 
                        (get initial-confidence entry)
                        new-comprehension
                        time-elapsed))
        (metrics (unwrap! (map-get? delusion-metrics { code-id: code-id }) ERR-CODE-NOT-FOUND))
      )
      ;; Update code entry
      (map-set code-entries
        { code-id: code-id }
        (merge entry {
          last-review-at: stacks-block-height,
          current-comprehension: new-comprehension,
          review-count: review-count
        })
      )
      
      ;; Record timeline entry
      (map-set comprehension-timeline
        { code-id: code-id, review-number: review-count }
        {
          timestamp: stacks-block-height,
          comprehension-score: new-comprehension,
          time-since-creation: time-elapsed,
          delusion-index: delusion-idx
        }
      )
      
      ;; Update metrics
      (let
        (
          (new-total (+ (get total-delusion-score metrics) delusion-idx))
          (new-max (if (> delusion-idx (get max-delusion-recorded metrics))
                      delusion-idx
                      (get max-delusion-recorded metrics)))
          (comprehension-loss (if (> (get initial-confidence entry) new-comprehension)
                                 (- (get initial-confidence entry) new-comprehension)
                                 u0))
          (new-avg (/ (+ (* (get average-comprehension-loss metrics) (- review-count u1))
                        comprehension-loss)
                     review-count))
        )
        (map-set delusion-metrics
          { code-id: code-id }
          {
            total-delusion-score: new-total,
            average-comprehension-loss: new-avg,
            max-delusion-recorded: new-max,
            last-calculated: stacks-block-height
          }
        )
      )
      
      ;; Update high delusion counter if needed
      (if (>= delusion-idx HIGH-DELUSION-THRESHOLD)
        (var-set high-delusion-count (+ (var-get high-delusion-count) u1))
        true
      )
      
      (ok delusion-idx)
    )
  )
)

;; Get current delusion index for a code entry
(define-public (calculate-current-delusion (code-id (string-ascii 128)))
  (let
    (
      (entry (unwrap! (map-get? code-entries { code-id: code-id }) ERR-CODE-NOT-FOUND))
      (time-elapsed (- stacks-block-height (get created-at entry)))
    )
    (ok (calculate-delusion-index-value
          (get initial-confidence entry)
          (get current-comprehension entry)
          time-elapsed))
  )
)

;; Deactivate a code entry
(define-public (deactivate-entry (code-id (string-ascii 128)))
  (let
    (
      (entry (unwrap! (map-get? code-entries { code-id: code-id }) ERR-CODE-NOT-FOUND))
    )
    ;; Validate authorization
    (asserts! (is-eq tx-sender (get author entry)) ERR-NOT-AUTHORIZED)
    
    ;; Deactivate
    (map-set code-entries
      { code-id: code-id }
      (merge entry { is-active: false })
    )
    
    (ok true)
  )
)

;; Get code entry information
(define-read-only (get-code-info (code-id (string-ascii 128)))
  (ok (map-get? code-entries { code-id: code-id }))
)

;; Get comprehension timeline entry
(define-read-only (get-timeline-entry (code-id (string-ascii 128)) (review-number uint))
  (ok (map-get? comprehension-timeline { code-id: code-id, review-number: review-number }))
)

;; Get delusion metrics for a code entry
(define-read-only (get-delusion-metrics (code-id (string-ascii 128)))
  (ok (map-get? delusion-metrics { code-id: code-id }))
)

;; Get current comprehension score
(define-read-only (get-comprehension-score (code-id (string-ascii 128)))
  (match (map-get? code-entries { code-id: code-id })
    entry (ok (get current-comprehension entry))
    ERR-CODE-NOT-FOUND
  )
)

;; Check delusion level (high, medium, or low)
(define-read-only (get-delusion-level (code-id (string-ascii 128)))
  (match (map-get? code-entries { code-id: code-id })
    entry
      (let
        (
          (time-elapsed (- stacks-block-height (get created-at entry)))
          (delusion-idx (calculate-delusion-index-value
                          (get initial-confidence entry)
                          (get current-comprehension entry)
                          time-elapsed))
        )
        (ok (if (>= delusion-idx HIGH-DELUSION-THRESHOLD)
               "high"
               (if (>= delusion-idx MEDIUM-DELUSION-THRESHOLD)
                   "medium"
                   "low")))
      )
    ERR-CODE-NOT-FOUND
  )
)

;; Get total code entries
(define-read-only (get-total-entries)
  (ok (var-get total-code-entries))
)

;; Get high delusion count
(define-read-only (get-high-delusion-count)
  (ok (var-get high-delusion-count))
)

;; Check if code has passed the 3-month test
(define-read-only (has-passed-three-month-test (code-id (string-ascii 128)))
  (match (map-get? code-entries { code-id: code-id })
    entry
      (let
        (
          (time-elapsed (- stacks-block-height (get created-at entry)))
        )
        (ok (>= time-elapsed THREE-MONTH-BLOCKS))
      )
    ERR-CODE-NOT-FOUND
  )
)

;; Private function to calculate delusion index
(define-private (calculate-delusion-index-value (initial-confidence uint)
                                                 (current-comprehension uint)
                                                 (time-elapsed uint))
  (let
    (
      ;; Calculate confidence gap
      (confidence-gap (if (> initial-confidence current-comprehension)
                         (- initial-confidence current-comprehension)
                         u0))
      ;; Calculate time decay impact
      (time-factor (/ (* time-elapsed TIME-DECAY-FACTOR) THREE-MONTH-BLOCKS))
      ;; Weight the clarity factor
      (clarity-impact (/ (* confidence-gap CLARITY-WEIGHT) u5))
      ;; Calculate base delusion
      (base-delusion (+ clarity-impact time-factor))
      ;; Apply multiplier if gap is significant
      (final-delusion (if (> confidence-gap u30)
                         (/ (* base-delusion DELUSION-MULTIPLIER) u8)
                         base-delusion))
    )
    ;; Ensure delusion index stays within bounds
    (if (> final-delusion MAX-CONFIDENCE-SCORE)
        MAX-CONFIDENCE-SCORE
        final-delusion)
  )
)

