;; Business Reputation Ledger Smart Contract
;; A transparent system for tracking small business transactions and reviews

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-business-suspended (err u105))
(define-constant err-invalid-rating (err u106))
(define-constant err-invalid-amount (err u107))

;; Data Variables
(define-data-var business-id-nonce uint u0)
(define-data-var transaction-id-nonce uint u0)
(define-data-var review-id-nonce uint u0)

;; Data Maps

;; Business Registry - stores complete business information
(define-map businesses
  { business-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    category: (string-ascii 50),
    description: (string-ascii 500),
    contact-info: (string-ascii 100),
    registered-at: uint,
    is-verified: bool,
    is-suspended: bool,
    total-transactions: uint,
    total-volume: uint,
    review-count: uint,
    total-rating-sum: uint
  }
)

;; Map principal to business ID for owner lookup
(define-map business-owner-map
  { owner: principal }
  { business-id: uint }
)

;; Transaction Ledger - records all verified transactions
(define-map transactions
  { transaction-id: uint }
  {
    business-id: uint,
    customer: principal,
    amount: uint,
    description: (string-ascii 200),
    timestamp: uint,
    verified: bool
  }
)

;; Business transaction index for quick lookup
(define-map business-transactions
  { business-id: uint, transaction-index: uint }
  { transaction-id: uint }
)

;; Review System - stores customer reviews
(define-map reviews
  { review-id: uint }
  {
    business-id: uint,
    reviewer: principal,
    rating: uint,
    comment: (string-ascii 500),
    timestamp: uint
  }
)

;; Business review index for quick lookup
(define-map business-reviews
  { business-id: uint, review-index: uint }
  { review-id: uint }
)

;; Customer review tracking to prevent spam
(define-map customer-review-count
  { customer: principal, business-id: uint }
  { count: uint }
)

;; Read-Only Functions

;; Get complete business details
(define-read-only (get-business-details (business-id uint))
  (map-get? businesses { business-id: business-id })
)

;; Get business ID by owner principal
(define-read-only (get-business-by-owner (owner principal))
  (map-get? business-owner-map { owner: owner })
)

;; Get transaction details
(define-read-only (get-transaction (transaction-id uint))
  (map-get? transactions { transaction-id: transaction-id })
)

;; Get review details
(define-read-only (get-review (review-id uint))
  (map-get? reviews { review-id: review-id })
)

;; Get specific transaction for a business by index
(define-read-only (get-business-transaction (business-id uint) (transaction-index uint))
  (match (map-get? business-transactions { business-id: business-id, transaction-index: transaction-index })
    transaction-ref (map-get? transactions { transaction-id: (get transaction-id transaction-ref) })
    none
  )
)

;; Get specific review for a business by index
(define-read-only (get-business-review (business-id uint) (review-index uint))
  (match (map-get? business-reviews { business-id: business-id, review-index: review-index })
    review-ref (map-get? reviews { review-id: (get review-id review-ref) })
    none
  )
)

;; Calculate reputation score (0-1000 scale)
(define-read-only (calculate-reputation-score (business-id uint))
  (match (map-get? businesses { business-id: business-id })
    business
    (let
      (
        (total-txns (get total-transactions business))
        (total-vol (get total-volume business))
        (review-cnt (get review-count business))
        (rating-sum (get total-rating-sum business))
        (is-verified (get is-verified business))
        
        ;; Transaction score component (0-400 points)
        (txn-score (if (> total-txns u0)
                      (if (>= total-txns u100)
                        u400
                        (* total-txns u4))
                      u0))
        
        ;; Volume score component (0-300 points)
        (volume-score (if (> total-vol u0)
                         (if (>= total-vol u1000000)
                           u300
                           (/ (* total-vol u300) u1000000))
                         u0))
        
        ;; Review score component (0-250 points)
        (avg-rating (if (> review-cnt u0)
                       (/ rating-sum review-cnt)
                       u0))
        (review-score (if (> review-cnt u0)
                         (/ (* avg-rating u250) u5)
                         u0))
        
        ;; Verification bonus (50 points)
        (verification-bonus (if is-verified u50 u0))
      )
      (ok (+ txn-score volume-score review-score verification-bonus))
    )
    err-not-found
  )
)

;; Get average rating for a business
(define-read-only (get-average-rating (business-id uint))
  (match (map-get? businesses { business-id: business-id })
    business
    (let
      (
        (review-cnt (get review-count business))
        (rating-sum (get total-rating-sum business))
      )
      (if (> review-cnt u0)
        (ok (/ (* rating-sum u100) review-cnt)) ;; Return rating * 100 for precision
        (ok u0)
      )
    )
    err-not-found
  )
)

;; Check if business is verified
(define-read-only (is-business-verified (business-id uint))
  (match (map-get? businesses { business-id: business-id })
    business (ok (get is-verified business))
    err-not-found
  )
)

;; Check if business is suspended
(define-read-only (is-business-suspended (business-id uint))
  (match (map-get? businesses { business-id: business-id })
    business (ok (get is-suspended business))
    err-not-found
  )
)

;; Get current nonce values
(define-read-only (get-business-count)
  (ok (var-get business-id-nonce))
)

(define-read-only (get-transaction-count)
  (ok (var-get transaction-id-nonce))
)

(define-read-only (get-review-count)
  (ok (var-get review-id-nonce))
)

;; Public Functions

;; Register a new business
(define-public (register-business 
  (name (string-ascii 100))
  (category (string-ascii 50))
  (description (string-ascii 500))
  (contact-info (string-ascii 100)))
  (let
    (
      (new-business-id (+ (var-get business-id-nonce) u1))
      (caller tx-sender)
    )
    ;; Check if caller already owns a business
    (asserts! (is-none (map-get? business-owner-map { owner: caller })) err-already-exists)
    
    ;; Validate inputs
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (> (len category) u0) err-invalid-input)
    
    ;; Create business record
    (map-set businesses
      { business-id: new-business-id }
      {
        owner: caller,
        name: name,
        category: category,
        description: description,
        contact-info: contact-info,
        registered-at: stacks-block-height,
        is-verified: false,
        is-suspended: false,
        total-transactions: u0,
        total-volume: u0,
        review-count: u0,
        total-rating-sum: u0
      }
    )
    
    ;; Map owner to business ID
    (map-set business-owner-map
      { owner: caller }
      { business-id: new-business-id }
    )
    
    ;; Increment nonce
    (var-set business-id-nonce new-business-id)
    
    (ok new-business-id)
  )
)

;; Record a verified transaction
(define-public (record-transaction
  (business-id uint)
  (amount uint)
  (description (string-ascii 200)))
  (let
    (
      (new-transaction-id (+ (var-get transaction-id-nonce) u1))
      (caller tx-sender)
      (business (unwrap! (map-get? businesses { business-id: business-id }) err-not-found))
    )
    ;; Validate business is not suspended
    (asserts! (not (get is-suspended business)) err-business-suspended)
    
    ;; Validate amount
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Create transaction record
    (map-set transactions
      { transaction-id: new-transaction-id }
      {
        business-id: business-id,
        customer: caller,
        amount: amount,
        description: description,
        timestamp: stacks-block-height,
        verified: true
      }
    )
    
    ;; Index transaction for business lookup
    (map-set business-transactions
      { business-id: business-id, transaction-index: (get total-transactions business) }
      { transaction-id: new-transaction-id }
    )
    
    ;; Update business statistics
    (map-set businesses
      { business-id: business-id }
      (merge business {
        total-transactions: (+ (get total-transactions business) u1),
        total-volume: (+ (get total-volume business) amount)
      })
    )
    
    ;; Increment nonce
    (var-set transaction-id-nonce new-transaction-id)
    
    (ok new-transaction-id)
  )
)

;; Submit a customer review
(define-public (submit-review
  (business-id uint)
  (rating uint)
  (comment (string-ascii 500)))
  (let
    (
      (new-review-id (+ (var-get review-id-nonce) u1))
      (caller tx-sender)
      (business (unwrap! (map-get? businesses { business-id: business-id }) err-not-found))
      (current-review-count (default-to { count: u0 } 
        (map-get? customer-review-count { customer: caller, business-id: business-id })))
    )
    ;; Validate business is not suspended
    (asserts! (not (get is-suspended business)) err-business-suspended)
    
    ;; Validate rating (1-5 scale)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    
    ;; Prevent review spam (max 3 reviews per customer per business)
    (asserts! (< (get count current-review-count) u3) err-unauthorized)
    
    ;; Create review record
    (map-set reviews
      { review-id: new-review-id }
      {
        business-id: business-id,
        reviewer: caller,
        rating: rating,
        comment: comment,
        timestamp: stacks-block-height
      }
    )
    
    ;; Index review for business lookup
    (map-set business-reviews
      { business-id: business-id, review-index: (get review-count business) }
      { review-id: new-review-id }
    )
    
    ;; Update customer review count
    (map-set customer-review-count
      { customer: caller, business-id: business-id }
      { count: (+ (get count current-review-count) u1) }
    )
    
    ;; Update business review statistics
    (map-set businesses
      { business-id: business-id }
      (merge business {
        review-count: (+ (get review-count business) u1),
        total-rating-sum: (+ (get total-rating-sum business) rating)
      })
    )
    
    ;; Increment nonce
    (var-set review-id-nonce new-review-id)
    
    (ok new-review-id)
  )
)

;; Update business information (owner only)
(define-public (update-business-info
  (business-id uint)
  (name (string-ascii 100))
  (category (string-ascii 50))
  (description (string-ascii 500))
  (contact-info (string-ascii 100)))
  (let
    (
      (business (unwrap! (map-get? businesses { business-id: business-id }) err-not-found))
      (caller tx-sender)
    )
    ;; Verify caller is business owner
    (asserts! (is-eq caller (get owner business)) err-unauthorized)
    
    ;; Validate inputs
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (> (len category) u0) err-invalid-input)
    
    ;; Update business information
    (map-set businesses
      { business-id: business-id }
      (merge business {
        name: name,
        category: category,
        description: description,
        contact-info: contact-info
      })
    )
    
    (ok true)
  )
)

;; Verify a business (contract owner only)
(define-public (verify-business (business-id uint))
  (let
    (
      (business (unwrap! (map-get? businesses { business-id: business-id }) err-not-found))
    )
    ;; Only contract owner can verify
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Update verification status
    (map-set businesses
      { business-id: business-id }
      (merge business { is-verified: true })
    )
    
    (ok true)
  )
)

;; Suspend a business (contract owner only)
(define-public (suspend-business (business-id uint))
  (let
    (
      (business (unwrap! (map-get? businesses { business-id: business-id }) err-not-found))
    )
    ;; Only contract owner can suspend
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Update suspension status
    (map-set businesses
      { business-id: business-id }
      (merge business { is-suspended: true })
    )
    
    (ok true)
  )
)

;; Reinstate a suspended business (contract owner only)
(define-public (reinstate-business (business-id uint))
  (let
    (
      (business (unwrap! (map-get? businesses { business-id: business-id }) err-not-found))
    )
    ;; Only contract owner can reinstate
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Update suspension status
    (map-set businesses
      { business-id: business-id }
      (merge business { is-suspended: false })
    )
    
    (ok true)
  )
)

;; title: reputation-ledger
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

