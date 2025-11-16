
;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-SHIPMENT (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-NOT-FOUND (err u103))
(define-constant STATUS-PENDING u0)
(define-constant STATUS-IN-TRANSIT u1)
(define-constant STATUS-DELIVERED u2)
(define-constant STATUS-RESOLVED u3)

;; Data Variables
(define-data-var shipment-counter uint u0)
(define-data-var partner-counter uint u0)
(define-data-var metric-counter uint u0)
(define-data-var performance-index uint u1000)

;; Data Maps for Supply Chain Collaboration
(define-map Shipments
  {shipment-id: uint}
  {
    sender: principal,
    receiver: principal,
    product: (string-ascii 128),
    quantity: uint,
    status: uint,
    timestamp: uint,
    visibility: bool
  }
)

(define-map Partners
  {partner-id: uint}
  {
    address: principal,
    name: (string-ascii 64),
    rating: uint,
    shipments-handled: uint,
    joined-at: uint
  }
)

(define-map ProcessMetrics
  {metric-id: uint}
  {
    partner: principal,
    delivery-time: uint,
    on-time: bool,
    quality-score: uint,
    recorded-at: uint
  }
)

(define-map PartnerConnections
  {partner-a: principal, partner-b: principal}
  {active: bool, established-at: uint}
)

;; Public Functions

(define-public (register-partner (name (string-ascii 64)))
  (let
    (
      (partner-id (var-get partner-counter))
    )
    (asserts! (is-none (map-get? Partners {partner-id: partner-id})) ERR-ALREADY-EXISTS)
    (map-set Partners
      {partner-id: partner-id}
      {
        address: tx-sender,
        name: name,
        rating: u1000,
        shipments-handled: u0,
        joined-at: u0
      }
    )
    (var-set partner-counter (+ partner-id u1))
    (ok partner-id)
  )
)

(define-public (create-shipment (receiver principal) (product (string-ascii 128)) (quantity uint))
  (let
    (
      (shipment-id (var-get shipment-counter))
    )
    (asserts! (> quantity u0) ERR-INVALID-SHIPMENT)
    (map-set Shipments
      {shipment-id: shipment-id}
      {
        sender: tx-sender,
        receiver: receiver,
        product: product,
        quantity: quantity,
        status: STATUS-PENDING,
        timestamp: u0,
        visibility: true
      }
    )
    (var-set shipment-counter (+ shipment-id u1))
    (ok shipment-id)
  )
)

(define-public (update-shipment-status (shipment-id uint) (new-status uint))
  (let
    (
      (shipment (map-get? Shipments {shipment-id: shipment-id}))
    )
    (asserts! (is-some shipment) ERR-NOT-FOUND)
    (asserts! (<= new-status u3) ERR-INVALID-SHIPMENT)
    (map-set Shipments
      {shipment-id: shipment-id}
      (merge (unwrap-panic shipment) {status: new-status})
    )
    (ok true)
  )
)

(define-public (record-performance (partner principal) (delivery-time uint) (quality-score uint))
  (let
    (
      (metric-id (var-get metric-counter))
    )
    (asserts! (<= quality-score u100) ERR-INVALID-SHIPMENT)
    (map-set ProcessMetrics
      {metric-id: metric-id}
      {
        partner: partner,
        delivery-time: delivery-time,
        on-time: (<= delivery-time u7),
        quality-score: quality-score,
        recorded-at: u0
      }
    )
    (var-set metric-counter (+ metric-id u1))
    (ok true)
  )
)

(define-public (establish-partner-connection (partner-b principal))
  (let
    (
      (connection (map-get? PartnerConnections {partner-a: tx-sender, partner-b: partner-b}))
    )
    (asserts! (is-none connection) ERR-ALREADY-EXISTS)
    (map-set PartnerConnections
      {partner-a: tx-sender, partner-b: partner-b}
      {active: true, established-at: u0}
    )
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-shipment (shipment-id uint))
  (map-get? Shipments {shipment-id: shipment-id})
)

(define-read-only (get-partner-by-id (partner-id uint))
  (map-get? Partners {partner-id: partner-id})
)

(define-read-only (get-performance-metric (metric-id uint))
  (map-get? ProcessMetrics {metric-id: metric-id})
)

(define-read-only (is-partner-connected (partner-a principal) (partner-b principal))
  (map-get? PartnerConnections {partner-a: partner-a, partner-b: partner-b})
)

(define-read-only (get-total-shipments)
  (var-get shipment-counter)
)

(define-read-only (get-total-partners)
  (var-get partner-counter)
)

