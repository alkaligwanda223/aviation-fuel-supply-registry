;; title: aviation_fuel_supply_registry
;; version: 1.0.0
;; summary: Smart contract for Aviation Fuel Supply Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-INVALID-QUANTITY u400)
(define-constant ERR-ALREADY-EXISTS u409)

(define-data-var admin principal tx-sender)
(define-data-var total-suppliers uint u0)

(define-map suppliers
  { supplier-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 100),
    authorized: bool,
    created-at: uint
  }
)

(define-map fuel-inventory
  { supplier-id: uint }
  {
    quantity-gallons: uint,
    fuel-grade: (string-ascii 50),
    last-updated: uint
  }
)

(define-map fuel-batches
  { batch-id: uint }
  {
    supplier-id: uint,
    quantity-gallons: uint,
    batch-date: uint,
    destination-airport: (string-ascii 10)
  }
)

(define-data-var batch-counter uint u0)

(define-public (register-supplier (name (string-ascii 100)) (location (string-ascii 100)))
  (let
    (
      (supplier-id (+ (var-get total-suppliers) u1))
    )
    (asserts! (is-eq tx-sender (var-get admin)) (err ERR-UNAUTHORIZED))
    (map-set suppliers
      { supplier-id: supplier-id }
      {
        name: name,
        location: location,
        authorized: true,
        created-at: burn-block-height
      }
    )
    (var-set total-suppliers supplier-id)
    (ok supplier-id)
  )
)

(define-public (update-fuel-inventory (supplier-id uint) (quantity uint) (grade (string-ascii 50)))
  (let
    (
      (supplier (map-get? suppliers { supplier-id: supplier-id }))
    )
    (asserts! (is-some supplier) (err ERR-NOT-FOUND))
    (asserts! (> quantity u0) (err ERR-INVALID-QUANTITY))
    (map-set fuel-inventory
      { supplier-id: supplier-id }
      {
        quantity-gallons: quantity,
        fuel-grade: grade,
        last-updated: burn-block-height
      }
    )
    (ok true)
  )
)

(define-public (create-fuel-batch (supplier-id uint) (quantity uint) (airport (string-ascii 10)))
  (let
    (
      (batch-id (+ (var-get batch-counter) u1))
      (supplier (map-get? suppliers { supplier-id: supplier-id }))
      (inventory (map-get? fuel-inventory { supplier-id: supplier-id }))
    )
    (asserts! (is-some supplier) (err ERR-NOT-FOUND))
    (asserts! (is-some inventory) (err ERR-NOT-FOUND))
    (asserts! (> quantity u0) (err ERR-INVALID-QUANTITY))
    (map-set fuel-batches
      { batch-id: batch-id }
      {
        supplier-id: supplier-id,
        quantity-gallons: quantity,
        batch-date: burn-block-height,
        destination-airport: airport
      }
    )
    (var-set batch-counter batch-id)
    (ok batch-id)
  )
)

(define-public (authorize-supplier (supplier-id uint) (authorized bool))
  (let
    (
      (supplier (map-get? suppliers { supplier-id: supplier-id }))
    )
    (asserts! (is-eq tx-sender (var-get admin)) (err ERR-UNAUTHORIZED))
    (asserts! (is-some supplier) (err ERR-NOT-FOUND))
    (map-set suppliers
      { supplier-id: supplier-id }
      (merge (unwrap-panic supplier) { authorized: authorized })
    )
    (ok true)
  )
)

(define-read-only (get-supplier (supplier-id uint))
  (map-get? suppliers { supplier-id: supplier-id })
)

(define-read-only (get-fuel-inventory (supplier-id uint))
  (map-get? fuel-inventory { supplier-id: supplier-id })
)

(define-read-only (get-fuel-batch (batch-id uint))
  (map-get? fuel-batches { batch-id: batch-id })
)
