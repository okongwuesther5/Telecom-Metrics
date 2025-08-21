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
    (asserts! (> (len node-id) u0) ERR_INVALID_DATA)
    (asserts! (> (len location) u0) ERR_INVALID_DATA)
    
    (map-set network-nodes
      { node-id: node-id }
      {
        operator: tx-sender,
        location: location,
        node-type: node-type,
        status: "active",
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
    (asserts! (> (len new-status) u0) ERR_INVALID_DATA)
    
    (map-set network-nodes
      { node-id: node-id }
      (merge node-data { 
        status: new-status,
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
    (asserts! (<= signal-strength u100) ERR_INVALID_DATA)
    (asserts! (<= packet-loss u100) ERR_INVALID_DATA)
    (asserts! (<= uptime-percentage u100) ERR_INVALID_DATA)
    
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
    (asserts! (<= availability u100) ERR_INVALID_DATA)
    (asserts! (<= reliability u100) ERR_INVALID_DATA)
    (asserts! (<= customer-satisfaction u100) ERR_INVALID_DATA)
    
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
    (asserts! (> service-period u0) ERR_INVALID_DATA)
    (asserts! (> total-cost u0) ERR_INVALID_DATA)
    
    (map-set billing-records
      { billing-id: billing-id }
      {
        customer: customer,
        node-id: node-id,
        service-period: service-period,
        data-consumed: data-consumed,
        call-duration: call-duration,
        total-cost: total-cost,
        payment-status: "pending",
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
    (asserts! (> period u0) ERR_INVALID_DATA)
    (asserts! (<= network-utilization u100) ERR_INVALID_DATA)
    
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
    (map-set authorized-reporters reporter true)
    (ok true)
  )
)

;; Revoke reporter authorization
(define-public (revoke-reporter (reporter principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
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