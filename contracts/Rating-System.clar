(define-constant err-not-purchased (err u200))
(define-constant err-already-rated (err u201))
(define-constant err-invalid-rating (err u202))

(define-map token-ratings
  uint
  {
    total-score: uint,
    rating-count: uint,
    average-rating: uint
  }
)

(define-map user-ratings
  {token-id: uint, rater: principal}
  {
    rating: uint,
    review: (string-ascii 200),
    rated-at: uint
  }
)

(define-map purchase-history
  {token-id: uint, buyer: principal}
  uint
)

(define-read-only (get-token-rating (token-id uint))
  (map-get? token-ratings token-id)
)

(define-read-only (get-user-rating (token-id uint) (rater principal))
  (map-get? user-ratings {token-id: token-id, rater: rater})
)

(define-read-only (has-purchased (token-id uint) (buyer principal))
  (is-some (map-get? purchase-history {token-id: token-id, buyer: buyer}))
)

(define-private (update-token-average (token-id uint) (new-rating uint))
  (let (
    (current-data (default-to {total-score: u0, rating-count: u0, average-rating: u0} 
                              (map-get? token-ratings token-id)))
    (new-total (+ (get total-score current-data) new-rating))
    (new-count (+ (get rating-count current-data) u1))
    (new-average (/ new-total new-count))
  )
    (map-set token-ratings token-id {
      total-score: new-total,
      rating-count: new-count,
      average-rating: new-average
    })
  )
)

(define-public (record-purchase (token-id uint) (buyer principal))
  (begin
    (map-set purchase-history {token-id: token-id, buyer: buyer} stacks-block-height)
    (ok true)
  )
)

(define-public (rate-digital-good 
  (token-id uint) 
  (rating uint) 
  (review (string-ascii 200))
)
  (begin
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    (asserts! (has-purchased token-id tx-sender) err-not-purchased)
    (asserts! (is-none (map-get? user-ratings {token-id: token-id, rater: tx-sender})) err-already-rated)
    (map-set user-ratings 
      {token-id: token-id, rater: tx-sender}
      {
        rating: rating,
        review: review,
        rated-at: stacks-block-height
      }
    )
    (update-token-average token-id rating)
    (ok true)
  )
)

(define-read-only (get-creator-average-rating (creator principal))
  (ok u0)
)