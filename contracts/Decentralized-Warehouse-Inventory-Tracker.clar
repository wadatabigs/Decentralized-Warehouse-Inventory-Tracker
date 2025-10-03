(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-ITEM-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-QUANTITY (err u102))
(define-constant ERR-INVALID-QUANTITY (err u103))
(define-constant ERR-ALREADY-EXISTS (err u104))
(define-constant ERR-INVALID-TRANSFER (err u105))

(define-data-var next-item-id uint u1)

(define-map items
  { item-id: uint }
  { 
    name: (string-ascii 64),
    description: (string-ascii 256),
    quantity: uint,
    owner: principal,
    created-at: uint,
    updated-at: uint
  }
)

(define-map item-history
  { item-id: uint, history-id: uint }
  {
    action: (string-ascii 32),
    quantity: uint,
    from: (optional principal),
    to: (optional principal),
    timestamp: uint,
    notes: (optional (string-ascii 256))
  }
)

(define-map item-history-count
  { item-id: uint }
  { count: uint }
)

(define-map warehouse-inventory
  { warehouse: principal, item-id: uint }
  { quantity: uint }
)

(define-map warehouse-operators
  { warehouse: principal, operator: principal }
  { authorized: bool }
)

(define-read-only (get-item (item-id uint))
  (map-get? items { item-id: item-id })
)

(define-read-only (get-warehouse-inventory (warehouse principal) (item-id uint))
  (default-to u0 (get quantity (map-get? warehouse-inventory { warehouse: warehouse, item-id: item-id })))
)

(define-read-only (get-item-history (item-id uint) (history-id uint))
  (map-get? item-history { item-id: item-id, history-id: history-id })
)

(define-read-only (get-item-history-count (item-id uint))
  (default-to u0 (get count (map-get? item-history-count { item-id: item-id })))
)

(define-read-only (is-authorized-operator (warehouse principal) (operator principal))
  (default-to false (get authorized (map-get? warehouse-operators { warehouse: warehouse, operator: operator })))
)

(define-private (add-history-entry (item-id uint) (action (string-ascii 32)) (quantity uint) (from (optional principal)) (to (optional principal)) (notes (optional (string-ascii 256))))
  (let
    (
      (current-count (get-item-history-count item-id))
      (new-count (+ current-count u1))
    )
    (map-set item-history
      { item-id: item-id, history-id: new-count }
      {
        action: action,
        quantity: quantity,
        from: from,
        to: to,
        timestamp: stacks-block-height,
        notes: notes
      }
    )
    (map-set item-history-count
      { item-id: item-id }
      { count: new-count }
    )
    (ok true)
  )
)

(define-public (create-item (name (string-ascii 64)) (description (string-ascii 256)) (initial-quantity uint))
  (let
    (
      (item-id (var-get next-item-id))
      (timestamp stacks-block-height)
    )
    (asserts! (> initial-quantity u0) ERR-INVALID-QUANTITY)
    (map-set items
      { item-id: item-id }
      {
        name: name,
        description: description,
        quantity: initial-quantity,
        owner: tx-sender,
        created-at: timestamp,
        updated-at: timestamp
      }
    )
    (map-set warehouse-inventory
      { warehouse: tx-sender, item-id: item-id }
      { quantity: initial-quantity }
    )
    (var-set next-item-id (+ item-id u1))
    (unwrap-panic (add-history-entry item-id "CREATE" initial-quantity none (some tx-sender) none))
    (ok item-id)
  )
) 

(define-public (add-inventory (item-id uint) (quantity uint) (notes (optional (string-ascii 256))))
  (let
    (
      (item (unwrap! (get-item item-id) ERR-ITEM-NOT-FOUND))
      (current-warehouse-qty (get-warehouse-inventory tx-sender item-id))
      (new-warehouse-qty (+ current-warehouse-qty quantity))
      (new-total-qty (+ (get quantity item) quantity))
    )
    (asserts! (> quantity u0) ERR-INVALID-QUANTITY)
    (map-set items
      { item-id: item-id }
      (merge item { quantity: new-total-qty, updated-at: stacks-block-height })
    )
    (map-set warehouse-inventory
      { warehouse: tx-sender, item-id: item-id }
      { quantity: new-warehouse-qty }
    )
    (unwrap-panic (add-history-entry item-id "ADD" quantity none (some tx-sender) notes))
    (ok true)
  )
)

(define-public (remove-inventory (item-id uint) (quantity uint) (notes (optional (string-ascii 256))))
  (let
    (
      (item (unwrap! (get-item item-id) ERR-ITEM-NOT-FOUND))
      (current-warehouse-qty (get-warehouse-inventory tx-sender item-id))
      (new-warehouse-qty (- current-warehouse-qty quantity))
      (new-total-qty (- (get quantity item) quantity))
    )
    (asserts! (> quantity u0) ERR-INVALID-QUANTITY)
    (asserts! (>= current-warehouse-qty quantity) ERR-INSUFFICIENT-QUANTITY)
    (map-set items
      { item-id: item-id }
      (merge item { quantity: new-total-qty, updated-at: stacks-block-height })
    )
    (map-set warehouse-inventory
      { warehouse: tx-sender, item-id: item-id }
      { quantity: new-warehouse-qty }
    )
    (unwrap-panic (add-history-entry item-id "REMOVE" quantity (some tx-sender) none notes))
    (ok true)
  )
)

(define-public (transfer-inventory (item-id uint) (quantity uint) (to principal) (notes (optional (string-ascii 256))))
  (let
    (
      (item (unwrap! (get-item item-id) ERR-ITEM-NOT-FOUND))
      (sender-qty (get-warehouse-inventory tx-sender item-id))
      (receiver-qty (get-warehouse-inventory to item-id))
      (new-sender-qty (- sender-qty quantity))
      (new-receiver-qty (+ receiver-qty quantity))
    )
    (asserts! (> quantity u0) ERR-INVALID-QUANTITY)
    (asserts! (>= sender-qty quantity) ERR-INSUFFICIENT-QUANTITY)
    (asserts! (not (is-eq tx-sender to)) ERR-INVALID-TRANSFER)
    (map-set warehouse-inventory
      { warehouse: tx-sender, item-id: item-id }
      { quantity: new-sender-qty }
    )
    (map-set warehouse-inventory
      { warehouse: to, item-id: item-id }
      { quantity: new-receiver-qty }
    )
    (map-set items
      { item-id: item-id }
      (merge item { updated-at: stacks-block-height })
    )
    (unwrap-panic (add-history-entry item-id "TRANSFER" quantity (some tx-sender) (some to) notes))
    (ok true)
  )
)

(define-public (authorize-operator (operator principal))
  (begin
    (map-set warehouse-operators
      { warehouse: tx-sender, operator: operator }
      { authorized: true }
    )
    (ok true)
  )
)

(define-public (revoke-operator (operator principal))
  (begin
    (map-set warehouse-operators
      { warehouse: tx-sender, operator: operator }
      { authorized: false }
    )
    (ok true)
  )
)

(define-public (operator-add-inventory (warehouse principal) (item-id uint) (quantity uint) (notes (optional (string-ascii 256))))
  (let
    (
      (item (unwrap! (get-item item-id) ERR-ITEM-NOT-FOUND))
      (current-warehouse-qty (get-warehouse-inventory warehouse item-id))
      (new-warehouse-qty (+ current-warehouse-qty quantity))
      (new-total-qty (+ (get quantity item) quantity))
    )
    (asserts! (is-authorized-operator warehouse tx-sender) ERR-UNAUTHORIZED)
    (asserts! (> quantity u0) ERR-INVALID-QUANTITY)
    (map-set items
      { item-id: item-id }
      (merge item { quantity: new-total-qty, updated-at: stacks-block-height })
    )
    (map-set warehouse-inventory
      { warehouse: warehouse, item-id: item-id }
      { quantity: new-warehouse-qty }
    )
    (unwrap-panic (add-history-entry item-id "OPERATOR_ADD" quantity (some tx-sender) (some warehouse) notes))
    (ok true)
  )
)

(define-public (operator-remove-inventory (warehouse principal) (item-id uint) (quantity uint) (notes (optional (string-ascii 256))))
  (let
    (
      (item (unwrap! (get-item item-id) ERR-ITEM-NOT-FOUND))
      (current-warehouse-qty (get-warehouse-inventory warehouse item-id))
      (new-warehouse-qty (- current-warehouse-qty quantity))
      (new-total-qty (- (get quantity item) quantity))
    )
    (asserts! (is-authorized-operator warehouse tx-sender) ERR-UNAUTHORIZED)
    (asserts! (> quantity u0) ERR-INVALID-QUANTITY)
    (asserts! (>= current-warehouse-qty quantity) ERR-INSUFFICIENT-QUANTITY)
    (map-set items
      { item-id: item-id }
      (merge item { quantity: new-total-qty, updated-at: stacks-block-height })
    )
    (map-set warehouse-inventory
      { warehouse: warehouse, item-id: item-id }
      { quantity: new-warehouse-qty }
    )
    (unwrap-panic (add-history-entry item-id "OPERATOR_REMOVE" quantity (some warehouse) (some tx-sender) notes))
    (ok true)
  )
)
