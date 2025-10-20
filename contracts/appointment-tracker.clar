;; title: appointment-tracker
;; version: 1.0.0
;; summary: Smart contract for scheduling and tracking vet appointments and medication reminders
;; description: This contract manages veterinary appointments, medication schedules, and health tracking for pets

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u200))
(define-constant ERR-APPOINTMENT-NOT-FOUND (err u201))
(define-constant ERR-MEDICATION-NOT-FOUND (err u202))
(define-constant ERR-INVALID-INPUT (err u203))
(define-constant ERR-INVALID-DATE (err u204))
(define-constant ERR-APPOINTMENT-PAST (err u205))

;; Appointment types
(define-constant APPOINTMENT-CHECKUP u1)
(define-constant APPOINTMENT-VACCINATION u2)
(define-constant APPOINTMENT-SURGERY u3)
(define-constant APPOINTMENT-EMERGENCY u4)
(define-constant APPOINTMENT-DENTAL u5)
(define-constant APPOINTMENT-GROOMING u6)
(define-constant APPOINTMENT-OTHER u7)

;; Appointment statuses
(define-constant STATUS-SCHEDULED u1)
(define-constant STATUS-COMPLETED u2)
(define-constant STATUS-CANCELLED u3)
(define-constant STATUS-RESCHEDULED u4)
(define-constant STATUS-NO-SHOW u5)

;; Medication frequencies
(define-constant FREQUENCY-ONCE u1)
(define-constant FREQUENCY-DAILY u2)
(define-constant FREQUENCY-WEEKLY u3)
(define-constant FREQUENCY-MONTHLY u4)
(define-constant FREQUENCY-AS-NEEDED u5)

;; data vars
(define-data-var appointment-counter uint u0)
(define-data-var medication-counter uint u0)
(define-data-var reminder-counter uint u0)

;; data maps
;; Appointment records
(define-map appointments
    { appointment-id: uint }
    {
        pet-id: uint,
        appointment-type: uint,
        title: (string-ascii 100),
        description: (string-ascii 500),
        scheduled-date: uint,
        scheduled-time: uint,
        duration-minutes: uint,
        veterinarian: (string-ascii 100),
        clinic-name: (string-ascii 100),
        clinic-address: (string-ascii 200),
        status: uint,
        owner: principal,
        created-at: uint,
        updated-at: uint,
        notes: (string-ascii 1000)
    }
)

;; Pet appointment mapping
(define-map pet-appointments
    { pet-id: uint, appointment-id: uint }
    { appointment-id: uint }
)

;; Medication schedules
(define-map medication-schedules
    { medication-id: uint }
    {
        pet-id: uint,
        medication-name: (string-ascii 100),
        dosage: (string-ascii 50),
        frequency: uint,
        start-date: uint,
        end-date: uint,
        instructions: (string-ascii 500),
        prescribing-vet: (string-ascii 100),
        is-active: bool,
        owner: principal,
        created-at: uint,
        notes: (string-ascii 500)
    }
)

;; Pet medication mapping
(define-map pet-medications
    { pet-id: uint, medication-id: uint }
    { medication-id: uint }
)

;; Medication reminders
(define-map medication-reminders
    { reminder-id: uint }
    {
        medication-id: uint,
        pet-id: uint,
        reminder-date: uint,
        reminder-time: uint,
        is-taken: bool,
        taken-at: uint,
        notes: (string-ascii 200),
        owner: principal
    }
)

;; Appointment history for quick lookups
(define-map appointment-history
    { pet-id: uint, year: uint, month: uint }
    {
        total-appointments: uint,
        completed-appointments: uint,
        cancelled-appointments: uint,
        last-updated: uint
    }
)

;; public functions
;; Schedule a new appointment
(define-public (schedule-appointment
    (pet-id uint)
    (appointment-type uint)
    (title (string-ascii 100))
    (description (string-ascii 500))
    (scheduled-date uint)
    (scheduled-time uint)
    (duration-minutes uint)
    (veterinarian (string-ascii 100))
    (clinic-name (string-ascii 100))
    (clinic-address (string-ascii 200))
    (notes (string-ascii 1000))
)
    (let
        (
            (new-appointment-id (+ (var-get appointment-counter) u1))
            (current-block burn-block-height)
        )
        ;; Validate input
        (asserts! (> (len title) u0) ERR-INVALID-INPUT)
        (asserts! (and (>= appointment-type u1) (<= appointment-type u7)) ERR-INVALID-INPUT)
        (asserts! (> scheduled-date current-block) ERR-APPOINTMENT-PAST)
        (asserts! (<= duration-minutes u480) ERR-INVALID-INPUT) ;; Max 8 hours
        
        ;; Store appointment
        (map-set appointments
            { appointment-id: new-appointment-id }
            {
                pet-id: pet-id,
                appointment-type: appointment-type,
                title: title,
                description: description,
                scheduled-date: scheduled-date,
                scheduled-time: scheduled-time,
                duration-minutes: duration-minutes,
                veterinarian: veterinarian,
                clinic-name: clinic-name,
                clinic-address: clinic-address,
                status: STATUS-SCHEDULED,
                owner: tx-sender,
                created-at: current-block,
                updated-at: current-block,
                notes: notes
            }
        )
        
        ;; Create pet-appointment mapping
        (map-set pet-appointments
            { pet-id: pet-id, appointment-id: new-appointment-id }
            { appointment-id: new-appointment-id }
        )
        
        ;; Update appointment history
        (update-appointment-history pet-id scheduled-date "schedule")
        
        ;; Update counter
        (var-set appointment-counter new-appointment-id)
        
        (ok new-appointment-id)
    )
)

;; Update appointment status
(define-public (update-appointment-status (appointment-id uint) (new-status uint) (notes (string-ascii 1000)))
    (let
        (
            (appointment-info (unwrap! (map-get? appointments { appointment-id: appointment-id }) ERR-APPOINTMENT-NOT-FOUND))
            (current-block burn-block-height)
        )
        ;; Verify ownership
        (asserts! (is-eq (get owner appointment-info) tx-sender) ERR-UNAUTHORIZED)
        
        ;; Validate status
        (asserts! (and (>= new-status u1) (<= new-status u5)) ERR-INVALID-INPUT)
        
        ;; Update appointment
        (map-set appointments
            { appointment-id: appointment-id }
            (merge appointment-info {
                status: new-status,
                updated-at: current-block,
                notes: notes
            })
        )
        
        ;; Update history based on status change
        (if (is-eq new-status STATUS-COMPLETED)
            (update-appointment-history (get pet-id appointment-info) (get scheduled-date appointment-info) "complete")
            (if (is-eq new-status STATUS-CANCELLED)
                (update-appointment-history (get pet-id appointment-info) (get scheduled-date appointment-info) "cancel")
                true
            )
        )
        
        (ok true)
    )
)

;; Add medication schedule
(define-public (add-medication-schedule
    (pet-id uint)
    (medication-name (string-ascii 100))
    (dosage (string-ascii 50))
    (frequency uint)
    (start-date uint)
    (end-date uint)
    (instructions (string-ascii 500))
    (prescribing-vet (string-ascii 100))
    (notes (string-ascii 500))
)
    (let
        (
            (new-medication-id (+ (var-get medication-counter) u1))
            (current-block burn-block-height)
        )
        ;; Validate input
        (asserts! (> (len medication-name) u0) ERR-INVALID-INPUT)
        (asserts! (> (len dosage) u0) ERR-INVALID-INPUT)
        (asserts! (and (>= frequency u1) (<= frequency u5)) ERR-INVALID-INPUT)
        (asserts! (< start-date end-date) ERR-INVALID-DATE)
        
        ;; Store medication schedule
        (map-set medication-schedules
            { medication-id: new-medication-id }
            {
                pet-id: pet-id,
                medication-name: medication-name,
                dosage: dosage,
                frequency: frequency,
                start-date: start-date,
                end-date: end-date,
                instructions: instructions,
                prescribing-vet: prescribing-vet,
                is-active: true,
                owner: tx-sender,
                created-at: current-block,
                notes: notes
            }
        )
        
        ;; Create pet-medication mapping
        (map-set pet-medications
            { pet-id: pet-id, medication-id: new-medication-id }
            { medication-id: new-medication-id }
        )
        
        ;; Update counter
        (var-set medication-counter new-medication-id)
        
        (ok new-medication-id)
    )
)

;; Create medication reminder
(define-public (create-medication-reminder (medication-id uint) (reminder-date uint) (reminder-time uint))
    (let
        (
            (medication-info (unwrap! (map-get? medication-schedules { medication-id: medication-id }) ERR-MEDICATION-NOT-FOUND))
            (new-reminder-id (+ (var-get reminder-counter) u1))
        )
        ;; Verify ownership
        (asserts! (is-eq (get owner medication-info) tx-sender) ERR-UNAUTHORIZED)
        
        ;; Validate reminder date is within medication period
        (asserts! (and (>= reminder-date (get start-date medication-info)) (<= reminder-date (get end-date medication-info))) ERR-INVALID-DATE)
        
        ;; Create reminder
        (map-set medication-reminders
            { reminder-id: new-reminder-id }
            {
                medication-id: medication-id,
                pet-id: (get pet-id medication-info),
                reminder-date: reminder-date,
                reminder-time: reminder-time,
                is-taken: false,
                taken-at: u0,
                notes: "",
                owner: tx-sender
            }
        )
        
        ;; Update counter
        (var-set reminder-counter new-reminder-id)
        
        (ok new-reminder-id)
    )
)

;; Mark medication as taken
(define-public (mark-medication-taken (reminder-id uint) (notes (string-ascii 200)))
    (let
        (
            (reminder-info (unwrap! (map-get? medication-reminders { reminder-id: reminder-id }) ERR-APPOINTMENT-NOT-FOUND))
            (current-block burn-block-height)
        )
        ;; Verify ownership
        (asserts! (is-eq (get owner reminder-info) tx-sender) ERR-UNAUTHORIZED)
        
        ;; Update reminder
        (map-set medication-reminders
            { reminder-id: reminder-id }
            (merge reminder-info {
                is-taken: true,
                taken-at: current-block,
                notes: notes
            })
        )
        
        (ok true)
    )
)

;; read only functions
;; Get appointment information
(define-read-only (get-appointment-info (appointment-id uint))
    (map-get? appointments { appointment-id: appointment-id })
)

;; Get medication schedule information
(define-read-only (get-medication-info (medication-id uint))
    (map-get? medication-schedules { medication-id: medication-id })
)

;; Get medication reminder information
(define-read-only (get-reminder-info (reminder-id uint))
    (map-get? medication-reminders { reminder-id: reminder-id })
)

;; Get appointment history summary
(define-read-only (get-appointment-history (pet-id uint) (year uint) (month uint))
    (map-get? appointment-history { pet-id: pet-id, year: year, month: month })
)

;; Get appointment status name
(define-read-only (get-appointment-status-name (status uint))
    (if (is-eq status STATUS-SCHEDULED)
        "Scheduled"
        (if (is-eq status STATUS-COMPLETED)
            "Completed"
            (if (is-eq status STATUS-CANCELLED)
                "Cancelled"
                (if (is-eq status STATUS-RESCHEDULED)
                    "Rescheduled"
                    "No Show"
                )
            )
        )
    )
)

;; Get appointment type name
(define-read-only (get-appointment-type-name (appointment-type uint))
    (if (is-eq appointment-type APPOINTMENT-CHECKUP)
        "Checkup"
        (if (is-eq appointment-type APPOINTMENT-VACCINATION)
            "Vaccination"
            (if (is-eq appointment-type APPOINTMENT-SURGERY)
                "Surgery"
                (if (is-eq appointment-type APPOINTMENT-EMERGENCY)
                    "Emergency"
                    (if (is-eq appointment-type APPOINTMENT-DENTAL)
                        "Dental"
                        (if (is-eq appointment-type APPOINTMENT-GROOMING)
                            "Grooming"
                            "Other"
                        )
                    )
                )
            )
        )
    )
)

;; Get current counters
(define-read-only (get-counters)
    {
        appointment-counter: (var-get appointment-counter),
        medication-counter: (var-get medication-counter),
        reminder-counter: (var-get reminder-counter)
    }
)

;; private functions
;; Update appointment history statistics
(define-private (update-appointment-history (pet-id uint) (appointment-date uint) (action (string-ascii 10)))
    (let
        (
            (year (/ appointment-date u52560)) ;; Approximate blocks per year
            (month (/ (mod appointment-date u52560) u4380)) ;; Approximate blocks per month
            (current-history (default-to
                {
                    total-appointments: u0,
                    completed-appointments: u0,
                    cancelled-appointments: u0,
                    last-updated: u0
                }
                (map-get? appointment-history { pet-id: pet-id, year: year, month: month })
            ))
        )
        (map-set appointment-history
            { pet-id: pet-id, year: year, month: month }
            {
                total-appointments: (if (is-eq action "schedule")
                                       (+ (get total-appointments current-history) u1)
                                       (get total-appointments current-history)),
                completed-appointments: (if (is-eq action "complete")
                                           (+ (get completed-appointments current-history) u1)
                                           (get completed-appointments current-history)),
                cancelled-appointments: (if (is-eq action "cancel")
                                           (+ (get cancelled-appointments current-history) u1)
                                           (get cancelled-appointments current-history)),
                last-updated: burn-block-height
            }
        )
    )
)
