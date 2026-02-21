;; title: junkyard_salvage_title_registry
;; version: 1.0.0
;; summary: Smart contract for Junkyard Salvage Title Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-STATUS u400)

(define-map salvage-titles
  { vin: (string-ascii 17) }
  {
    owner: principal,
    vehicle-make: (string-ascii 30),
    vehicle-model: (string-ascii 30),
    vehicle-year: uint,
    status: (string-ascii 15),
    salvage-date: uint,
    mileage: uint,
    damage-description: (string-ascii 100)
  }
)

(define-map salvage-registry
  { id: uint }
  {
    vin: (string-ascii 17),
    owner: principal,
    registered-at: uint,
    parts-inventory: uint
  }
)

(define-data-var title-nonce uint u0)
(define-data-var contract-owner principal tx-sender)

(define-public (register-salvage-title
  (vin (string-ascii 17))
  (make (string-ascii 30))
  (model (string-ascii 30))
  (year uint)
  (mileage uint)
  (damage (string-ascii 100))
)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (asserts! (is-none (map-get? salvage-titles { vin: vin })) (err ERR-ALREADY-EXISTS))
    (map-set salvage-titles
      { vin: vin }
      {
        owner: tx-sender,
        vehicle-make: make,
        vehicle-model: model,
        vehicle-year: year,
        status: "registered",
        salvage-date: burn-block-height,
        mileage: mileage,
        damage-description: damage
      }
    )
    (ok true)
  )
)

(define-public (update-title-status
  (vin (string-ascii 17))
  (new-status (string-ascii 15))
)
  (let ((title (map-get? salvage-titles { vin: vin })))
    (asserts! (is-some title) (err ERR-NOT-FOUND))
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (map-set salvage-titles
      { vin: vin }
      (merge (unwrap-panic title) { status: new-status })
    )
    (ok true)
  )
)

(define-public (transfer-title (vin (string-ascii 17)) (new-owner principal))
  (let ((title (map-get? salvage-titles { vin: vin })))
    (asserts! (is-some title) (err ERR-NOT-FOUND))
    (asserts! (is-eq tx-sender (get owner (unwrap-panic title))) (err ERR-UNAUTHORIZED))
    (map-set salvage-titles
      { vin: vin }
      (merge (unwrap-panic title) { owner: new-owner })
    )
    (ok true)
  )
)

(define-public (record-parts-salvage (vin (string-ascii 17)) (parts-count uint))
  (let ((title (map-get? salvage-titles { vin: vin })))
    (asserts! (is-some title) (err ERR-NOT-FOUND))
    (asserts! (is-eq tx-sender (get owner (unwrap-panic title))) (err ERR-UNAUTHORIZED))
    (let ((id (+ (var-get title-nonce) u1)))
      (var-set title-nonce id)
      (map-set salvage-registry
        { id: id }
        {
          vin: vin,
          owner: tx-sender,
          registered-at: burn-block-height,
          parts-inventory: parts-count
        }
      )
      (ok id)
    )
  )
)

(define-read-only (get-salvage-title (vin (string-ascii 17)))
  (map-get? salvage-titles { vin: vin })
)

(define-read-only (get-parts-record (id uint))
  (map-get? salvage-registry { id: id })
)

(define-read-only (get-title-count)
  (var-get title-nonce)
)
