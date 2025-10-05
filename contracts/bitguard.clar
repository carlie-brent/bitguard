;; Title: BitGuard Protocol
;; Summary: Decentralized peer-to-peer transaction safeguard with reputation tracking on Bitcoin L2
;; Description: BitGuard enables trustless commerce between parties through conditional STX transfers
;;              and bilateral reputation scoring. Users initiate protected deals with counterparties,
;;              execute verified payments, and build on-chain trust profiles through mutual ratings.
;;              Designed for Stacks blockchain to leverage Bitcoin's security while enabling
;;              programmable payment logic and transparent reputation networks.

;; CONSTANTS

;; Contract Administration
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ADMIN tx-sender)

;; Error Codes - Legacy
(define-constant ERR-NO-AUTH (err u1))
(define-constant ERR-LOW-VALUE (err u2))
(define-constant ERR-INVALID-USER (err u3))
(define-constant ERR-NO-PAYMENT (err u4))

;; Error Codes - Core Protocol
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ZERO-AMOUNT (err u101))
(define-constant ERR-SELF-DEAL (err u102))
(define-constant ERR-DEAL-NOT-EXIST (err u103))
(define-constant ERR-BAD-RATING (err u104))
(define-constant ERR-INVALID-DEAL-ID (err u105))

;; DATA STORAGE

;; Payment tracking map
(define-map payments 
  { id: uint }
  {
    from: principal,
    to: principal,
    amount: uint,
    is-complete: bool,
    created-at: uint
  }
)

;; Deal records map
(define-map deals 
  { deal-id: uint }
  {
    initiator: principal,
    counterparty: principal,
    value: uint,
    state: (string-ascii 20),
    timestamp: uint,
    trust-score: uint
  }
)

;; Trust reputation profiles
(define-map trust-profiles 
  { address: principal }
  { 
    cumulative-score: uint, 
    deal-count: uint 
  }
)

;; DATA VARIABLES

;; Global payment identifier counter
(define-data-var payment-id-counter uint u1)

;; Global deal identifier counter
(define-data-var deal-counter uint u1)

;; VALIDATION FUNCTIONS

;; Validates that counterparty is not sender or admin
(define-private (validate-counterparty (counterparty principal))
  (and 
    (not (is-eq counterparty tx-sender))
    (not (is-eq counterparty ADMIN))
  )
)

;; Validates that deal ID exists within valid range
(define-private (validate-deal-id (deal-id uint))
  (and 
    (> deal-id u0)
    (< deal-id (var-get deal-counter))
  )
)

;; Validates user is not sender or admin
(define-private (is-valid-user (recipient principal))
  (and 
    (not (is-eq recipient tx-sender))
    (not (is-eq recipient ADMIN))
  )
)

;; PUBLIC FUNCTIONS

;; Initiates a new protected deal between two parties
;; @param counterparty: principal address of the other party
;; @param value: amount of STX tokens for the deal
;; @returns deal-id or error
(define-public (initiate-deal 
  (counterparty principal) 
  (value uint)
)
  (begin
    ;; Validate inputs
    (asserts! (is-valid-user counterparty) ERR-INVALID-USER)
    (asserts! (> value u0) ERR-LOW-VALUE)
    (asserts! (validate-counterparty counterparty) ERR-SELF-DEAL)
    (asserts! (> value u0) ERR-ZERO-AMOUNT)

    (let 
      (
        (id (var-get payment-id-counter))
        (current-deal-id (var-get deal-counter))
      )
      ;; Increment counters
      (var-set payment-id-counter (+ id u1))
      (var-set deal-counter (+ current-deal-id u1))

      ;; Record payment entry
      (map-set payments 
        { id: id }
        {
          from: tx-sender,
          to: counterparty,
          amount: value,
          is-complete: false,
          created-at: stacks-block-height
        }
      )
      
      ;; Record deal entry
      (map-set deals 
        { deal-id: current-deal-id }
        {
          initiator: tx-sender,
          counterparty: counterparty,
          value: value,
          state: "OPEN",
          timestamp: stacks-block-height,
          trust-score: u0
        }
      )

      (ok current-deal-id)
    )
  )
)

;; Completes payment by transferring STX to counterparty
;; @param payment-id: unique identifier of the payment
;; @returns success boolean or error
(define-public (complete-payment (payment-id uint))
  (let 
    (
      (payment (unwrap! (map-get? payments { id: payment-id }) ERR-NO-PAYMENT))
    )
    ;; Verify caller is payment initiator
    (asserts! (is-eq tx-sender (get from payment)) ERR-NO-AUTH)

    ;; Execute STX transfer
    (try! (stx-transfer? 
      (get amount payment) 
      tx-sender 
      (get to payment)
    ))
    
    ;; Mark payment as completed
    (map-set payments 
      { id: payment-id }
      (merge payment { is-complete: true })
    )
    
    (ok true)
  )
)

;; Adds trust rating to counterparty after deal completion
;; @param deal-id: unique identifier of the completed deal
;; @param rating: trust score to assign (must be > 0)
;; @returns success boolean or error
(define-public (rate-counterparty 
  (deal-id uint) 
  (rating uint)
)
  (begin
    ;; Validate deal exists
    (asserts! (validate-deal-id deal-id) ERR-INVALID-DEAL-ID)

    (let 
      (
        (deal (unwrap! 
          (map-get? deals { deal-id: deal-id }) 
          ERR-DEAL-NOT-EXIST
        ))
        (initiator (get initiator deal))
        (counterparty (get counterparty deal))
      )
      ;; Verify rater is the counterparty
      (asserts! 
        (is-eq tx-sender counterparty) 
        ERR-NOT-AUTHORIZED
      )
      (asserts! (> rating u0) ERR-BAD-RATING)

      ;; Update initiator's trust profile
      (map-set trust-profiles 
        { address: initiator }
        {
          cumulative-score: (+ 
            (get cumulative-score 
              (default-to 
                { cumulative-score: u0, deal-count: u0 } 
                (map-get? trust-profiles { address: initiator })
              )
            )
            rating
          ),
          deal-count: (+ 
            (get deal-count 
              (default-to 
                { cumulative-score: u0, deal-count: u0 } 
                (map-get? trust-profiles { address: initiator })
              )
            )
            u1
          )
        }
      )

      ;; Update deal with rating
      (map-set deals 
        { deal-id: deal-id }
        (merge deal { trust-score: rating })
      )

      (ok true)
    )
  )
)

;; READ-ONLY FUNCTIONS

;; Retrieves trust profile for a given address
;; @param address: principal to query
;; @returns trust profile data
(define-read-only (get-trust-profile (address principal))
  (default-to 
    { cumulative-score: u0, deal-count: u0 }
    (map-get? trust-profiles { address: address })
  )
)

;; Retrieves payment information by ID
;; @param payment-id: unique payment identifier
;; @returns payment details or none
(define-read-only (get-payment-info (payment-id uint))
  (map-get? payments { id: payment-id })
)

;; Retrieves deal information by ID
;; @param deal-id: unique deal identifier
;; @returns deal details or none
(define-read-only (get-deal-info (deal-id uint))
  (map-get? deals { deal-id: deal-id })
)