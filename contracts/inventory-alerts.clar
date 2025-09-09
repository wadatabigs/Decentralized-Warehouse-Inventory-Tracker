(define-constant ERR-ALERT-NOT-FOUND (err u200))
(define-constant ERR-INVALID-THRESHOLD (err u201))
(define-constant ERR-ALERT-ALREADY-ACKNOWLEDGED (err u202))
(define-constant ERR-UNAUTHORIZED (err u203))

(define-data-var next-alert-id uint u1)

(define-map alert-configs
  { warehouse: principal, item-id: uint }
  {
    min-threshold: uint,
    max-threshold: uint,
    enabled: bool,
    created-at: uint
  }
)

(define-map active-alerts
  { alert-id: uint }
  {
    warehouse: principal,
    item-id: uint,
    alert-type: (string-ascii 16),
    current-quantity: uint,
    threshold: uint,
    message: (string-ascii 128),
    triggered-at: uint,
    acknowledged: bool,
    acknowledged-at: (optional uint),
    acknowledged-by: (optional principal)
  }
)

(define-map warehouse-alert-count
  { warehouse: principal }
  { count: uint }
)

(define-read-only (get-alert-config (warehouse principal) (item-id uint))
  (map-get? alert-configs { warehouse: warehouse, item-id: item-id })
)

(define-read-only (get-active-alert (alert-id uint))
  (map-get? active-alerts { alert-id: alert-id })
)

(define-read-only (get-warehouse-alert-count (warehouse principal))
  (default-to u0 (get count (map-get? warehouse-alert-count { warehouse: warehouse })))
)

(define-private (trigger-alert (warehouse principal) (item-id uint) (alert-type (string-ascii 16)) (current-qty uint) (threshold uint) (message (string-ascii 128)))
  (let
    (
      (alert-id (var-get next-alert-id))
      (current-count (get-warehouse-alert-count warehouse))
    )
    (map-set active-alerts
      { alert-id: alert-id }
      {
        warehouse: warehouse,
        item-id: item-id,
        alert-type: alert-type,
        current-quantity: current-qty,
        threshold: threshold,
        message: message,
        triggered-at: stacks-block-height,
        acknowledged: false,
        acknowledged-at: none,
        acknowledged-by: none
      }
    )
    (map-set warehouse-alert-count
      { warehouse: warehouse }
      { count: (+ current-count u1) }
    )
    (var-set next-alert-id (+ alert-id u1))
    alert-id
  )
)

(define-public (set-alert-thresholds (item-id uint) (min-threshold uint) (max-threshold uint))
  (begin
    (asserts! (<= min-threshold max-threshold) ERR-INVALID-THRESHOLD)
    (map-set alert-configs
      { warehouse: tx-sender, item-id: item-id }
      {
        min-threshold: min-threshold,
        max-threshold: max-threshold,
        enabled: true,
        created-at: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (check-and-trigger-alerts (warehouse principal) (item-id uint) (current-quantity uint))
  (match (get-alert-config warehouse item-id)
    config
    (if (get enabled config)
      (begin
        (if (< current-quantity (get min-threshold config))
          (ok (trigger-alert warehouse item-id "LOW_STOCK" current-quantity (get min-threshold config) "Inventory below minimum threshold"))
          (if (> current-quantity (get max-threshold config))
            (ok (trigger-alert warehouse item-id "OVERSTOCK" current-quantity (get max-threshold config) "Inventory above maximum threshold"))
            (ok u0)
          )
        )
      )
      (ok u0)
    )
    (ok u0)
  )
)

(define-public (acknowledge-alert (alert-id uint))
  (let
    (
      (alert (unwrap! (get-active-alert alert-id) ERR-ALERT-NOT-FOUND))
    )
    (asserts! (is-eq (get warehouse alert) tx-sender) ERR-UNAUTHORIZED)
    (asserts! (not (get acknowledged alert)) ERR-ALERT-ALREADY-ACKNOWLEDGED)
    (map-set active-alerts
      { alert-id: alert-id }
      (merge alert {
        acknowledged: true,
        acknowledged-at: (some stacks-block-height),
        acknowledged-by: (some tx-sender)
      })
    )
    (ok true)
  )
)

(define-public (disable-alerts (item-id uint))
  (match (get-alert-config tx-sender item-id)
    config
    (begin
      (map-set alert-configs
        { warehouse: tx-sender, item-id: item-id }
        (merge config { enabled: false })
      )
      (ok true)
    )
    ERR-ALERT-NOT-FOUND
  )
)
