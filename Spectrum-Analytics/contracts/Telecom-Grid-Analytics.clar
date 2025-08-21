;; Decentralized Telecom Analytics Smart Contract
;; This contract manages telecom network analytics data including performance metrics,
;; billing information, and quality of service measurements

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_DATA (err u101))
(define-constant ERR_NOT_FOUND (err u102))
(define-constant ERR_ALREADY_EXISTS (err u103))
(define-constant ERR_INSUFFICIENT_BALANCE (err u104))

;; Input validation constants
(define-constant MAX_STRING_LENGTH u256)
(define-constant MAX_UINT_VALUE u340282366920938463463374607431768211455)
(define-constant MIN_POSITIVE_VALUE u1)

;; Predefined safe values for storage
(define-constant ACTIVE_STATUS "active")
(define-constant PENDING_STATUS "pending")
(define-constant INACTIVE_STATUS "inactive")
(define-constant MAINT_STATUS "maint")
(define-constant ERROR_STATUS "error")
(define-constant BASE_STAT_TYPE "base-stat")
(define-constant CELL_TOWER_TYPE "cell-tower")
(define-constant ACCESS_PT_TYPE "access-pt")
(define-constant RELAY_TYPE "relay")
(define-constant GATEWAY_TYPE "gateway")
(define-constant OTHER_TYPE "other")

;; Data Variables
(define-data-var contract-active bool true)
(define-data-var total-nodes uint u0)
(define-data-var total-metrics uint u0)

;; Data Maps

;; Network Node Registry
(define-map network-nodes
  { node-id: (string-ascii 64) }
  {
    operator: principal,
    location: (string-ascii 100),
    node-type: (string-ascii 20),
    status: (string-ascii 10),
    registration-height: uint,
    last-update: uint
  }
)

;; Performance Metrics
(define-map performance-metrics
  { metric-id: uint }
  {
    node-id: (string-ascii 64),
    timestamp: uint,
    signal-strength: uint,
    data-throughput: uint,
    latency: uint,
    packet-loss: uint,
    uptime-percentage: uint,
    reporter: principal
  }
)

;; Quality of Service Data
(define-map qos-data
  { qos-id: uint }
  {
    node-id: (string-ascii 64),
    service-type: (string-ascii 30),
    availability: uint,
    reliability: uint,
    response-time: uint,
    customer-satisfaction: uint,
    timestamp: uint,
    validator: principal
  }
)

;; Billing Analytics
(define-map billing-records
  { billing-id: uint }
  {
    customer: principal,
    node-id: (string-ascii 64),
    service-period: uint,
    data-consumed: uint,
    call-duration: uint,
    total-cost: uint,
    payment-status: (string-ascii 10),
    timestamp: uint
  }
)

;; Network Analytics Summary
(define-map network-summary
  { period: uint }
  {
    total-traffic: uint,
    average-latency: uint,
    network-utilization: uint,
    revenue: uint,
    active-subscribers: uint,
    incidents: uint,
    updated-at: uint
  }
)

;; Authorization for data reporters
(define-map authorized-reporters principal bool)

;; Private helper functions for input validation

;; Simple validation functions that only check bounds
(define-private (is-valid-string-length (str-len uint) (max-len uint))
  (and (> str-len u0) (<= str-len max-len))
)

(define-private (is-valid-percentage (value uint))
  (and (>= value u0) (<= value u100))
)

(define-private (is-valid-uint-range (value uint) (min-val uint) (max-val uint))
  (and (>= value min-val) (<= value max-val))
)

(define-private (is-valid-node-type-string (input (string-ascii 20)))
  (or 
    (is-eq input "base-station")
    (is-eq input "cell-tower")
    (is-eq input "access-point")
    (is-eq input "relay")
    (is-eq input "gateway")
    (is-eq input "other")
  )
)

(define-private (is-valid-status-string (input (string-ascii 10)))
  (or 
    (is-eq input "active")
    (is-eq input "inactive")
    (is-eq input "maintenance")
    (is-eq input "error")
  )
)

(define-private (get-safe-node-type (input (string-ascii 20)))
  (if (is-eq input "base-station") BASE_STAT_TYPE
    (if (is-eq input "cell-tower") CELL_TOWER_TYPE
      (if (is-eq input "access-point") ACCESS_PT_TYPE
        (if (is-eq input "relay") RELAY_TYPE
          (if (is-eq input "gateway") GATEWAY_TYPE OTHER_TYPE)))))
)

(define-private (get-safe-status (input (string-ascii 10)))
  (if (is-eq input "active") ACTIVE_STATUS
    (if (is-eq input "inactive") INACTIVE_STATUS
      (if (is-eq input "maintenance") MAINT_STATUS ERROR_STATUS)))
)

;; Public Functions

;; Initialize contract (can only be called once by owner)
(define-public (initialize-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (map-set authorized-reporters CONTRACT_OWNER true)
    (ok true)
  )
)

;; Register a new network node
(define-public (register-network-node 
  (node-id (string-ascii 64))
  (location (string-ascii 100))
  (node-type (string-ascii 20)))
  (let 
    (
      (current-height block-height)
      (node-exists (map-get? network-nodes { node-id: node-id }))
    )
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (asserts! (is-none node-exists) ERR_ALREADY_EXISTS)
    (asserts! (is-valid-string-length (len node-id) u64) ERR_INVALID_DATA)
    (asserts! (is-valid-string-length (len location) u100) ERR_INVALID_DATA)
    (asserts! (is-valid-node-type-string node-type) ERR_INVALID_DATA)
    
    (map-set network-nodes
      { node-id: node-id }
      {
        operator: tx-sender,
        location: location,
        node-type: (get-safe-node-type node-type),
        status: ACTIVE_STATUS,
        registration-height: current-height,
        last-update: current-height
      }
    )
    (var-set total-nodes (+ (var-get total-nodes) u1))
    (ok true)
  )
)

;; Update network node status
(define-public (update-node-status 
  (node-id (string-ascii 64))
  (new-status (string-ascii 10)))
  (let 
    (
      (node-data (unwrap! (map-get? network-nodes { node-id: node-id }) ERR_NOT_FOUND))
      (current-height block-height)
    )
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (asserts! (is-eq tx-sender (get operator node-data)) ERR_UNAUTHORIZED)
    (asserts! (is-valid-string-length (len node-id) u64) ERR_INVALID_DATA)
    (asserts! (is-valid-status-string new-status) ERR_INVALID_DATA)
    
    (map-set network-nodes
      { node-id: node-id }
      (merge node-data { 
        status: (get-safe-status new-status),
        last-update: current-height
      })
    )
    (ok true)
  )
)

;; Submit performance metrics
(define-public (submit-performance-metrics
  (node-id (string-ascii 64))
  (signal-strength uint)
  (data-throughput uint)
  (latency uint)
  (packet-loss uint)
  (uptime-percentage uint))
  (let 
    (
      (metric-id (+ (var-get total-metrics) u1))
      (current-height block-height)
      (node-exists (map-get? network-nodes { node-id: node-id }))
    )
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (asserts! (default-to false (map-get? authorized-reporters tx-sender)) ERR_UNAUTHORIZED)
    (asserts! (is-some node-exists) ERR_NOT_FOUND)
    (asserts! (is-valid-string-length (len node-id) u64) ERR_INVALID_DATA)
    (asserts! (is-valid-percentage signal-strength) ERR_INVALID_DATA)
    (asserts! (is-valid-uint-range data-throughput u0 MAX_UINT_VALUE) ERR_INVALID_DATA)
    (asserts! (is-valid-uint-range latency u0 MAX_UINT_VALUE) ERR_INVALID_DATA)
    (asserts! (is-valid-percentage packet-loss) ERR_INVALID_DATA)
    (asserts! (is-valid-percentage uptime-percentage) ERR_INVALID_DATA)
    
    (map-set performance-metrics
      { metric-id: metric-id }
      {
        node-id: node-id,
        timestamp: current-height,
        signal-strength: signal-strength,
        data-throughput: data-throughput,
        latency: latency,
        packet-loss: packet-loss,
        uptime-percentage: uptime-percentage,
        reporter: tx-sender
      }
    )
    (var-set total-metrics metric-id)
    (ok metric-id)
  )
)

;; Submit QoS data
(define-public (submit-qos-data
  (node-id (string-ascii 64))
  (service-type (string-ascii 30))
  (availability uint)
  (reliability uint)
  (response-time uint)
  (customer-satisfaction uint))
  (let 
    (
      (qos-id (+ (var-get total-metrics) u1000000)) ;; Use offset to avoid conflicts
      (current-height block-height)
      (node-exists (map-get? network-nodes { node-id: node-id }))
    )
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (asserts! (default-to false (map-get? authorized-reporters tx-sender)) ERR_UNAUTHORIZED)
    (asserts! (is-some node-exists) ERR_NOT_FOUND)
    (asserts! (is-valid-string-length (len node-id) u64) ERR_INVALID_DATA)
    (asserts! (is-valid-string-length (len service-type) u30) ERR_INVALID_DATA)
    (asserts! (is-valid-percentage availability) ERR_INVALID_DATA)
    (asserts! (is-valid-percentage reliability) ERR_INVALID_DATA)
    (asserts! (is-valid-uint-range response-time u0 MAX_UINT_VALUE) ERR_INVALID_DATA)
    (asserts! (is-valid-percentage customer-satisfaction) ERR_INVALID_DATA)
    
    (map-set qos-data
      { qos-id: qos-id }
      {
        node-id: node-id,
        service-type: service-type,
        availability: availability,
        reliability: reliability,
        response-time: response-time,
        customer-satisfaction: customer-satisfaction,
        timestamp: current-height,
        validator: tx-sender
      }
    )
    (ok qos-id)
  )
)

;; Record billing data
(define-public (record-billing-data
  (customer principal)
  (node-id (string-ascii 64))
  (service-period uint)
  (data-consumed uint)
  (call-duration uint)
  (total-cost uint))
  (let 
    (
      (billing-id (+ (var-get total-metrics) u2000000)) ;; Use offset to avoid conflicts
      (current-height block-height)
      (node-data (unwrap! (map-get? network-nodes { node-id: node-id }) ERR_NOT_FOUND))
    )
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (asserts! (is-eq tx-sender (get operator node-data)) ERR_UNAUTHORIZED)
    (asserts! (not (is-eq customer CONTRACT_OWNER)) ERR_INVALID_DATA)
    (asserts! (is-valid-string-length (len node-id) u64) ERR_INVALID_DATA)
    (asserts! (is-valid-uint-range service-period MIN_POSITIVE_VALUE MAX_UINT_VALUE) ERR_INVALID_DATA)
    (asserts! (is-valid-uint-range data-consumed u0 MAX_UINT_VALUE) ERR_INVALID_DATA)
    (asserts! (is-valid-uint-range call-duration u0 MAX_UINT_VALUE) ERR_INVALID_DATA)
    (asserts! (is-valid-uint-range total-cost MIN_POSITIVE_VALUE MAX_UINT_VALUE) ERR_INVALID_DATA)
    
    (map-set billing-records
      { billing-id: billing-id }
      {
        customer: customer,
        node-id: node-id,
        service-period: service-period,
        data-consumed: data-consumed,
        call-duration: call-duration,
        total-cost: total-cost,
        payment-status: PENDING_STATUS,
        timestamp: current-height
      }
    )
    (ok billing-id)
  )
)

;; Update network analytics summary
(define-public (update-network-summary
  (period uint)
  (total-traffic uint)
  (average-latency uint)
  (network-utilization uint)
  (revenue uint)
  (active-subscribers uint)
  (incidents uint))
  (let 
    (
      (current-height block-height)
    )
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (asserts! (default-to false (map-get? authorized-reporters tx-sender)) ERR_UNAUTHORIZED)
    (asserts! (is-valid-uint-range period MIN_POSITIVE_VALUE MAX_UINT_VALUE) ERR_INVALID_DATA)
    (asserts! (is-valid-uint-range total-traffic u0 MAX_UINT_VALUE) ERR_INVALID_DATA)
    (asserts! (is-valid-uint-range average-latency u0 MAX_UINT_VALUE) ERR_INVALID_DATA)
    (asserts! (is-valid-percentage network-utilization) ERR_INVALID_DATA)
    (asserts! (is-valid-uint-range revenue u0 MAX_UINT_VALUE) ERR_INVALID_DATA)
    (asserts! (is-valid-uint-range active-subscribers u0 MAX_UINT_VALUE) ERR_INVALID_DATA)
    (asserts! (is-valid-uint-range incidents u0 MAX_UINT_VALUE) ERR_INVALID_DATA)
    
    (map-set network-summary
      { period: period }
      {
        total-traffic: total-traffic,
        average-latency: average-latency,
        network-utilization: network-utilization,
        revenue: revenue,
        active-subscribers: active-subscribers,
        incidents: incidents,
        updated-at: current-height
      }
    )
    (ok true)
  )
)

;; Authorize a new data reporter
(define-public (authorize-reporter (reporter principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (asserts! (not (is-eq reporter CONTRACT_OWNER)) ERR_INVALID_DATA)
    (map-set authorized-reporters reporter true)
    (ok true)
  )
)

;; Revoke reporter authorization
(define-public (revoke-reporter (reporter principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (asserts! (not (is-eq reporter CONTRACT_OWNER)) ERR_INVALID_DATA)
    (map-delete authorized-reporters reporter)
    (ok true)
  )
)

;; Emergency pause contract
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-active false)
    (ok true)
  )
)

;; Resume contract
(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-active true)
    (ok true)
  )
)

;; Read-only Functions

;; Get network node information
(define-read-only (get-network-node (node-id (string-ascii 64)))
  (map-get? network-nodes { node-id: node-id })
)

;; Get performance metrics
(define-read-only (get-performance-metrics (metric-id uint))
  (map-get? performance-metrics { metric-id: metric-id })
)

;; Get QoS data
(define-read-only (get-qos-data (qos-id uint))
  (map-get? qos-data { qos-id: qos-id })
)

;; Get billing record
(define-read-only (get-billing-record (billing-id uint))
  (map-get? billing-records { billing-id: billing-id })
)

;; Get network summary for a period
(define-read-only (get-network-summary (period uint))
  (map-get? network-summary { period: period })
)

;; Check if reporter is authorized
(define-read-only (is-authorized-reporter (reporter principal))
  (default-to false (map-get? authorized-reporters reporter))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-nodes: (var-get total-nodes),
    total-metrics: (var-get total-metrics),
    contract-active: (var-get contract-active),
    contract-owner: CONTRACT_OWNER
  }
)

;; Check if contract is active
(define-read-only (is-contract-active)
  (var-get contract-active)
)

;; Get contract owner
(define-read-only (get-contract-owner)
  CONTRACT_OWNER
)