;; Lost Pet Founder Bounty Smart Contract
;; Robust implementation with full feature set and input validation

;; Define constants for contract configuration
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INVALID-AMOUNT (err u400))
(define-constant ERR-ALREADY-CLAIMED (err u409))
(define-constant ERR-INSUFFICIENT-BALANCE (err u402))
(define-constant ERR-INVALID-STATUS (err u403))
(define-constant ERR-INVALID-INPUT (err u406))
(define-constant ERR-OWNER-CANNOT-FIND (err u405))

;; Pet status constants
(define-constant STATUS-LOST u0)
(define-constant STATUS-FOUND u1)
(define-constant STATUS-CLAIMED u2)
(define-constant STATUS-CANCELLED u3)

;; Data structures for pets and bounties
(define-map pets
  { pet-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    breed: (string-ascii 50),
    description: (string-ascii 256),
    bounty-amount: uint,
    status: uint,
    created-at: uint,
    found-by: (optional principal),
    claimed-at: (optional uint)
  }
)

(define-map bounty-claims
  { pet-id: uint, claimer: principal }
  { claimed-amount: uint, claim-time: uint }
)

(define-map user-balances
  { user: principal }
  { balance: uint }
)

;; Counter for pet IDs
(define-data-var pet-counter uint u0)
(define-data-var total-bounties uint u0)

;; Helper function to validate string input is not empty
(define-private (is-valid-string (str (string-ascii 50)))
  (> (len str) u0)
)

;; Helper function to validate description is not empty
(define-private (is-valid-description (desc (string-ascii 256)))
  (> (len desc) u0)
)

;; Post a lost pet with bounty
(define-public (post-lost-pet
  (name (string-ascii 50))
  (breed (string-ascii 50))
  (description (string-ascii 256))
  (bounty-amount uint)
)
  (let
    (
      (pet-id (var-get pet-counter))
      (sender tx-sender)
    )
    ;; Validate all string inputs before using them
    (asserts! (is-valid-string name) ERR-INVALID-INPUT)
    (asserts! (is-valid-string breed) ERR-INVALID-INPUT)
    (asserts! (is-valid-description description) ERR-INVALID-INPUT)
    (asserts! (> bounty-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= (stx-get-balance sender) bounty-amount) ERR-INSUFFICIENT-BALANCE)
    
    (map-set pets
      { pet-id: pet-id }
      {
        owner: sender,
        name: name,
        breed: breed,
        description: description,
        bounty-amount: bounty-amount,
        status: STATUS-LOST,
        created-at: block-height,
        found-by: none,
        claimed-at: none
      }
    )
    
    (var-set pet-counter (+ pet-id u1))
    (var-set total-bounties (+ (var-get total-bounties) bounty-amount))
    
    (ok pet-id)
  )
)

;; Report finding a lost pet
(define-public (report-pet-found (pet-id uint))
  (let
    (
      ;; Validate pet-id exists before using it
      (pet (unwrap! (map-get? pets { pet-id: pet-id }) ERR-NOT-FOUND))
      (finder tx-sender)
    )
    (asserts! (is-eq (get status pet) STATUS-LOST) ERR-INVALID-STATUS)
    (asserts! (not (is-eq finder (get owner pet))) ERR-OWNER-CANNOT-FIND)
    
    (map-set pets
      { pet-id: pet-id }
      (merge pet {
        status: STATUS-FOUND,
        found-by: (some finder)
      })
    )
    
    (ok true)
  )
)

;; Claim bounty for found pet
(define-public (claim-bounty (pet-id uint))
  (let
    (
      ;; Validate pet-id exists before using it
      (pet (unwrap! (map-get? pets { pet-id: pet-id }) ERR-NOT-FOUND))
      (claimer tx-sender)
      (bounty-amount (get bounty-amount pet))
    )
    (asserts! (is-eq (get status pet) STATUS-FOUND) ERR-INVALID-STATUS)
    (asserts! (is-eq (some claimer) (get found-by pet)) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? bounty-claims { pet-id: pet-id, claimer: claimer })) ERR-ALREADY-CLAIMED)
    
    (map-set bounty-claims
      { pet-id: pet-id, claimer: claimer }
      { claimed-amount: bounty-amount, claim-time: block-height }
    )
    
    (map-set pets
      { pet-id: pet-id }
      (merge pet { status: STATUS-CLAIMED, claimed-at: (some block-height) })
    )
    
    (map-set user-balances
      { user: claimer }
      {
        balance: (+ (default-to u0 (get balance (map-get? user-balances { user: claimer }))) bounty-amount)
      }
    )
    
    (var-set total-bounties (- (var-get total-bounties) bounty-amount))
    
    (ok bounty-amount)
  )
)

;; Withdraw claimed bounty
(define-public (withdraw-bounty (amount uint))
  (let
    (
      (user tx-sender)
      (user-balance (default-to u0 (get balance (map-get? user-balances { user: user }))))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= user-balance amount) ERR-INSUFFICIENT-BALANCE)
    
    (map-set user-balances
      { user: user }
      { balance: (- user-balance amount) }
    )
    
    (ok true)
  )
)

;; Get pet details
(define-read-only (get-pet (pet-id uint))
  (map-get? pets { pet-id: pet-id })
)

;; Get user balance
(define-read-only (get-user-balance (user principal))
  (default-to u0 (get balance (map-get? user-balances { user: user })))
)

;; Get bounty claim info
(define-read-only (get-claim-info (pet-id uint) (claimer principal))
  (map-get? bounty-claims { pet-id: pet-id, claimer: claimer })
)

;; Get total active bounties
(define-read-only (get-total-bounties)
  (var-get total-bounties)
)

;; Get pet counter
(define-read-only (get-pet-count)
  (var-get pet-counter)
)

;; Cancel lost pet posting (owner only)
(define-public (cancel-pet-posting (pet-id uint))
  (let
    (
      ;; Validate pet-id exists before using it
      (pet (unwrap! (map-get? pets { pet-id: pet-id }) ERR-NOT-FOUND))
      (sender tx-sender)
    )
    (asserts! (is-eq sender (get owner pet)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status pet) STATUS-LOST) ERR-INVALID-STATUS)
    
    (map-set pets
      { pet-id: pet-id }
      (merge pet { status: STATUS-CANCELLED })
    )
    
    (var-set total-bounties (- (var-get total-bounties) (get bounty-amount pet)))
    
    (ok true)
  )
)
