;; Grant DAO - Blockchain Scholarship System
;; A decentralized autonomous organization for transparent student scholarship funding
;; version: 1.0.0
;; summary: Smart contract for managing scholarship applications, voting, and fund distribution

;; ===========================================
;; CONSTANTS
;; ===========================================

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-not-active (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-voting-closed (err u107))
(define-constant err-unauthorized (err u108))
(define-constant err-application-not-approved (err u109))
(define-constant err-already-distributed (err u110))

;; Application status constants
(define-constant status-pending u0)
(define-constant status-voting u1)
(define-constant status-approved u2)
(define-constant status-rejected u3)
(define-constant status-distributed u4)

;; Minimum voting threshold (60% approval)
(define-constant min-approval-percentage u60)

;; Maximum scholarship amount (100,000 STX)
(define-constant max-scholarship-amount u100000000000)

;; Voting period (blocks)
(define-constant voting-period u1440) ;; ~10 days

;; ===========================================
;; DATA VARIABLES
;; ===========================================

(define-data-var next-application-id uint u1)
(define-data-var total-fund-balance uint u0)
(define-data-var total-applications uint u0)
(define-data-var total-donors uint u0)
(define-data-var total-distributed uint u0)
(define-data-var dao-active bool true)
(define-data-var min-voting-power uint u1000000) ;; 1 STX minimum to vote

;; ===========================================
;; DATA MAPS
;; ===========================================

;; Scholarship applications
(define-map applications
  uint
  {
    applicant: principal,
    student-name: (string-ascii 100),
    institution: (string-ascii 100),
    program: (string-ascii 100),
    requested-amount: uint,
    application-text: (string-ascii 500),
    status: uint,
    votes-for: uint,
    votes-against: uint,
    total-voters: uint,
    created-at: uint,
    voting-deadline: uint,
    distributed: bool
  }
)

;; Track individual votes to prevent double voting
(define-map votes
  { application-id: uint, voter: principal }
  { vote: bool, voting-power: uint }
)

;; Donor information and voting power
(define-map donors
  principal
  {
    total-contributed: uint,
    voting-power: uint,
    first-contribution: uint,
    last-contribution: uint,
    applications-voted: uint
  }
)

;; Fund contributions tracking
(define-map contributions
  { donor: principal, contribution-id: uint }
  {
    amount: uint,
    block-height: uint,
    timestamp: uint
  }
)

;; Track contribution IDs per donor
(define-map donor-contribution-count principal uint)

;; Administrative settings
(define-map dao-settings
  (string-ascii 50)
  uint
)

;; ===========================================
;; PUBLIC FUNCTIONS
;; ===========================================

;; Initialize DAO settings
(define-public (initialize-dao)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set dao-settings "min-voting-power" u1000000)
    (map-set dao-settings "voting-period" u1440)
    (map-set dao-settings "min-approval-percentage" u60)
    (ok true)
  )
)

;; Contribute funds to the scholarship treasury
(define-public (contribute-funds (amount uint))
  (let (
    (donor tx-sender)
    (current-contribution (default-to u0 (get total-contributed (map-get? donors donor))))
    (contribution-id (+ (default-to u0 (map-get? donor-contribution-count donor)) u1))
  )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (var-get dao-active) err-not-active)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount donor (as-contract tx-sender)))
    
    ;; Update total fund balance
    (var-set total-fund-balance (+ (var-get total-fund-balance) amount))
    
    ;; Update or create donor record
    (map-set donors donor {
      total-contributed: (+ current-contribution amount),
      voting-power: (+ current-contribution amount),
      first-contribution: (if (is-eq current-contribution u0) stacks-block-height (default-to stacks-block-height (get first-contribution (map-get? donors donor)))),
      last-contribution: stacks-block-height,
      applications-voted: (default-to u0 (get applications-voted (map-get? donors donor)))
    })
    
    ;; Record this specific contribution
    (map-set contributions { donor: donor, contribution-id: contribution-id } {
      amount: amount,
      block-height: stacks-block-height,
      timestamp: stacks-block-height
    })
    
    ;; Update contribution count
    (map-set donor-contribution-count donor contribution-id)
    
    ;; Update total donors count if new donor
    (if (is-eq current-contribution u0)
      (var-set total-donors (+ (var-get total-donors) u1))
      true
    )
    
    (print { event: "funds-contributed", donor: donor, amount: amount, total-balance: (var-get total-fund-balance) })
    (ok true)
  )
)

;; Submit scholarship application
(define-public (apply-for-scholarship 
    (student-name (string-ascii 100))
    (institution (string-ascii 100))
    (program (string-ascii 100))
    (requested-amount uint)
    (application-text (string-ascii 500))
  )
  (let (
    (application-id (var-get next-application-id))
    (voting-deadline (+ stacks-block-height voting-period))
  )
    (asserts! (var-get dao-active) err-not-active)
    (asserts! (> requested-amount u0) err-invalid-amount)
    (asserts! (<= requested-amount max-scholarship-amount) err-invalid-amount)
    (asserts! (>= (len student-name) u2) err-invalid-amount)
    (asserts! (>= (len institution) u2) err-invalid-amount)
    (asserts! (>= (len program) u2) err-invalid-amount)
    (asserts! (>= (len application-text) u10) err-invalid-amount)
    
    ;; Create application record
    (map-set applications application-id {
      applicant: tx-sender,
      student-name: student-name,
      institution: institution,
      program: program,
      requested-amount: requested-amount,
      application-text: application-text,
      status: status-voting,
      votes-for: u0,
      votes-against: u0,
      total-voters: u0,
      created-at: stacks-block-height,
      voting-deadline: voting-deadline,
      distributed: false
    })
    
    ;; Update counters
    (var-set next-application-id (+ application-id u1))
    (var-set total-applications (+ (var-get total-applications) u1))
    
    (print { event: "application-submitted", application-id: application-id, applicant: tx-sender, amount: requested-amount })
    (ok application-id)
  )
)

;; Vote on scholarship application
(define-public (vote-on-application (application-id uint) (vote bool))
  (let (
    (voter tx-sender)
    (donor-info (unwrap! (map-get? donors voter) err-unauthorized))
    (application (unwrap! (map-get? applications application-id) err-not-found))
    (voting-power (get voting-power donor-info))
    (existing-vote (map-get? votes { application-id: application-id, voter: voter }))
  )
    (asserts! (var-get dao-active) err-not-active)
    (asserts! (>= voting-power (var-get min-voting-power)) err-unauthorized)
    (asserts! (is-eq (get status application) status-voting) err-not-active)
    (asserts! (<= stacks-block-height (get voting-deadline application)) err-voting-closed)
    (asserts! (is-none existing-vote) err-already-voted)
    
    ;; Record the vote
    (map-set votes { application-id: application-id, voter: voter } {
      vote: vote,
      voting-power: voting-power
    })
    
    ;; Update application vote counts
    (map-set applications application-id
      (merge application {
        votes-for: (if vote (+ (get votes-for application) voting-power) (get votes-for application)),
        votes-against: (if vote (get votes-against application) (+ (get votes-against application) voting-power)),
        total-voters: (+ (get total-voters application) u1)
      })
    )
    
    ;; Update donor's voting activity
    (map-set donors voter
      (merge donor-info {
        applications-voted: (+ (get applications-voted donor-info) u1)
      })
    )
    
    (print { event: "vote-cast", application-id: application-id, voter: voter, vote: vote, voting-power: voting-power })
    (ok true)
  )
)

;; Finalize voting and determine application status
(define-public (finalize-application (application-id uint))
  (let (
    (application (unwrap! (map-get? applications application-id) err-not-found))
    (total-votes (+ (get votes-for application) (get votes-against application)))
    (approval-percentage (if (> total-votes u0) (/ (* (get votes-for application) u100) total-votes) u0))
    (new-status (if (>= approval-percentage min-approval-percentage) status-approved status-rejected))
  )
    (asserts! (var-get dao-active) err-not-active)
    (asserts! (is-eq (get status application) status-voting) err-not-active)
    (asserts! (> stacks-block-height (get voting-deadline application)) err-voting-closed)
    
    ;; Update application status
    (map-set applications application-id
      (merge application { status: new-status })
    )
    
    (print { 
      event: "application-finalized", 
      application-id: application-id, 
      status: new-status,
      votes-for: (get votes-for application),
      votes-against: (get votes-against application),
      approval-percentage: approval-percentage
    })
    (ok new-status)
  )
)

;; Distribute approved scholarship
(define-public (distribute-scholarship (application-id uint))
  (let (
    (application (unwrap! (map-get? applications application-id) err-not-found))
    (requested-amount (get requested-amount application))
    (current-balance (var-get total-fund-balance))
  )
    (asserts! (var-get dao-active) err-not-active)
    (asserts! (is-eq (get status application) status-approved) err-application-not-approved)
    (asserts! (not (get distributed application)) err-already-distributed)
    (asserts! (>= current-balance requested-amount) err-insufficient-funds)
    
    ;; Transfer scholarship to student
    (try! (as-contract (stx-transfer? requested-amount tx-sender (get applicant application))))
    
    ;; Update application as distributed
    (map-set applications application-id
      (merge application { 
        distributed: true,
        status: status-distributed
      })
    )
    
    ;; Update fund balance and total distributed
    (var-set total-fund-balance (- current-balance requested-amount))
    (var-set total-distributed (+ (var-get total-distributed) requested-amount))
    
    (print { 
      event: "scholarship-distributed", 
      application-id: application-id, 
      recipient: (get applicant application), 
      amount: requested-amount 
    })
    (ok true)
  )
)

;; Emergency pause/unpause DAO (admin only)
(define-public (set-dao-status (active bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set dao-active active)
    (print { event: "dao-status-changed", active: active })
    (ok true)
  )
)

;; Update minimum voting power (admin only)
(define-public (update-min-voting-power (new-minimum uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-minimum u0) err-invalid-amount)
    (var-set min-voting-power new-minimum)
    (map-set dao-settings "min-voting-power" new-minimum)
    (print { event: "min-voting-power-updated", new-minimum: new-minimum })
    (ok true)
  )
)

;; ===========================================
;; READ-ONLY FUNCTIONS
;; ===========================================

;; Get application details
(define-read-only (get-application (application-id uint))
  (map-get? applications application-id)
)

;; Get donor information
(define-read-only (get-donor-info (donor principal))
  (map-get? donors donor)
)

;; Get vote information
(define-read-only (get-vote-info (application-id uint) (voter principal))
  (map-get? votes { application-id: application-id, voter: voter })
)

;; Get total fund balance
(define-read-only (get-fund-balance)
  (var-get total-fund-balance)
)

;; Get DAO statistics
(define-read-only (get-dao-stats)
  {
    total-fund-balance: (var-get total-fund-balance),
    total-applications: (var-get total-applications),
    total-donors: (var-get total-donors),
    total-distributed: (var-get total-distributed),
    dao-active: (var-get dao-active),
    next-application-id: (var-get next-application-id)
  }
)

;; Check if user can vote
(define-read-only (can-vote (voter principal))
  (match (map-get? donors voter)
    donor-info (>= (get voting-power donor-info) (var-get min-voting-power))
    false
  )
)

;; Get application status string
(define-read-only (get-application-status-name (status-code uint))
  (if (is-eq status-code status-pending) "pending"
    (if (is-eq status-code status-voting) "voting"
      (if (is-eq status-code status-approved) "approved"
        (if (is-eq status-code status-rejected) "rejected"
          (if (is-eq status-code status-distributed) "distributed"
            "unknown"
          )
        )
      )
    )
  )
)

;; Get voting progress for application
(define-read-only (get-voting-progress (application-id uint))
  (match (map-get? applications application-id)
    application
    (let (
      (total-votes (+ (get votes-for application) (get votes-against application)))
      (approval-percentage (if (> total-votes u0) (/ (* (get votes-for application) u100) total-votes) u0))
    )
      (some {
        votes-for: (get votes-for application),
        votes-against: (get votes-against application),
        total-votes: total-votes,
        approval-percentage: approval-percentage,
        voting-deadline: (get voting-deadline application),
        blocks-remaining: (if (> (get voting-deadline application) stacks-block-height) (- (get voting-deadline application) stacks-block-height) u0),
        is-voting-active: (and (is-eq (get status application) status-voting) (<= stacks-block-height (get voting-deadline application)))
      })
    )
    none
  )
)

;; Get contribution history for donor
(define-read-only (get-donor-contributions (donor principal) (max-contributions uint))
  (let (
    (contribution-count (default-to u0 (map-get? donor-contribution-count donor)))
    (contributions-to-fetch (if (<= max-contributions contribution-count) max-contributions contribution-count))
  )
    (if (> contribution-count u0)
      (some {
        total-contributions: contribution-count,
        recent-contributions: (get-recent-contributions-helper donor contributions-to-fetch)
      })
      none
    )
  )
)

;; Helper function for getting recent contributions
(define-read-only (get-recent-contributions-helper (donor principal) (count uint))
  (let (
    (total-count (default-to u0 (map-get? donor-contribution-count donor)))
  )
    (map-get? contributions { donor: donor, contribution-id: total-count })
  )
)

;; Get system configuration
(define-read-only (get-dao-config)
  {
    min-voting-power: (var-get min-voting-power),
    voting-period: voting-period,
    min-approval-percentage: min-approval-percentage,
    max-scholarship-amount: max-scholarship-amount,
    contract-owner: contract-owner
  }
)

