;; ------------------------------------------------------------
;; Subscription Payment Smart Contract
;; Description: Users can subscribe to a service by paying STX.
;; The contract tracks subscription validity, renewals, and admin revenue.
;; ------------------------------------------------------------

;; Core blockchain functions
(define-read-only (get-current-block-height)
  u0) ;; For testing purposes, we'll start at block 0

;; Constants
(define-constant ERR_ZERO_AMOUNT        (err u100))
(define-constant ERR_LOW_PAYMENT        (err u101))
(define-constant ERR_NOT_SUBSCRIBED     (err u102))
(define-constant ERR_ALREADY_SUBSCRIBED (err u103))
(define-constant ERR_SUBSCRIPTION_EXPIRED (err u104))
(define-constant ERR_NOT_AUTHORIZED     (err u105))
(define-constant ERR_TRANSFER_FAILED    (err u106))

;; ------------------------------------------------------------
;; Global variables
;; ------------------------------------------------------------
(define-data-var admin principal tx-sender)
(define-data-var subscription-fee uint u5000000) ;; 5 STX per period
(define-data-var subscription-period uint u43200) ;; ~1 month in blocks
(define-data-var total-subscribers uint u0)
(define-data-var total-collected uint u0)

;; ------------------------------------------------------------
;; Map: user subscription details
;; ------------------------------------------------------------
(define-map subscriptions
  principal
  {
    start-block: uint,
    expiry-block: uint,
    active: bool
  }
)

;; ------------------------------------------------------------
;; Public: Subscribe to the service
;; ------------------------------------------------------------
(define-public (subscribe)
  (let ((fee (var-get subscription-fee)))
    (begin
      (asserts! (is-none (map-get? subscriptions tx-sender)) ERR_ALREADY_SUBSCRIBED)
      (match (stx-transfer? fee tx-sender (as-contract tx-sender))
        success 
          (let ((current-height (get-current-block-height))
                (expiry (+ current-height (var-get subscription-period))))
            (begin
              (map-set subscriptions tx-sender {
                start-block: current-height,
                expiry-block: expiry,
                active: true
              })
              (var-set total-subscribers (+ (var-get total-subscribers) u1))
              (var-set total-collected (+ (var-get total-collected) fee))
              (ok {subscriber: tx-sender, expiry-block: expiry})
            ))
        error ERR_TRANSFER_FAILED))))

;; ------------------------------------------------------------
;; Public: Renew subscription
;; ------------------------------------------------------------
(define-public (renew (amount uint))
  (match (map-get? subscriptions tx-sender)
    sub
      (begin
        (asserts! (>= amount (var-get subscription-fee)) ERR_LOW_PAYMENT)
        (let ((new-expiry (+ (get expiry-block sub) (var-get subscription-period))))
          (match (stx-transfer? amount tx-sender (as-contract tx-sender))
            success
              (begin
                (map-set subscriptions tx-sender {
                  start-block: (get start-block sub),
                  expiry-block: new-expiry,
                  active: true
                })
                (var-set total-collected (+ (var-get total-collected) amount))
                (ok {renewed-until: new-expiry})
              )
            error ERR_TRANSFER_FAILED)
          )
        )
    ERR_NOT_SUBSCRIBED))

;; ------------------------------------------------------------
;; Public: Cancel subscription
;; ------------------------------------------------------------
(define-public (cancel)
  (match (map-get? subscriptions tx-sender)
    sub
      (begin
        (map-set subscriptions tx-sender {
          start-block: (get start-block sub),
          expiry-block: (get expiry-block sub),
          active: false
        })
        (ok {subscriber: tx-sender, status: "Subscription cancelled"})
      )
    ERR_NOT_SUBSCRIBED
  )
)

;; ------------------------------------------------------------
;; Read-only: Check if user is subscribed
;; ------------------------------------------------------------
(define-read-only (is-active (user principal))
  (match (map-get? subscriptions user)
    sub (ok (and 
            (get active sub)
            (>= (get expiry-block sub) (get-current-block-height))))
    (ok false))
)

;; ------------------------------------------------------------
;; Read-only: Get user subscription info
;; ------------------------------------------------------------
(define-read-only (get-subscription (user principal))
  (ok (map-get? subscriptions user))
)

;; ------------------------------------------------------------
;; Admin: Update subscription fee
;; ------------------------------------------------------------
(define-public (set-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR_NOT_AUTHORIZED)
    (asserts! (> new-fee u0) ERR_ZERO_AMOUNT)
    (var-set subscription-fee new-fee)
    (ok {updated-fee: new-fee})
  )
)

;; ------------------------------------------------------------
;; Admin: Withdraw collected funds
;; ------------------------------------------------------------
(define-public (withdraw (amount uint))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR_NOT_AUTHORIZED)
    (asserts! (>= (var-get total-collected) amount) ERR_LOW_PAYMENT)
    (match (stx-transfer? amount (as-contract tx-sender) (var-get admin))
      success (begin
          (var-set total-collected (- (var-get total-collected) amount))
          (ok {withdrawn: amount, remaining: (var-get total-collected)})
        )
      error ERR_TRANSFER_FAILED
    )
  )
)

;; ------------------------------------------------------------
;; Read-only: Get contract stats
;; ------------------------------------------------------------
(define-read-only (get-stats)
  (ok {
        fee: (var-get subscription-fee),
        period: (var-get subscription-period),
        subscribers: (var-get total-subscribers),
        total-collected: (var-get total-collected)
      })
)
