
;; title: InsuranceAssessor
;; version: 1.0.0
;; summary: Address reputation system smart contract for insurance claim assessor credibility scoring
;; description: This contract manages credibility scores for insurance assessors based on their performance,
;;              feedback from insurance companies, and claim assessment accuracy.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_NOT_FOUND (err u404))
(define-constant ERR_INVALID_SCORE (err u400))
(define-constant ERR_ALREADY_EXISTS (err u409))
(define-constant ERR_INVALID_PARAMETERS (err u422))

;; Score range constants
(define-constant MIN_SCORE u0)
(define-constant MAX_SCORE u100)
(define-constant INITIAL_SCORE u50)

;; data vars
;;
(define-data-var contract-admin principal CONTRACT_OWNER)
(define-data-var total-assessors uint u0)

;; data maps
;;
;; Main assessor profile storage
(define-map assessors
  { assessor: principal }
  {
    credibility-score: uint,
    total-assessments: uint,
    successful-assessments: uint,
    registration-block: uint,
    is-active: bool,
    specialization: (string-ascii 50)
  }
)

;; Insurance company ratings for assessors
(define-map company-ratings
  { assessor: principal, company: principal }
  {
    rating: uint,
    total-claims-handled: uint,
    last-updated: uint
  }
)

;; Track authorized insurance companies
(define-map authorized-companies
  { company: principal }
  { authorized: bool, registration-block: uint }
)

;; Assessment history for transparency
(define-map assessment-history
  { assessment-id: uint }
  {
    assessor: principal,
    company: principal,
    claim-amount: uint,
    assessment-result: (string-ascii 20),
    timestamp: uint
  }
)

(define-data-var next-assessment-id uint u1)

;; public functions
;;

;; Register a new assessor
(define-public (register-assessor (specialization (string-ascii 50)))
  (let (
    (assessor tx-sender)
  )
    (asserts! (is-none (map-get? assessors { assessor: assessor })) ERR_ALREADY_EXISTS)
    (asserts! (> (len specialization) u0) ERR_INVALID_PARAMETERS)

    (map-set assessors
      { assessor: assessor }
      {
        credibility-score: INITIAL_SCORE,
        total-assessments: u0,
        successful-assessments: u0,
        registration-block: block-height,
        is-active: true,
        specialization: specialization
      }
    )

    (var-set total-assessors (+ (var-get total-assessors) u1))
    (ok true)
  )
)

;; Register an insurance company (only admin can do this)
(define-public (register-company (company principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? authorized-companies { company: company })) ERR_ALREADY_EXISTS)

    (map-set authorized-companies
      { company: company }
      { authorized: true, registration-block: block-height }
    )
    (ok true)
  )
)

;; Rate an assessor (only authorized companies can do this)
(define-public (rate-assessor (assessor principal) (rating uint) (claims-handled uint))
  (let (
    (company tx-sender)
    (current-rating (map-get? company-ratings { assessor: assessor, company: company }))
  )
    (asserts! (is-some (map-get? authorized-companies { company: company })) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? assessors { assessor: assessor })) ERR_NOT_FOUND)
    (asserts! (and (>= rating MIN_SCORE) (<= rating MAX_SCORE)) ERR_INVALID_SCORE)

    (map-set company-ratings
      { assessor: assessor, company: company }
      {
        rating: rating,
        total-claims-handled: claims-handled,
        last-updated: block-height
      }
    )

    ;; Update assessor's overall credibility score
    (try! (update-credibility-score assessor))
    (ok true)
  )
)

;; Record an assessment outcome
(define-public (record-assessment
  (assessor principal)
  (claim-amount uint)
  (assessment-result (string-ascii 20))
  (was-successful bool)
)
  (let (
    (company tx-sender)
    (assessment-id (var-get next-assessment-id))
    (assessor-data (unwrap! (map-get? assessors { assessor: assessor }) ERR_NOT_FOUND))
  )
    (asserts! (is-some (map-get? authorized-companies { company: company })) ERR_UNAUTHORIZED)
    (asserts! (> claim-amount u0) ERR_INVALID_PARAMETERS)

    ;; Record the assessment
    (map-set assessment-history
      { assessment-id: assessment-id }
      {
        assessor: assessor,
        company: company,
        claim-amount: claim-amount,
        assessment-result: assessment-result,
        timestamp: block-height
      }
    )

    ;; Update assessor statistics
    (map-set assessors
      { assessor: assessor }
      (merge assessor-data {
        total-assessments: (+ (get total-assessments assessor-data) u1),
        successful-assessments: (if was-successful
          (+ (get successful-assessments assessor-data) u1)
          (get successful-assessments assessor-data)
        )
      })
    )

    (var-set next-assessment-id (+ assessment-id u1))
    (try! (update-credibility-score assessor))
    (ok assessment-id)
  )
)

;; Deactivate an assessor (admin only)
(define-public (deactivate-assessor (assessor principal))
  (let (
    (assessor-data (unwrap! (map-get? assessors { assessor: assessor }) ERR_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_UNAUTHORIZED)

    (map-set assessors
      { assessor: assessor }
      (merge assessor-data { is-active: false })
    )
    (ok true)
  )
)

;; Update contract admin (current admin only)
(define-public (update-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_UNAUTHORIZED)
    (var-set contract-admin new-admin)
    (ok true)
  )
)

;; read only functions
;;

;; Get assessor profile
(define-read-only (get-assessor (assessor principal))
  (map-get? assessors { assessor: assessor })
)

;; Get company rating for a specific assessor
(define-read-only (get-company-rating (assessor principal) (company principal))
  (map-get? company-ratings { assessor: assessor, company: company })
)

;; Check if company is authorized
(define-read-only (is-authorized-company (company principal))
  (default-to false (get authorized (map-get? authorized-companies { company: company })))
)

;; Get assessment details
(define-read-only (get-assessment (assessment-id uint))
  (map-get? assessment-history { assessment-id: assessment-id })
)

;; Get total number of assessors
(define-read-only (get-total-assessors)
  (var-get total-assessors)
)

;; Get current contract admin
(define-read-only (get-admin)
  (var-get contract-admin)
)

;; Calculate success rate for an assessor
(define-read-only (get-success-rate (assessor principal))
  (match (map-get? assessors { assessor: assessor })
    assessor-data
    (let (
      (total (get total-assessments assessor-data))
      (successful (get successful-assessments assessor-data))
    )
      (if (> total u0)
        (some (/ (* successful u100) total))
        (some u0)
      )
    )
    none
  )
)

;; private functions
;;

;; Update credibility score based on various factors
(define-private (update-credibility-score (assessor principal))
  (let (
    (assessor-data (unwrap! (map-get? assessors { assessor: assessor }) ERR_NOT_FOUND))
    (success-rate (unwrap-panic (get-success-rate assessor)))
    (total-assessments (get total-assessments assessor-data))

    ;; Base score from success rate
    (base-score success-rate)

    ;; Experience bonus (max 20 points for 100+ assessments)
    (experience-bonus (if (>= total-assessments u100) u20
                      (if (>= total-assessments u50) u15
                      (if (>= total-assessments u20) u10
                      (if (>= total-assessments u10) u5 u0)))))

    ;; Calculate final score (capped at MAX_SCORE)
    (new-score (min (+ base-score experience-bonus) MAX_SCORE))
  )
    (map-set assessors
      { assessor: assessor }
      (merge assessor-data { credibility-score: new-score })
    )
    (ok new-score)
  )
)

;; Helper function to get minimum of two values
(define-private (min (a uint) (b uint))
  (if (<= a b) a b)
)
