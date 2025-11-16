(define-constant err-review-exists (err u113))
(define-constant err-cannot-review-own (err u114))
(define-constant err-invalid-rating (err u115))
(define-constant err-not-purchased (err u116))
(define-constant err-not-found (err u101))

(define-map reviews
  {token-id: uint, reviewer: principal}
  {
    rating: uint,
    comment: (string-ascii 500),
    verified-purchase: bool,
    reviewed-at: uint
  }
)

(define-map token-ratings
  uint
  {
    total-score: uint,
    review-count: uint,
    average-rating: uint
  }
)

(define-map user-reputation
  principal
  {
    total-reviews: uint,
    reputation-score: uint
  }
)

(define-map purchase-records
  principal
  (list 100 uint)
)

(define-map goods-metadata
  uint
  {
    creator: principal
  }
)

(define-read-only (get-token-rating (token-id uint))
  (map-get? token-ratings token-id)
)

(define-read-only (get-review (token-id uint) (reviewer principal))
  (map-get? reviews {token-id: token-id, reviewer: reviewer})
)

(define-read-only (get-user-reputation (user principal))
  (default-to {total-reviews: u0, reputation-score: u0} (map-get? user-reputation user))
)

(define-private (user-has-purchased (token-id uint) (user principal))
  (let ((purchase-history (default-to (list) (map-get? purchase-records user))))
    (is-some (index-of purchase-history token-id))
  )
)

(define-private (update-token-rating (token-id uint) (new-rating uint))
  (let ((current-rating (default-to {total-score: u0, review-count: u0, average-rating: u0} 
                                   (map-get? token-ratings token-id))))
    (let ((new-total-score (+ (get total-score current-rating) new-rating))
          (new-count (+ (get review-count current-rating) u1)))
      (map-set token-ratings token-id {
        total-score: new-total-score,
        review-count: new-count,
        average-rating: (/ new-total-score new-count)
      })
    )
  )
)

(define-private (update-user-reputation (user principal))
  (let ((current-rep (get-user-reputation user)))
    (map-set user-reputation user {
      total-reviews: (+ (get total-reviews current-rep) u1),
      reputation-score: (+ (get reputation-score current-rep) u10)
    })
  )
)

(define-public (submit-review (token-id uint) (rating uint) (comment (string-ascii 500)))
  (let ((metadata (unwrap! (map-get? goods-metadata token-id) err-not-found))
        (has-purchased (user-has-purchased token-id tx-sender)))
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    (asserts! (not (is-eq tx-sender (get creator metadata))) err-cannot-review-own)
    (asserts! (is-none (map-get? reviews {token-id: token-id, reviewer: tx-sender})) err-review-exists)
    (map-set reviews {token-id: token-id, reviewer: tx-sender} {
      rating: rating,
      comment: comment,
      verified-purchase: has-purchased,
      reviewed-at: stacks-block-height
    })
    (update-token-rating token-id rating)
    (update-user-reputation tx-sender)
    (ok true)
  )
)
