(define-constant err-escrow-not-found (err u300))
(define-constant err-unauthorized-action (err u301))
(define-constant err-escrow-released (err u302))
(define-constant err-dispute-window-closed (err u303))
(define-constant err-invalid-ruling (err u304))
(define-constant err-dispute-not-found (err u305))

(define-constant contract-owner tx-sender)
(define-constant dispute-window u144)
(define-constant arbitration-fee u100000)

(define-map escrows
  uint
  {
    token-id: uint,
    buyer: principal,
    seller: principal,
    amount: uint,
    locked-at: uint,
    released: bool,
    disputed: bool
  }
)

(define-map disputes
  uint
  {
    escrow-id: uint,
    filed-by: principal,
    reason: (string-ascii 300),
    filed-at: uint,
    resolved: bool,
    ruling: (optional (string-ascii 50))
  }
)

(define-data-var next-escrow-id uint u1)
(define-data-var next-dispute-id uint u1)

(define-read-only (get-escrow (escrow-id uint))
  (map-get? escrows escrow-id)
)

(define-read-only (get-dispute (dispute-id uint))
  (map-get? disputes dispute-id)
)

(define-public (create-escrow (token-id uint) (seller principal) (amount uint))
  (let ((escrow-id (var-get next-escrow-id)))
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set escrows escrow-id {
      token-id: token-id,
      buyer: tx-sender,
      seller: seller,
      amount: amount,
      locked-at: stacks-block-height,
      released: false,
      disputed: false
    })
    (var-set next-escrow-id (+ escrow-id u1))
    (ok escrow-id)
  )
)

(define-public (release-escrow (escrow-id uint))
  (let ((escrow (unwrap! (map-get? escrows escrow-id) err-escrow-not-found)))
    (asserts! (is-eq tx-sender (get buyer escrow)) err-unauthorized-action)
    (asserts! (not (get released escrow)) err-escrow-released)
    (asserts! (not (get disputed escrow)) err-escrow-released)
    (try! (as-contract (stx-transfer? (get amount escrow) tx-sender (get seller escrow))))
    (map-set escrows escrow-id (merge escrow {released: true}))
    (ok true)
  )
)

(define-public (file-dispute (escrow-id uint) (reason (string-ascii 300)))
  (let ((escrow (unwrap! (map-get? escrows escrow-id) err-escrow-not-found))
        (dispute-id (var-get next-dispute-id)))
    (asserts! (is-eq tx-sender (get buyer escrow)) err-unauthorized-action)
    (asserts! (not (get released escrow)) err-escrow-released)
    (asserts! (<= (- stacks-block-height (get locked-at escrow)) dispute-window) err-dispute-window-closed)
    (try! (stx-transfer? arbitration-fee tx-sender contract-owner))
    (map-set disputes dispute-id {
      escrow-id: escrow-id,
      filed-by: tx-sender,
      reason: reason,
      filed-at: stacks-block-height,
      resolved: false,
      ruling: none
    })
    (map-set escrows escrow-id (merge escrow {disputed: true}))
    (var-set next-dispute-id (+ dispute-id u1))
    (ok dispute-id)
  )
)

(define-public (resolve-dispute (dispute-id uint) (favor-buyer bool) (ruling-note (string-ascii 50)))
  (let ((dispute (unwrap! (map-get? disputes dispute-id) err-dispute-not-found))
        (escrow (unwrap! (map-get? escrows (get escrow-id dispute)) err-escrow-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized-action)
    (asserts! (not (get resolved dispute)) err-escrow-released)
    (if favor-buyer
      (try! (as-contract (stx-transfer? (get amount escrow) tx-sender (get buyer escrow))))
      (try! (as-contract (stx-transfer? (get amount escrow) tx-sender (get seller escrow))))
    )
    (map-set disputes dispute-id (merge dispute {resolved: true, ruling: (some ruling-note)}))
    (map-set escrows (get escrow-id dispute) (merge escrow {released: true}))
    (ok favor-buyer)
  )
)

(define-public (auto-release-after-window (escrow-id uint))
  (let ((escrow (unwrap! (map-get? escrows escrow-id) err-escrow-not-found)))
    (asserts! (> (- stacks-block-height (get locked-at escrow)) dispute-window) err-dispute-window-closed)
    (asserts! (not (get released escrow)) err-escrow-released)
    (asserts! (not (get disputed escrow)) err-escrow-released)
    (try! (as-contract (stx-transfer? (get amount escrow) tx-sender (get seller escrow))))
    (map-set escrows escrow-id (merge escrow {released: true}))
    (ok true)
  )
)
