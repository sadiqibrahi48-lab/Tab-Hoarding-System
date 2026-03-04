;; Someday Scheduler Contract
;; Queues tasks marked as "definitely will do this" - a digital monument to optimism

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-completed (err u102))
(define-constant err-invalid-priority (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-deadline (err u105))

;; Priority levels
(define-constant priority-low u1)
(define-constant priority-medium u2)
(define-constant priority-high u3)
(define-constant priority-critical u4)

;; Data Variables
(define-data-var task-counter uint u0)
(define-data-var total-completed uint u0)
(define-data-var total-abandoned uint u0)

;; Data Maps
(define-map tasks
  { task-id: uint }
  {
    owner: principal,
    description: (string-utf8 256),
    priority: uint,
    deadline: uint,
    created-at: uint,
    completed: bool,
    someday: bool,
    procrastination-count: uint
  }
)

(define-map user-task-count
  { user: principal }
  { count: uint }
)

(define-map user-completed-count
  { user: principal }
  { count: uint }
)

;; Read-only functions

(define-read-only (get-task (task-id uint))
  (ok (map-get? tasks { task-id: task-id }))
)

(define-read-only (get-task-counter)
  (ok (var-get task-counter))
)

(define-read-only (get-total-completed)
  (ok (var-get total-completed))
)

(define-read-only (get-total-abandoned)
  (ok (var-get total-abandoned))
)

(define-read-only (get-user-task-count (user principal))
  (ok (default-to { count: u0 } (map-get? user-task-count { user: user })))
)

(define-read-only (get-user-completed-count (user principal))
  (ok (default-to { count: u0 } (map-get? user-completed-count { user: user })))
)

(define-read-only (is-task-overdue (task-id uint))
  (match (map-get? tasks { task-id: task-id })
    task-data
      (ok (and 
        (not (get completed task-data))
        (> stacks-block-height (get deadline task-data))
      ))
    (err err-not-found)
  )
)

(define-read-only (get-procrastination-level (task-id uint))
  (match (map-get? tasks { task-id: task-id })
    task-data (ok (get procrastination-count task-data))
    (err err-not-found)
  )
)

;; Public functions

(define-public (add-task (description (string-utf8 256)) (priority uint) (deadline uint))
  (let
    (
      (new-task-id (+ (var-get task-counter) u1))
      (sender tx-sender)
      (current-count (get count (default-to { count: u0 } (map-get? user-task-count { user: sender }))))
    )
    ;; Validate priority
    (asserts! (and (>= priority priority-low) (<= priority priority-critical)) err-invalid-priority)
    ;; Validate deadline
    (asserts! (> deadline stacks-block-height) err-invalid-deadline)
    
    ;; Create task
    (map-set tasks
      { task-id: new-task-id }
      {
        owner: sender,
        description: description,
        priority: priority,
        deadline: deadline,
        created-at: stacks-block-height,
        completed: false,
        someday: true,
        procrastination-count: u0
      }
    )
    
    ;; Update counters
    (var-set task-counter new-task-id)
    (map-set user-task-count { user: sender } { count: (+ current-count u1) })
    
    (ok new-task-id)
  )
)

(define-public (mark-someday (task-id uint))
  (let
    (
      (task-data (unwrap! (map-get? tasks { task-id: task-id }) err-not-found))
      (sender tx-sender)
    )
    ;; Check ownership
    (asserts! (is-eq sender (get owner task-data)) err-unauthorized)
    ;; Check if already completed
    (asserts! (not (get completed task-data)) err-already-completed)
    
    ;; Increment procrastination count
    (map-set tasks
      { task-id: task-id }
      (merge task-data { 
        someday: true,
        procrastination-count: (+ (get procrastination-count task-data) u1)
      })
    )
    
    (ok true)
  )
)

(define-public (complete-task (task-id uint))
  (let
    (
      (task-data (unwrap! (map-get? tasks { task-id: task-id }) err-not-found))
      (sender tx-sender)
      (current-completed (get count (default-to { count: u0 } (map-get? user-completed-count { user: sender }))))
    )
    ;; Check ownership
    (asserts! (is-eq sender (get owner task-data)) err-unauthorized)
    ;; Check if already completed
    (asserts! (not (get completed task-data)) err-already-completed)
    
    ;; Mark as completed
    (map-set tasks
      { task-id: task-id }
      (merge task-data { completed: true, someday: false })
    )
    
    ;; Update completion counters
    (var-set total-completed (+ (var-get total-completed) u1))
    (map-set user-completed-count { user: sender } { count: (+ current-completed u1) })
    
    (ok true)
  )
)

(define-public (abandon-task (task-id uint))
  (let
    (
      (task-data (unwrap! (map-get? tasks { task-id: task-id }) err-not-found))
      (sender tx-sender)
    )
    ;; Check ownership
    (asserts! (is-eq sender (get owner task-data)) err-unauthorized)
    ;; Check if already completed
    (asserts! (not (get completed task-data)) err-already-completed)
    
    ;; Mark as abandoned by setting completed to true but someday to true as well
    (map-set tasks
      { task-id: task-id }
      (merge task-data { completed: true, someday: true })
    )
    
    ;; Update abandoned counter
    (var-set total-abandoned (+ (var-get total-abandoned) u1))
    
    (ok true)
  )
)

(define-public (update-priority (task-id uint) (new-priority uint))
  (let
    (
      (task-data (unwrap! (map-get? tasks { task-id: task-id }) err-not-found))
      (sender tx-sender)
    )
    ;; Validate priority
    (asserts! (and (>= new-priority priority-low) (<= new-priority priority-critical)) err-invalid-priority)
    ;; Check ownership
    (asserts! (is-eq sender (get owner task-data)) err-unauthorized)
    ;; Check if already completed
    (asserts! (not (get completed task-data)) err-already-completed)
    
    ;; Update priority
    (map-set tasks
      { task-id: task-id }
      (merge task-data { priority: new-priority })
    )
    
    (ok true)
  )
)

(define-public (extend-deadline (task-id uint) (new-deadline uint))
  (let
    (
      (task-data (unwrap! (map-get? tasks { task-id: task-id }) err-not-found))
      (sender tx-sender)
    )
    ;; Validate new deadline is in the future
    (asserts! (> new-deadline stacks-block-height) err-invalid-deadline)
    ;; Check ownership
    (asserts! (is-eq sender (get owner task-data)) err-unauthorized)
    ;; Check if already completed
    (asserts! (not (get completed task-data)) err-already-completed)
    
    ;; Update deadline and increment procrastination
    (map-set tasks
      { task-id: task-id }
      (merge task-data { 
        deadline: new-deadline,
        procrastination-count: (+ (get procrastination-count task-data) u1)
      })
    )
    
    (ok true)
  )
)

;; Initialize
(begin
  (var-set task-counter u0)
  (var-set total-completed u0)
  (var-set total-abandoned u0)
)

;; title: someday-scheduler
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

