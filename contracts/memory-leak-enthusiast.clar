;; Memory Leak Enthusiast Contract
;; Never closes anything, just opens more - because closing is for quitters

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-category (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-already-archived (err u104))

;; Item categories
(define-constant category-tab u1)
(define-constant category-bookmark u2)
(define-constant category-research u3)
(define-constant category-entertainment u4)
(define-constant category-shopping u5)

;; Data Variables
(define-data-var item-counter uint u0)
(define-data-var total-items-opened uint u0)
(define-data-var global-hoarding-score uint u0)

;; Data Maps
(define-map items
  { item-id: uint }
  {
    owner: principal,
    title: (string-utf8 256),
    category: uint,
    opened-at: uint,
    last-viewed: uint,
    view-count: uint,
    archived: bool,
    hoarding-level: uint
  }
)

(define-map user-items
  { user: principal }
  { 
    total-count: uint,
    active-count: uint,
    archived-count: uint
  }
)

(define-map category-stats
  { category: uint }
  { count: uint }
)

(define-map user-hoarding-score
  { user: principal }
  { score: uint }
)

;; Read-only functions

(define-read-only (get-item (item-id uint))
  (ok (map-get? items { item-id: item-id }))
)

(define-read-only (get-item-counter)
  (ok (var-get item-counter))
)

(define-read-only (get-total-items-opened)
  (ok (var-get total-items-opened))
)

(define-read-only (get-global-hoarding-score)
  (ok (var-get global-hoarding-score))
)

(define-read-only (get-user-stats (user principal))
  (ok (default-to 
    { total-count: u0, active-count: u0, archived-count: u0 } 
    (map-get? user-items { user: user })
  ))
)

(define-read-only (get-user-hoarding-score (user principal))
  (ok (get score (default-to { score: u0 } (map-get? user-hoarding-score { user: user }))))
)

(define-read-only (get-category-stats (category uint))
  (ok (default-to { count: u0 } (map-get? category-stats { category: category })))
)

(define-read-only (calculate-item-age (item-id uint))
  (match (map-get? items { item-id: item-id })
    item-data (ok (- stacks-block-height (get opened-at item-data)))
    (err err-not-found)
  )
)

(define-read-only (is-item-stale (item-id uint))
  (match (map-get? items { item-id: item-id })
    item-data
      (ok (> (- stacks-block-height (get last-viewed item-data)) u1000))
    (err err-not-found)
  )
)

;; Public functions

(define-public (open-item (title (string-utf8 256)) (category uint))
  (let
    (
      (new-item-id (+ (var-get item-counter) u1))
      (sender tx-sender)
      (user-stats (default-to 
        { total-count: u0, active-count: u0, archived-count: u0 } 
        (map-get? user-items { user: sender })
      ))
      (cat-stats (default-to { count: u0 } (map-get? category-stats { category: category })))
    )
    ;; Validate category
    (asserts! 
      (or 
        (is-eq category category-tab)
        (is-eq category category-bookmark)
        (is-eq category category-research)
        (is-eq category category-entertainment)
        (is-eq category category-shopping)
      ) 
      err-invalid-category
    )
    
    ;; Create new item
    (map-set items
      { item-id: new-item-id }
      {
        owner: sender,
        title: title,
        category: category,
        opened-at: stacks-block-height,
        last-viewed: stacks-block-height,
        view-count: u1,
        archived: false,
        hoarding-level: u1
      }
    )
    
    ;; Update counters
    (var-set item-counter new-item-id)
    (var-set total-items-opened (+ (var-get total-items-opened) u1))
    
    ;; Update user stats
    (map-set user-items
      { user: sender }
      {
        total-count: (+ (get total-count user-stats) u1),
        active-count: (+ (get active-count user-stats) u1),
        archived-count: (get archived-count user-stats)
      }
    )
    
    ;; Update category stats
    (map-set category-stats
      { category: category }
      { count: (+ (get count cat-stats) u1) }
    )
    
    (ok new-item-id)
  )
)

(define-public (view-item (item-id uint))
  (let
    (
      (item-data (unwrap! (map-get? items { item-id: item-id }) err-not-found))
      (sender tx-sender)
    )
    ;; Check ownership
    (asserts! (is-eq sender (get owner item-data)) err-unauthorized)
    ;; Check if archived
    (asserts! (not (get archived item-data)) err-already-archived)
    
    ;; Update view stats and hoarding level
    (map-set items
      { item-id: item-id }
      (merge item-data {
        last-viewed: stacks-block-height,
        view-count: (+ (get view-count item-data) u1),
        hoarding-level: (+ (get hoarding-level item-data) u1)
      })
    )
    
    ;; Update global hoarding score
    (var-set global-hoarding-score (+ (var-get global-hoarding-score) u1))
    
    (ok true)
  )
)

(define-public (archive-item (item-id uint))
  (let
    (
      (item-data (unwrap! (map-get? items { item-id: item-id }) err-not-found))
      (sender tx-sender)
      (user-stats (unwrap! (map-get? user-items { user: sender }) err-not-found))
    )
    ;; Check ownership
    (asserts! (is-eq sender (get owner item-data)) err-unauthorized)
    ;; Check if already archived
    (asserts! (not (get archived item-data)) err-already-archived)
    
    ;; Archive the item
    (map-set items
      { item-id: item-id }
      (merge item-data { archived: true })
    )
    
    ;; Update user stats
    (map-set user-items
      { user: sender }
      {
        total-count: (get total-count user-stats),
        active-count: (- (get active-count user-stats) u1),
        archived-count: (+ (get archived-count user-stats) u1)
      }
    )
    
    (ok true)
  )
)

(define-public (bulk-view-items (item-ids (list 10 uint)))
  (ok (map view-item-internal item-ids))
)

(define-private (view-item-internal (item-id uint))
  (match (map-get? items { item-id: item-id })
    item-data
      (begin
        (map-set items
          { item-id: item-id }
          (merge item-data {
            last-viewed: stacks-block-height,
            view-count: (+ (get view-count item-data) u1)
          })
        )
        true
      )
    false
  )
)

(define-public (increase-hoarding-score (points uint))
  (let
    (
      (sender tx-sender)
      (current-score (get score (default-to { score: u0 } (map-get? user-hoarding-score { user: sender }))))
    )
    ;; Update user hoarding score
    (map-set user-hoarding-score
      { user: sender }
      { score: (+ current-score points) }
    )
    
    ;; Update global score
    (var-set global-hoarding-score (+ (var-get global-hoarding-score) points))
    
    (ok (+ current-score points))
  )
)

(define-public (declare-bankruptcy)
  (let
    (
      (sender tx-sender)
      (user-stats (default-to 
        { total-count: u0, active-count: u0, archived-count: u0 } 
        (map-get? user-items { user: sender })
      ))
    )
    ;; Archive all by resetting active count
    (map-set user-items
      { user: sender }
      {
        total-count: (get total-count user-stats),
        active-count: u0,
        archived-count: (+ (get archived-count user-stats) (get active-count user-stats))
      }
    )
    
    (ok true)
  )
)

;; Initialize
(begin
  (var-set item-counter u0)
  (var-set total-items-opened u0)
  (var-set global-hoarding-score u0)
)

;; title: memory-leak-enthusiast
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

