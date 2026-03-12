;; Neighborhood DAO - Blockchain-based local community funding system
;; A decentralized autonomous organization for managing community project proposals,
;; voting, and funding allocation within local neighborhoods.

;; ============================================================================
;; CONSTANTS
;; ============================================================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u1000))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u1001))
(define-constant ERR-VOTING-PERIOD-ENDED (err u1002))
(define-constant ERR-VOTING-PERIOD-ACTIVE (err u1003))
(define-constant ERR-ALREADY-VOTED (err u1004))
(define-constant ERR-INSUFFICIENT-FUNDS (err u1005))
(define-constant ERR-PROPOSAL-NOT-APPROVED (err u1006))
(define-constant ERR-FUNDING-ALREADY-RELEASED (err u1007))
(define-constant ERR-INVALID-AMOUNT (err u1008))
(define-constant ERR-MEMBER-NOT-FOUND (err u1009))
(define-constant ERR-ALREADY-MEMBER (err u1010))
(define-constant ERR-INVALID-VOTING-PERIOD (err u1011))

;; DAO Configuration
(define-constant VOTING-PERIOD u144) ;; ~1 day in blocks (10min blocks)
(define-constant MIN-PROPOSAL-AMOUNT u1000000) ;; 1 STX minimum
(define-constant QUORUM-PERCENTAGE u30) ;; 30% of members needed for quorum
(define-constant APPROVAL-THRESHOLD u51) ;; 51% approval needed
(define-constant MAX-PROPOSAL-AMOUNT u100000000000) ;; 100k STX maximum

;; Contract deployer (DAO admin)
(define-constant CONTRACT-OWNER tx-sender)

;; ============================================================================
;; DATA STRUCTURES
;; ============================================================================

;; Proposal structure
(define-map proposals
    { proposal-id: uint }
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposer: principal,
        amount: uint,
        recipient: principal,
        start-block: uint,
        end-block: uint,
        yes-votes: uint,
        no-votes: uint,
        executed: bool,
        approved: bool
    }
)

;; Member information
(define-map members
    { member: principal }
    {
        joined-at: uint,
        reputation-score: uint,
        proposals-created: uint,
        votes-cast: uint,
        active: bool
    }
)

;; Voting records
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote: bool, ;; true = yes, false = no
        voting-power: uint,
        block-height: uint
    }
)

;; Member contributions/deposits
(define-map member-contributions
    { member: principal }
    { total-contributed: uint, available-balance: uint }
)

;; ============================================================================
;; DATA VARIABLES
;; ============================================================================

(define-data-var proposal-counter uint u0)
(define-data-var total-members uint u0)
(define-data-var total-treasury uint u0)
(define-data-var dao-active bool true)

;; ============================================================================
;; PRIVATE FUNCTIONS
;; ============================================================================

;; Calculate voting power based on contribution and reputation
(define-private (calculate-voting-power (member principal))
    (let (
        (member-data (unwrap! (map-get? members { member: member }) u0))
        (contribution-data (default-to { total-contributed: u0, available-balance: u0 }
                          (map-get? member-contributions { member: member })))
    )
        (+ 
            ;; Base voting power (1 vote per member)
            u1
            ;; Contribution-based voting power (1 vote per 10 STX contributed)
            (/ (get total-contributed contribution-data) u10000000)
            ;; Reputation-based voting power
            (/ (get reputation-score member-data) u100)
        )
    )
)

;; Check if proposal meets quorum requirements
(define-private (meets-quorum (proposal-id uint))
    (let (
        (proposal-data (unwrap! (map-get? proposals { proposal-id: proposal-id }) false))
        (total-votes (+ (get yes-votes proposal-data) (get no-votes proposal-data)))
        (required-quorum (/ (* (var-get total-members) QUORUM-PERCENTAGE) u100))
    )
        (>= total-votes required-quorum)
    )
)

;; Check if proposal is approved (meets approval threshold)
(define-private (is-approved (proposal-id uint))
    (let (
        (proposal-data (unwrap! (map-get? proposals { proposal-id: proposal-id }) false))
        (total-votes (+ (get yes-votes proposal-data) (get no-votes proposal-data)))
    )
        (and 
            (meets-quorum proposal-id)
            (>= (* (get yes-votes proposal-data) u100) 
                (* total-votes APPROVAL-THRESHOLD))
        )
    )
)

;; Update member reputation based on voting participation
(define-private (update-member-reputation (member principal) (participated bool))
    (let (
        (member-data (unwrap! (map-get? members { member: member }) false))
        (reputation-change (if participated u10 u0))
    )
        (map-set members
            { member: member }
            (merge member-data {
                reputation-score: (+ (get reputation-score member-data) reputation-change),
                votes-cast: (+ (get votes-cast member-data) u1)
            })
        )
    )
)

;; Validate proposal parameters
(define-private (validate-proposal (amount uint) (recipient principal))
    (and 
        (>= amount MIN-PROPOSAL-AMOUNT)
        (<= amount MAX-PROPOSAL-AMOUNT)
        (not (is-eq recipient tx-sender))
    )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - MEMBER MANAGEMENT
;; ============================================================================

;; Join the DAO as a member
(define-public (join-dao)
    (let (
        (existing-member (map-get? members { member: tx-sender }))
    )
        (asserts! (is-none existing-member) ERR-ALREADY-MEMBER)
        (map-set members
            { member: tx-sender }
            {
                joined-at: stacks-block-height,
                reputation-score: u100, ;; Starting reputation
                proposals-created: u0,
                votes-cast: u0,
                active: true
            }
        )
        (map-set member-contributions
            { member: tx-sender }
            { total-contributed: u0, available-balance: u0 }
        )
        (var-set total-members (+ (var-get total-members) u1))
        (ok "Successfully joined the DAO")
    )
)

;; Contribute funds to the DAO treasury
(define-public (contribute (amount uint))
    (let (
        (member-data (unwrap! (map-get? members { member: tx-sender }) ERR-MEMBER-NOT-FOUND))
        (contribution-data (default-to { total-contributed: u0, available-balance: u0 }
                          (map-get? member-contributions { member: tx-sender })))
    )
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (get active member-data) ERR-NOT-AUTHORIZED)
        
        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Update member contribution record
        (map-set member-contributions
            { member: tx-sender }
            {
                total-contributed: (+ (get total-contributed contribution-data) amount),
                available-balance: (+ (get available-balance contribution-data) amount)
            }
        )
        
        ;; Update DAO treasury
        (var-set total-treasury (+ (var-get total-treasury) amount))
        
        ;; Update member reputation
        (map-set members
            { member: tx-sender }
            (merge member-data {
                reputation-score: (+ (get reputation-score member-data) (/ amount u1000000))
            })
        )
        
        (ok amount)
    )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - PROPOSAL MANAGEMENT
;; ============================================================================

;; Create a new funding proposal
(define-public (create-proposal (title (string-ascii 100)) 
                              (description (string-ascii 500))
                              (amount uint)
                              (recipient principal))
    (let (
        (proposal-id (+ (var-get proposal-counter) u1))
        (member-data (unwrap! (map-get? members { member: tx-sender }) ERR-MEMBER-NOT-FOUND))
        (end-block (+ stacks-block-height VOTING-PERIOD))
    )
        (asserts! (get active member-data) ERR-NOT-AUTHORIZED)
        (asserts! (var-get dao-active) ERR-NOT-AUTHORIZED)
        (asserts! (validate-proposal amount recipient) ERR-INVALID-AMOUNT)
        (asserts! (<= amount (var-get total-treasury)) ERR-INSUFFICIENT-FUNDS)
        
        ;; Create proposal
        (map-set proposals
            { proposal-id: proposal-id }
            {
                title: title,
                description: description,
                proposer: tx-sender,
                amount: amount,
                recipient: recipient,
                start-block: stacks-block-height,
                end-block: end-block,
                yes-votes: u0,
                no-votes: u0,
                executed: false,
                approved: false
            }
        )
        
        ;; Update member stats
        (map-set members
            { member: tx-sender }
            (merge member-data {
                proposals-created: (+ (get proposals-created member-data) u1)
            })
        )
        
        ;; Increment proposal counter
        (var-set proposal-counter proposal-id)
        
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
    (let (
        (proposal-data (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
        (member-data (unwrap! (map-get? members { member: tx-sender }) ERR-MEMBER-NOT-FOUND))
        (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
        (voting-power (calculate-voting-power tx-sender))
    )
        (asserts! (get active member-data) ERR-NOT-AUTHORIZED)
        (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
        (asserts! (<= stacks-block-height (get end-block proposal-data)) ERR-VOTING-PERIOD-ENDED)
        
        ;; Record vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            {
                vote: vote-yes,
                voting-power: voting-power,
                block-height: stacks-block-height
            }
        )
        
        ;; Update proposal vote counts
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal-data {
                yes-votes: (if vote-yes 
                             (+ (get yes-votes proposal-data) voting-power)
                             (get yes-votes proposal-data)),
                no-votes: (if vote-yes 
                            (get no-votes proposal-data)
                            (+ (get no-votes proposal-data) voting-power))
            })
        )
        
        ;; Update member reputation
        (update-member-reputation tx-sender true)
        
        (ok "Vote recorded successfully")
    )
)

;; Execute an approved proposal
(define-public (execute-proposal (proposal-id uint))
    (let (
        (proposal-data (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
    )
        (asserts! (> stacks-block-height (get end-block proposal-data)) ERR-VOTING-PERIOD-ACTIVE)
        (asserts! (not (get executed proposal-data)) ERR-FUNDING-ALREADY-RELEASED)
        (asserts! (is-approved proposal-id) ERR-PROPOSAL-NOT-APPROVED)
        (asserts! (<= (get amount proposal-data) (var-get total-treasury)) ERR-INSUFFICIENT-FUNDS)
        
        ;; Transfer funds to recipient
        (try! (as-contract (stx-transfer? (get amount proposal-data) 
                                        tx-sender 
                                        (get recipient proposal-data))))
        
        ;; Mark proposal as executed and approved
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal-data {
                executed: true,
                approved: true
            })
        )
        
        ;; Update treasury
        (var-set total-treasury (- (var-get total-treasury) (get amount proposal-data)))
        
        ;; Reward proposer with reputation boost
        (let (
            (proposer-data (unwrap! (map-get? members { member: (get proposer proposal-data) }) ERR-MEMBER-NOT-FOUND))
        )
            (map-set members
                { member: (get proposer proposal-data) }
                (merge proposer-data {
                    reputation-score: (+ (get reputation-score proposer-data) u50)
                })
            )
        )
        
        (ok (get amount proposal-data))
    )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - READ-ONLY
;; ============================================================================

;; Get proposal details
(define-read-only (get-proposal-info (proposal-id uint))
    (map-get? proposals { proposal-id: proposal-id })
)

;; Get member information
(define-read-only (get-member-info (member principal))
    (map-get? members { member: member })
)

;; Get member contributions
(define-read-only (get-member-contributions (member principal))
    (map-get? member-contributions { member: member })
)

;; Get vote information
(define-read-only (get-vote-info (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get DAO statistics
(define-read-only (get-dao-stats)
    {
        total-proposals: (var-get proposal-counter),
        total-members: (var-get total-members),
        total-treasury: (var-get total-treasury),
        dao-active: (var-get dao-active)
    }
)

;; Check if address is a member
(define-read-only (is-member (address principal))
    (match (map-get? members { member: address })
        member-data (get active member-data)
        false
    )
)

;; Get voting power for a member
(define-read-only (get-voting-power (member principal))
    (calculate-voting-power member)
)

;; Check proposal status
(define-read-only (get-proposal-status (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal-data
        (some {
            is-active: (<= stacks-block-height (get end-block proposal-data)),
            meets-quorum: (meets-quorum proposal-id),
            is-approved: (is-approved proposal-id),
            is-executed: (get executed proposal-data)
        })
        none
    )
)

;; ============================================================================
;; ADMIN FUNCTIONS
;; ============================================================================

;; Emergency pause/unpause DAO operations
(define-public (toggle-dao-status)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set dao-active (not (var-get dao-active)))
        (ok (var-get dao-active))
    )
)

