(define-constant err-bundle-not-found (err u400))
(define-constant err-unauthorized (err u401))
(define-constant err-invalid-price (err u402))
(define-constant err-invalid-bundle (err u403))
(define-constant err-bundle-inactive (err u404))
(define-constant err-empty-bundle (err u405))

(define-data-var next-bundle-id uint u1)

(define-map bundles
  uint
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 300),
    token-ids: (list 20 uint),
    bundle-price: uint,
    original-total: uint,
    discount-percentage: uint,
    active: bool,
    created-at: uint,
    sales-count: uint
  }
)

(define-map bundle-purchases
  {bundle-id: uint, buyer: principal}
  {
    purchased-at: uint,
    tokens-acquired: (list 20 uint)
  }
)

(define-read-only (get-bundle (bundle-id uint))
  (map-get? bundles bundle-id)
)

(define-read-only (get-bundle-purchase (bundle-id uint) (buyer principal))
  (map-get? bundle-purchases {bundle-id: bundle-id, buyer: buyer})
)

(define-read-only (get-next-bundle-id)
  (var-get next-bundle-id)
)

(define-read-only (calculate-discount (original-price uint) (percentage uint))
  (- original-price (/ (* original-price percentage) u10000))
)

(define-public (create-bundle 
  (title (string-ascii 100))
  (description (string-ascii 300))
  (token-ids (list 20 uint))
  (original-total uint)
  (discount-percentage uint)
)
  (let ((bundle-id (var-get next-bundle-id))
        (bundle-price (calculate-discount original-total discount-percentage)))
    (asserts! (> (len token-ids) u1) err-empty-bundle)
    (asserts! (> bundle-price u0) err-invalid-price)
    (asserts! (<= discount-percentage u5000) err-invalid-bundle)
    (map-set bundles bundle-id {
      creator: tx-sender,
      title: title,
      description: description,
      token-ids: token-ids,
      bundle-price: bundle-price,
      original-total: original-total,
      discount-percentage: discount-percentage,
      active: true,
      created-at: stacks-block-height,
      sales-count: u0
    })
    (var-set next-bundle-id (+ bundle-id u1))
    (ok bundle-id)
  )
)

(define-public (deactivate-bundle (bundle-id uint))
  (let ((bundle (unwrap! (map-get? bundles bundle-id) err-bundle-not-found)))
    (asserts! (is-eq tx-sender (get creator bundle)) err-unauthorized)
    (map-set bundles bundle-id (merge bundle {active: false}))
    (ok true)
  )
)

(define-public (activate-bundle (bundle-id uint))
  (let ((bundle (unwrap! (map-get? bundles bundle-id) err-bundle-not-found)))
    (asserts! (is-eq tx-sender (get creator bundle)) err-unauthorized)
    (map-set bundles bundle-id (merge bundle {active: true}))
    (ok true)
  )
)
