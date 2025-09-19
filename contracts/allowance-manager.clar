;; Allowance Management Contract
;; 
;; A comprehensive smart contract for managing digital asset allowances
;; with granular control, multi-party authorization, and transparent tracking.
;; Designed to provide flexible and secure allocation of resources in 
;; decentralized financial systems.

;; Error constants
(define-constant err-not-authorized (err u100))
(define-constant err-allowance-not-found (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-parameters (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-exceed-max-limit (err u105))

;; Allowance status enum values
(define-constant status-pending u1)
(define-constant status-active u2)
(define-constant status-paused u3)
(define-constant status-depleted u4)

;; Authorization levels
(define-constant role-admin u1)
(define-constant role-manager u2)
(define-constant role-viewer u3)

;; Data Structures

;; Allowance record
(define-map allowances
  { allowance-id: uint }
  {
    owner: principal,
    beneficiary: principal,
    asset-type: (string-utf8 50),
    total-amount: uint,
    remaining-amount: uint,
    start-date: uint,
    end-date: uint,
    status: uint,
    creation-time: uint,
    last-updated: uint
  }
)

;; Allowance authorization map
(define-map allowance-authorizers
  { allowance-id: uint, authorizer: principal }
  {
    role: uint,
    authorized-at: uint
  }
)

;; Allowance transaction log
(define-map allowance-transactions
  { allowance-id: uint, transaction-id: uint }
  {
    amount: uint,
    timestamp: uint,
    transaction-type: (string-utf8 50),
    description: (string-utf8 200)
  }
)

;; Counters for IDs
(define-data-var next-allowance-id uint u1)
(define-map allowance-transaction-counter { allowance-id: uint } { next-id: uint })

;; Private helper functions

;; Get next allowance ID
(define-private (get-and-increment-allowance-id)
  (let ((current-id (var-get next-allowance-id)))
    (var-set next-allowance-id (+ current-id u1))
    current-id))

;; Get next transaction ID for an allowance
(define-private (get-and-increment-transaction-id (allowance-id uint))
  (let ((tx-counter (default-to { next-id: u1 } (map-get? allowance-transaction-counter { allowance-id: allowance-id }))))
    (map-set allowance-transaction-counter 
      { allowance-id: allowance-id } 
      { next-id: (+ (get next-id tx-counter) u1) })
    (get next-id tx-counter)))

;; Check if a user is authorized for an allowance
(define-private (is-authorized (allowance-id uint) (user principal) (required-role uint))
  (let ((authorizer-info (map-get? allowance-authorizers { allowance-id: allowance-id, authorizer: user })))
    (and 
      (is-some authorizer-info)
      (<= (unwrap-panic (get role authorizer-info)) required-role))))

;; Public Functions

;; Create a new allowance
(define-public (create-allowance
  (beneficiary principal)
  (asset-type (string-utf8 50))
  (total-amount uint)
  (start-date uint)
  (end-date uint))
  
  (let ((allowance-id (get-and-increment-allowance-id)))
    ;; Create allowance
    (map-set allowances
      { allowance-id: allowance-id }
      {
        owner: tx-sender,
        beneficiary: beneficiary,
        asset-type: asset-type,
        total-amount: total-amount,
        remaining-amount: total-amount,
        start-date: start-date,
        end-date: end-date,
        status: status-pending,
        creation-time: block-height,
        last-updated: block-height
      })
    
    ;; Add owner as admin authorizer
    (map-set allowance-authorizers
      { allowance-id: allowance-id, authorizer: tx-sender }
      {
        role: role-admin,
        authorized-at: block-height
      })
    
    (ok allowance-id)))

;; Update allowance details
(define-public (update-allowance
  (allowance-id uint)
  (total-amount uint)
  (start-date uint)
  (end-date uint)
  (status uint))
  
  (let ((allowance (map-get? allowances { allowance-id: allowance-id })))
    ;; Check if allowance exists
    (asserts! (is-some allowance) err-allowance-not-found)
    
    ;; Check if user is authorized (admin or manager)
    (asserts! (is-authorized allowance-id tx-sender role-manager) err-not-authorized)
    
    ;; Update allowance
    (map-set allowances
      { allowance-id: allowance-id }
      {
        owner: (get owner (unwrap-panic allowance)),
        beneficiary: (get beneficiary (unwrap-panic allowance)),
        asset-type: (get asset-type (unwrap-panic allowance)),
        total-amount: total-amount,
        remaining-amount: (if (< total-amount (get total-amount (unwrap-panic allowance)))
                             (min total-amount (get remaining-amount (unwrap-panic allowance)))
                             total-amount),
        start-date: start-date,
        end-date: end-date,
        status: status,
        creation-time: (get creation-time (unwrap-panic allowance)),
        last-updated: block-height
      })
    
    (ok true)))

;; Withdraw from allowance
(define-public (withdraw 
  (allowance-id uint)
  (amount uint)
  (description (string-utf8 200)))
  
  (let ((allowance (map-get? allowances { allowance-id: allowance-id }))
        (transaction-id (get-and-increment-transaction-id allowance-id)))
    
    ;; Check if allowance exists and is active
    (asserts! (is-some allowance) err-allowance-not-found)
    (asserts! (is-eq (get status (unwrap-panic allowance)) status-active) err-not-authorized)
    
    ;; Check if beneficiary matches sender
    (asserts! (is-eq (get beneficiary (unwrap-panic allowance)) tx-sender) err-not-authorized)
    
    ;; Check if sufficient remaining amount
    (asserts! (<= amount (get remaining-amount (unwrap-panic allowance))) err-insufficient-balance)
    
    ;; Update remaining amount
    (map-set allowances
      { allowance-id: allowance-id }
      (merge (unwrap-panic allowance)
             {
               remaining-amount: (- (get remaining-amount (unwrap-panic allowance)) amount),
               last-updated: block-height,
               status: (if (is-eq (- (get remaining-amount (unwrap-panic allowance)) amount) u0)
                          status-depleted
                          (get status (unwrap-panic allowance)))
             }))
    
    ;; Log transaction
    (map-set allowance-transactions
      { allowance-id: allowance-id, transaction-id: transaction-id }
      {
        amount: amount,
        timestamp: block-height,
        transaction-type: u"withdrawal",
        description: description
      })
    
    (ok transaction-id)))

;; Add an authorizer to an allowance
(define-public (add-allowance-authorizer
  (allowance-id uint)
  (authorizer principal)
  (role uint))
  
  (let ((allowance (map-get? allowances { allowance-id: allowance-id })))
    ;; Check if allowance exists
    (asserts! (is-some allowance) err-allowance-not-found)
    
    ;; Check if user is authorized (admin)
    (asserts! (is-authorized allowance-id tx-sender role-admin) err-not-authorized)
    
    ;; Validate role
    (asserts! (and (>= role role-viewer) (<= role role-admin)) err-invalid-parameters)
    
    ;; Check if authorizer is not already added
    (asserts! (not (is-some (map-get? allowance-authorizers { allowance-id: allowance-id, authorizer: authorizer }))) 
              err-already-exists)
    
    ;; Add authorizer
    (map-set allowance-authorizers
      { allowance-id: allowance-id, authorizer: authorizer }
      {
        role: role,
        authorized-at: block-height
      })
    
    (ok true)))

;; Read-only functions

;; Get allowance details
(define-read-only (get-allowance (allowance-id uint))
  (map-get? allowances { allowance-id: allowance-id }))

;; Check if a user is an authorizer for an allowance
(define-read-only (is-allowance-authorizer (allowance-id uint) (user principal))
  (is-some (map-get? allowance-authorizers { allowance-id: allowance-id, authorizer: user })))