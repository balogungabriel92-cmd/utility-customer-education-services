
;; Energy Literacy Smart Contract
;; Engagement platform for utility customer education services
;; Manages conservation programs, customer engagement, and behavior incentives

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-PROGRAM (err u101))
(define-constant ERR-PROGRAM-EXISTS (err u102))
(define-constant ERR-NOT-ENROLLED (err u103))
(define-constant ERR-INVALID-SCORE (err u104))

;; data vars
(define-data-var total-programs uint u0)
(define-data-var total-customers uint u0)

;; data maps
(define-map programs
  { program-id: uint }
  {
    name: (string-ascii 100),
    description: (string-ascii 256),
    energy-saved: uint,
    participants: uint,
    active: bool
  }
)

(define-map customer-enrollments
  { customer: principal, program-id: uint }
  {
    enrollment-block: uint,
    completion-score: uint,
    conservation-credits: uint
  }
)

(define-map conservation-messages
  { message-id: uint }
  {
    content: (string-ascii 256),
    category: (string-ascii 50),
    timestamp: uint
  }
)

(define-map customer-registry
  { customer: principal }
  {
    programs-completed: uint,
    total-credits: uint,
    engagement-level: (string-ascii 20)
  }
)

;; public functions
(define-public (create-education-program (name (string-ascii 100)) (description (string-ascii 256)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (let ((program-id (var-get total-programs)))
      (map-set programs
        { program-id: program-id }
        {
          name: name,
          description: description,
          energy-saved: u0,
          participants: u0,
          active: true
        }
      )
      (var-set total-programs (+ program-id u1))
      (ok program-id)
    )
  )
)

(define-public (enroll-customer (program-id uint))
  (begin
    (asserts! (is-some (map-get? programs { program-id: program-id })) ERR-INVALID-PROGRAM)
    (let ((customer-data (map-get? customer-registry { customer: tx-sender })))
      (map-set customer-enrollments
        { customer: tx-sender, program-id: program-id }
        {
          enrollment-block: u0,
          completion-score: u0,
          conservation-credits: u0
        }
      )
      (match customer-data
        customer-info
          (map-set customer-registry
            { customer: tx-sender }
            {
              programs-completed: (get programs-completed customer-info),
              total-credits: (get total-credits customer-info),
              engagement-level: (get engagement-level customer-info)
            }
          )
        (map-set customer-registry
          { customer: tx-sender }
          {
            programs-completed: u0,
            total-credits: u0,
            engagement-level: "new"
          }
        )
      )
      (ok true)
    )
  )
)

(define-public (record-conservation-behavior (program-id uint) (energy-saved uint) (completion-score uint))
  (begin
    (asserts! (is-some (map-get? customer-enrollments { customer: tx-sender, program-id: program-id })) ERR-NOT-ENROLLED)
    (asserts! (and (>= completion-score u0) (<= completion-score u100)) ERR-INVALID-SCORE)
    (let ((conservation-credits (/ energy-saved u10)))
      (map-set customer-enrollments
        { customer: tx-sender, program-id: program-id }
        {
          enrollment-block: u0,
          completion-score: completion-score,
          conservation-credits: conservation-credits
        }
      )
      (ok conservation-credits)
    )
  )
)

(define-public (post-conservation-message (content (string-ascii 256)) (category (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (let ((message-id (var-get total-programs)))
      (map-set conservation-messages
        { message-id: message-id }
        {
          content: content,
          category: category,
          timestamp: u0
        }
      )
      (ok message-id)
    )
  )
)

;; read only functions
(define-read-only (get-program (program-id uint))
  (map-get? programs { program-id: program-id })
)

(define-read-only (get-customer-enrollment (customer principal) (program-id uint))
  (map-get? customer-enrollments { customer: customer, program-id: program-id })
)

(define-read-only (get-customer-profile (customer principal))
  (map-get? customer-registry { customer: customer })
)

(define-read-only (get-total-programs)
  (var-get total-programs)
)

(define-read-only (get-conservation-message (message-id uint))
  (map-get? conservation-messages { message-id: message-id })
)

