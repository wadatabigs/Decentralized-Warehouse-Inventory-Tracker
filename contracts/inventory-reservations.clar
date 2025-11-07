(define-constant ERR-RESERVATION-NOT-FOUND (err u300))
(define-constant ERR-INSUFFICIENT-AVAILABLE (err u301))
(define-constant ERR-RESERVATION-EXPIRED (err u302))
(define-constant ERR-UNAUTHORIZED (err u303))
(define-constant ERR-INVALID-DURATION (err u304))

(define-data-var next-reservation-id uint u1)

(define-map reservations
  { reservation-id: uint }
  {
    warehouse: principal,
    item-id: uint,
    quantity: uint,
    expires-at: uint,
    created-at: uint,
    order-ref: (optional (string-ascii 64))
  }
)

(define-map warehouse-reserved-quantities
  { warehouse: principal, item-id: uint }
  { reserved: uint }
)

(define-read-only (get-reservation (reservation-id uint))
  (map-get? reservations { reservation-id: reservation-id })
)

(define-read-only (get-reserved-quantity (warehouse principal) (item-id uint))
  (default-to u0 (get reserved (map-get? warehouse-reserved-quantities { warehouse: warehouse, item-id: item-id })))
)

(define-read-only (get-available-quantity (warehouse principal) (item-id uint) (total-quantity uint))
  (let
    (
      (reserved-qty (get-reserved-quantity warehouse item-id))
    )
    (if (>= total-quantity reserved-qty)
      (- total-quantity reserved-qty)
      u0
    )
  )
)

(define-read-only (is-reservation-expired (reservation-id uint))
  (match (get-reservation reservation-id)
    reservation (> stacks-block-height (get expires-at reservation))
    true
  )
)

(define-public (create-reservation (item-id uint) (quantity uint) (duration-blocks uint) (total-inventory uint) (order-ref (optional (string-ascii 64))))
  (let
    (
      (reservation-id (var-get next-reservation-id))
      (available-qty (get-available-quantity tx-sender item-id total-inventory))
      (current-reserved (get-reserved-quantity tx-sender item-id))
      (expires-at (+ stacks-block-height duration-blocks))
    )
    (asserts! (> duration-blocks u0) ERR-INVALID-DURATION)
    (asserts! (>= available-qty quantity) ERR-INSUFFICIENT-AVAILABLE)
    (map-set reservations
      { reservation-id: reservation-id }
      {
        warehouse: tx-sender,
        item-id: item-id,
        quantity: quantity,
        expires-at: expires-at,
        created-at: stacks-block-height,
        order-ref: order-ref
      }
    )
    (map-set warehouse-reserved-quantities
      { warehouse: tx-sender, item-id: item-id }
      { reserved: (+ current-reserved quantity) }
    )
    (var-set next-reservation-id (+ reservation-id u1))
    (ok reservation-id)
  )
)

(define-public (release-reservation (reservation-id uint))
  (let
    (
      (reservation (unwrap! (get-reservation reservation-id) ERR-RESERVATION-NOT-FOUND))
      (warehouse (get warehouse reservation))
      (item-id (get item-id reservation))
      (quantity (get quantity reservation))
      (current-reserved (get-reserved-quantity warehouse item-id))
    )
    (asserts! (is-eq tx-sender warehouse) ERR-UNAUTHORIZED)
    (map-delete reservations { reservation-id: reservation-id })
    (map-set warehouse-reserved-quantities
      { warehouse: warehouse, item-id: item-id }
      { reserved: (- current-reserved quantity) }
    )
    (ok true)
  )
)

(define-public (cleanup-expired-reservation (reservation-id uint))
  (let
    (
      (reservation (unwrap! (get-reservation reservation-id) ERR-RESERVATION-NOT-FOUND))
    )
    (asserts! (is-reservation-expired reservation-id) ERR-RESERVATION-EXPIRED)
    (unwrap-panic (release-reservation reservation-id))
    (ok true)
  )
)
