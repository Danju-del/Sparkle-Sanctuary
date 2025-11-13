;; Certified Diamond Registry Contract
;; Represents authenticated diamonds backed by digital certificates

;; Constants
(define-constant registry-admin tx-sender)
(define-constant err-admin-only (err u200))
(define-constant err-not-certificate-holder (err u201))
(define-constant err-insufficient-certificates (err u202))
(define-constant err-certificate-not-found (err u203))
(define-constant err-invalid-quantity (err u204))
(define-constant err-registry-locked (err u205))
(define-constant err-unauthorized-access (err u206))
(define-constant err-invalid-receiver (err u207))
(define-constant err-invalid-parameter (err u208))
(define-constant maximum-value u340282366920938463463374607431768211455)

;; Data Variables
(define-data-var certificate-name (string-ascii 32) "Certified Diamond")
(define-data-var certificate-code (string-ascii 10) "CDIAM")
(define-data-var certificate-precision uint u8)
(define-data-var total-certificates uint u0)
(define-data-var registry-locked bool false)
(define-data-var issuance-active bool true)
(define-data-var redemption-active bool true)

;; Data Maps
(define-map certificate-holdings principal uint)
(define-map transfer-permissions {holder: principal, delegate: principal} uint)
(define-map verified-appraisers principal bool)
(define-map diamond-vault 
  uint 
  {
    carat: uint,
    clarity: uint,
    vault-location: (string-ascii 100),
    appraiser: principal,
    authenticity-proof: (buff 32)
  }
)
(define-map vault-index uint uint)

;; Private Functions
(define-private (is-registry-admin)
  (is-eq tx-sender registry-admin)
)

(define-private (is-verified-appraiser)
  (or (is-registry-admin)
      (default-to false (map-get? verified-appraisers tx-sender))
  )
)

(define-private (verify-registry-active)
  (if (var-get registry-locked)
    err-registry-locked
    (ok true)
  )
)

;; Read-only Functions
(define-read-only (get-certificate-name)
  (ok (var-get certificate-name))
)

(define-read-only (get-certificate-code) 
  (ok (var-get certificate-code))
)

(define-read-only (get-certificate-precision)
  (ok (var-get certificate-precision))
)

(define-read-only (get-total-certificates)
  (ok (var-get total-certificates))
)

(define-read-only (get-holdings (owner principal))
  (ok (default-to u0 (map-get? certificate-holdings owner)))
)

(define-read-only (get-permission (holder principal) (delegate principal))
  (ok (default-to u0 (map-get? transfer-permissions {holder: holder, delegate: delegate})))
)

(define-read-only (is-registry-locked)
  (ok (var-get registry-locked))
)

(define-read-only (get-diamond-details (vault-id uint))
  (ok (map-get? diamond-vault vault-id))
)

(define-read-only (get-vault-count)
  (ok (default-to u0 (map-get? vault-index u0)))
)

;; Internal Transfer Function
(define-private (execute-transfer (from principal) (to principal) (quantity uint))
  (let (
    (from-holdings (default-to u0 (map-get? certificate-holdings from)))
  )
    (if (>= from-holdings quantity)
      (begin
        (map-set certificate-holdings from (- from-holdings quantity))
        (map-set certificate-holdings to 
          (+ (default-to u0 (map-get? certificate-holdings to)) quantity))
        (ok true)
      )
      err-insufficient-certificates
    )
  )
)

;; Public Functions
(define-public (send-certificates (quantity uint) (receiver principal) (note (optional (buff 34))))
  (begin
    (try! (verify-registry-active))
    (asserts! (and (> quantity u0) (<= quantity maximum-value)) err-invalid-quantity)
    (asserts! (and (not (is-eq receiver (as-contract tx-sender))) 
                   (not (is-eq receiver 'SP000000000000000000002Q6VF78))) err-invalid-receiver)
    (try! (execute-transfer tx-sender receiver quantity))
    (print {action: "send", from: tx-sender, to: receiver, quantity: quantity, note: note})
    (ok true)
  )
)

(define-public (delegate-transfer (holder principal) (receiver principal) (quantity uint))
  (let (
    (permission (default-to u0 (map-get? transfer-permissions {holder: holder, delegate: tx-sender})))
  )
    (try! (verify-registry-active))
    (asserts! (and (> quantity u0) (<= quantity maximum-value)) err-invalid-quantity)
    (asserts! (and (not (is-eq holder (as-contract tx-sender))) 
                   (not (is-eq holder 'SP000000000000000000002Q6VF78))) err-invalid-receiver)
    (asserts! (and (not (is-eq receiver (as-contract tx-sender))) 
                   (not (is-eq receiver 'SP000000000000000000002Q6VF78))) err-invalid-receiver)
    (asserts! (>= permission quantity) err-insufficient-certificates)
    (try! (execute-transfer holder receiver quantity))
    (map-set transfer-permissions {holder: holder, delegate: tx-sender} (- permission quantity))
    (print {action: "delegate-transfer", holder: holder, receiver: receiver, quantity: quantity, delegate: tx-sender})
    (ok true)
  )
)

(define-public (grant-permission (delegate principal) (quantity uint))
  (begin
    (try! (verify-registry-active))
    (asserts! (and (> quantity u0) (<= quantity maximum-value)) err-invalid-quantity)
    (asserts! (and (not (is-eq delegate (as-contract tx-sender))) 
                   (not (is-eq delegate 'SP000000000000000000002Q6VF78))) err-invalid-receiver)
    (map-set transfer-permissions {holder: tx-sender, delegate: delegate} quantity)
    (print {action: "grant-permission", holder: tx-sender, delegate: delegate, quantity: quantity})
    (ok true)
  )
)

(define-public (issue-certificates (receiver principal) (quantity uint) (vault-id uint))
  (begin
    (asserts! (is-verified-appraiser) err-unauthorized-access)
    (asserts! (var-get issuance-active) err-registry-locked)
    (asserts! (and (> quantity u0) (<= quantity maximum-value)) err-invalid-quantity)
    (asserts! (and (not (is-eq receiver (as-contract tx-sender))) 
                   (not (is-eq receiver 'SP000000000000000000002Q6VF78))) err-invalid-receiver)
    (asserts! (is-some (map-get? diamond-vault vault-id)) err-certificate-not-found)
    
    (var-set total-certificates (+ (var-get total-certificates) quantity))
    (map-set certificate-holdings receiver 
      (+ (default-to u0 (map-get? certificate-holdings receiver)) quantity))
    (print {action: "issue", receiver: receiver, quantity: quantity, vault-id: vault-id})
    (ok true)
  )
)

(define-public (redeem-certificates (quantity uint))
  (let (
    (holdings (default-to u0 (map-get? certificate-holdings tx-sender)))
  )
    (asserts! (var-get redemption-active) err-registry-locked)
    (asserts! (and (> quantity u0) (<= quantity maximum-value)) err-invalid-quantity)
    (asserts! (>= holdings quantity) err-insufficient-certificates)
    
    (var-set total-certificates (- (var-get total-certificates) quantity))
    (map-set certificate-holdings tx-sender (- holdings quantity))
    (print {action: "redeem", owner: tx-sender, quantity: quantity})
    (ok true)
  )
)

(define-public (register-diamond 
  (carat uint) 
  (clarity uint) 
  (vault-location (string-ascii 100))
  (appraiser principal)
  (authenticity-proof (buff 32))
)
  (let (
    (vault-id (+ (default-to u0 (map-get? vault-index u0)) u1))
  )
    (asserts! (is-verified-appraiser) err-unauthorized-access)
    (asserts! (and (> carat u0) (<= carat maximum-value)) err-invalid-quantity)
    (asserts! (<= clarity u1000) err-invalid-quantity)
    (asserts! (> (len vault-location) u0) err-invalid-parameter)
    (asserts! (and (not (is-eq appraiser (as-contract tx-sender))) 
                   (not (is-eq appraiser 'SP000000000000000000002Q6VF78))) err-invalid-receiver)
    (asserts! (is-eq (len authenticity-proof) u32) err-invalid-parameter)
    
    (map-set diamond-vault vault-id {
      carat: carat,
      clarity: clarity,
      vault-location: vault-location,
      appraiser: appraiser,
      authenticity-proof: authenticity-proof
    })
    (map-set vault-index u0 vault-id)
    (print {action: "register-diamond", vault-id: vault-id, carat: carat, clarity: clarity})
    (ok vault-id)
  )
)

;; Administrative Functions
(define-public (set-registry-lock (locked bool))
  (begin
    (asserts! (is-registry-admin) err-admin-only)
    (var-set registry-locked locked)
    (print {action: "lock-status-change", locked: locked})
    (ok true)
  )
)

(define-public (set-issuance-status (active bool))
  (begin
    (asserts! (is-registry-admin) err-admin-only)
    (var-set issuance-active active)
    (ok true)
  )
)

(define-public (set-redemption-status (active bool))
  (begin
    (asserts! (is-registry-admin) err-admin-only)
    (var-set redemption-active active)
    (ok true)
  )
)

(define-public (authorize-appraiser (appraiser principal))
  (begin
    (asserts! (is-registry-admin) err-admin-only)
    (asserts! (and (not (is-eq appraiser (as-contract tx-sender))) 
                   (not (is-eq appraiser 'SP000000000000000000002Q6VF78))) err-invalid-receiver)
    (map-set verified-appraisers appraiser true)
    (print {action: "appraiser-authorized", appraiser: appraiser})
    (ok true)
  )
)

(define-public (revoke-appraiser (appraiser principal))
  (begin
    (asserts! (is-registry-admin) err-admin-only)
    (asserts! (and (not (is-eq appraiser (as-contract tx-sender))) 
                   (not (is-eq appraiser 'SP000000000000000000002Q6VF78))) err-invalid-receiver)
    (map-delete verified-appraisers appraiser)
    (print {action: "appraiser-revoked", appraiser: appraiser})
    (ok true)
  )
)

;; Emergency Functions
(define-public (emergency-recovery (source principal) (destination principal) (quantity uint))
  (begin
    (asserts! (is-registry-admin) err-admin-only)
    (asserts! (var-get registry-locked) err-registry-locked)
    (asserts! (and (> quantity u0) (<= quantity maximum-value)) err-invalid-quantity)
    (asserts! (and (not (is-eq source (as-contract tx-sender))) 
                   (not (is-eq source 'SP000000000000000000002Q6VF78))) err-invalid-receiver)
    (asserts! (and (not (is-eq destination (as-contract tx-sender))) 
                   (not (is-eq destination 'SP000000000000000000002Q6VF78))) err-invalid-receiver)
    (try! (execute-transfer source destination quantity))
    (print {action: "emergency-recovery", source: source, destination: destination, quantity: quantity})
    (ok true)
  )
)