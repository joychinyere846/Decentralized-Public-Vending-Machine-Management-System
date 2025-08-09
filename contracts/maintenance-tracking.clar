;; Maintenance and Restocking Contract
;; Tracks cleaning schedules and inventory management for vending operations

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-RECORD-NOT-FOUND (err u501))
(define-constant ERR-INVALID-INPUT (err u502))
(define-constant ERR-MAINTENANCE-OVERDUE (err u503))
(define-constant ERR-INSUFFICIENT-INVENTORY (err u504))

;; Data Variables
(define-data-var next-maintenance-id uint u1)
(define-data-var next-inventory-id uint u1)
(define-data-var contract-active bool true)
(define-data-var maintenance-interval uint u604800) ;; 7 days in seconds

;; Data Maps
(define-map maintenance-records
  { maintenance-id: uint }
  {
    permit-id: uint,
    maintenance-type: (string-ascii 20),
    scheduled-date: uint,
    completed-date: uint,
    technician: (string-ascii 50),
    status: (string-ascii 15),
    notes: (string-ascii 200)
  }
)

(define-map inventory-records
  { inventory-id: uint }
  {
    permit-id: uint,
    product-code: (string-ascii 20),
    quantity: uint,
    restock-date: uint,
    expiry-date: uint,
    supplier: (string-ascii 50),
    status: (string-ascii 15)
  }
)

(define-map permit-maintenance
  { permit-id: uint }
  {
    maintenance-ids: (list 100 uint),
    last-maintenance: uint,
    next-scheduled: uint
  }
)

(define-map permit-inventory
  { permit-id: uint }
  {
    inventory-ids: (list 100 uint),
    last-restock: uint,
    low-stock-alerts: uint
  }
)

(define-map maintenance-schedules
  { machine-type: (string-ascii 20) }
  {
    cleaning-frequency: uint,
    inspection-frequency: uint,
    service-frequency: uint,
    required-certifications: (list 5 (string-ascii 30))
  }
)

(define-map inventory-thresholds
  { product-code: (string-ascii 20) }
  {
    minimum-stock: uint,
    reorder-quantity: uint,
    shelf-life-days: uint
  }
)

;; Initialize maintenance schedules
(map-set maintenance-schedules
  { machine-type: "food" }
  {
    cleaning-frequency: u86400, ;; daily
    inspection-frequency: u604800, ;; weekly
    service-frequency: u2592000, ;; monthly
    required-certifications: (list "food-safety" "equipment-maintenance")
  }
)

(map-set maintenance-schedules
  { machine-type: "beverage" }
  {
    cleaning-frequency: u259200, ;; 3 days
    inspection-frequency: u1209600, ;; 2 weeks
    service-frequency: u5184000, ;; 2 months
    required-certifications: (list "equipment-maintenance")
  }
)

;; Public Functions

;; Schedule maintenance
(define-public (schedule-maintenance (permit-id uint) (maintenance-type (string-ascii 20)) (scheduled-date uint) (technician (string-ascii 50)))
  (let (
    (maintenance-id (var-get next-maintenance-id))
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (> permit-id u0) ERR-INVALID-INPUT)
    (asserts! (> (len maintenance-type) u0) ERR-INVALID-INPUT)
    (asserts! (> scheduled-date current-time) ERR-INVALID-INPUT)
    (asserts! (> (len technician) u0) ERR-INVALID-INPUT)

    ;; Create maintenance record
    (map-set maintenance-records
      { maintenance-id: maintenance-id }
      {
        permit-id: permit-id,
        maintenance-type: maintenance-type,
        scheduled-date: scheduled-date,
        completed-date: u0,
        technician: technician,
        status: "scheduled",
        notes: ""
      }
    )

    ;; Update permit maintenance tracking
    (let (
      (existing-maintenance (default-to
        { maintenance-ids: (list), last-maintenance: u0, next-scheduled: u0 }
        (map-get? permit-maintenance { permit-id: permit-id })))
      (updated-ids (unwrap-panic (as-max-len? (append (get maintenance-ids existing-maintenance) maintenance-id) u100)))
    )
      (map-set permit-maintenance
        { permit-id: permit-id }
        {
          maintenance-ids: updated-ids,
          last-maintenance: (get last-maintenance existing-maintenance),
          next-scheduled: scheduled-date
        }
      )
    )

    (var-set next-maintenance-id (+ maintenance-id u1))
    (ok maintenance-id)
  )
)

;; Complete maintenance
(define-public (complete-maintenance (maintenance-id uint) (notes (string-ascii 200)))
  (let (
    (maintenance-data (unwrap! (map-get? maintenance-records { maintenance-id: maintenance-id }) ERR-RECORD-NOT-FOUND))
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status maintenance-data) "scheduled") ERR-INVALID-INPUT)

    ;; Update maintenance record
    (map-set maintenance-records
      { maintenance-id: maintenance-id }
      (merge maintenance-data {
        completed-date: current-time,
        status: "completed",
        notes: notes
      })
    )

    ;; Update permit maintenance tracking
    (let (
      (permit-id (get permit-id maintenance-data))
      (existing-maintenance (unwrap-panic (map-get? permit-maintenance { permit-id: permit-id })))
    )
      (map-set permit-maintenance
        { permit-id: permit-id }
        (merge existing-maintenance { last-maintenance: current-time })
      )
    )

    (ok true)
  )
)

;; Record inventory restock
(define-public (record-restock (permit-id uint) (product-code (string-ascii 20)) (quantity uint) (expiry-date uint) (supplier (string-ascii 50)))
  (let (
    (inventory-id (var-get next-inventory-id))
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (> permit-id u0) ERR-INVALID-INPUT)
    (asserts! (> (len product-code) u0) ERR-INVALID-INPUT)
    (asserts! (> quantity u0) ERR-INVALID-INPUT)
    (asserts! (> expiry-date current-time) ERR-INVALID-INPUT)

    ;; Create inventory record
    (map-set inventory-records
      { inventory-id: inventory-id }
      {
        permit-id: permit-id,
        product-code: product-code,
        quantity: quantity,
        restock-date: current-time,
        expiry-date: expiry-date,
        supplier: supplier,
        status: "stocked"
      }
    )

    ;; Update permit inventory tracking
    (let (
      (existing-inventory (default-to
        { inventory-ids: (list), last-restock: u0, low-stock-alerts: u0 }
        (map-get? permit-inventory { permit-id: permit-id })))
      (updated-ids (unwrap-panic (as-max-len? (append (get inventory-ids existing-inventory) inventory-id) u100)))
    )
      (map-set permit-inventory
        { permit-id: permit-id }
        {
          inventory-ids: updated-ids,
          last-restock: current-time,
          low-stock-alerts: (get low-stock-alerts existing-inventory)
        }
      )
    )

    (var-set next-inventory-id (+ inventory-id u1))
    (ok inventory-id)
  )
)

;; Update inventory quantity
(define-public (update-inventory-quantity (inventory-id uint) (new-quantity uint))
  (let (
    (inventory-data (unwrap! (map-get? inventory-records { inventory-id: inventory-id }) ERR-RECORD-NOT-FOUND))
  )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status inventory-data) "stocked") ERR-INVALID-INPUT)

    (map-set inventory-records
      { inventory-id: inventory-id }
      (merge inventory-data {
        quantity: new-quantity,
        status: (if (is-eq new-quantity u0) "empty" "stocked")
      })
    )

    (ok true)
  )
)

;; Generate low stock alert
(define-public (generate-low-stock-alert (permit-id uint) (product-code (string-ascii 20)))
  (let (
    (threshold-data (map-get? inventory-thresholds { product-code: product-code }))
    (existing-inventory (default-to
      { inventory-ids: (list), last-restock: u0, low-stock-alerts: u0 }
      (map-get? permit-inventory { permit-id: permit-id })))
  )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (> permit-id u0) ERR-INVALID-INPUT)

    ;; Update alert count
    (map-set permit-inventory
      { permit-id: permit-id }
      (merge existing-inventory {
        low-stock-alerts: (+ (get low-stock-alerts existing-inventory) u1)
      })
    )

    (ok true)
  )
)

;; Read-only Functions

;; Get maintenance record
(define-read-only (get-maintenance-record (maintenance-id uint))
  (map-get? maintenance-records { maintenance-id: maintenance-id })
)

;; Get inventory record
(define-read-only (get-inventory-record (inventory-id uint))
  (map-get? inventory-records { inventory-id: inventory-id })
)

;; Get permit maintenance info
(define-read-only (get-permit-maintenance (permit-id uint))
  (map-get? permit-maintenance { permit-id: permit-id })
)

;; Get permit inventory info
(define-read-only (get-permit-inventory (permit-id uint))
  (map-get? permit-inventory { permit-id: permit-id })
)

;; Check if maintenance is due
(define-read-only (is-maintenance-due (permit-id uint))
  (match (map-get? permit-maintenance { permit-id: permit-id })
    maintenance-data
    (let (
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
      (last-maintenance (get last-maintenance maintenance-data))
      (time-since-maintenance (- current-time last-maintenance))
    )
      (> time-since-maintenance (var-get maintenance-interval))
    )
    false
  )
)

;; Get maintenance schedule for machine type
(define-read-only (get-maintenance-schedule (machine-type (string-ascii 20)))
  (map-get? maintenance-schedules { machine-type: machine-type })
)

;; Get inventory threshold
(define-read-only (get-inventory-threshold (product-code (string-ascii 20)))
  (map-get? inventory-thresholds { product-code: product-code })
)

;; Check if inventory is low
(define-read-only (is-inventory-low (inventory-id uint))
  (match (map-get? inventory-records { inventory-id: inventory-id })
    inventory-data
    (match (map-get? inventory-thresholds { product-code: (get product-code inventory-data) })
      threshold-data
      (< (get quantity inventory-data) (get minimum-stock threshold-data))
      false
    )
    false
  )
)

;; Check if product is expired
(define-read-only (is-product-expired (inventory-id uint))
  (match (map-get? inventory-records { inventory-id: inventory-id })
    inventory-data
    (let (
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    )
      (> current-time (get expiry-date inventory-data))
    )
    false
  )
)

;; Administrative Functions

;; Update maintenance schedule
(define-public (update-maintenance-schedule (machine-type (string-ascii 20)) (cleaning-freq uint) (inspection-freq uint) (service-freq uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> cleaning-freq u0) ERR-INVALID-INPUT)
    (asserts! (> inspection-freq u0) ERR-INVALID-INPUT)
    (asserts! (> service-freq u0) ERR-INVALID-INPUT)

    (let (
      (current-schedule (default-to
        { cleaning-frequency: u0, inspection-frequency: u0, service-frequency: u0, required-certifications: (list) }
        (map-get? maintenance-schedules { machine-type: machine-type })))
    )
      (map-set maintenance-schedules
        { machine-type: machine-type }
        (merge current-schedule {
          cleaning-frequency: cleaning-freq,
          inspection-frequency: inspection-freq,
          service-frequency: service-freq
        })
      )
    )

    (ok true)
  )
)

;; Set inventory threshold
(define-public (set-inventory-threshold (product-code (string-ascii 20)) (minimum-stock uint) (reorder-quantity uint) (shelf-life-days uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> minimum-stock u0) ERR-INVALID-INPUT)
    (asserts! (> reorder-quantity u0) ERR-INVALID-INPUT)
    (asserts! (> shelf-life-days u0) ERR-INVALID-INPUT)

    (map-set inventory-thresholds
      { product-code: product-code }
      {
        minimum-stock: minimum-stock,
        reorder-quantity: reorder-quantity,
        shelf-life-days: shelf-life-days
      }
    )

    (ok true)
  )
)

;; Update maintenance interval
(define-public (update-maintenance-interval (new-interval uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> new-interval u0) ERR-INVALID-INPUT)

    (var-set maintenance-interval new-interval)
    (ok true)
  )
)

;; Emergency pause contract
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-active false)
    (ok true)
  )
)

;; Resume contract operations
(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-active true)
    (ok true)
  )
)
