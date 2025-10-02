;; Deedify: Tokenized deed registry
;; Description: Register, list, buy, or escrow properties with notary approval.
;; Admin manages notaries; read-only functions expose state.

;; Data maps
(define-map properties
  { id: (string-ascii 36) }
  { owner: principal, details: (string-utf8 200), value: uint, for-sale: bool, price: uint }
)

(define-map escrows
  { id: (string-ascii 36) }
  { buyer: principal, seller: principal, amount: uint, approved: bool }
)

(define-map notaries { address: principal } { active: bool })

(define-data-var admin principal tx-sender)

;; Error codes
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-NOT-OWNER (err u102))
(define-constant ERR-NOT-AUTHORIZED (err u103))
(define-constant ERR-NOT-FOR-SALE (err u104))
(define-constant ERR-ALREADY-EXISTS (err u105))
(define-constant ERR-INVALID-PRICE (err u106))

;; Input validation helpers
(define-private (is-valid-id (id (string-ascii 36)))
  (> (len id) u0)
)

(define-private (is-valid-details (details (string-utf8 200)))
  (> (len details) u0)
)

;; Register property
(define-public (register (id (string-ascii 36)) (details (string-utf8 200)) (value uint))
  (begin
    (asserts! (is-valid-id id) (err u107))
    (asserts! (is-valid-details details) (err u108))
    (asserts! (> value u0) (err u109))
    (asserts! (is-none (map-get? properties { id: id })) ERR-ALREADY-EXISTS)
    (ok (map-set properties { id: id } 
      { owner: tx-sender, details: details, value: value, for-sale: false, price: u0 }))
  )
)

;; List for sale
(define-public (list-for-sale (id (string-ascii 36)) (price uint))
  (let ((prop (unwrap! (map-get? properties { id: id }) ERR-NOT-FOUND)))
    (asserts! (is-valid-id id) (err u107))
    (asserts! (> price u0) ERR-INVALID-PRICE)
    (asserts! (is-eq tx-sender (get owner prop)) ERR-NOT-OWNER)
    (ok (map-set properties { id: id } (merge prop { for-sale: true, price: price })))
  )
)

;; Delist from sale
(define-public (delist (id (string-ascii 36)))
  (let ((prop (unwrap! (map-get? properties { id: id }) ERR-NOT-FOUND)))
    (asserts! (is-valid-id id) (err u107))
    (asserts! (is-eq tx-sender (get owner prop)) ERR-NOT-OWNER)
    (ok (map-set properties { id: id } (merge prop { for-sale: false, price: u0 })))
  )
)

;; Buy property (direct purchase)
(define-public (buy (id (string-ascii 36)))
  (let ((prop (unwrap! (map-get? properties { id: id }) ERR-NOT-FOUND)))
    (asserts! (is-valid-id id) (err u107))
    (asserts! (get for-sale prop) ERR-NOT-FOR-SALE)
    (asserts! (not (is-eq tx-sender (get owner prop))) ERR-NOT-AUTHORIZED)
    (let ((sale-price (get price prop)))
      (try! (stx-transfer? sale-price tx-sender (get owner prop)))
      (map-set properties { id: id } (merge prop { owner: tx-sender, for-sale: false, price: u0 }))
      (ok true)
    )
  )
)

;; Escrow purchase (requires notary approval)
(define-public (escrow-buy (id (string-ascii 36)))
  (let ((prop (unwrap! (map-get? properties { id: id }) ERR-NOT-FOUND)))
    (asserts! (is-valid-id id) (err u107))
    (asserts! (get for-sale prop) ERR-NOT-FOR-SALE)
    (asserts! (is-none (map-get? escrows { id: id })) (err u110))
    (asserts! (not (is-eq tx-sender (get owner prop))) ERR-NOT-AUTHORIZED)
    (let (
      (sale-price (get price prop))
      (property-owner (get owner prop))
    )
      (try! (stx-transfer? sale-price tx-sender (as-contract tx-sender)))
      (map-set escrows { id: id } 
        { buyer: tx-sender, seller: property-owner, amount: sale-price, approved: false })
      (ok true)
    )
  )
)

;; Cancel escrow (buyer or seller can cancel)
(define-public (cancel-escrow (id (string-ascii 36)))
  (let ((escrow (unwrap! (map-get? escrows { id: id }) ERR-NOT-FOUND)))
    (asserts! (is-valid-id id) (err u107))
    (asserts! (or (is-eq tx-sender (get buyer escrow)) (is-eq tx-sender (get seller escrow))) ERR-NOT-AUTHORIZED)
    (let ((refund-amount (get amount escrow))
          (refund-to (get buyer escrow)))
      (try! (as-contract (stx-transfer? refund-amount tx-sender refund-to)))
      (map-delete escrows { id: id })
      (ok true)
    )
  )
)

;; Notary approves and completes transfer
(define-public (approve-transfer (id (string-ascii 36)))
  (let (
    (notary (unwrap! (map-get? notaries { address: tx-sender }) ERR-NOT-AUTHORIZED))
    (escrow (unwrap! (map-get? escrows { id: id }) ERR-NOT-FOUND))
    (prop (unwrap! (map-get? properties { id: id }) ERR-NOT-FOUND))
  )
    (asserts! (is-valid-id id) (err u107))
    (asserts! (get active notary) ERR-NOT-AUTHORIZED)
    (let (
      (payment-amount (get amount escrow))
      (payment-to (get seller escrow))
      (new-owner (get buyer escrow))
    )
      (try! (as-contract (stx-transfer? payment-amount tx-sender payment-to)))
      (map-set properties { id: id } (merge prop { owner: new-owner, for-sale: false, price: u0 }))
      (map-delete escrows { id: id })
      (ok true)
    )
  )
)

;; Admin adds notary
(define-public (add-notary (notary-address principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR-NOT-AUTHORIZED)
    (asserts! (is-standard notary-address) (err u111))
    (ok (map-set notaries { address: notary-address } { active: true }))
  )
)

;; Admin deactivates notary
(define-public (deactivate-notary (notary-address principal))
  (let ((notary (unwrap! (map-get? notaries { address: notary-address }) ERR-NOT-FOUND)))
    (asserts! (is-eq tx-sender (var-get admin)) ERR-NOT-AUTHORIZED)
    (asserts! (is-standard notary-address) (err u111))
    (ok (map-set notaries { address: notary-address } { active: false }))
  )
)

;; Transfer admin role
(define-public (transfer-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR-NOT-AUTHORIZED)
    (asserts! (is-standard new-admin) (err u111))
    (var-set admin new-admin)
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-property (id (string-ascii 36)))
  (map-get? properties { id: id })
)

(define-read-only (get-escrow (id (string-ascii 36)))
  (map-get? escrows { id: id })
)

(define-read-only (is-notary (address principal))
  (match (map-get? notaries { address: address })
    notary-data (get active notary-data)
    false
  )
)

(define-read-only (get-admin)
  (var-get admin)
)
