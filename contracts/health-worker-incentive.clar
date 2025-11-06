;; Community Health Worker Incentive Token System
;; A comprehensive platform for rewarding healthcare workers based on verified activities

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-registered (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-worker-suspended (err u105))
(define-constant err-invalid-activity (err u106))
(define-constant err-claim-too-soon (err u107))
(define-constant err-no-rewards (err u108))
(define-constant err-contract-paused (err u109))
(define-constant err-invalid-tier (err u110))

;; Activity type constants
(define-constant activity-home-visit u1)
(define-constant activity-vaccination u2)
(define-constant activity-health-screening u3)
(define-constant activity-education-session u4)
(define-constant activity-follow-up u5)

;; Reward amounts (base tokens per activity)
(define-constant reward-home-visit u10)
(define-constant reward-vaccination u15)
(define-constant reward-health-screening u12)
(define-constant reward-education u8)
(define-constant reward-follow-up u7)

;; Bonus multipliers
(define-constant rural-bonus-multiplier u150) ;; 150% = 1.5x
(define-constant performance-tier-bonus u120) ;; 120% = 1.2x

;; Time constants (in blocks)
(define-constant claim-cooldown-period u144) ;; Approximately 1 day
(define-constant activity-verification-window u1008) ;; Approximately 1 week

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var total-workers-registered uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var total-activities-recorded uint u0)
(define-data-var minimum-activities-for-tier uint u50)

;; Data Maps

;; Health worker profile
(define-map health-workers
  principal
  {
    worker-id: uint,
    name: (string-ascii 100),
    service-area: (string-ascii 100),
    registered-at: uint,
    is-active: bool,
    is-rural: bool,
    performance-tier: uint,
    total-activities: uint,
    total-rewards-earned: uint,
    last-claim-block: uint
  }
)

;; Activity records
(define-map activity-logs
  uint
  {
    worker: principal,
    activity-type: uint,
    patient-count: uint,
    timestamp: uint,
    description: (string-ascii 200),
    reward-amount: uint,
    is-rural-activity: bool,
    verified: bool
  }
)

;; Worker pending rewards
(define-map pending-rewards
  principal
  uint
)

;; Monthly statistics
(define-map monthly-worker-stats
  { worker: principal, month: uint }
  {
    activities-count: uint,
    rewards-earned: uint,
    home-visits: uint,
    vaccinations: uint,
    screenings: uint
  }
)

;; Reward rate configuration
(define-map reward-rates
  uint
  uint
)

;; Activity counter
(define-data-var activity-counter uint u0)

;; Read-only functions

(define-read-only (get-worker-info (worker principal))
  (map-get? health-workers worker)
)

(define-read-only (get-activity-log (activity-id uint))
  (map-get? activity-logs activity-id)
)

(define-read-only (get-pending-rewards (worker principal))
  (default-to u0 (map-get? pending-rewards worker))
)

(define-read-only (get-monthly-stats (worker principal) (month uint))
  (map-get? monthly-worker-stats { worker: worker, month: month })
)

(define-read-only (get-contract-stats)
  (ok {
    total-workers: (var-get total-workers-registered),
    total-rewards: (var-get total-rewards-distributed),
    total-activities: (var-get total-activities-recorded),
    is-paused: (var-get contract-paused)
  })
)

(define-read-only (is-worker-registered (worker principal))
  (is-some (map-get? health-workers worker))
)

(define-read-only (get-reward-rate (activity-type uint))
  (match (map-get? reward-rates activity-type)
    rate (ok rate)
    (ok (get-default-reward-rate activity-type))
  )
)

(define-read-only (calculate-activity-reward (activity-type uint) (is-rural bool) (worker principal))
  (match (map-get? health-workers worker)
    worker-data
    (let
      (
        (base-reward (get-default-reward-rate activity-type))
        (rural-bonus (if is-rural (/ (* base-reward (- rural-bonus-multiplier u100)) u100) u0))
        (tier-bonus (if (>= (get performance-tier worker-data) u2) 
                       (/ (* base-reward (- performance-tier-bonus u100)) u100) 
                       u0))
      )
      (ok (+ base-reward rural-bonus tier-bonus))
    )
    (err err-not-registered)
  )
)

;; Private functions

(define-private (get-default-reward-rate (activity-type uint))
  (if (is-eq activity-type activity-home-visit)
    reward-home-visit
    (if (is-eq activity-type activity-vaccination)
      reward-vaccination
      (if (is-eq activity-type activity-health-screening)
        reward-health-screening
        (if (is-eq activity-type activity-education-session)
          reward-education
          (if (is-eq activity-type activity-follow-up)
            reward-follow-up
            u0
          )
        )
      )
    )
  )
)

(define-private (update-worker-stats (worker principal) (activity-type uint) (reward uint))
  (match (map-get? health-workers worker)
    worker-data
    (let
      (
        (new-activity-count (+ (get total-activities worker-data) u1))
        (new-total-rewards (+ (get total-rewards-earned worker-data) reward))
        (new-tier (calculate-performance-tier new-activity-count))
      )
      (begin
        (map-set health-workers worker
          (merge worker-data {
            total-activities: new-activity-count,
            total-rewards-earned: new-total-rewards,
            performance-tier: new-tier
          })
        )
        true
      )
    )
    false
  )
)

(define-private (calculate-performance-tier (activities uint))
  (if (>= activities (* (var-get minimum-activities-for-tier) u3))
    u3
    (if (>= activities (* (var-get minimum-activities-for-tier) u2))
      u2
      (if (>= activities (var-get minimum-activities-for-tier))
        u1
        u0
      )
    )
  )
)

(define-private (get-current-month)
  (/ stacks-block-height u4320) ;; Approximately 30 days per month
)

(define-private (update-monthly-stats (worker principal) (activity-type uint) (reward uint))
  (let
    (
      (current-month (get-current-month))
      (current-stats (default-to 
        { activities-count: u0, rewards-earned: u0, home-visits: u0, vaccinations: u0, screenings: u0 }
        (map-get? monthly-worker-stats { worker: worker, month: current-month })
      ))
    )
    (begin
      (map-set monthly-worker-stats 
        { worker: worker, month: current-month }
        {
          activities-count: (+ (get activities-count current-stats) u1),
          rewards-earned: (+ (get rewards-earned current-stats) reward),
          home-visits: (+ (get home-visits current-stats) (if (is-eq activity-type activity-home-visit) u1 u0)),
          vaccinations: (+ (get vaccinations current-stats) (if (is-eq activity-type activity-vaccination) u1 u0)),
          screenings: (+ (get screenings current-stats) (if (is-eq activity-type activity-health-screening) u1 u0))
        }
      )
      true
    )
  )
)

;; Public functions

(define-public (register-worker (worker principal) (name (string-ascii 100)) (service-area (string-ascii 100)) (is-rural bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-none (map-get? health-workers worker)) err-already-registered)
    
    (let
      (
        (worker-id (+ (var-get total-workers-registered) u1))
      )
      (map-set health-workers worker
        {
          worker-id: worker-id,
          name: name,
          service-area: service-area,
          registered-at: stacks-block-height,
          is-active: true,
          is-rural: is-rural,
          performance-tier: u0,
          total-activities: u0,
          total-rewards-earned: u0,
          last-claim-block: stacks-block-height
        }
      )
      (var-set total-workers-registered worker-id)
      (ok worker-id)
    )
  )
)

(define-public (record-home-visit (patient-count uint) (description (string-ascii 200)))
  (let
    (
      (worker tx-sender)
      (worker-data (unwrap! (map-get? health-workers worker) err-not-registered))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get is-active worker-data) err-worker-suspended)
    (asserts! (> patient-count u0) err-invalid-amount)
    
    (record-activity worker activity-home-visit patient-count description (get is-rural worker-data))
  )
)

(define-public (record-vaccination (vaccine-count uint) (description (string-ascii 200)))
  (let
    (
      (worker tx-sender)
      (worker-data (unwrap! (map-get? health-workers worker) err-not-registered))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get is-active worker-data) err-worker-suspended)
    (asserts! (> vaccine-count u0) err-invalid-amount)
    
    (record-activity worker activity-vaccination vaccine-count description (get is-rural worker-data))
  )
)

(define-public (record-health-screening (screening-count uint) (description (string-ascii 200)))
  (let
    (
      (worker tx-sender)
      (worker-data (unwrap! (map-get? health-workers worker) err-not-registered))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get is-active worker-data) err-worker-suspended)
    (asserts! (> screening-count u0) err-invalid-amount)
    
    (record-activity worker activity-health-screening screening-count description (get is-rural worker-data))
  )
)

(define-public (record-education-session (attendee-count uint) (description (string-ascii 200)))
  (let
    (
      (worker tx-sender)
      (worker-data (unwrap! (map-get? health-workers worker) err-not-registered))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get is-active worker-data) err-worker-suspended)
    (asserts! (> attendee-count u0) err-invalid-amount)
    
    (record-activity worker activity-education-session attendee-count description (get is-rural worker-data))
  )
)

(define-public (record-follow-up-visit (patient-count uint) (description (string-ascii 200)))
  (let
    (
      (worker tx-sender)
      (worker-data (unwrap! (map-get? health-workers worker) err-not-registered))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get is-active worker-data) err-worker-suspended)
    (asserts! (> patient-count u0) err-invalid-amount)
    
    (record-activity worker activity-follow-up patient-count description (get is-rural worker-data))
  )
)

(define-private (record-activity (worker principal) (activity-type uint) (count uint) (description (string-ascii 200)) (is-rural bool))
  (let
    (
      (activity-id (+ (var-get activity-counter) u1))
      (reward (unwrap! (calculate-activity-reward activity-type is-rural worker) err-invalid-activity))
      (current-pending (get-pending-rewards worker))
    )
    (map-set activity-logs activity-id
      {
        worker: worker,
        activity-type: activity-type,
        patient-count: count,
        timestamp: stacks-block-height,
        description: description,
        reward-amount: reward,
        is-rural-activity: is-rural,
        verified: true
      }
    )
    
    (map-set pending-rewards worker (+ current-pending reward))
    (var-set activity-counter activity-id)
    (var-set total-activities-recorded (+ (var-get total-activities-recorded) u1))
    
    (update-worker-stats worker activity-type reward)
    (update-monthly-stats worker activity-type reward)
    
    (ok activity-id)
  )
)

(define-public (claim-rewards)
  (let
    (
      (worker tx-sender)
      (worker-data (unwrap! (map-get? health-workers worker) err-not-registered))
      (pending-amount (get-pending-rewards worker))
      (last-claim (get last-claim-block worker-data))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get is-active worker-data) err-worker-suspended)
    (asserts! (> pending-amount u0) err-no-rewards)
    (asserts! (>= (- stacks-block-height last-claim) claim-cooldown-period) err-claim-too-soon)
    
    (map-set pending-rewards worker u0)
    (map-set health-workers worker (merge worker-data { last-claim-block: stacks-block-height }))
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) pending-amount))
    
    (ok pending-amount)
  )
)

;; Administrative functions

(define-public (set-worker-status (worker principal) (is-active bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let
      (
        (worker-data (unwrap! (map-get? health-workers worker) err-not-registered))
      )
      (map-set health-workers worker (merge worker-data { is-active: is-active }))
      (ok true)
    )
  )
)

(define-public (update-reward-rate (activity-type uint) (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-rate u0) err-invalid-amount)
    (map-set reward-rates activity-type new-rate)
    (ok true)
  )
)

(define-public (set-contract-pause (paused bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused paused)
    (ok true)
  )
)

(define-public (set-minimum-activities-for-tier (min-activities uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> min-activities u0) err-invalid-amount)
    (var-set minimum-activities-for-tier min-activities)
    (ok true)
  )
)

(define-public (update-worker-rural-status (worker principal) (is-rural bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let
      (
        (worker-data (unwrap! (map-get? health-workers worker) err-not-registered))
      )
      (map-set health-workers worker (merge worker-data { is-rural: is-rural }))
      (ok true)
    )
  )
)

