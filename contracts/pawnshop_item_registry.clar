;; title: pawnshop_item_registry
;; version: 1.0.0
;; summary: Smart contract for Pawnshop Item Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-AMOUNT u400)
(define-constant ERR-ITEM-ALREADY-REDEEMED u409)
(define-constant CONTRACT-OWNER tx-sender)

(define-data-var next-item-id uint u1)

(define-map items
  { item-id: uint }
  {
    owner: principal,
    description: (string-ascii 100),
    loan-amount: uint,
    interest-rate: uint,
    pledged-at: uint,
    redeemed: bool,
    redemption-block: (optional uint)
  }
)

(define-map item-valuations
  { item-id: uint }
  {
    estimated-value: uint,
    condition: (string-ascii 20),
    appraiser: principal
  }
)

(define-public (register-item (description (string-ascii 100)) (loan-amount uint) (interest-rate uint))
  (let
    (
      (item-id (var-get next-item-id))
    )
    (if (> loan-amount u0)
      (begin
        (map-set items
          { item-id: item-id }
          {
            owner: tx-sender,
            description: description,
            loan-amount: loan-amount,
            interest-rate: interest-rate,
            pledged-at: burn-block-height,
            redeemed: false,
            redemption-block: none
          }
        )
        (var-set next-item-id (+ item-id u1))
        (ok item-id)
      )
      (err ERR-INVALID-AMOUNT)
    )
  )
)

(define-public (appraise-item (item-id uint) (estimated-value uint) (condition (string-ascii 20)))
  (let
    (
      (item (map-get? items { item-id: item-id }))
    )
    (if (is-some item)
      (begin
        (map-set item-valuations
          { item-id: item-id }
          {
            estimated-value: estimated-value,
            condition: condition,
            appraiser: tx-sender
          }
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (redeem-item (item-id uint))
  (let
    (
      (item (map-get? items { item-id: item-id }))
    )
    (match item
      item-data
      (if (is-eq (get owner item-data) tx-sender)
        (if (not (get redeemed item-data))
          (begin
            (map-set items
              { item-id: item-id }
              (merge item-data { redeemed: true, redemption-block: (some burn-block-height) })
            )
            (ok true)
          )
          (err ERR-ITEM-ALREADY-REDEEMED)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-item-details (item-id uint))
  (ok (map-get? items { item-id: item-id }))
)

(define-read-only (get-item-valuation (item-id uint))
  (ok (map-get? item-valuations { item-id: item-id }))
)

(define-read-only (get-next-item-id)
  (ok (var-get next-item-id))
)
