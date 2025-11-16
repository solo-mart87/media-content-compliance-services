(define-constant contract-owner tx-sender)

(define-constant err-unauthorized (err u100))
(define-constant err-content-not-found (err u101))
(define-constant err-invalid-rating (err u102))

(define-data-var total-content-reviewed uint u0)
(define-data-var compliant-count uint u0)

(define-map content-submissions
  { content-id: uint }
  { submitter: principal, content-title: (string-ascii 60), content-type: (string-ascii 20), status: (string-ascii 15) }
)

(define-map content-reviews
  { review-id: uint }
  { content-id: uint, reviewer: principal, review-date: uint, compliance-flag: bool }
)

(define-map rating-determinations
  { rating-id: uint }
  { content-id: uint, content-rating: (string-ascii 10), age-restriction: uint, reason: (string-ascii 80) }
)

(define-map advertising-clearance
  { clearance-id: uint }
  { content-id: uint, advertiser: principal, clearance-status: (string-ascii 15), restriction-notes: (string-ascii 100) }
)

(define-map compliance-documentation
  { doc-id: uint }
  { content-id: uint, document-type: (string-ascii 30), hash-value: (string-ascii 64), verified: bool }
)

(define-public (submit-content (content-id uint) (content-title (string-ascii 60)) (content-type (string-ascii 20)))
  (begin
    (asserts! (is-none (map-get? content-submissions { content-id: content-id })) (err u103))
    (map-set content-submissions
      { content-id: content-id }
      { submitter: tx-sender, content-title: content-title, content-type: content-type, status: "submitted" }
    )
    (var-set total-content-reviewed (+ (var-get total-content-reviewed) u1))
    (ok true)
  )
)

(define-public (review-content (review-id uint) (content-id uint) (compliance-flag bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-some (map-get? content-submissions { content-id: content-id })) err-content-not-found)
    (map-set content-reviews
      { review-id: review-id }
      { content-id: content-id, reviewer: contract-owner, review-date: u0, compliance-flag: compliance-flag }
    )
    (if compliance-flag
      (var-set compliant-count (+ (var-get compliant-count) u1))
      (var-set compliant-count (var-get compliant-count))
    )
    (ok true)
  )
)

(define-public (determine-rating (rating-id uint) (content-id uint) (content-rating (string-ascii 10)) (age-restriction uint) (reason (string-ascii 80)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-some (map-get? content-submissions { content-id: content-id })) err-content-not-found)
    (asserts! (<= age-restriction u100) err-invalid-rating)
    (map-set rating-determinations
      { rating-id: rating-id }
      { content-id: content-id, content-rating: content-rating, age-restriction: age-restriction, reason: reason }
    )
    (ok true)
  )
)

(define-public (process-advertising-clearance (clearance-id uint) (content-id uint) (advertiser principal) (restriction-notes (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-some (map-get? content-submissions { content-id: content-id })) err-content-not-found)
    (map-set advertising-clearance
      { clearance-id: clearance-id }
      { content-id: content-id, advertiser: advertiser, clearance-status: "pending", restriction-notes: restriction-notes }
    )
    (ok true)
  )
)

(define-public (approve-advertising (clearance-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (let ((clearance (unwrap! (map-get? advertising-clearance { clearance-id: clearance-id }) (err u104))))
      (begin
        (map-set advertising-clearance
          { clearance-id: clearance-id }
          (merge clearance { clearance-status: "approved" })
        )
        (ok true)
      )
    )
  )
)

(define-public (record-documentation (doc-id uint) (content-id uint) (document-type (string-ascii 30)) (hash-value (string-ascii 64)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-some (map-get? content-submissions { content-id: content-id })) err-content-not-found)
    (map-set compliance-documentation
      { doc-id: doc-id }
      { content-id: content-id, document-type: document-type, hash-value: hash-value, verified: true }
    )
    (ok true)
  )
)

(define-public (update-content-status (content-id uint) (new-status (string-ascii 15)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (let ((content (unwrap! (map-get? content-submissions { content-id: content-id }) err-content-not-found)))
      (begin
        (map-set content-submissions
          { content-id: content-id }
          (merge content { status: new-status })
        )
        (ok true)
      )
    )
  )
)

(define-read-only (get-content-submission (content-id uint))
  (map-get? content-submissions { content-id: content-id })
)

(define-read-only (get-content-review (review-id uint))
  (map-get? content-reviews { review-id: review-id })
)

(define-read-only (get-rating-determination (rating-id uint))
  (map-get? rating-determinations { rating-id: rating-id })
)

(define-read-only (get-advertising-clearance (clearance-id uint))
  (map-get? advertising-clearance { clearance-id: clearance-id })
)

(define-read-only (get-compliance-documentation (doc-id uint))
  (map-get? compliance-documentation { doc-id: doc-id })
)

(define-read-only (get-total-reviewed)
  (var-get total-content-reviewed)
)

(define-read-only (get-compliant-count)
  (var-get compliant-count)
)
