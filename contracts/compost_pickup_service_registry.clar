;; title: compost_pickup_service_registry
;; version: 1.0.0
;; summary: Smart contract for Compost Pickup Service Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-ALREADY-REGISTERED u409)
(define-constant ERR-INVALID-SCHEDULE u400)
(define-constant CONTRACT-OWNER tx-sender)

(define-map services
  { service-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    service-area: (string-ascii 100),
    pickup-frequency: (string-ascii 20),
    active: bool,
    registered-at: uint,
    rating: uint
  }
)

(define-map service-operators
  { operator: principal }
  {
    service-id: uint,
    verified: bool,
    joined-at: uint
  }
)

(define-map pickup-schedules
  { schedule-id: uint }
  {
    service-id: uint,
    customer: principal,
    next-pickup: uint,
    frequency-days: uint,
    address: (string-ascii 200),
    active: bool
  }
)

(define-data-var service-counter uint u0)
(define-data-var schedule-counter uint u0)

(define-public (register-service (name (string-ascii 100)) (service-area (string-ascii 100)) (pickup-frequency (string-ascii 20)))
  (let ((service-id (var-get service-counter)))
    (begin
      (map-set services
        { service-id: service-id }
        {
          owner: tx-sender,
          name: name,
          service-area: service-area,
          pickup-frequency: pickup-frequency,
          active: true,
          registered-at: burn-block-height,
          rating: u0
        }
      )
      (var-set service-counter (+ service-id u1))
      (ok service-id)
    )
  )
)

(define-public (add-operator (service-id uint) (operator principal))
  (let ((service (map-get? services { service-id: service-id })))
    (if (is-none service)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap! service (err ERR-NOT-FOUND))) tx-sender))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set service-operators
            { operator: operator }
            {
              service-id: service-id,
              verified: false,
              joined-at: burn-block-height
            }
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (schedule-pickup (service-id uint) (frequency-days uint) (address (string-ascii 200)))
  (let ((schedule-id (var-get schedule-counter)))
    (begin
      (map-set pickup-schedules
        { schedule-id: schedule-id }
        {
          service-id: service-id,
          customer: tx-sender,
          next-pickup: (+ burn-block-height (* frequency-days u144)),
          frequency-days: frequency-days,
          address: address,
          active: true
        }
      )
      (var-set schedule-counter (+ schedule-id u1))
      (ok schedule-id)
    )
  )
)

(define-public (rate-service (service-id uint) (rating uint))
  (if (> rating u5)
    (err ERR-INVALID-SCHEDULE)
    (let ((service (map-get? services { service-id: service-id })))
      (if (is-none service)
        (err ERR-NOT-FOUND)
        (begin
          (map-set services
            { service-id: service-id }
            (merge (unwrap! service (err ERR-NOT-FOUND)) { rating: rating })
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (deactivate-schedule (schedule-id uint))
  (let ((schedule (map-get? pickup-schedules { schedule-id: schedule-id })))
    (if (is-none schedule)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get customer (unwrap! schedule (err ERR-NOT-FOUND))) tx-sender))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set pickup-schedules
            { schedule-id: schedule-id }
            (merge (unwrap! schedule (err ERR-NOT-FOUND)) { active: false })
          )
          (ok true)
        )
      )
    )
  )
)

(define-read-only (get-service (service-id uint))
  (map-get? services { service-id: service-id })
)

(define-read-only (get-schedule (schedule-id uint))
  (map-get? pickup-schedules { schedule-id: schedule-id })
)

(define-read-only (get-operator-info (operator principal))
  (map-get? service-operators { operator: operator })
)
