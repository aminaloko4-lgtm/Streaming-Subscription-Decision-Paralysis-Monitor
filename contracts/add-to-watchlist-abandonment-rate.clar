;; title: add-to-watchlist-abandonment-rate
;; version: 1.0.0
;; summary: Tracks shows saved to watchlist with best intentions but never watched
;; description: Smart contract that monitors watchlist additions and completion rates
;;              to measure content abandonment patterns across streaming platforms

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-already-watched (err u105))

;; data vars
(define-data-var total-watchlist-items uint u0)
(define-data-var total-watched-items uint u0)
(define-data-var global-abandonment-rate uint u0)

;; data maps

;; Store individual watchlist items
(define-map watchlist-items
  { user: principal, item-id: uint }
  {
    content-title: (string-ascii 100),
    content-type: (string-ascii 20),
    platform: (string-ascii 30),
    date-added: uint,
    watched: bool,
    date-watched: (optional uint),
    priority: uint,
    genre: (string-ascii 50)
  }
)

;; Track user statistics
(define-map user-stats
  principal
  {
    total-added: uint,
    total-watched: uint,
    abandonment-rate: uint,
    last-activity: uint,
    avg-days-to-watch: uint
  }
)

;; Track next item ID for each user
(define-map user-item-counter
  principal
  uint
)

;; Track platform-specific stats
(define-map platform-stats
  (string-ascii 30)
  {
    total-items: uint,
    watched-items: uint,
    abandonment-rate: uint
  }
)

;; Track genre preferences and abandonment
(define-map genre-stats
  { user: principal, genre: (string-ascii 50) }
  {
    added-count: uint,
    watched-count: uint,
    abandonment-rate: uint
  }
)

;; public functions

;; Add a new item to watchlist
(define-public (add-to-watchlist 
    (content-title (string-ascii 100))
    (content-type (string-ascii 20))
    (platform (string-ascii 30))
    (priority uint)
    (genre (string-ascii 50)))
  (let
    (
      (user tx-sender)
      (current-counter (default-to u0 (map-get? user-item-counter user)))
      (new-item-id (+ current-counter u1))
      (current-block stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (> (len content-title) u0) err-invalid-input)
    (asserts! (> (len platform) u0) err-invalid-input)
    (asserts! (<= priority u5) err-invalid-input)
    
    ;; Store the watchlist item
    (map-set watchlist-items
      { user: user, item-id: new-item-id }
      {
        content-title: content-title,
        content-type: content-type,
        platform: platform,
        date-added: current-block,
        watched: false,
        date-watched: none,
        priority: priority,
        genre: genre
      }
    )
    
    ;; Update user counter
    (map-set user-item-counter user new-item-id)
    
    ;; Update user stats
    (update-user-stats-on-add user current-block)
    
    ;; Update platform stats
    (update-platform-stats-on-add platform)
    
    ;; Update genre stats
    (update-genre-stats-on-add user genre)
    
    ;; Update global counter
    (var-set total-watchlist-items (+ (var-get total-watchlist-items) u1))
    
    (ok new-item-id)
  )
)

;; Mark an item as watched
(define-public (mark-as-watched (item-id uint))
  (let
    (
      (user tx-sender)
      (item (unwrap! (map-get? watchlist-items { user: user, item-id: item-id }) err-not-found))
      (current-block stacks-block-height)
    )
    ;; Check if already watched
    (asserts! (not (get watched item)) err-already-watched)
    
    ;; Update the item
    (map-set watchlist-items
      { user: user, item-id: item-id }
      (merge item {
        watched: true,
        date-watched: (some current-block)
      })
    )
    
    ;; Update user stats
    (update-user-stats-on-watch user (get date-added item) current-block current-block)
    
    ;; Update platform stats
    (update-platform-stats-on-watch (get platform item))
    
    ;; Update genre stats
    (update-genre-stats-on-watch user (get genre item))
    
    ;; Update global counter
    (var-set total-watched-items (+ (var-get total-watched-items) u1))
    
    ;; Recalculate global abandonment rate
    (update-global-abandonment-rate)
    
    (ok true)
  )
)

;; Remove an item from watchlist (if user decides not to watch)
(define-public (remove-from-watchlist (item-id uint))
  (let
    (
      (user tx-sender)
      (item (unwrap! (map-get? watchlist-items { user: user, item-id: item-id }) err-not-found))
    )
    ;; Only allow removal if not watched yet
    (asserts! (not (get watched item)) err-already-watched)
    
    ;; Delete the item
    (map-delete watchlist-items { user: user, item-id: item-id })
    
    (ok true)
  )
)

;; read only functions

;; Get watchlist item details
(define-read-only (get-watchlist-item (user principal) (item-id uint))
  (ok (map-get? watchlist-items { user: user, item-id: item-id }))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats user))
)

;; Get user's abandonment rate
(define-read-only (get-user-abandonment-rate (user principal))
  (let
    (
      (stats (map-get? user-stats user))
    )
    (ok (match stats
      stat-data (get abandonment-rate stat-data)
      u0
    ))
  )
)

;; Get platform statistics
(define-read-only (get-platform-stats (platform (string-ascii 30)))
  (ok (map-get? platform-stats platform))
)

;; Get genre statistics for a user
(define-read-only (get-genre-stats (user principal) (genre (string-ascii 50)))
  (ok (map-get? genre-stats { user: user, genre: genre }))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-items: (var-get total-watchlist-items),
    total-watched: (var-get total-watched-items),
    abandonment-rate: (var-get global-abandonment-rate)
  })
)

;; Get total items for a user
(define-read-only (get-user-item-count (user principal))
  (ok (default-to u0 (map-get? user-item-counter user)))
)

;; private functions

;; Update user stats when adding to watchlist
(define-private (update-user-stats-on-add (user principal) (current-block uint))
  (let
    (
      (current-stats (default-to 
        { total-added: u0, total-watched: u0, abandonment-rate: u0, last-activity: u0, avg-days-to-watch: u0 }
        (map-get? user-stats user)
      ))
      (new-total-added (+ (get total-added current-stats) u1))
    )
    (map-set user-stats user
      (merge current-stats {
        total-added: new-total-added,
        last-activity: current-block,
        abandonment-rate: (calculate-abandonment-rate (get total-watched current-stats) new-total-added)
      })
    )
  )
)

;; Update user stats when marking as watched
(define-private (update-user-stats-on-watch (user principal) (date-added uint) (date-watched uint) (current-block uint))
  (let
    (
      (current-stats (unwrap-panic (map-get? user-stats user)))
      (new-total-watched (+ (get total-watched current-stats) u1))
      (days-to-watch (- date-watched date-added))
      (current-avg (get avg-days-to-watch current-stats))
      (new-avg (/ (+ (* current-avg (get total-watched current-stats)) days-to-watch) new-total-watched))
    )
    (map-set user-stats user
      (merge current-stats {
        total-watched: new-total-watched,
        last-activity: current-block,
        abandonment-rate: (calculate-abandonment-rate new-total-watched (get total-added current-stats)),
        avg-days-to-watch: new-avg
      })
    )
  )
)

;; Update platform stats when adding item
(define-private (update-platform-stats-on-add (platform (string-ascii 30)))
  (let
    (
      (current-stats (default-to
        { total-items: u0, watched-items: u0, abandonment-rate: u0 }
        (map-get? platform-stats platform)
      ))
      (new-total (+ (get total-items current-stats) u1))
    )
    (map-set platform-stats platform
      (merge current-stats {
        total-items: new-total,
        abandonment-rate: (calculate-abandonment-rate (get watched-items current-stats) new-total)
      })
    )
  )
)

;; Update platform stats when watching item
(define-private (update-platform-stats-on-watch (platform (string-ascii 30)))
  (let
    (
      (current-stats (unwrap-panic (map-get? platform-stats platform)))
      (new-watched (+ (get watched-items current-stats) u1))
    )
    (map-set platform-stats platform
      (merge current-stats {
        watched-items: new-watched,
        abandonment-rate: (calculate-abandonment-rate new-watched (get total-items current-stats))
      })
    )
  )
)

;; Update genre stats when adding item
(define-private (update-genre-stats-on-add (user principal) (genre (string-ascii 50)))
  (let
    (
      (current-stats (default-to
        { added-count: u0, watched-count: u0, abandonment-rate: u0 }
        (map-get? genre-stats { user: user, genre: genre })
      ))
      (new-added (+ (get added-count current-stats) u1))
    )
    (map-set genre-stats { user: user, genre: genre }
      (merge current-stats {
        added-count: new-added,
        abandonment-rate: (calculate-abandonment-rate (get watched-count current-stats) new-added)
      })
    )
  )
)

;; Update genre stats when watching item
(define-private (update-genre-stats-on-watch (user principal) (genre (string-ascii 50)))
  (let
    (
      (current-stats (unwrap-panic (map-get? genre-stats { user: user, genre: genre })))
      (new-watched (+ (get watched-count current-stats) u1))
    )
    (map-set genre-stats { user: user, genre: genre }
      (merge current-stats {
        watched-count: new-watched,
        abandonment-rate: (calculate-abandonment-rate new-watched (get added-count current-stats))
      })
    )
  )
)

;; Calculate abandonment rate (percentage)
(define-private (calculate-abandonment-rate (watched uint) (total uint))
  (if (is-eq total u0)
    u0
    (- u100 (/ (* watched u100) total))
  )
)

;; Update global abandonment rate
(define-private (update-global-abandonment-rate)
  (let
    (
      (total (var-get total-watchlist-items))
      (watched (var-get total-watched-items))
    )
    (var-set global-abandonment-rate (calculate-abandonment-rate watched total))
  )
)
