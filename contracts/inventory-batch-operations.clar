(define-constant ERR-BATCH-EMPTY (err u400))
(define-constant ERR-BATCH-TOO-LARGE (err u401))
(define-constant ERR-BATCH-OPERATION-FAILED (err u402))

(define-constant MAX-BATCH-SIZE u50)

(define-map batch-operation-logs
  { batch-id: uint }
  {
    executor: principal,
    operation-type: (string-ascii 32),
    items-count: uint,
    success-count: uint,
    executed-at: uint
  }
)

(define-data-var next-batch-id uint u1)

(define-read-only (get-batch-log (batch-id uint))
  (map-get? batch-operation-logs { batch-id: batch-id })
)

(define-private (execute-add-operation (operation { item-id: uint, quantity: uint }) (state { success: uint, failed: uint }))
  (match (contract-call? .Decentralized-Warehouse add-inventory (get item-id operation) (get quantity operation) none)
    success { success: (+ (get success state) u1), failed: (get failed state) }
    error { success: (get success state), failed: (+ (get failed state) u1) }
  )
)

(define-private (execute-remove-operation (operation { item-id: uint, quantity: uint }) (state { success: uint, failed: uint }))
  (match (contract-call? .Decentralized-Warehouse remove-inventory (get item-id operation) (get quantity operation) none)
    success { success: (+ (get success state) u1), failed: (get failed state) }
    error { success: (get success state), failed: (+ (get failed state) u1) }
  )
)

(define-public (batch-add-inventory (operations (list 50 { item-id: uint, quantity: uint })))
  (let
    (
      (batch-id (var-get next-batch-id))
      (ops-count (len operations))
      (result (fold execute-add-operation operations { success: u0, failed: u0 }))
    )
    (asserts! (> ops-count u0) ERR-BATCH-EMPTY)
    (asserts! (<= ops-count MAX-BATCH-SIZE) ERR-BATCH-TOO-LARGE)
    (map-set batch-operation-logs
      { batch-id: batch-id }
      {
        executor: tx-sender,
        operation-type: "BATCH_ADD",
        items-count: ops-count,
        success-count: (get success result),
        executed-at: stacks-block-height
      }
    )
    (var-set next-batch-id (+ batch-id u1))
    (ok { batch-id: batch-id, success: (get success result), failed: (get failed result) })
  )
)

(define-public (batch-remove-inventory (operations (list 50 { item-id: uint, quantity: uint })))
  (let
    (
      (batch-id (var-get next-batch-id))
      (ops-count (len operations))
      (result (fold execute-remove-operation operations { success: u0, failed: u0 }))
    )
    (asserts! (> ops-count u0) ERR-BATCH-EMPTY)
    (asserts! (<= ops-count MAX-BATCH-SIZE) ERR-BATCH-TOO-LARGE)
    (map-set batch-operation-logs
      { batch-id: batch-id }
      {
        executor: tx-sender,
        operation-type: "BATCH_REMOVE",
        items-count: ops-count,
        success-count: (get success result),
        executed-at: stacks-block-height
      }
    )
    (var-set next-batch-id (+ batch-id u1))
    (ok { batch-id: batch-id, success: (get success result), failed: (get failed result) })
  )
)
