;; title: peak-time-detector
;; version: 1.0.0
;; summary: Learns optimal hours for creative vs. administrative work
;; description: This contract tracks task completions and analyzes patterns to determine
;;              peak productivity windows for different types of work.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-task (err u101))
(define-constant err-invalid-hour (err u102))
(define-constant err-no-data (err u103))
(define-constant err-unauthorized (err u104))

;; Task type constants
(define-constant TASK-TYPE-CREATIVE u1)
(define-constant TASK-TYPE-ADMINISTRATIVE u2)

;; Hour range: 0-23
(define-constant MIN-HOUR u0)
(define-constant MAX-HOUR u23)

;; Data Variables
(define-data-var total-tasks-tracked uint u0)
(define-data-var total-users uint u0)

;; Data Maps

;; Track task completions by user, hour, and task type
(define-map task-completions
  {
    user: principal,
    hour: uint,
    task-type: uint
  }
  {
    count: uint,
    total-productivity-score: uint,
    average-duration: uint
  }
)

;; Track user registration
(define-map user-registry
  { user: principal }
  {
    registered-at: uint,
    total-tasks: uint,
    creative-tasks: uint,
    admin-tasks: uint
  }
)

;; Track peak hours for each user and task type
(define-map user-peak-hours
  {
    user: principal,
    task-type: uint
  }
  {
    peak-hour: uint,
    peak-score: uint,
    last-updated: uint
  }
)

;; Store hourly productivity patterns
(define-map hourly-patterns
  {
    user: principal,
    hour: uint
  }
  {
    creative-productivity: uint,
    admin-productivity: uint,
    total-sessions: uint
  }
)

;; Private Functions

;; Validate hour is within range
(define-private (is-valid-hour (hour uint))
  (and (>= hour MIN-HOUR) (<= hour MAX-HOUR))
)

;; Validate task type
(define-private (is-valid-task-type (task-type uint))
  (or (is-eq task-type TASK-TYPE-CREATIVE)
      (is-eq task-type TASK-TYPE-ADMINISTRATIVE))
)

;; Calculate productivity score based on duration and completion
(define-private (calculate-productivity-score (duration uint) (quality uint))
  ;; Score = quality * 10 - (duration / 10)
  ;; Higher quality and lower duration = higher score
  (if (> duration u0)
    (let ((base-score (* quality u10)))
      (if (> base-score (/ duration u10))
        (- base-score (/ duration u10))
        u1
      )
    )
    (* quality u10)
  )
)

;; Update user peak hours after new data
(define-private (update-peak-hours (user principal) (task-type uint) (hour uint) (score uint))
  (let
    (
      (current-peak (map-get? user-peak-hours { user: user, task-type: task-type }))
    )
    (match current-peak
      peak-data
      ;; Update if new score is higher
      (if (> score (get peak-score peak-data))
        (map-set user-peak-hours
          { user: user, task-type: task-type }
          {
            peak-hour: hour,
            peak-score: score,
            last-updated: stacks-block-height
          }
        )
        true
      )
      ;; First entry for this user and task type
      (map-set user-peak-hours
        { user: user, task-type: task-type }
        {
          peak-hour: hour,
          peak-score: score,
          last-updated: stacks-block-height
        }
      )
    )
  )
)

;; Public Functions

;; Register a new user
(define-public (register-user)
  (let
    (
      (user tx-sender)
      (existing-user (map-get? user-registry { user: user }))
    )
    (match existing-user
      user-data (ok false) ;; Already registered
      (begin
        (map-set user-registry
          { user: user }
          {
            registered-at: stacks-block-height,
            total-tasks: u0,
            creative-tasks: u0,
            admin-tasks: u0
          }
        )
        (var-set total-users (+ (var-get total-users) u1))
        (ok true)
      )
    )
  )
)

;; Log a completed task
(define-public (log-task-completion (hour uint) (task-type uint) (duration uint) (quality-rating uint))
  (let
    (
      (user tx-sender)
      (productivity-score (calculate-productivity-score duration quality-rating))
      (completion-key { user: user, hour: hour, task-type: task-type })
      (existing-completion (map-get? task-completions completion-key))
    )
    ;; Validate inputs
    (asserts! (is-valid-hour hour) err-invalid-hour)
    (asserts! (is-valid-task-type task-type) err-invalid-task)
    
    ;; Update or create task completion record
    (match existing-completion
      completion-data
      (let
        (
          (new-count (+ (get count completion-data) u1))
          (new-total-score (+ (get total-productivity-score completion-data) productivity-score))
          (new-avg-duration (/ (+ (* (get average-duration completion-data) (get count completion-data)) duration) new-count))
        )
        (map-set task-completions
          completion-key
          {
            count: new-count,
            total-productivity-score: new-total-score,
            average-duration: new-avg-duration
          }
        )
      )
      (map-set task-completions
        completion-key
        {
          count: u1,
          total-productivity-score: productivity-score,
          average-duration: duration
        }
      )
    )
    
    ;; Update hourly patterns
    (let
      (
        (pattern-key { user: user, hour: hour })
        (existing-pattern (map-get? hourly-patterns pattern-key))
      )
      (match existing-pattern
        pattern-data
        (if (is-eq task-type TASK-TYPE-CREATIVE)
          (map-set hourly-patterns
            pattern-key
            {
              creative-productivity: (+ (get creative-productivity pattern-data) productivity-score),
              admin-productivity: (get admin-productivity pattern-data),
              total-sessions: (+ (get total-sessions pattern-data) u1)
            }
          )
          (map-set hourly-patterns
            pattern-key
            {
              creative-productivity: (get creative-productivity pattern-data),
              admin-productivity: (+ (get admin-productivity pattern-data) productivity-score),
              total-sessions: (+ (get total-sessions pattern-data) u1)
            }
          )
        )
        (if (is-eq task-type TASK-TYPE-CREATIVE)
          (map-set hourly-patterns
            pattern-key
            {
              creative-productivity: productivity-score,
              admin-productivity: u0,
              total-sessions: u1
            }
          )
          (map-set hourly-patterns
            pattern-key
            {
              creative-productivity: u0,
              admin-productivity: productivity-score,
              total-sessions: u1
            }
          )
        )
      )
    )
    
    ;; Update user registry
    (let
      (
        (user-data (unwrap! (map-get? user-registry { user: user }) err-unauthorized))
      )
      (map-set user-registry
        { user: user }
        {
          registered-at: (get registered-at user-data),
          total-tasks: (+ (get total-tasks user-data) u1),
          creative-tasks: (if (is-eq task-type TASK-TYPE-CREATIVE)
                            (+ (get creative-tasks user-data) u1)
                            (get creative-tasks user-data)),
          admin-tasks: (if (is-eq task-type TASK-TYPE-ADMINISTRATIVE)
                         (+ (get admin-tasks user-data) u1)
                         (get admin-tasks user-data))
        }
      )
    )
    
    ;; Update peak hours
    (update-peak-hours user task-type hour productivity-score)
    
    ;; Increment total tasks tracked
    (var-set total-tasks-tracked (+ (var-get total-tasks-tracked) u1))
    
    (ok productivity-score)
  )
)

;; Read-Only Functions

;; Get peak hour for a user and task type
(define-read-only (get-peak-hour (user principal) (task-type uint))
  (ok (map-get? user-peak-hours { user: user, task-type: task-type }))
)

;; Get task completion stats
(define-read-only (get-task-stats (user principal) (hour uint) (task-type uint))
  (ok (map-get? task-completions { user: user, hour: hour, task-type: task-type }))
)

;; Get hourly productivity pattern
(define-read-only (get-hourly-pattern (user principal) (hour uint))
  (ok (map-get? hourly-patterns { user: user, hour: hour }))
)

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (ok (map-get? user-registry { user: user }))
)

;; Get total statistics
(define-read-only (get-total-stats)
  (ok {
    total-tasks: (var-get total-tasks-tracked),
    total-users: (var-get total-users)
  })
)

;; Check if user is registered
(define-read-only (is-user-registered (user principal))
  (ok (is-some (map-get? user-registry { user: user })))
)

;; Get average productivity for a specific hour and task type across all sessions
(define-read-only (get-average-productivity (user principal) (hour uint) (task-type uint))
  (let
    (
      (stats (map-get? task-completions { user: user, hour: hour, task-type: task-type }))
    )
    (match stats
      data
      (ok (/ (get total-productivity-score data) (get count data)))
      err-no-data
    )
  )
)
