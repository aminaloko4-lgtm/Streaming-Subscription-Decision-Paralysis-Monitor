;; title: same-comfort-show-rewatch-loop-detector
;; version: 1.0.0
;; summary: Counts The Office cycles instead of trying new content
;; description: Smart contract that monitors content rewatching patterns to identify
;;              comfort show loops and encourage content diversity

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-already-recorded (err u204))

;; Thresholds for loop detection
(define-constant rewatch-threshold u3) ;; 3+ rewatches considered a loop
(define-constant diversity-threshold u70) ;; 70% diversity score is healthy
(define-constant comfort-show-flag u5) ;; 5+ watches marks as comfort show

;; data vars
(define-data-var total-viewing-sessions uint u0)
(define-data-var total-unique-content uint u0)
(define-data-var total-rewatches uint u0)
(define-data-var global-diversity-score uint u100)

;; data maps

;; Track individual viewing sessions
(define-map viewing-sessions
  { user: principal, session-id: uint }
  {
    content-title: (string-ascii 100),
    content-type: (string-ascii 20),
    platform: (string-ascii 30),
    viewing-date: uint,
    duration-minutes: uint,
    is-rewatch: bool,
    rewatch-count: uint,
    genre: (string-ascii 50)
  }
)

;; Track content watch history
(define-map content-watch-history
  { user: principal, content-title: (string-ascii 100) }
  {
    total-watches: uint,
    first-watch-date: uint,
    last-watch-date: uint,
    platform: (string-ascii 30),
    is-comfort-show: bool,
    total-minutes-watched: uint,
    genre: (string-ascii 50)
  }
)

;; Track user viewing patterns
(define-map user-viewing-stats
  principal
  {
    total-sessions: uint,
    unique-content-count: uint,
    total-rewatch-count: uint,
    diversity-score: uint,
    comfort-shows-count: uint,
    last-activity: uint,
    total-minutes: uint,
    new-content-ratio: uint
  }
)

;; Track session counter per user
(define-map user-session-counter
  principal
  uint
)

;; Track detected loops
(define-map rewatch-loops
  { user: principal, content-title: (string-ascii 100) }
  {
    loop-detected: bool,
    loop-count: uint,
    first-loop-detection: uint,
    last-loop-detection: uint,
    consecutive-rewatches: uint
  }
)

;; Track content popularity for global stats
(define-map content-global-stats
  (string-ascii 100)
  {
    total-viewers: uint,
    total-watches: uint,
    avg-rewatches: uint,
    comfort-show-status: bool
  }
)

;; Track user's new vs rewatch ratio by time period
(define-map monthly-viewing-pattern
  { user: principal, month: uint }
  {
    new-content-count: uint,
    rewatch-count: uint,
    diversity-score: uint
  }
)

;; public functions

;; Record a viewing session
(define-public (record-viewing-session
    (content-title (string-ascii 100))
    (content-type (string-ascii 20))
    (platform (string-ascii 30))
    (duration-minutes uint)
    (genre (string-ascii 50)))
  (let
    (
      (user tx-sender)
      (current-block stacks-block-height)
      (current-counter (default-to u0 (map-get? user-session-counter user)))
      (new-session-id (+ current-counter u1))
      (existing-content (map-get? content-watch-history { user: user, content-title: content-title }))
      (is-rewatch (is-some existing-content))
      (rewatch-count (if is-rewatch 
        (+ (get total-watches (unwrap-panic existing-content)) u1)
        u1
      ))
    )
    ;; Validate inputs
    (asserts! (> (len content-title) u0) err-invalid-input)
    (asserts! (> duration-minutes u0) err-invalid-input)
    
    ;; Record the viewing session
    (map-set viewing-sessions
      { user: user, session-id: new-session-id }
      {
        content-title: content-title,
        content-type: content-type,
        platform: platform,
        viewing-date: current-block,
        duration-minutes: duration-minutes,
        is-rewatch: is-rewatch,
        rewatch-count: rewatch-count,
        genre: genre
      }
    )
    
    ;; Update session counter
    (map-set user-session-counter user new-session-id)
    
    ;; Update content watch history
    (update-content-history user content-title platform genre duration-minutes current-block existing-content)
    
    ;; Update user viewing stats
    (update-user-viewing-stats user is-rewatch duration-minutes current-block)
    
    ;; Check for rewatch loops
    (if is-rewatch
      (check-and-update-loop user content-title rewatch-count current-block)
      true
    )
    
    ;; Update global content stats
    (update-global-content-stats content-title is-rewatch)
    
    ;; Update monthly pattern
    (update-monthly-pattern user current-block is-rewatch)
    
    ;; Update global counters
    (var-set total-viewing-sessions (+ (var-get total-viewing-sessions) u1))
    (if (not is-rewatch)
      (var-set total-unique-content (+ (var-get total-unique-content) u1))
      (var-set total-rewatches (+ (var-get total-rewatches) u1))
    )
    
    ;; Calculate global diversity
    (update-global-diversity-score)
    
    (ok new-session-id)
  )
)

;; Mark content as intentional comfort show (user acknowledges it)
(define-public (acknowledge-comfort-show (content-title (string-ascii 100)))
  (let
    (
      (user tx-sender)
      (content-history (unwrap! (map-get? content-watch-history { user: user, content-title: content-title }) err-not-found))
    )
    (map-set content-watch-history
      { user: user, content-title: content-title }
      (merge content-history { is-comfort-show: true })
    )
    (ok true)
  )
)

;; Reset loop detection for a specific content (fresh start)
(define-public (reset-loop-detection (content-title (string-ascii 100)))
  (let
    (
      (user tx-sender)
    )
    (map-delete rewatch-loops { user: user, content-title: content-title })
    (ok true)
  )
)

;; read only functions

;; Get viewing session details
(define-read-only (get-viewing-session (user principal) (session-id uint))
  (ok (map-get? viewing-sessions { user: user, session-id: session-id }))
)

;; Get content watch history for user
(define-read-only (get-content-history (user principal) (content-title (string-ascii 100)))
  (ok (map-get? content-watch-history { user: user, content-title: content-title }))
)

;; Get user viewing statistics
(define-read-only (get-user-viewing-stats (user principal))
  (ok (map-get? user-viewing-stats user))
)

;; Get diversity score for user
(define-read-only (get-diversity-score (user principal))
  (let
    (
      (stats (map-get? user-viewing-stats user))
    )
    (ok (match stats
      user-data (get diversity-score user-data)
      u100
    ))
  )
)

;; Check if content is in a rewatch loop
(define-read-only (get-loop-status (user principal) (content-title (string-ascii 100)))
  (ok (map-get? rewatch-loops { user: user, content-title: content-title }))
)

;; Get all comfort shows count for user
(define-read-only (get-comfort-shows-count (user principal))
  (let
    (
      (stats (map-get? user-viewing-stats user))
    )
    (ok (match stats
      user-data (get comfort-shows-count user-data)
      u0
    ))
  )
)

;; Get global content statistics
(define-read-only (get-content-global-stats (content-title (string-ascii 100)))
  (ok (map-get? content-global-stats content-title))
)

;; Get monthly viewing pattern
(define-read-only (get-monthly-pattern (user principal) (month uint))
  (ok (map-get? monthly-viewing-pattern { user: user, month: month }))
)

;; Get global viewing statistics
(define-read-only (get-global-viewing-stats)
  (ok {
    total-sessions: (var-get total-viewing-sessions),
    unique-content: (var-get total-unique-content),
    total-rewatches: (var-get total-rewatches),
    diversity-score: (var-get global-diversity-score)
  })
)

;; Check if user is in a rewatch loop phase
(define-read-only (is-in-loop-phase (user principal))
  (let
    (
      (stats (map-get? user-viewing-stats user))
    )
    (ok (match stats
      user-data (< (get diversity-score user-data) diversity-threshold)
      false
    ))
  )
)

;; private functions

;; Update content watch history
(define-private (update-content-history 
    (user principal) 
    (content-title (string-ascii 100))
    (platform (string-ascii 30))
    (genre (string-ascii 50))
    (duration uint)
    (current-block uint)
    (existing (optional {total-watches: uint, first-watch-date: uint, last-watch-date: uint, platform: (string-ascii 30), is-comfort-show: bool, total-minutes-watched: uint, genre: (string-ascii 50)})))
  (match existing
    content-data
    (let
      (
        (new-watch-count (+ (get total-watches content-data) u1))
        (new-total-minutes (+ (get total-minutes-watched content-data) duration))
        (is-comfort (>= new-watch-count comfort-show-flag))
      )
      (map-set content-watch-history
        { user: user, content-title: content-title }
        {
          total-watches: new-watch-count,
          first-watch-date: (get first-watch-date content-data),
          last-watch-date: current-block,
          platform: platform,
          is-comfort-show: is-comfort,
          total-minutes-watched: new-total-minutes,
          genre: genre
        }
      )
    )
    ;; First time watching
    (map-set content-watch-history
      { user: user, content-title: content-title }
      {
        total-watches: u1,
        first-watch-date: current-block,
        last-watch-date: current-block,
        platform: platform,
        is-comfort-show: false,
        total-minutes-watched: duration,
        genre: genre
      }
    )
  )
)

;; Update user viewing statistics
(define-private (update-user-viewing-stats (user principal) (is-rewatch bool) (duration uint) (current-block uint))
  (let
    (
      (current-stats (default-to
        { total-sessions: u0, unique-content-count: u0, total-rewatch-count: u0, diversity-score: u100, comfort-shows-count: u0, last-activity: u0, total-minutes: u0, new-content-ratio: u100 }
        (map-get? user-viewing-stats user)
      ))
      (new-total-sessions (+ (get total-sessions current-stats) u1))
      (new-unique-count (if is-rewatch (get unique-content-count current-stats) (+ (get unique-content-count current-stats) u1)))
      (new-rewatch-count (if is-rewatch (+ (get total-rewatch-count current-stats) u1) (get total-rewatch-count current-stats)))
      (new-total-minutes (+ (get total-minutes current-stats) duration))
      (new-diversity-score (calculate-diversity-score new-unique-count new-total-sessions))
      (new-content-ratio (calculate-new-content-ratio new-unique-count new-rewatch-count))
    )
    (map-set user-viewing-stats user
      {
        total-sessions: new-total-sessions,
        unique-content-count: new-unique-count,
        total-rewatch-count: new-rewatch-count,
        diversity-score: new-diversity-score,
        comfort-shows-count: (get comfort-shows-count current-stats),
        last-activity: current-block,
        total-minutes: new-total-minutes,
        new-content-ratio: new-content-ratio
      }
    )
  )
)

;; Check and update rewatch loop status
(define-private (check-and-update-loop (user principal) (content-title (string-ascii 100)) (watch-count uint) (current-block uint))
  (let
    (
      (existing-loop (map-get? rewatch-loops { user: user, content-title: content-title }))
      (is-loop (>= watch-count rewatch-threshold))
    )
    (if is-loop
      (match existing-loop
        loop-data
        (map-set rewatch-loops
          { user: user, content-title: content-title }
          {
            loop-detected: true,
            loop-count: (+ (get loop-count loop-data) u1),
            first-loop-detection: (get first-loop-detection loop-data),
            last-loop-detection: current-block,
            consecutive-rewatches: (+ (get consecutive-rewatches loop-data) u1)
          }
        )
        (map-set rewatch-loops
          { user: user, content-title: content-title }
          {
            loop-detected: true,
            loop-count: u1,
            first-loop-detection: current-block,
            last-loop-detection: current-block,
            consecutive-rewatches: watch-count
          }
        )
      )
      true
    )
  )
)

;; Update global content statistics
(define-private (update-global-content-stats (content-title (string-ascii 100)) (is-rewatch bool))
  (let
    (
      (current-stats (default-to
        { total-viewers: u0, total-watches: u0, avg-rewatches: u0, comfort-show-status: false }
        (map-get? content-global-stats content-title)
      ))
      (new-viewers (if is-rewatch (get total-viewers current-stats) (+ (get total-viewers current-stats) u1)))
      (new-watches (+ (get total-watches current-stats) u1))
      (new-avg-rewatches (if (> new-viewers u0) (/ new-watches new-viewers) u0))
    )
    (map-set content-global-stats content-title
      {
        total-viewers: new-viewers,
        total-watches: new-watches,
        avg-rewatches: new-avg-rewatches,
        comfort-show-status: (>= new-avg-rewatches comfort-show-flag)
      }
    )
  )
)

;; Update monthly viewing pattern
(define-private (update-monthly-pattern (user principal) (current-block uint) (is-rewatch bool))
  (let
    (
      (month (/ current-block u4320)) ;; Approximate blocks per month
      (current-pattern (default-to
        { new-content-count: u0, rewatch-count: u0, diversity-score: u100 }
        (map-get? monthly-viewing-pattern { user: user, month: month })
      ))
      (new-count (if is-rewatch (get new-content-count current-pattern) (+ (get new-content-count current-pattern) u1)))
      (rewatch-count (if is-rewatch (+ (get rewatch-count current-pattern) u1) (get rewatch-count current-pattern)))
      (total (+ new-count rewatch-count))
      (diversity (if (> total u0) (/ (* new-count u100) total) u100))
    )
    (map-set monthly-viewing-pattern { user: user, month: month }
      {
        new-content-count: new-count,
        rewatch-count: rewatch-count,
        diversity-score: diversity
      }
    )
  )
)

;; Calculate diversity score (higher is better)
(define-private (calculate-diversity-score (unique-count uint) (total-sessions uint))
  (if (is-eq total-sessions u0)
    u100
    (/ (* unique-count u100) total-sessions)
  )
)

;; Calculate new content ratio
(define-private (calculate-new-content-ratio (unique-count uint) (rewatch-count uint))
  (let
    (
      (total (+ unique-count rewatch-count))
    )
    (if (is-eq total u0)
      u100
      (/ (* unique-count u100) total)
    )
  )
)

;; Update global diversity score
(define-private (update-global-diversity-score)
  (let
    (
      (total-sessions (var-get total-viewing-sessions))
      (unique-content (var-get total-unique-content))
    )
    (var-set global-diversity-score (calculate-diversity-score unique-content total-sessions))
  )
)
