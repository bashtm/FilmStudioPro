;; FilmStudioPro - Multi-Film Production Management Contract
;; A comprehensive Clarity smart contract for managing film productions with crew governance
;; Built for Stacks blockchain

;; ==================== CONSTANTS ====================

(define-constant studio-exec tx-sender)
(define-constant err-exec-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-insufficient-budget (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-invalid-production (err u106))
(define-constant err-film-not-shooting (err u107))
(define-constant err-scene-filmed (err u108))
(define-constant err-insufficient-reviews (err u109))
(define-constant err-studio-locked (err u110))

(define-constant min-review-percentage u60)
(define-constant screen-credits u10)
(define-constant max-script-length u256)

;; Film status constants
(define-constant status-preproduction u0)
(define-constant status-production u1)
(define-constant status-postproduction u2)
(define-constant status-released u3)
(define-constant status-shelved u4)

;; ==================== DATA VARIABLES ====================

(define-data-var studio-locked bool false)
(define-data-var current-film-id uint u1)
(define-data-var total-films uint u0)
(define-data-var total-scenes uint u0)
(define-data-var total-budget uint u0)
(define-data-var available-budget uint u0)

;; ==================== DATA MAPS ====================

;; Film data structure
(define-map films 
  { film-id: uint }
  {
    title: (string-ascii 64),
    synopsis: (string-ascii 256),
    production-budget: uint,
    release-date: uint,
    production-status: uint,
    director: principal,
    completed-scenes: uint,
    total-scenes: uint,
    critic-reviews: uint,
    required-reviews: uint,
    greenlit-at: uint
  }
)

;; Scene data structure
(define-map scenes
  { scene-id: uint }
  {
    film-id: uint,
    script-details: (string-ascii 256),
    cinematographer: principal,
    scene-fee: uint,
    filmed: bool,
    wrapped-at: uint,
    scheduled-at: uint
  }
)

;; Crew data structure
(define-map crew-members
  { crew: principal }
  {
    department: (string-ascii 32),
    hired-at: uint,
    is-active: bool,
    credit-score: uint
  }
)

;; Film reviews
(define-map film-reviews
  { film-id: uint, reviewer: principal }
  { reviewed: bool }
)

;; Crew payments
(define-map payments
  { crew: principal }
  { amount: uint }
)

;; Crew list for iteration
(define-data-var crew-count uint u0)
(define-map crew-roster
  { index: uint }
  { crew: principal }
)

;; ==================== PRIVATE FUNCTIONS ====================

(define-private (is-studio-exec)
  (is-eq tx-sender studio-exec)
)

(define-private (is-crew-member (user principal))
  (match (map-get? crew-members { crew: user })
    crew-data (get is-active crew-data)
    false
  )
)

(define-private (is-film-director (film-id uint) (user principal))
  (match (map-get? films { film-id: film-id })
    film-data (is-eq (get director film-data) user)
    false
  )
)

(define-private (is-valid-production-transition (old-status uint) (new-status uint))
  (or
    ;; Preproduction -> Production
    (and (is-eq old-status status-preproduction) (is-eq new-status status-production))
    ;; Production -> Postproduction
    (and (is-eq old-status status-production) (is-eq new-status status-postproduction))
    ;; Postproduction -> Released
    (and (is-eq old-status status-postproduction) (is-eq new-status status-released))
    ;; Any status -> Shelved (by exec only)
    (and (is-studio-exec) (is-eq new-status status-shelved))
  )
)

(define-private (increment-crew-count)
  (let ((current-count (var-get crew-count)))
    (var-set crew-count (+ current-count u1))
    current-count
  )
)

;; ==================== READ-ONLY FUNCTIONS ====================

(define-read-only (get-film (film-id uint))
  (map-get? films { film-id: film-id })
)

(define-read-only (get-scene (scene-id uint))
  (map-get? scenes { scene-id: scene-id })
)

(define-read-only (get-crew-member (crew principal))
  (map-get? crew-members { crew: crew })
)

(define-read-only (get-payment-balance (crew principal))
  (default-to u0 (get amount (map-get? payments { crew: crew })))
)

(define-read-only (get-film-review (film-id uint) (reviewer principal))
  (default-to false (get reviewed (map-get? film-reviews { film-id: film-id, reviewer: reviewer })))
)

(define-read-only (get-studio-info)
  {
    exec: studio-exec,
    locked: (var-get studio-locked),
    current-film-id: (var-get current-film-id),
    total-films: (var-get total-films),
    total-scenes: (var-get total-scenes),
    total-budget: (var-get total-budget),
    available-budget: (var-get available-budget),
    crew-count: (var-get crew-count)
  }
)

(define-read-only (is-studio-locked)
  (var-get studio-locked)
)

;; ==================== ADMIN FUNCTIONS ====================

(define-public (lock-studio)
  (begin
    (asserts! (is-studio-exec) err-exec-only)
    (var-set studio-locked true)
    (ok true)
  )
)

(define-public (unlock-studio)
  (begin
    (asserts! (is-studio-exec) err-exec-only)
    (var-set studio-locked false)
    (ok true)
  )
)

(define-public (hire-crew (crew principal) (department (string-ascii 32)))
  (begin
    (asserts! (is-studio-exec) err-exec-only)
    (asserts! (not (is-studio-locked)) err-studio-locked)
    (asserts! (> (len department) u0) err-invalid-input)
    (asserts! (not (is-crew-member crew)) err-already-exists)
    
    (let ((index (increment-crew-count)))
      (map-set crew-members
        { crew: crew }
        {
          department: department,
          hired-at: block-height,
          is-active: true,
          credit-score: u0
        }
      )
      (map-set crew-roster
        { index: index }
        { crew: crew }
      )
      (ok true)
    )
  )
)

(define-public (release-crew (crew principal))
  (begin
    (asserts! (is-studio-exec) err-exec-only)
    (asserts! (not (is-studio-locked)) err-studio-locked)
    (asserts! (is-crew-member crew) err-not-found)
    (asserts! (not (is-eq crew studio-exec)) err-unauthorized)
    
    (match (map-get? crew-members { crew: crew })
      crew-data
      (begin
        (map-set crew-members
          { crew: crew }
          (merge crew-data { is-active: false })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; ==================== FILM MANAGEMENT ====================

(define-public (greenlight-film 
  (title (string-ascii 64))
  (synopsis (string-ascii 256))
  (production-budget uint)
  (release-date uint)
  (director principal)
  (required-reviews uint)
)
  (begin
    (asserts! (is-studio-exec) err-exec-only)
    (asserts! (not (is-studio-locked)) err-studio-locked)
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> production-budget u0) err-invalid-input)
    (asserts! (> release-date block-height) err-invalid-input)
    (asserts! (> required-reviews u0) err-invalid-input)
    (asserts! (>= (var-get available-budget) production-budget) err-insufficient-budget)
    
    (let (
      (new-film-id (+ (var-get total-films) u1))
    )
      (map-set films
        { film-id: new-film-id }
        {
          title: title,
          synopsis: synopsis,
          production-budget: production-budget,
          release-date: release-date,
          production-status: status-preproduction,
          director: director,
          completed-scenes: u0,
          total-scenes: u0,
          critic-reviews: u0,
          required-reviews: required-reviews,
          greenlit-at: block-height
        }
      )
      
      (var-set total-films new-film-id)
      (var-set total-budget (+ (var-get total-budget) production-budget))
      (var-set available-budget (- (var-get available-budget) production-budget))
      
      (ok new-film-id)
    )
  )
)

(define-public (update-production-status (film-id uint) (new-status uint))
  (begin
    (asserts! (not (is-studio-locked)) err-studio-locked)
    (asserts! (<= new-status status-shelved) err-invalid-input)
    
    (match (map-get? films { film-id: film-id })
      film-data
      (begin
        (asserts! (is-film-director film-id tx-sender) err-unauthorized)
        (asserts! (not (is-eq (get production-status film-data) new-status)) err-invalid-input)
        (asserts! (is-valid-production-transition (get production-status film-data) new-status) err-invalid-production)
        
        ;; Check reviews for release
        (if (is-eq new-status status-released)
          (asserts! (>= (get critic-reviews film-data) (get required-reviews film-data)) err-insufficient-reviews)
          true
        )
        
        (map-set films
          { film-id: film-id }
          (merge film-data { production-status: new-status })
        )
        
        ;; Set as current film if in production
        (if (is-eq new-status status-production)
          (var-set current-film-id film-id)
          true
        )
        
        (ok true)
      )
      err-not-found
    )
  )
)

(define-public (review-film (film-id uint))
  (begin
    (asserts! (not (is-studio-locked)) err-studio-locked)
    (asserts! (is-crew-member tx-sender) err-unauthorized)
    (asserts! (not (get-film-review film-id tx-sender)) err-already-exists)
    
    (match (map-get? films { film-id: film-id })
      film-data
      (begin
        (asserts! (is-eq (get production-status film-data) status-postproduction) err-invalid-production)
        
        (map-set film-reviews
          { film-id: film-id, reviewer: tx-sender }
          { reviewed: true }
        )
        
        (map-set films
          { film-id: film-id }
          (merge film-data { 
            critic-reviews: (+ (get critic-reviews film-data) u1)
          })
        )
        
        ;; Reward credits
        (match (map-get? crew-members { crew: tx-sender })
          crew-data
          (map-set crew-members
            { crew: tx-sender }
            (merge crew-data { 
              credit-score: (+ (get credit-score crew-data) screen-credits)
            })
          )
          false
        )
        
        (ok true)
      )
      err-not-found
    )
  )
)

;; ==================== SCENE MANAGEMENT ====================

(define-public (schedule-scene
  (film-id uint)
  (script-details (string-ascii 256))
  (cinematographer principal)
  (scene-fee uint)
)
  (begin
    (asserts! (not (is-studio-locked)) err-studio-locked)
    (asserts! (> (len script-details) u0) err-invalid-input)
    (asserts! (> scene-fee u0) err-invalid-input)
    
    (match (map-get? films { film-id: film-id })
      film-data
      (begin
        (asserts! (is-film-director film-id tx-sender) err-unauthorized)
        (asserts! (is-eq (get production-status film-data) status-production) err-film-not-shooting)
        
        (let (
          (new-scene-id (+ (var-get total-scenes) u1))
        )
          (map-set scenes
            { scene-id: new-scene-id }
            {
              film-id: film-id,
              script-details: script-details,
              cinematographer: cinematographer,
              scene-fee: scene-fee,
              filmed: false,
              wrapped-at: u0,
              scheduled-at: block-height
            }
          )
          
          (map-set films
            { film-id: film-id }
            (merge film-data { 
              total-scenes: (+ (get total-scenes film-data) u1)
            })
          )
          
          (var-set total-scenes new-scene-id)
          (ok new-scene-id)
        )
      )
      err-not-found
    )
  )
)

(define-public (wrap-scene (scene-id uint))
  (begin
    (asserts! (not (is-studio-locked)) err-studio-locked)
    
    (match (map-get? scenes { scene-id: scene-id })
      scene-data
      (begin
        (asserts! (is-eq (get cinematographer scene-data) tx-sender) err-unauthorized)
        (asserts! (not (get filmed scene-data)) err-scene-filmed)
        
        (match (map-get? films { film-id: (get film-id scene-data) })
          film-data
          (begin
            (asserts! (is-eq (get production-status film-data) status-production) err-film-not-shooting)
            
            ;; Mark scene as filmed
            (map-set scenes
              { scene-id: scene-id }
              (merge scene-data { 
                filmed: true,
                wrapped-at: block-height
              })
            )
            
            ;; Update film completed scenes count
            (map-set films
              { film-id: (get film-id scene-data) }
              (merge film-data { 
                completed-scenes: (+ (get completed-scenes film-data) u1)
              })
            )
            
            ;; Add fee to crew payments
            (let (
              (current-payment (get-payment-balance tx-sender))
              (new-payment (+ current-payment (get scene-fee scene-data)))
            )
              (map-set payments
                { crew: tx-sender }
                { amount: new-payment }
              )
            )
            
            ;; Reward credits
            (match (map-get? crew-members { crew: tx-sender })
              crew-data
              (map-set crew-members
                { crew: tx-sender }
                (merge crew-data { 
                  credit-score: (+ (get credit-score crew-data) screen-credits)
                })
              )
              false
            )
            
            (ok true)
          )
          err-not-found
        )
      )
      err-not-found
    )
  )
)

;; ==================== FINANCIAL FUNCTIONS ====================

(define-public (fund-studio (amount uint))
  (begin
    (asserts! (not (is-studio-locked)) err-studio-locked)
    (asserts! (> amount u0) err-invalid-input)
    
    ;; Transfer STX to contract
    (match (stx-transfer? amount tx-sender (as-contract tx-sender))
      success
      (begin
        (var-set available-budget (+ (var-get available-budget) amount))
        (ok true)
      )
      error (err error)
    )
  )
)

(define-public (collect-payment)
  (begin
    (asserts! (not (is-studio-locked)) err-studio-locked)
    
    (let (
      (crew-payment (get-payment-balance tx-sender))
    )
      (asserts! (> crew-payment u0) err-insufficient-budget)
      
      ;; Reset crew payment
      (map-set payments
        { crew: tx-sender }
        { amount: u0 }
      )
      
      ;; Transfer STX to crew
      (match (as-contract (stx-transfer? crew-payment tx-sender tx-sender))
        success (ok true)
        error (err error)
      )
    )
  )
)

(define-public (emergency-close-production)
  (begin
    (asserts! (is-studio-exec) err-exec-only)
    
    (let (
      (studio-vault (stx-get-balance (as-contract tx-sender)))
    )
      (asserts! (> studio-vault u0) err-insufficient-budget)
      
      (match (as-contract (stx-transfer? studio-vault tx-sender studio-exec))
        success (ok true)
        error (err error)
      )
    )
  )
)

;; ==================== INITIALIZATION ====================

;; Initialize studio exec as first crew member
(map-set crew-members
  { crew: studio-exec }
  {
    department: "Executive",
    hired-at: block-height,
    is-active: true,
    credit-score: u0
  }
)

(map-set crew-roster
  { index: u0 }
  { crew: studio-exec }
)

(var-set crew-count u1)