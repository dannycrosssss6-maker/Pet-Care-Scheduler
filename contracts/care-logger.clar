;; title: care-logger
;; version: 1.0.0
;; summary: Smart contract for logging daily pet activities like feeding, walks, and playtime
;; description: This contract manages pet registration and activity logging for comprehensive pet care tracking

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-PET-NOT-FOUND (err u101))
(define-constant ERR-ACTIVITY-NOT-FOUND (err u102))
(define-constant ERR-INVALID-INPUT (err u103))
(define-constant ERR-PET-ALREADY-EXISTS (err u104))

;; Activity types
(define-constant ACTIVITY-FEEDING u1)
(define-constant ACTIVITY-WALKING u2)
(define-constant ACTIVITY-PLAYING u3)
(define-constant ACTIVITY-GROOMING u4)
(define-constant ACTIVITY-SLEEPING u5)
(define-constant ACTIVITY-TRAINING u6)
(define-constant ACTIVITY-MEDICATION u7)
(define-constant ACTIVITY-OTHER u8)

;; data vars
(define-data-var pet-counter uint u0)
(define-data-var activity-counter uint u0)

;; data maps
;; Pet registry - stores pet information
(define-map pets
    { pet-id: uint }
    {
        name: (string-ascii 50),
        species: (string-ascii 30),
        breed: (string-ascii 50),
        age: uint,
        owner: principal,
        created-at: uint,
        is-active: bool
    }
)

;; Pet ownership mapping
(define-map pet-owners
    { owner: principal, pet-id: uint }
    { pet-id: uint }
)

;; Activity logs - stores all pet activities
(define-map activity-logs
    { activity-id: uint }
    {
        pet-id: uint,
        activity-type: uint,
        description: (string-ascii 200),
        duration-minutes: uint,
        logged-at: uint,
        logged-by: principal,
        notes: (string-ascii 500)
    }
)

;; Pet activity mapping for quick lookups
(define-map pet-activities
    { pet-id: uint, activity-id: uint }
    { activity-id: uint }
)

;; Daily activity summary
(define-map daily-summaries
    { pet-id: uint, date: uint }
    {
        feeding-count: uint,
        walking-count: uint,
        playing-count: uint,
        total-activities: uint,
        last-updated: uint
    }
)

;; public functions
;; Register a new pet
(define-public (register-pet (name (string-ascii 50)) (species (string-ascii 30)) (breed (string-ascii 50)) (age uint))
    (let
        (
            (new-pet-id (+ (var-get pet-counter) u1))
            (current-block burn-block-height)
        )
        ;; Validate input
        (asserts! (> (len name) u0) ERR-INVALID-INPUT)
        (asserts! (> (len species) u0) ERR-INVALID-INPUT)
        (asserts! (<= age u50) ERR-INVALID-INPUT)
        
        ;; Store pet information
        (map-set pets
            { pet-id: new-pet-id }
            {
                name: name,
                species: species,
                breed: breed,
                age: age,
                owner: tx-sender,
                created-at: current-block,
                is-active: true
            }
        )
        
        ;; Create ownership mapping
        (map-set pet-owners
            { owner: tx-sender, pet-id: new-pet-id }
            { pet-id: new-pet-id }
        )
        
        ;; Update counter
        (var-set pet-counter new-pet-id)
        
        (ok new-pet-id)
    )
)

;; Log a pet activity
(define-public (log-activity (pet-id uint) (activity-type uint) (description (string-ascii 200)) (duration-minutes uint) (notes (string-ascii 500)))
    (let
        (
            (pet-info (unwrap! (map-get? pets { pet-id: pet-id }) ERR-PET-NOT-FOUND))
            (new-activity-id (+ (var-get activity-counter) u1))
            (current-block burn-block-height)
            (today (/ current-block u144)) ;; Approximate daily blocks
        )
        ;; Verify pet ownership
        (asserts! (is-eq (get owner pet-info) tx-sender) ERR-UNAUTHORIZED)
        
        ;; Validate activity type
        (asserts! (and (>= activity-type u1) (<= activity-type u8)) ERR-INVALID-INPUT)
        
        ;; Validate duration
        (asserts! (<= duration-minutes u1440) ERR-INVALID-INPUT) ;; Max 24 hours
        
        ;; Store activity log
        (map-set activity-logs
            { activity-id: new-activity-id }
            {
                pet-id: pet-id,
                activity-type: activity-type,
                description: description,
                duration-minutes: duration-minutes,
                logged-at: current-block,
                logged-by: tx-sender,
                notes: notes
            }
        )
        
        ;; Create pet-activity mapping
        (map-set pet-activities
            { pet-id: pet-id, activity-id: new-activity-id }
            { activity-id: new-activity-id }
        )
        
        ;; Update daily summary
        (update-daily-summary pet-id activity-type today)
        
        ;; Update counter
        (var-set activity-counter new-activity-id)
        
        (ok new-activity-id)
    )
)

;; Update pet information
(define-public (update-pet-info (pet-id uint) (name (string-ascii 50)) (age uint))
    (let
        (
            (pet-info (unwrap! (map-get? pets { pet-id: pet-id }) ERR-PET-NOT-FOUND))
        )
        ;; Verify ownership
        (asserts! (is-eq (get owner pet-info) tx-sender) ERR-UNAUTHORIZED)
        
        ;; Validate input
        (asserts! (> (len name) u0) ERR-INVALID-INPUT)
        (asserts! (<= age u50) ERR-INVALID-INPUT)
        
        ;; Update pet info
        (map-set pets
            { pet-id: pet-id }
            (merge pet-info { name: name, age: age })
        )
        
        (ok true)
    )
)

;; Deactivate a pet (soft delete)
(define-public (deactivate-pet (pet-id uint))
    (let
        (
            (pet-info (unwrap! (map-get? pets { pet-id: pet-id }) ERR-PET-NOT-FOUND))
        )
        ;; Verify ownership
        (asserts! (is-eq (get owner pet-info) tx-sender) ERR-UNAUTHORIZED)
        
        ;; Deactivate pet
        (map-set pets
            { pet-id: pet-id }
            (merge pet-info { is-active: false })
        )
        
        (ok true)
    )
)

;; read only functions
;; Get pet information
(define-read-only (get-pet-info (pet-id uint))
    (map-get? pets { pet-id: pet-id })
)

;; Get activity information
(define-read-only (get-activity-info (activity-id uint))
    (map-get? activity-logs { activity-id: activity-id })
)

;; Get daily summary for a pet
(define-read-only (get-daily-summary (pet-id uint) (date uint))
    (map-get? daily-summaries { pet-id: pet-id, date: date })
)

;; Check if user owns a pet
(define-read-only (is-pet-owner (owner principal) (pet-id uint))
    (is-some (map-get? pet-owners { owner: owner, pet-id: pet-id }))
)

;; Get current counters
(define-read-only (get-counters)
    {
        pet-counter: (var-get pet-counter),
        activity-counter: (var-get activity-counter)
    }
)

;; Get activity type name
(define-read-only (get-activity-type-name (activity-type uint))
    (if (is-eq activity-type ACTIVITY-FEEDING)
        "Feeding"
        (if (is-eq activity-type ACTIVITY-WALKING)
            "Walking"
            (if (is-eq activity-type ACTIVITY-PLAYING)
                "Playing"
                (if (is-eq activity-type ACTIVITY-GROOMING)
                    "Grooming"
                    (if (is-eq activity-type ACTIVITY-SLEEPING)
                        "Sleeping"
                        (if (is-eq activity-type ACTIVITY-TRAINING)
                            "Training"
                            (if (is-eq activity-type ACTIVITY-MEDICATION)
                                "Medication"
                                "Other"
                            )
                        )
                    )
                )
            )
        )
    )
)

;; private functions
;; Update daily activity summary
(define-private (update-daily-summary (pet-id uint) (activity-type uint) (date uint))
    (let
        (
            (current-summary (default-to
                {
                    feeding-count: u0,
                    walking-count: u0,
                    playing-count: u0,
                    total-activities: u0,
                    last-updated: u0
                }
                (map-get? daily-summaries { pet-id: pet-id, date: date })
            ))
        )
        (map-set daily-summaries
            { pet-id: pet-id, date: date }
            {
                feeding-count: (if (is-eq activity-type ACTIVITY-FEEDING)
                                  (+ (get feeding-count current-summary) u1)
                                  (get feeding-count current-summary)),
                walking-count: (if (is-eq activity-type ACTIVITY-WALKING)
                                  (+ (get walking-count current-summary) u1)
                                  (get walking-count current-summary)),
                playing-count: (if (is-eq activity-type ACTIVITY-PLAYING)
                                  (+ (get playing-count current-summary) u1)
                                  (get playing-count current-summary)),
                total-activities: (+ (get total-activities current-summary) u1),
                last-updated: burn-block-height
            }
        )
    )
)
