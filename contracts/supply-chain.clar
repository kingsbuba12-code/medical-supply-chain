;; Medical Supply Chain Accountability Contract
;; Tracks pharmaceutical deliveries from warehouse to clinic

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-expired (err u105))
(define-constant err-insufficient-quantity (err u106))
(define-constant err-invalid-temperature (err u107))
(define-constant err-shipment-complete (err u108))
(define-constant err-not-authorized-handler (err u109))
(define-constant err-invalid-clinic (err u110))
(define-constant err-invalid-warehouse (err u111))

;; Status codes
(define-constant status-registered u0)
(define-constant status-in-transit u1)
(define-constant status-at-depot u2)
(define-constant status-out-for-delivery u3)
(define-constant status-delivered u4)
(define-constant status-rejected u5)

;; Data Variables
(define-data-var supply-nonce uint u0)
(define-data-var shipment-nonce uint u0)
(define-data-var warehouse-nonce uint u0)
(define-data-var clinic-nonce uint u0)

;; Data Maps
(define-map supplies
  { supply-id: uint }
  {
    batch-number: (string-ascii 50),
    name: (string-ascii 100),
    manufacturer: (string-ascii 100),
    quantity: uint,
    remaining-quantity: uint,
    unit: (string-ascii 20),
    expiration-date: uint,
    registered-at: uint,
    registered-by: principal,
    warehouse-id: uint,
    requires-cold-chain: bool,
    min-temperature: int,
    max-temperature: int
  }
)

(define-map warehouses
  { warehouse-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 200),
    manager: principal,
    is-active: bool,
    registered-at: uint,
    certification: (string-ascii 50)
  }
)

(define-map clinics
  { clinic-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 200),
    contact-person: principal,
    is-active: bool,
    registered-at: uint,
    license-number: (string-ascii 50)
  }
)

(define-map shipments
  { shipment-id: uint }
  {
    supply-id: uint,
    from-warehouse: uint,
    to-clinic: uint,
    quantity: uint,
    status: uint,
    created-at: uint,
    created-by: principal,
    current-temperature: int,
    temperature-breaches: uint,
    last-updated: uint,
    last-handler: principal,
    expected-delivery: uint,
    actual-delivery: (optional uint),
    notes: (string-ascii 500)
  }
)

(define-map shipment-checkpoints
  { shipment-id: uint, checkpoint-index: uint }
  {
    location: (string-ascii 200),
    timestamp: uint,
    handler: principal,
    temperature: int,
    status: uint,
    remarks: (string-ascii 300)
  }
)

(define-map checkpoint-counts
  { shipment-id: uint }
  { count: uint }
)

(define-map authorized-handlers
  { handler: principal }
  {
    name: (string-ascii 100),
    organization: (string-ascii 100),
    is-active: bool,
    authorized-at: uint,
    authorized-by: principal
  }
)

(define-map warehouse-managers
  { manager: principal, warehouse-id: uint }
  { is-authorized: bool }
)

(define-map clinic-staff
  { staff: principal, clinic-id: uint }
  { is-authorized: bool }
)

;; Read-only functions
(define-read-only (get-supply (supply-id uint))
  (map-get? supplies { supply-id: supply-id })
)

(define-read-only (get-warehouse (warehouse-id uint))
  (map-get? warehouses { warehouse-id: warehouse-id })
)

(define-read-only (get-clinic (clinic-id uint))
  (map-get? clinics { clinic-id: clinic-id })
)

(define-read-only (get-shipment (shipment-id uint))
  (map-get? shipments { shipment-id: shipment-id })
)

(define-read-only (get-checkpoint (shipment-id uint) (checkpoint-index uint))
  (map-get? shipment-checkpoints { shipment-id: shipment-id, checkpoint-index: checkpoint-index })
)

(define-read-only (get-checkpoint-count (shipment-id uint))
  (default-to { count: u0 } (map-get? checkpoint-counts { shipment-id: shipment-id }))
)

(define-read-only (is-authorized-handler (handler principal))
  (match (map-get? authorized-handlers { handler: handler })
    handler-info (get is-active handler-info)
    false
  )
)

(define-read-only (is-warehouse-manager (manager principal) (warehouse-id uint))
  (default-to false (get is-authorized (map-get? warehouse-managers { manager: manager, warehouse-id: warehouse-id })))
)

(define-read-only (is-clinic-staff-member (staff principal) (clinic-id uint))
  (default-to false (get is-authorized (map-get? clinic-staff { staff: staff, clinic-id: clinic-id })))
)

(define-read-only (get-supply-nonce)
  (var-get supply-nonce)
)

(define-read-only (get-shipment-nonce)
  (var-get shipment-nonce)
)

(define-read-only (get-warehouse-nonce)
  (var-get warehouse-nonce)
)

(define-read-only (get-clinic-nonce)
  (var-get clinic-nonce)
)

;; Public functions

;; Register a new warehouse
(define-public (register-warehouse (name (string-ascii 100)) (location (string-ascii 200)) (manager principal) (certification (string-ascii 50)))
  (let
    (
      (warehouse-id (+ (var-get warehouse-nonce) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set warehouses
      { warehouse-id: warehouse-id }
      {
        name: name,
        location: location,
        manager: manager,
        is-active: true,
        registered-at: burn-block-height,
        certification: certification
      }
    )
    (map-set warehouse-managers
      { manager: manager, warehouse-id: warehouse-id }
      { is-authorized: true }
    )
    (var-set warehouse-nonce warehouse-id)
    (ok warehouse-id)
  )
)

;; Register a new clinic
(define-public (register-clinic (name (string-ascii 100)) (location (string-ascii 200)) (contact-person principal) (license-number (string-ascii 50)))
  (let
    (
      (clinic-id (+ (var-get clinic-nonce) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set clinics
      { clinic-id: clinic-id }
      {
        name: name,
        location: location,
        contact-person: contact-person,
        is-active: true,
        registered-at: burn-block-height,
        license-number: license-number
      }
    )
    (map-set clinic-staff
      { staff: contact-person, clinic-id: clinic-id }
      { is-authorized: true }
    )
    (var-set clinic-nonce clinic-id)
    (ok clinic-id)
  )
)

;; Authorize a handler
(define-public (authorize-handler (handler principal) (name (string-ascii 100)) (organization (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-handlers
      { handler: handler }
      {
        name: name,
        organization: organization,
        is-active: true,
        authorized-at: burn-block-height,
        authorized-by: tx-sender
      }
    ))
  )
)

;; Deactivate a handler
(define-public (deactivate-handler (handler principal))
  (let
    (
      (handler-info (unwrap! (map-get? authorized-handlers { handler: handler }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-handlers
      { handler: handler }
      (merge handler-info { is-active: false })
    ))
  )
)

;; Register a new medical supply
(define-public (register-supply 
  (batch-number (string-ascii 50))
  (name (string-ascii 100))
  (manufacturer (string-ascii 100))
  (quantity uint)
  (unit (string-ascii 20))
  (expiration-date uint)
  (warehouse-id uint)
  (requires-cold-chain bool)
  (min-temperature int)
  (max-temperature int)
)
  (let
    (
      (supply-id (+ (var-get supply-nonce) u1))
      (warehouse (unwrap! (map-get? warehouses { warehouse-id: warehouse-id }) err-invalid-warehouse))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-warehouse-manager tx-sender warehouse-id)) err-unauthorized)
    (asserts! (get is-active warehouse) err-invalid-warehouse)
    (map-set supplies
      { supply-id: supply-id }
      {
        batch-number: batch-number,
        name: name,
        manufacturer: manufacturer,
        quantity: quantity,
        remaining-quantity: quantity,
        unit: unit,
        expiration-date: expiration-date,
        registered-at: burn-block-height,
        registered-by: tx-sender,
        warehouse-id: warehouse-id,
        requires-cold-chain: requires-cold-chain,
        min-temperature: min-temperature,
        max-temperature: max-temperature
      }
    )
    (var-set supply-nonce supply-id)
    (ok supply-id)
  )
)

;; Create a shipment
(define-public (create-shipment
  (supply-id uint)
  (to-clinic uint)
  (quantity uint)
  (expected-delivery uint)
  (initial-temperature int)
  (notes (string-ascii 500))
)
  (let
    (
      (shipment-id (+ (var-get shipment-nonce) u1))
      (supply (unwrap! (map-get? supplies { supply-id: supply-id }) err-not-found))
      (clinic (unwrap! (map-get? clinics { clinic-id: to-clinic }) err-invalid-clinic))
      (warehouse-id (get warehouse-id supply))
    )
    (asserts! (is-warehouse-manager tx-sender warehouse-id) err-unauthorized)
    (asserts! (>= (get remaining-quantity supply) quantity) err-insufficient-quantity)
    (asserts! (get is-active clinic) err-invalid-clinic)
    (asserts! (> (get expiration-date supply) burn-block-height) err-expired)
    
    ;; Check temperature bounds if cold chain required
    (asserts! 
      (if (get requires-cold-chain supply)
        (and 
          (>= initial-temperature (get min-temperature supply))
          (<= initial-temperature (get max-temperature supply))
        )
        true
      )
      err-invalid-temperature
    )
    
    ;; Update supply remaining quantity
    (map-set supplies
      { supply-id: supply-id }
      (merge supply { remaining-quantity: (- (get remaining-quantity supply) quantity) })
    )
    
    ;; Create shipment
    (map-set shipments
      { shipment-id: shipment-id }
      {
        supply-id: supply-id,
        from-warehouse: warehouse-id,
        to-clinic: to-clinic,
        quantity: quantity,
        status: status-in-transit,
        created-at: burn-block-height,
        created-by: tx-sender,
        current-temperature: initial-temperature,
        temperature-breaches: u0,
        last-updated: burn-block-height,
        last-handler: tx-sender,
        expected-delivery: expected-delivery,
        actual-delivery: none,
        notes: notes
      }
    )
    
    ;; Initialize checkpoint count
    (map-set checkpoint-counts
      { shipment-id: shipment-id }
      { count: u0 }
    )
    
    (var-set shipment-nonce shipment-id)
    (ok shipment-id)
  )
)

;; Add checkpoint to shipment
(define-public (add-checkpoint
  (shipment-id uint)
  (location (string-ascii 200))
  (temperature int)
  (new-status uint)
  (remarks (string-ascii 300))
)
  (let
    (
      (shipment (unwrap! (map-get? shipments { shipment-id: shipment-id }) err-not-found))
      (supply (unwrap! (map-get? supplies { supply-id: (get supply-id shipment) }) err-not-found))
      (checkpoint-count-data (get-checkpoint-count shipment-id))
      (checkpoint-index (+ (get count checkpoint-count-data) u1))
      (temp-breach (if (get requires-cold-chain supply)
        (or 
          (< temperature (get min-temperature supply))
          (> temperature (get max-temperature supply))
        )
        false
      ))
      (new-breach-count (if temp-breach (+ (get temperature-breaches shipment) u1) (get temperature-breaches shipment)))
    )
    (asserts! (is-authorized-handler tx-sender) err-not-authorized-handler)
    (asserts! (< (get status shipment) status-delivered) err-shipment-complete)
    (asserts! (<= new-status status-delivered) err-invalid-status)
    
    ;; Add checkpoint
    (map-set shipment-checkpoints
      { shipment-id: shipment-id, checkpoint-index: checkpoint-index }
      {
        location: location,
        timestamp: burn-block-height,
        handler: tx-sender,
        temperature: temperature,
        status: new-status,
        remarks: remarks
      }
    )
    
    ;; Update checkpoint count
    (map-set checkpoint-counts
      { shipment-id: shipment-id }
      { count: checkpoint-index }
    )
    
    ;; Update shipment
    (map-set shipments
      { shipment-id: shipment-id }
      (merge shipment {
        status: new-status,
        current-temperature: temperature,
        temperature-breaches: new-breach-count,
        last-updated: burn-block-height,
        last-handler: tx-sender
      })
    )
    
    (ok checkpoint-index)
  )
)

;; Confirm delivery at clinic
(define-public (confirm-delivery
  (shipment-id uint)
  (received-quantity uint)
  (condition-remarks (string-ascii 300))
)
  (let
    (
      (shipment (unwrap! (map-get? shipments { shipment-id: shipment-id }) err-not-found))
      (clinic-id (get to-clinic shipment))
    )
    (asserts! (is-clinic-staff-member tx-sender clinic-id) err-unauthorized)
    (asserts! (< (get status shipment) status-delivered) err-shipment-complete)
    
    ;; Update shipment as delivered
    (map-set shipments
      { shipment-id: shipment-id }
      (merge shipment {
        status: status-delivered,
        actual-delivery: (some burn-block-height),
        last-updated: burn-block-height,
        last-handler: tx-sender
      })
    )
    
    ;; Add final checkpoint
    (let
      (
        (checkpoint-count-data (get-checkpoint-count shipment-id))
        (checkpoint-index (+ (get count checkpoint-count-data) u1))
      )
      (map-set shipment-checkpoints
        { shipment-id: shipment-id, checkpoint-index: checkpoint-index }
        {
          location: "Clinic - Final Destination",
          timestamp: burn-block-height,
          handler: tx-sender,
          temperature: (get current-temperature shipment),
          status: status-delivered,
          remarks: condition-remarks
        }
      )
      (map-set checkpoint-counts
        { shipment-id: shipment-id }
        { count: checkpoint-index }
      )
    )
    
    (ok true)
  )
)

;; Reject delivery at clinic
(define-public (reject-delivery
  (shipment-id uint)
  (rejection-reason (string-ascii 300))
)
  (let
    (
      (shipment (unwrap! (map-get? shipments { shipment-id: shipment-id }) err-not-found))
      (clinic-id (get to-clinic shipment))
      (supply (unwrap! (map-get? supplies { supply-id: (get supply-id shipment) }) err-not-found))
    )
    (asserts! (is-clinic-staff-member tx-sender clinic-id) err-unauthorized)
    (asserts! (< (get status shipment) status-delivered) err-shipment-complete)
    
    ;; Return quantity to supply
    (map-set supplies
      { supply-id: (get supply-id shipment) }
      (merge supply { remaining-quantity: (+ (get remaining-quantity supply) (get quantity shipment)) })
    )
    
    ;; Update shipment as rejected
    (map-set shipments
      { shipment-id: shipment-id }
      (merge shipment {
        status: status-rejected,
        actual-delivery: (some burn-block-height),
        last-updated: burn-block-height,
        last-handler: tx-sender
      })
    )
    
    ;; Add rejection checkpoint
    (let
      (
        (checkpoint-count-data (get-checkpoint-count shipment-id))
        (checkpoint-index (+ (get count checkpoint-count-data) u1))
      )
      (map-set shipment-checkpoints
        { shipment-id: shipment-id, checkpoint-index: checkpoint-index }
        {
          location: "Clinic - Rejected",
          timestamp: burn-block-height,
          handler: tx-sender,
          temperature: (get current-temperature shipment),
          status: status-rejected,
          remarks: rejection-reason
        }
      )
      (map-set checkpoint-counts
        { shipment-id: shipment-id }
        { count: checkpoint-index }
      )
    )
    
    (ok true)
  )
)

;; Add additional clinic staff
(define-public (add-clinic-staff (staff principal) (clinic-id uint))
  (let
    (
      (clinic (unwrap! (map-get? clinics { clinic-id: clinic-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get contact-person clinic))) err-unauthorized)
    (ok (map-set clinic-staff
      { staff: staff, clinic-id: clinic-id }
      { is-authorized: true }
    ))
  )
)

;; Add additional warehouse manager
(define-public (add-warehouse-manager (manager principal) (warehouse-id uint))
  (let
    (
      (warehouse (unwrap! (map-get? warehouses { warehouse-id: warehouse-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get manager warehouse))) err-unauthorized)
    (ok (map-set warehouse-managers
      { manager: manager, warehouse-id: warehouse-id }
      { is-authorized: true }
    ))
  )
)

;; Deactivate warehouse
(define-public (deactivate-warehouse (warehouse-id uint))
  (let
    (
      (warehouse (unwrap! (map-get? warehouses { warehouse-id: warehouse-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set warehouses
      { warehouse-id: warehouse-id }
      (merge warehouse { is-active: false })
    ))
  )
)

;; Deactivate clinic
(define-public (deactivate-clinic (clinic-id uint))
  (let
    (
      (clinic (unwrap! (map-get? clinics { clinic-id: clinic-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set clinics
      { clinic-id: clinic-id }
      (merge clinic { is-active: false })
    ))
  )
)

;; title: supply-chain
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

