;; Content Streaming Royalty Splitter Contract
;; Automates royalty distribution for music and video content creators

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-percentage (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-content-paused (err u107))
(define-constant err-invalid-splits (err u108))
(define-constant err-no-beneficiaries (err u109))
(define-constant err-transfer-failed (err u110))

;; Data Variables
(define-data-var content-nonce uint u0)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee
(define-data-var total-platform-fees uint u0)

;; Data Maps
(define-map content-registry
  uint
  {
    owner: principal,
    title: (string-ascii 100),
    content-type: (string-ascii 20),
    created-at: uint,
    total-streams: uint,
    total-revenue: uint,
    is-active: bool
  }
)

(define-map royalty-splits
  { content-id: uint, beneficiary: principal }
  { percentage: uint }
)

(define-map beneficiary-balances
  { content-id: uint, beneficiary: principal }
  { balance: uint }
)

(define-map content-beneficiaries
  uint
  { beneficiary-list: (list 20 principal) }
)

(define-map content-status
  uint
  { paused: bool }
)

(define-map total-withdrawn
  { content-id: uint, beneficiary: principal }
  { amount: uint }
)

;; Private Functions
(define-private (validate-splits (splits (list 20 { beneficiary: principal, percentage: uint })))
  (let
    (
      (total-percentage (fold + (map get-percentage splits) u0))
    )
    (is-eq total-percentage u100)
  )
)

(define-private (get-percentage (split { beneficiary: principal, percentage: uint }))
  (get percentage split)
)

(define-private (distribute-to-beneficiary 
  (split { beneficiary: principal, percentage: uint })
  (context { content-id: uint, amount: uint }))
  (let
    (
      (beneficiary (get beneficiary split))
      (percentage (get percentage split))
      (content-id (get content-id context))
      (total-amount (get amount context))
      (share (/ (* total-amount percentage) u100))
      (current-balance (default-to u0 (get balance (map-get? beneficiary-balances { content-id: content-id, beneficiary: beneficiary }))))
    )
    (map-set beneficiary-balances
      { content-id: content-id, beneficiary: beneficiary }
      { balance: (+ current-balance share) }
    )
    (map-set royalty-splits
      { content-id: content-id, beneficiary: beneficiary }
      { percentage: percentage }
    )
    context
  )
)

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u100)
)

(define-private (calculate-net-amount (amount uint))
  (- amount (calculate-platform-fee amount))
)

;; Public Functions
(define-public (register-content 
  (title (string-ascii 100))
  (content-type (string-ascii 20))
  (splits (list 20 { beneficiary: principal, percentage: uint })))
  (let
    (
      (content-id (+ (var-get content-nonce) u1))
      (beneficiary-principals (map get-beneficiary-principal splits))
    )
    (asserts! (> (len splits) u0) err-no-beneficiaries)
    (asserts! (validate-splits splits) err-invalid-splits)
    (asserts! (is-none (map-get? content-registry content-id)) err-already-exists)
    
    (map-set content-registry
      content-id
      {
        owner: tx-sender,
        title: title,
        content-type: content-type,
        created-at: stacks-block-height,
        total-streams: u0,
        total-revenue: u0,
        is-active: true
      }
    )
    
    (map-set content-beneficiaries
      content-id
      { beneficiary-list: beneficiary-principals }
    )
    
    (map-set content-status
      content-id
      { paused: false }
    )
    
    (fold distribute-to-beneficiary splits { content-id: content-id, amount: u0 })
    (var-set content-nonce content-id)
    (ok content-id)
  )
)

(define-private (get-beneficiary-principal (split { beneficiary: principal, percentage: uint }))
  (get beneficiary split)
)

(define-public (deposit-royalties (content-id uint) (amount uint) (stream-count uint))
  (let
    (
      (content (unwrap! (map-get? content-registry content-id) err-not-found))
      (status (unwrap! (map-get? content-status content-id) err-not-found))
      (beneficiaries-data (unwrap! (map-get? content-beneficiaries content-id) err-not-found))
      (beneficiaries (get beneficiary-list beneficiaries-data))
      (platform-fee (calculate-platform-fee amount))
      (net-amount (calculate-net-amount amount))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (get is-active content) err-content-paused)
    (asserts! (not (get paused status)) err-content-paused)
    
    ;; Transfer tokens from sender
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update platform fees
    (var-set total-platform-fees (+ (var-get total-platform-fees) platform-fee))
    
    ;; Distribute to beneficiaries
    (fold distribute-royalty-share beneficiaries { content-id: content-id, amount: net-amount })
    
    ;; Update content stats
    (map-set content-registry
      content-id
      (merge content {
        total-streams: (+ (get total-streams content) stream-count),
        total-revenue: (+ (get total-revenue content) amount)
      })
    )
    
    (ok true)
  )
)

(define-private (distribute-royalty-share 
  (beneficiary principal)
  (context { content-id: uint, amount: uint }))
  (let
    (
      (content-id (get content-id context))
      (total-amount (get amount context))
      (split-info (unwrap-panic (map-get? royalty-splits { content-id: content-id, beneficiary: beneficiary })))
      (percentage (get percentage split-info))
      (share (/ (* total-amount percentage) u100))
      (current-balance (default-to u0 (get balance (map-get? beneficiary-balances { content-id: content-id, beneficiary: beneficiary }))))
    )
    (map-set beneficiary-balances
      { content-id: content-id, beneficiary: beneficiary }
      { balance: (+ current-balance share) }
    )
    context
  )
)

(define-public (withdraw-earnings (content-id uint))
  (let
    (
      (content (unwrap! (map-get? content-registry content-id) err-not-found))
      (balance-info (unwrap! (map-get? beneficiary-balances { content-id: content-id, beneficiary: tx-sender }) err-not-found))
      (balance (get balance balance-info))
      (withdrawn-info (default-to { amount: u0 } (map-get? total-withdrawn { content-id: content-id, beneficiary: tx-sender })))
      (total-withdrawn-amount (get amount withdrawn-info))
    )
    (asserts! (> balance u0) err-insufficient-balance)
    
    ;; Transfer earnings to beneficiary
    (try! (as-contract (stx-transfer? balance tx-sender tx-sender)))
    
    ;; Update balance to zero
    (map-set beneficiary-balances
      { content-id: content-id, beneficiary: tx-sender }
      { balance: u0 }
    )
    
    ;; Track total withdrawn
    (map-set total-withdrawn
      { content-id: content-id, beneficiary: tx-sender }
      { amount: (+ total-withdrawn-amount balance) }
    )
    
    (ok balance)
  )
)

(define-public (update-royalty-splits 
  (content-id uint)
  (splits (list 20 { beneficiary: principal, percentage: uint })))
  (let
    (
      (content (unwrap! (map-get? content-registry content-id) err-not-found))
      (beneficiary-principals (map get-beneficiary-principal splits))
    )
    (asserts! (is-eq tx-sender (get owner content)) err-unauthorized)
    (asserts! (> (len splits) u0) err-no-beneficiaries)
    (asserts! (validate-splits splits) err-invalid-splits)
    
    ;; Update beneficiary list
    (map-set content-beneficiaries
      content-id
      { beneficiary-list: beneficiary-principals }
    )
    
    ;; Update splits
    (fold distribute-to-beneficiary splits { content-id: content-id, amount: u0 })
    
    (ok true)
  )
)

(define-public (transfer-content-ownership (content-id uint) (new-owner principal))
  (let
    (
      (content (unwrap! (map-get? content-registry content-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner content)) err-unauthorized)
    
    (map-set content-registry
      content-id
      (merge content { owner: new-owner })
    )
    
    (ok true)
  )
)

(define-public (pause-content (content-id uint))
  (let
    (
      (content (unwrap! (map-get? content-registry content-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner content)) err-unauthorized)
    
    (map-set content-status
      content-id
      { paused: true }
    )
    
    (ok true)
  )
)

(define-public (unpause-content (content-id uint))
  (let
    (
      (content (unwrap! (map-get? content-registry content-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner content)) err-unauthorized)
    
    (map-set content-status
      content-id
      { paused: false }
    )
    
    (ok true)
  )
)

(define-public (deactivate-content (content-id uint))
  (let
    (
      (content (unwrap! (map-get? content-registry content-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner content)) err-unauthorized)
    
    (map-set content-registry
      content-id
      (merge content { is-active: false })
    )
    
    (ok true)
  )
)

(define-public (withdraw-platform-fees (recipient principal))
  (let
    (
      (fees (var-get total-platform-fees))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> fees u0) err-insufficient-balance)
    
    (try! (as-contract (stx-transfer? fees tx-sender recipient)))
    (var-set total-platform-fees u0)
    
    (ok fees)
  )
)

(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u20) err-invalid-percentage)
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-content-info (content-id uint))
  (ok (unwrap! (map-get? content-registry content-id) err-not-found))
)

(define-read-only (get-beneficiary-balance (content-id uint) (beneficiary principal))
  (ok (default-to u0 (get balance (map-get? beneficiary-balances { content-id: content-id, beneficiary: beneficiary }))))
)

(define-read-only (get-royalty-split (content-id uint) (beneficiary principal))
  (ok (unwrap! (map-get? royalty-splits { content-id: content-id, beneficiary: beneficiary }) err-not-found))
)

(define-read-only (get-total-streams (content-id uint))
  (ok (get total-streams (unwrap! (map-get? content-registry content-id) err-not-found)))
)

(define-read-only (get-content-status (content-id uint))
  (ok (unwrap! (map-get? content-status content-id) err-not-found))
)

(define-read-only (get-content-beneficiaries (content-id uint))
  (ok (unwrap! (map-get? content-beneficiaries content-id) err-not-found))
)

(define-read-only (get-total-withdrawn (content-id uint) (beneficiary principal))
  (ok (default-to u0 (get amount (map-get? total-withdrawn { content-id: content-id, beneficiary: beneficiary }))))
)

(define-read-only (get-platform-fees)
  (ok (var-get total-platform-fees))
)

(define-read-only (get-platform-fee-percentage)
  (ok (var-get platform-fee-percentage))
)

(define-read-only (get-content-nonce)
  (ok (var-get content-nonce))
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: royalty-splitter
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

