(define-constant ERR-LOCK-NOT-FOUND (err u500))
(define-constant ERR-LOCK-ALREADY-EXISTS (err u501))
(define-constant ERR-INSUFFICIENT-UNLOCKED (err u502))
(define-constant ERR-LOCK-NOT-EXPIRED (err u503))
(define-constant ERR-UNAUTHORIZED (err u504))
(define-constant ERR-INVALID-UNLOCK-HEIGHT (err u505))

(define-data-var next-lock-id uint u1)

(define-map time-locks
  { lock-id: uint }
  {
    warehouse: principal,
    item-id: uint,
    quantity: uint,
    unlock-height: uint,
    purpose: (string-ascii 128),
    created-at: uint,
    beneficiary: (optional principal)
  }
)

(define-map warehouse-locked-quantities
  { warehouse: principal, item-id: uint }
  { locked: uint }
)

(define-map warehouse-lock-registry
  { warehouse: principal, item-id: uint, lock-id: uint }
  { active: bool }
)

(define-read-only (get-time-lock (lock-id uint))
  (map-get? time-locks { lock-id: lock-id })
)

(define-read-only (get-locked-quantity (warehouse principal) (item-id uint))
  (default-to u0 (get locked (map-get? warehouse-locked-quantities { warehouse: warehouse, item-id: item-id })))
)

(define-read-only (is-lock-expired (lock-id uint))
  (match (get-time-lock lock-id)
    lock-data (>= stacks-block-height (get unlock-height lock-data))
    false
  )
)

(define-public (create-time-lock (item-id uint) (quantity uint) (unlock-height uint) (purpose (string-ascii 128)) (beneficiary (optional principal)))
  (let
    (
      (lock-id (var-get next-lock-id))
      (current-locked (get-locked-quantity tx-sender item-id))
    )
    (asserts! (> unlock-height stacks-block-height) ERR-INVALID-UNLOCK-HEIGHT)
    (asserts! (> quantity u0) ERR-INSUFFICIENT-UNLOCKED)
    (map-set time-locks
      { lock-id: lock-id }
      {
        warehouse: tx-sender,
        item-id: item-id,
        quantity: quantity,
        unlock-height: unlock-height,
        purpose: purpose,
        created-at: stacks-block-height,
        beneficiary: beneficiary
      }
    )
    (map-set warehouse-locked-quantities
      { warehouse: tx-sender, item-id: item-id }
      { locked: (+ current-locked quantity) }
    )
    (map-set warehouse-lock-registry
      { warehouse: tx-sender, item-id: item-id, lock-id: lock-id }
      { active: true }
    )
    (var-set next-lock-id (+ lock-id u1))
    (ok lock-id)
  )
)

(define-public (unlock-time-lock (lock-id uint))
  (let
    (
      (lock-data (unwrap! (get-time-lock lock-id) ERR-LOCK-NOT-FOUND))
      (warehouse (get warehouse lock-data))
      (item-id (get item-id lock-data))
      (quantity (get quantity lock-data))
      (current-locked (get-locked-quantity warehouse item-id))
    )
    (asserts! (is-lock-expired lock-id) ERR-LOCK-NOT-EXPIRED)
    (map-delete time-locks { lock-id: lock-id })
    (map-set warehouse-locked-quantities
      { warehouse: warehouse, item-id: item-id }
      { locked: (- current-locked quantity) }
    )
    (map-delete warehouse-lock-registry { warehouse: warehouse, item-id: item-id, lock-id: lock-id })
    (ok quantity)
  )
)
