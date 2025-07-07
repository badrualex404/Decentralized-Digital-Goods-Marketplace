(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-transfer-failed (err u106))
(define-constant err-invalid-royalty (err u107))
(define-constant err-not-for-sale (err u108))

(define-non-fungible-token digital-good uint)

(define-data-var next-token-id uint u1)
(define-data-var platform-fee-percentage uint u250)


(define-constant err-auction-not-found (err u109))
(define-constant err-auction-ended (err u110))
(define-constant err-auction-not-ended (err u111))
(define-constant err-bid-too-low (err u112))

(define-map goods-metadata
  uint
  {
    title: (string-ascii 100),
    creator: principal,
    content-type: (string-ascii 50),
    content-hash: (string-ascii 64),
    royalty-percentage: uint,
    license-terms: (string-ascii 200),
    created-at: uint
  }
)

(define-map goods-pricing
  uint
  {
    price: uint,
    for-sale: bool,
    owner: principal
  }
)

(define-map user-collections
  principal
  (list 100 uint)
)

(define-map royalty-recipients
  uint
  (list 5 {recipient: principal, percentage: uint})
)

(define-map license-holders
  {token-id: uint, holder: principal}
  {
    license-type: (string-ascii 50),
    granted-at: uint,
    expires-at: (optional uint),
    terms: (string-ascii 200)
  }
)

(define-read-only (get-next-token-id)
  (var-get next-token-id)
)

(define-read-only (get-good-metadata (token-id uint))
  (map-get? goods-metadata token-id)
)

(define-read-only (get-good-pricing (token-id uint))
  (map-get? goods-pricing token-id)
)

(define-read-only (get-user-collection (user principal))
  (default-to (list) (map-get? user-collections user))
)

(define-read-only (get-royalty-recipients (token-id uint))
  (map-get? royalty-recipients token-id)
)

(define-read-only (get-license-info (token-id uint) (holder principal))
  (map-get? license-holders {token-id: token-id, holder: holder})
)

(define-read-only (get-platform-fee)
  (var-get platform-fee-percentage)
)

(define-read-only (get-owner (token-id uint))
  (nft-get-owner? digital-good token-id)
)

(define-private (add-to-user-collection (user principal) (token-id uint))
  (let ((current-collection (get-user-collection user)))
    (map-set user-collections user (unwrap-panic (as-max-len? (append current-collection token-id) u100)))
  )
)

(define-private (remove-from-user-collection (user principal) (token-id uint))
  (let ((current-collection (get-user-collection user)))
    (map-set user-collections user (filter is-not-token-id current-collection))
  )
)

(define-private (is-not-token-id (id uint))
  (not (is-eq id u0))
)

(define-private (calculate-platform-fee (price uint))
  (/ (* price (var-get platform-fee-percentage)) u10000)
)

(define-private (calculate-royalty-amount (price uint) (percentage uint))
  (/ (* price percentage) u10000)
)

(define-private (distribute-royalties (token-id uint) (sale-price uint))
  (let ((recipients-opt (map-get? royalty-recipients token-id)))
    (match recipients-opt
      recipients (fold distribute-single-royalty recipients (ok sale-price))
      (ok sale-price)
    )
  )
)

(define-private (distribute-single-royalty (recipient {recipient: principal, percentage: uint}) (remaining-amount-response (response uint uint)))
  (match remaining-amount-response
    remaining-amount
    (let ((royalty-amount (calculate-royalty-amount remaining-amount (get percentage recipient))))
      (if (> royalty-amount u0)
        (match (stx-transfer? royalty-amount tx-sender (get recipient recipient))
          success (ok (- remaining-amount royalty-amount))
          error (err u106)
        )
        (ok remaining-amount)
      )
    )
    error remaining-amount-response
  )
)

(define-public (create-digital-good 
  (title (string-ascii 100))
  (content-type (string-ascii 50))
  (content-hash (string-ascii 64))
  (royalty-percentage uint)
  (license-terms (string-ascii 200))
  (price uint)
  (royalty-splits (list 5 {recipient: principal, percentage: uint}))
)
  (let ((token-id (var-get next-token-id)))
    (asserts! (> price u0) err-invalid-price)
    (asserts! (<= royalty-percentage u5000) err-invalid-royalty)
    (try! (nft-mint? digital-good token-id tx-sender))
    (map-set goods-metadata token-id {
      title: title,
      creator: tx-sender,
      content-type: content-type,
      content-hash: content-hash,
      royalty-percentage: royalty-percentage,
      license-terms: license-terms,
      created-at: stacks-block-height
    })
    (map-set goods-pricing token-id {
      price: price,
      for-sale: true,
      owner: tx-sender
    })
    (map-set royalty-recipients token-id royalty-splits)
    (add-to-user-collection tx-sender token-id)
    (var-set next-token-id (+ token-id u1))
    (ok token-id)
  )
)

(define-public (purchase-digital-good (token-id uint))
  (let (
    (pricing-info (unwrap! (map-get? goods-pricing token-id) err-not-found))
    (metadata (unwrap! (map-get? goods-metadata token-id) err-not-found))
    (current-owner (unwrap! (nft-get-owner? digital-good token-id) err-not-found))
    (sale-price (get price pricing-info))
    (platform-fee (calculate-platform-fee sale-price))
  )
    (asserts! (get for-sale pricing-info) err-not-for-sale)
    (asserts! (not (is-eq tx-sender current-owner)) err-unauthorized)
    (try! (stx-transfer? sale-price tx-sender current-owner))
    (try! (stx-transfer? platform-fee tx-sender contract-owner))
    (try! (nft-transfer? digital-good token-id current-owner tx-sender))
    (try! (distribute-royalties token-id sale-price))
    (map-set goods-pricing token-id {
      price: sale-price,
      for-sale: false,
      owner: tx-sender
    })
    (remove-from-user-collection current-owner token-id)
    (add-to-user-collection tx-sender token-id)
    (ok true)
  )
)

(define-public (set-for-sale (token-id uint) (price uint))
  (let ((current-owner (unwrap! (nft-get-owner? digital-good token-id) err-not-found)))
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    (asserts! (> price u0) err-invalid-price)
    (map-set goods-pricing token-id {
      price: price,
      for-sale: true,
      owner: current-owner
    })
    (ok true)
  )
)

(define-public (remove-from-sale (token-id uint))
  (let ((current-owner (unwrap! (nft-get-owner? digital-good token-id) err-not-found)))
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    (match (map-get? goods-pricing token-id)
      pricing-info (begin
        (map-set goods-pricing token-id (merge pricing-info {for-sale: false}))
        (ok true)
      )
      err-not-found
    )
  )
)

(define-public (grant-license 
  (token-id uint) 
  (holder principal) 
  (license-type (string-ascii 50))
  (expires-at (optional uint))
  (terms (string-ascii 200))
)
  (let ((current-owner (unwrap! (nft-get-owner? digital-good token-id) err-not-found)))
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    (map-set license-holders 
      {token-id: token-id, holder: holder}
      {
        license-type: license-type,
        granted-at: stacks-block-height,
        expires-at: expires-at,
        terms: terms
      }
    )
    (ok true)
  )
)

(define-public (transfer-digital-good (token-id uint) (recipient principal))
  (let ((current-owner (unwrap! (nft-get-owner? digital-good token-id) err-not-found)))
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    (try! (nft-transfer? digital-good token-id current-owner recipient))
    (match (map-get? goods-pricing token-id)
      pricing-info (map-set goods-pricing token-id (merge pricing-info {owner: recipient, for-sale: false}))
      true
    )
    (remove-from-user-collection current-owner token-id)
    (add-to-user-collection recipient token-id)
    (ok true)
  )
)

(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-price)
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

(define-public (update-royalty-recipients (token-id uint) (new-recipients (list 5 {recipient: principal, percentage: uint})))
  (let ((metadata (unwrap! (map-get? goods-metadata token-id) err-not-found)))
    (asserts! (is-eq tx-sender (get creator metadata)) err-unauthorized)
    (map-set royalty-recipients token-id new-recipients)
    (ok true)
  )
)


(define-map auctions
  uint
  {
    token-id: uint,
    seller: principal,
    starting-price: uint,
    current-bid: uint,
    current-bidder: (optional principal),
    end-block: uint,
    active: bool
  }
)

(define-map auction-bids
  {auction-id: uint, bidder: principal}
  uint
)

(define-data-var next-auction-id uint u1)

(define-read-only (get-auction (auction-id uint))
  (map-get? auctions auction-id)
)

(define-read-only (get-user-bid (auction-id uint) (bidder principal))
  (map-get? auction-bids {auction-id: auction-id, bidder: bidder})
)

(define-public (create-auction (token-id uint) (starting-price uint) (duration uint))
  (let (
    (auction-id (var-get next-auction-id))
    (current-owner (unwrap! (nft-get-owner? digital-good token-id) err-not-found))
  )
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    (asserts! (> starting-price u0) err-invalid-price)
    (asserts! (> duration u0) err-invalid-price)
    (map-set auctions auction-id {
      token-id: token-id,
      seller: tx-sender,
      starting-price: starting-price,
      current-bid: starting-price,
      current-bidder: none,
      end-block: (+ stacks-block-height duration),
      active: true
    })
    (var-set next-auction-id (+ auction-id u1))
    (ok auction-id)
  )
)

(define-public (place-bid (auction-id uint) (bid-amount uint))
  (let (
    (auction (unwrap! (map-get? auctions auction-id) err-auction-not-found))
    (previous-bid (default-to u0 (map-get? auction-bids {auction-id: auction-id, bidder: tx-sender})))
  )
    (asserts! (get active auction) err-auction-ended)
    (asserts! (< stacks-block-height (get end-block auction)) err-auction-ended)
    (asserts! (> bid-amount (get current-bid auction)) err-bid-too-low)
    (try! (stx-transfer? bid-amount tx-sender (as-contract tx-sender)))
    (if (> previous-bid u0)
      (try! (as-contract (stx-transfer? previous-bid tx-sender tx-sender)))
      true
    )
    (map-set auction-bids {auction-id: auction-id, bidder: tx-sender} bid-amount)
    (map-set auctions auction-id (merge auction {
      current-bid: bid-amount,
      current-bidder: (some tx-sender)
    }))
    (ok true)
  )
)

(define-public (finalize-auction (auction-id uint))
  (let (
    (auction (unwrap! (map-get? auctions auction-id) err-auction-not-found))
    (winner (get current-bidder auction))
  )
    (asserts! (get active auction) err-auction-not-found)
    (asserts! (>= stacks-block-height (get end-block auction)) err-auction-not-ended)
    (match winner
      bidder (begin
        (try! (as-contract (stx-transfer? (get current-bid auction) tx-sender (get seller auction))))
        (try! (nft-transfer? digital-good (get token-id auction) (get seller auction) bidder))
        (map-set auctions auction-id (merge auction {active: false}))
        (ok bidder)
      )
      (begin
        (map-set auctions auction-id (merge auction {active: false}))
        (ok (get seller auction))
      )
    )
  )
)
