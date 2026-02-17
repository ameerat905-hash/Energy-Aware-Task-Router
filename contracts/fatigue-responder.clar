;; title: fatigue-responder
;; version: 1.0.0
;; summary: Suggests breaks or task swaps when productivity drops
;; description: This contract monitors continuous work duration and task performance,
;;              detecting fatigue patterns and providing actionable recommendations.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-session (err u201))
(define-constant err-session-not-found (err u202))
(define-constant err-invalid-performance (err u203))
(define-constant err-unauthorized (err u204))

;; Fatigue thresholds
(define-constant FATIGUE-THRESHOLD u60) ;; 60% drop indicates fatigue
(define-constant MAX-CONTINUOUS-MINUTES u90) ;; Max 90 minutes continuous work
(define-constant BREAK-DURATION-SHORT u15) ;; 15 minute break
(define-constant BREAK-DURATION-LONG u30) ;; 30 minute break

;; Performance levels
(define-constant PERFORMANCE-EXCELLENT u5)
(define-constant PERFORMANCE-GOOD u4)
(define-constant PERFORMANCE-AVERAGE u3)
(define-constant PERFORMANCE-POOR u2)
(define-constant PERFORMANCE-EXHAUSTED u1)

;; Suggestion types
(define-constant SUGGESTION-BREAK u1)
(define-constant SUGGESTION-TASK-SWAP u2)
(define-constant SUGGESTION-CONTINUE u3)
(define-constant SUGGESTION-END-SESSION u4)

;; Data Variables
(define-data-var total-sessions-tracked uint u0)
(define-data-var total-breaks-suggested uint u0)
(define-data-var total-task-swaps-suggested uint u0)

;; Data Maps

;; Track active work sessions
(define-map active-sessions
  { user: principal }
  {
    session-id: uint,
    start-time: uint,
    last-activity: uint,
    continuous-minutes: uint,
    initial-performance: uint,
    current-performance: uint,
    task-type: uint,
    breaks-taken: uint
  }
)

;; Track historical sessions
(define-map session-history
  {
    user: principal,
    session-id: uint
  }
  {
    start-time: uint,
    end-time: uint,
    total-duration: uint,
    breaks-taken: uint,
    average-performance: uint,
    fatigue-detected: bool
  }
)

;; Track user fatigue patterns
(define-map user-fatigue-patterns
  { user: principal }
  {
    total-sessions: uint,
    fatigue-sessions: uint,
    average-session-duration: uint,
    total-breaks: uint,
    last-session-end: uint
  }
)

;; Track suggestions made
(define-map suggestion-log
  {
    user: principal,
    session-id: uint,
    timestamp: uint
  }
  {
    suggestion-type: uint,
    reason: (string-ascii 100),
    followed: bool
  }
)

;; Store break records
(define-map break-history
  {
    user: principal,
    session-id: uint,
    break-number: uint
  }
  {
    break-start: uint,
    break-duration: uint,
    performance-before: uint,
    performance-after: uint
  }
)

;; Private Functions

;; Calculate fatigue score based on performance drop
(define-private (calculate-fatigue-score (initial uint) (current uint))
  (if (>= initial current)
    (let ((drop (- initial current)))
      (* (/ drop initial) u100)
    )
    u0
  )
)

;; Determine if fatigue is detected
(define-private (is-fatigued (initial-performance uint) (current-performance uint))
  (>= (calculate-fatigue-score initial-performance current-performance) FATIGUE-THRESHOLD)
)

;; Calculate appropriate suggestion based on current state
(define-private (determine-suggestion (continuous-minutes uint) (fatigue-score uint) (breaks-taken uint))
  (if (>= continuous-minutes MAX-CONTINUOUS-MINUTES)
    SUGGESTION-END-SESSION
    (if (>= fatigue-score FATIGUE-THRESHOLD)
      (if (< breaks-taken u2)
        SUGGESTION-BREAK
        SUGGESTION-TASK-SWAP
      )
      SUGGESTION-CONTINUE
    )
  )
)

;; Get suggestion reason text
(define-private (get-suggestion-reason (suggestion-type uint) (fatigue-score uint) (continuous-minutes uint))
  (if (is-eq suggestion-type SUGGESTION-BREAK)
    "Performance drop detected - take a break"
    (if (is-eq suggestion-type SUGGESTION-TASK-SWAP)
      "Persistent fatigue - switch task type"
      (if (is-eq suggestion-type SUGGESTION-END-SESSION)
        "Maximum work duration reached - end session"
        "Performance stable - continue working"
      )
    )
  )
)

;; Public Functions

;; Start a new work session
(define-public (start-session (task-type uint) (initial-performance uint))
  (let
    (
      (user tx-sender)
      (existing-session (map-get? active-sessions { user: user }))
      (new-session-id (+ (var-get total-sessions-tracked) u1))
    )
    ;; Validate inputs
    (asserts! (and (>= initial-performance u1) (<= initial-performance u5)) err-invalid-performance)
    
    ;; End existing session if any
    (match existing-session
      session-data (try! (end-session))
      true
    )
    
    ;; Create new session
    (map-set active-sessions
      { user: user }
      {
        session-id: new-session-id,
        start-time: stacks-block-height,
        last-activity: stacks-block-height,
        continuous-minutes: u0,
        initial-performance: initial-performance,
        current-performance: initial-performance,
        task-type: task-type,
        breaks-taken: u0
      }
    )
    
    (var-set total-sessions-tracked new-session-id)
    (ok new-session-id)
  )
)

;; Update performance during session
(define-public (update-performance (current-performance uint) (minutes-elapsed uint))
  (let
    (
      (user tx-sender)
      (session (unwrap! (map-get? active-sessions { user: user }) err-session-not-found))
    )
    ;; Validate inputs
    (asserts! (and (>= current-performance u1) (<= current-performance u5)) err-invalid-performance)
    
    ;; Update session
    (map-set active-sessions
      { user: user }
      {
        session-id: (get session-id session),
        start-time: (get start-time session),
        last-activity: stacks-block-height,
        continuous-minutes: (+ (get continuous-minutes session) minutes-elapsed),
        initial-performance: (get initial-performance session),
        current-performance: current-performance,
        task-type: (get task-type session),
        breaks-taken: (get breaks-taken session)
      }
    )
    
    ;; Calculate and return fatigue assessment
    (let
      (
        (fatigue-score (calculate-fatigue-score (get initial-performance session) current-performance))
        (new-continuous-minutes (+ (get continuous-minutes session) minutes-elapsed))
        (suggestion (determine-suggestion new-continuous-minutes fatigue-score (get breaks-taken session)))
      )
      ;; Log suggestion
      (map-set suggestion-log
        {
          user: user,
          session-id: (get session-id session),
          timestamp: stacks-block-height
        }
        {
          suggestion-type: suggestion,
          reason: (get-suggestion-reason suggestion fatigue-score new-continuous-minutes),
          followed: false
        }
      )
      
      ;; Update statistics
      (if (is-eq suggestion SUGGESTION-BREAK)
        (var-set total-breaks-suggested (+ (var-get total-breaks-suggested) u1))
        true
      )
      (if (is-eq suggestion SUGGESTION-TASK-SWAP)
        (var-set total-task-swaps-suggested (+ (var-get total-task-swaps-suggested) u1))
        true
      )
      
      (ok {
        fatigue-score: fatigue-score,
        suggestion: suggestion,
        continuous-minutes: new-continuous-minutes
      })
    )
  )
)

;; Record a break taken
(define-public (record-break (duration-minutes uint))
  (let
    (
      (user tx-sender)
      (session (unwrap! (map-get? active-sessions { user: user }) err-session-not-found))
      (break-number (+ (get breaks-taken session) u1))
    )
    ;; Record break
    (map-set break-history
      {
        user: user,
        session-id: (get session-id session),
        break-number: break-number
      }
      {
        break-start: stacks-block-height,
        break-duration: duration-minutes,
        performance-before: (get current-performance session),
        performance-after: u0 ;; Will be updated when work resumes
      }
    )
    
    ;; Reset continuous minutes and increment breaks
    (map-set active-sessions
      { user: user }
      {
        session-id: (get session-id session),
        start-time: (get start-time session),
        last-activity: stacks-block-height,
        continuous-minutes: u0,
        initial-performance: (get initial-performance session),
        current-performance: (get current-performance session),
        task-type: (get task-type session),
        breaks-taken: break-number
      }
    )
    
    (ok break-number)
  )
)

;; End current session
(define-public (end-session)
  (let
    (
      (user tx-sender)
      (session (unwrap! (map-get? active-sessions { user: user }) err-session-not-found))
      (total-duration (- stacks-block-height (get start-time session)))
      (fatigue-detected (is-fatigued (get initial-performance session) (get current-performance session)))
    )
    ;; Save to history
    (map-set session-history
      {
        user: user,
        session-id: (get session-id session)
      }
      {
        start-time: (get start-time session),
        end-time: stacks-block-height,
        total-duration: total-duration,
        breaks-taken: (get breaks-taken session),
        average-performance: (/ (+ (get initial-performance session) (get current-performance session)) u2),
        fatigue-detected: fatigue-detected
      }
    )
    
    ;; Update user fatigue patterns
    (let
      (
        (patterns (default-to
          {
            total-sessions: u0,
            fatigue-sessions: u0,
            average-session-duration: u0,
            total-breaks: u0,
            last-session-end: u0
          }
          (map-get? user-fatigue-patterns { user: user })
        ))
      )
      (map-set user-fatigue-patterns
        { user: user }
        {
          total-sessions: (+ (get total-sessions patterns) u1),
          fatigue-sessions: (if fatigue-detected
                             (+ (get fatigue-sessions patterns) u1)
                             (get fatigue-sessions patterns)),
          average-session-duration: (/ (+ (* (get average-session-duration patterns) (get total-sessions patterns)) total-duration)
                                      (+ (get total-sessions patterns) u1)),
          total-breaks: (+ (get total-breaks patterns) (get breaks-taken session)),
          last-session-end: stacks-block-height
        }
      )
    )
    
    ;; Remove active session
    (map-delete active-sessions { user: user })
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get active session info
(define-read-only (get-active-session (user principal))
  (ok (map-get? active-sessions { user: user }))
)

;; Get session history
(define-read-only (get-session-info (user principal) (session-id uint))
  (ok (map-get? session-history { user: user, session-id: session-id }))
)

;; Get user fatigue patterns
(define-read-only (get-fatigue-patterns (user principal))
  (ok (map-get? user-fatigue-patterns { user: user }))
)

;; Get break history for session
(define-read-only (get-break-info (user principal) (session-id uint) (break-number uint))
  (ok (map-get? break-history { user: user, session-id: session-id, break-number: break-number }))
)

;; Get latest suggestion
(define-read-only (get-latest-suggestion (user principal) (session-id uint))
  (ok (map-get? suggestion-log { user: user, session-id: session-id, timestamp: stacks-block-height }))
)

;; Check if user has active session
(define-read-only (has-active-session (user principal))
  (ok (is-some (map-get? active-sessions { user: user })))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-sessions: (var-get total-sessions-tracked),
    total-breaks-suggested: (var-get total-breaks-suggested),
    total-task-swaps-suggested: (var-get total-task-swaps-suggested)
  })
)

;; Calculate fatigue risk level for user
(define-read-only (get-fatigue-risk (user principal))
  (let
    (
      (patterns (map-get? user-fatigue-patterns { user: user }))
    )
    (match patterns
      data
      (let
        (
          (fatigue-rate (if (> (get total-sessions data) u0)
                         (/ (* (get fatigue-sessions data) u100) (get total-sessions data))
                         u0))
        )
        (ok fatigue-rate)
      )
      (ok u0)
    )
  )
)
