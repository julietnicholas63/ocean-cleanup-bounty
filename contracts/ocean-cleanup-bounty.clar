;; Ocean Cleanup Bounty Platform
;; A decentralized system rewarding fishermen for verified plastic waste recovery from oceans

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_ALREADY_REGISTERED (err u101))
(define-constant ERR_NOT_REGISTERED (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_INSUFFICIENT_FUNDS (err u104))
(define-constant ERR_CLAIM_NOT_FOUND (err u105))
(define-constant ERR_INVALID_STATUS (err u106))
(define-constant ERR_NOT_VERIFIER (err u107))
(define-constant ERR_ALREADY_VERIFIED (err u108))
(define-constant ERR_INVALID_WEIGHT (err u109))
(define-constant ERR_PLATFORM_NOT_INITIALIZED (err u110))
(define-constant ERR_ALREADY_INITIALIZED (err u111))
(define-constant ERR_TRANSFER_FAILED (err u112))
(define-constant ERR_INVALID_LOCATION (err u113))
(define-constant ERR_NO_REWARDS (err u114))

;; Status codes for claims
(define-constant STATUS_PENDING u0)
(define-constant STATUS_APPROVED u1)
(define-constant STATUS_REJECTED u2)

;; Data Variables
(define-data-var platform-initialized bool false)
(define-data-var reward-rate-per-kg uint u1000) ;; Base reward in micro-STX per kilogram
(define-data-var total-plastic-collected uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var total-collectors uint u0)
(define-data-var total-sponsors uint u0)
(define-data-var claim-nonce uint u0)
(define-data-var platform-paused bool false)
(define-data-var minimum-claim-weight uint u1) ;; Minimum 1 kg
(define-data-var maximum-claim-weight uint u1000) ;; Maximum 1000 kg per claim

;; Data Maps

;; Collector registry with profile and statistics
(define-map collectors
  principal
  {
    name: (string-ascii 50),
    vessel-id: (string-ascii 30),
    registered-at: uint,
    total-claims: uint,
    approved-claims: uint,
    total-plastic-kg: uint,
    total-earned: uint,
    pending-rewards: uint,
    reputation-score: uint,
    active: bool
  }
)

;; Individual plastic recovery claims
(define-map claims
  uint
  {
    collector: principal,
    weight-kg: uint,
    location: (string-ascii 100),
    submitted-at: uint,
    verified-at: uint,
    verifier: (optional principal),
    status: uint,
    reward-amount: uint,
    evidence-hash: (string-ascii 64),
    notes: (string-ascii 200)
  }
)

;; Authorized verifiers who can approve claims
(define-map verifiers
  principal
  {
    name: (string-ascii 50),
    registered-at: uint,
    claims-verified: uint,
    active: bool
  }
)

;; Sponsor contributions tracking
(define-map sponsors
  principal
  {
    total-contributed: uint,
    first-contribution: uint,
    contribution-count: uint
  }
)

;; Platform statistics aggregation
(define-map platform-stats
  (string-ascii 20)
  uint
)

;; Private Functions

;; Calculate reward based on weight and current rate
(define-private (calculate-reward (weight-kg uint))
  (* weight-kg (var-get reward-rate-per-kg))
)

;; Update collector statistics after claim verification
(define-private (update-collector-stats (collector principal) (weight-kg uint) (reward uint) (approved bool))
  (let
    (
      (collector-data (unwrap! (map-get? collectors collector) false))
    )
    (map-set collectors collector
      (merge collector-data {
        approved-claims: (if approved (+ (get approved-claims collector-data) u1) (get approved-claims collector-data)),
        total-plastic-kg: (if approved (+ (get total-plastic-kg collector-data) weight-kg) (get total-plastic-kg collector-data)),
        pending-rewards: (if approved (+ (get pending-rewards collector-data) reward) (get pending-rewards collector-data)),
        reputation-score: (if approved 
          (+ (get reputation-score collector-data) u10)
          (if (> (get reputation-score collector-data) u5)
            (- (get reputation-score collector-data) u5)
            u0
          )
        )
      })
    )
    true
  )
)

;; Update platform-wide statistics
(define-private (update-platform-stats (weight-kg uint) (reward uint))
  (begin
    (var-set total-plastic-collected (+ (var-get total-plastic-collected) weight-kg))
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward))
    true
  )
)

;; Validate weight is within acceptable range
(define-private (is-valid-weight (weight-kg uint))
  (and 
    (>= weight-kg (var-get minimum-claim-weight))
    (<= weight-kg (var-get maximum-claim-weight))
  )
)

;; Public Functions

;; Initialize platform with starting parameters
(define-public (initialize-platform (initial-reward-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (not (var-get platform-initialized)) ERR_ALREADY_INITIALIZED)
    (asserts! (> initial-reward-rate u0) ERR_INVALID_AMOUNT)
    (var-set reward-rate-per-kg initial-reward-rate)
    (var-set platform-initialized true)
    (ok true)
  )
)

;; Register as a collector (fisherman)
(define-public (register-collector (name (string-ascii 50)) (vessel-id (string-ascii 30)))
  (begin
    (asserts! (var-get platform-initialized) ERR_PLATFORM_NOT_INITIALIZED)
    (asserts! (is-none (map-get? collectors tx-sender)) ERR_ALREADY_REGISTERED)
    (asserts! (not (var-get platform-paused)) ERR_UNAUTHORIZED)
    (map-set collectors tx-sender {
      name: name,
      vessel-id: vessel-id,
      registered-at: stacks-block-height,
      total-claims: u0,
      approved-claims: u0,
      total-plastic-kg: u0,
      total-earned: u0,
      pending-rewards: u0,
      reputation-score: u50,
      active: true
    })
    (var-set total-collectors (+ (var-get total-collectors) u1))
    (ok true)
  )
)

;; Submit a plastic recovery claim
(define-public (submit-claim 
  (weight-kg uint) 
  (location (string-ascii 100)) 
  (evidence-hash (string-ascii 64))
  (notes (string-ascii 200))
)
  (let
    (
      (claim-id (+ (var-get claim-nonce) u1))
      (collector-data (unwrap! (map-get? collectors tx-sender) ERR_NOT_REGISTERED))
    )
    (asserts! (var-get platform-initialized) ERR_PLATFORM_NOT_INITIALIZED)
    (asserts! (not (var-get platform-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-valid-weight weight-kg) ERR_INVALID_WEIGHT)
    (asserts! (get active collector-data) ERR_UNAUTHORIZED)
    (asserts! (> (len location) u0) ERR_INVALID_LOCATION)
    
    (map-set claims claim-id {
      collector: tx-sender,
      weight-kg: weight-kg,
      location: location,
      submitted-at: stacks-block-height,
      verified-at: u0,
      verifier: none,
      status: STATUS_PENDING,
      reward-amount: u0,
      evidence-hash: evidence-hash,
      notes: notes
    })
    
    (map-set collectors tx-sender
      (merge collector-data {
        total-claims: (+ (get total-claims collector-data) u1)
      })
    )
    
    (var-set claim-nonce claim-id)
    (ok claim-id)
  )
)

;; Verify a claim (approve or reject)
(define-public (verify-claim (claim-id uint) (approved bool))
  (let
    (
      (claim-data (unwrap! (map-get? claims claim-id) ERR_CLAIM_NOT_FOUND))
      (verifier-data (unwrap! (map-get? verifiers tx-sender) ERR_NOT_VERIFIER))
      (reward (calculate-reward (get weight-kg claim-data)))
    )
    (asserts! (var-get platform-initialized) ERR_PLATFORM_NOT_INITIALIZED)
    (asserts! (get active verifier-data) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status claim-data) STATUS_PENDING) ERR_ALREADY_VERIFIED)
    
    (map-set claims claim-id
      (merge claim-data {
        verified-at: stacks-block-height,
        verifier: (some tx-sender),
        status: (if approved STATUS_APPROVED STATUS_REJECTED),
        reward-amount: (if approved reward u0)
      })
    )
    
    (map-set verifiers tx-sender
      (merge verifier-data {
        claims-verified: (+ (get claims-verified verifier-data) u1)
      })
    )
    
    (update-collector-stats (get collector claim-data) (get weight-kg claim-data) reward approved)
    
    (if approved
      (update-platform-stats (get weight-kg claim-data) reward)
      true
    )
    
    (ok approved)
  )
)

;; Withdraw earned rewards
(define-public (withdraw-rewards)
  (let
    (
      (collector-data (unwrap! (map-get? collectors tx-sender) ERR_NOT_REGISTERED))
      (amount (get pending-rewards collector-data))
    )
    (asserts! (> amount u0) ERR_NO_REWARDS)
    (asserts! (>= (stx-get-balance (as-contract tx-sender)) amount) ERR_INSUFFICIENT_FUNDS)
    
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    
    (map-set collectors tx-sender
      (merge collector-data {
        pending-rewards: u0,
        total-earned: (+ (get total-earned collector-data) amount)
      })
    )
    
    (ok amount)
  )
)

;; Sponsor the cleanup platform
(define-public (sponsor-cleanup (amount uint))
  (let
    (
      (existing-sponsor (map-get? sponsors tx-sender))
    )
    (asserts! (var-get platform-initialized) ERR_PLATFORM_NOT_INITIALIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (match existing-sponsor
      sponsor-data
        (map-set sponsors tx-sender {
          total-contributed: (+ (get total-contributed sponsor-data) amount),
          first-contribution: (get first-contribution sponsor-data),
          contribution-count: (+ (get contribution-count sponsor-data) u1)
        })
      (begin
        (map-set sponsors tx-sender {
          total-contributed: amount,
          first-contribution: stacks-block-height,
          contribution-count: u1
        })
        (var-set total-sponsors (+ (var-get total-sponsors) u1))
      )
    )
    
    (ok true)
  )
)

;; Register a new verifier (admin only)
(define-public (register-verifier (verifier principal) (name (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? verifiers verifier)) ERR_ALREADY_REGISTERED)
    (map-set verifiers verifier {
      name: name,
      registered-at: stacks-block-height,
      claims-verified: u0,
      active: true
    })
    (ok true)
  )
)

;; Update reward rate (admin only)
(define-public (update-reward-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> new-rate u0) ERR_INVALID_AMOUNT)
    (var-set reward-rate-per-kg new-rate)
    (ok true)
  )
)

;; Toggle platform pause state (admin only)
(define-public (toggle-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set platform-paused (not (var-get platform-paused)))
    (ok (var-get platform-paused))
  )
)

;; Update minimum claim weight (admin only)
(define-public (update-minimum-weight (new-min uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> new-min u0) ERR_INVALID_AMOUNT)
    (asserts! (< new-min (var-get maximum-claim-weight)) ERR_INVALID_AMOUNT)
    (var-set minimum-claim-weight new-min)
    (ok true)
  )
)

;; Update maximum claim weight (admin only)
(define-public (update-maximum-weight (new-max uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> new-max (var-get minimum-claim-weight)) ERR_INVALID_AMOUNT)
    (var-set maximum-claim-weight new-max)
    (ok true)
  )
)

;; Deactivate a collector (admin only)
(define-public (deactivate-collector (collector principal))
  (let
    (
      (collector-data (unwrap! (map-get? collectors collector) ERR_NOT_REGISTERED))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set collectors collector
      (merge collector-data { active: false })
    )
    (ok true)
  )
)

;; Deactivate a verifier (admin only)
(define-public (deactivate-verifier (verifier principal))
  (let
    (
      (verifier-data (unwrap! (map-get? verifiers verifier) ERR_NOT_VERIFIER))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set verifiers verifier
      (merge verifier-data { active: false })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get collector profile
(define-read-only (get-collector-profile (collector principal))
  (ok (map-get? collectors collector))
)

;; Get claim details
(define-read-only (get-claim-details (claim-id uint))
  (ok (map-get? claims claim-id))
)

;; Get verifier information
(define-read-only (get-verifier-info (verifier principal))
  (ok (map-get? verifiers verifier))
)

;; Get sponsor statistics
(define-read-only (get-sponsor-stats (sponsor principal))
  (ok (map-get? sponsors sponsor))
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  (ok {
    initialized: (var-get platform-initialized),
    paused: (var-get platform-paused),
    reward-rate: (var-get reward-rate-per-kg),
    total-plastic: (var-get total-plastic-collected),
    total-rewards: (var-get total-rewards-distributed),
    total-collectors: (var-get total-collectors),
    total-sponsors: (var-get total-sponsors),
    total-claims: (var-get claim-nonce),
    min-weight: (var-get minimum-claim-weight),
    max-weight: (var-get maximum-claim-weight)
  })
)

;; Get current reward rate
(define-read-only (get-reward-rate)
  (ok (var-get reward-rate-per-kg))
)

;; Calculate potential reward for weight
(define-read-only (calculate-potential-reward (weight-kg uint))
  (ok (calculate-reward weight-kg))
)

;; Check if address is registered collector
(define-read-only (is-collector (address principal))
  (ok (is-some (map-get? collectors address)))
)

;; Check if address is active verifier
(define-read-only (is-active-verifier (address principal))
  (match (map-get? verifiers address)
    verifier-data (ok (get active verifier-data))
    (ok false)
  )
)

;; Get contract balance
(define-read-only (get-contract-balance)
  (ok (stx-get-balance (as-contract tx-sender)))
)

;; Check if platform is operational
(define-read-only (is-platform-operational)
  (ok (and (var-get platform-initialized) (not (var-get platform-paused))))
)

;; title: ocean-cleanup-bounty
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

