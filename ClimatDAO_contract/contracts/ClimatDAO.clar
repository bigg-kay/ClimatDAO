;; title: ClimatDAO
;; version: 1.0.0
;; summary: Climate-focused voting platform for environmental project prioritization
;; description: A decentralized autonomous organization for environmental project funding
;;              with on-chain impact assessment oracles and transparent fund distribution

;; ==================== TRAITS ====================

;; ==================== TOKEN DEFINITIONS ====================

;; Governance token for voting power
(define-fungible-token climate-token)

;; ==================== CONSTANTS ====================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROJECT-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-VOTED (err u102))
(define-constant ERR-VOTING-CLOSED (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-INVALID-AMOUNT (err u105))
(define-constant ERR-PROJECT-NOT-APPROVED (err u106))
(define-constant ERR-FUNDS-ALREADY-DISTRIBUTED (err u107))
(define-constant ERR-ORACLE-NOT-AUTHORIZED (err u108))
(define-constant ERR-INVALID-IMPACT-SCORE (err u109))
(define-constant ERR-VOTING-NOT-ENDED (err u110))
(define-constant ERR-ALREADY-MEMBER (err u111))
(define-constant ERR-NOT-MEMBER (err u112))
(define-constant ERR-INVALID-PROJECT-ID (err u113))

;; Project status constants
(define-constant STATUS-PENDING u0)
(define-constant STATUS-VOTING u1)
(define-constant STATUS-APPROVED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-FUNDED u4)
(define-constant STATUS-COMPLETED u5)

;; Voting parameters
(define-constant VOTING-PERIOD u144) ;; ~24 hours in blocks (assuming 10 min blocks)
(define-constant MIN-APPROVAL-PERCENTAGE u60) ;; 60% approval needed
(define-constant INITIAL-TOKEN-AMOUNT u1000000) ;; Initial tokens for contract

;; ==================== DATA VARIABLES ====================

;; Contract administrator
(define-data-var contract-admin principal tx-sender)

;; Project counter
(define-data-var project-counter uint u0)

;; Treasury balance
(define-data-var treasury-balance uint u0)

;; Total distributed funds
(define-data-var total-distributed uint u0)

;; ==================== DATA MAPS ====================

;; Environmental projects seeking funding
(define-map projects
    uint ;; project-id
    {
        creator: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        funding-goal: uint,
        funds-received: uint,
        status: uint,
        votes-for: uint,
        votes-against: uint,
        voting-start-block: uint,
        voting-end-block: uint,
        impact-score: uint,
        carbon-offset-estimate: uint,
        funds-distributed: bool
    }
)

;; Member voting records per project
(define-map member-votes
    { project-id: uint, voter: principal }
    { vote: bool, weight: uint }
)

;; DAO members with their voting power
(define-map members
    principal
    {
        voting-power: uint,
        projects-created: uint,
        total-votes-cast: uint,
        joined-at-block: uint
    }
)

;; Authorized impact assessment oracles
(define-map authorized-oracles
    principal
    { authorized: bool, assessments-made: uint }
)

;; Impact assessments by oracles
(define-map impact-assessments
    { project-id: uint, oracle: principal }
    {
        impact-score: uint,
        carbon-offset: uint,
        assessment-block: uint,
        notes: (string-ascii 200)
    }
)

;; Fund distribution records
(define-map fund-distributions
    uint ;; project-id
    {
        amount: uint,
        recipient: principal,
        distribution-block: uint,
        milestone: uint
    }
)

;; ==================== PUBLIC FUNCTIONS ====================

;; Join DAO as a member
(define-public (join-dao)
    (let
        (
            (caller tx-sender)
            (existing-member (map-get? members caller))
        )
        (asserts! (is-none existing-member) ERR-ALREADY-MEMBER)

        ;; Mint initial voting tokens
        (try! (ft-mint? climate-token u100 caller))

        ;; Register member
        (map-set members caller {
            voting-power: u100,
            projects-created: u0,
            total-votes-cast: u0,
            joined-at-block: stacks-block-height
        })

        (ok true)
    )
)

;; Submit a new environmental project proposal
(define-public (submit-project (title (string-ascii 100))
                               (description (string-ascii 500))
                               (funding-goal uint)
                               (carbon-offset-estimate uint))
    (let
        (
            (caller tx-sender)
            (project-id (+ (var-get project-counter) u1))
            (member-data (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
        )
        (asserts! (> funding-goal u0) ERR-INVALID-AMOUNT)

        ;; Create the project
        (map-set projects project-id {
            creator: caller,
            title: title,
            description: description,
            funding-goal: funding-goal,
            funds-received: u0,
            status: STATUS-PENDING,
            votes-for: u0,
            votes-against: u0,
            voting-start-block: u0,
            voting-end-block: u0,
            impact-score: u0,
            carbon-offset-estimate: carbon-offset-estimate,
            funds-distributed: false
        })

        ;; Update member's project count
        (map-set members caller (merge member-data {
            projects-created: (+ (get projects-created member-data) u1)
        }))

        ;; Increment project counter
        (var-set project-counter project-id)

        (ok project-id)
    )
)

;; Start voting period for a project (admin or oracle only)
(define-public (start-voting (project-id uint))
    (let
        (
            (caller tx-sender)
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
            (oracle-data (map-get? authorized-oracles caller))
            (is-oracle (match oracle-data oracle-info (get authorized oracle-info) false))
        )
        (asserts! (or (is-eq caller (var-get contract-admin)) is-oracle) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status project) STATUS-PENDING) ERR-PROJECT-NOT-FOUND)

        ;; Update project status to voting
        (map-set projects project-id (merge project {
            status: STATUS-VOTING,
            voting-start-block: stacks-block-height,
            voting-end-block: (+ stacks-block-height VOTING-PERIOD)
        }))

        (ok true)
    )
)

;; Cast vote on a project
(define-public (cast-vote (project-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
            (member-data (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
            (voting-power (get voting-power member-data))
            (existing-vote (map-get? member-votes { project-id: project-id, voter: caller }))
        )
        ;; Verify voting is active
        (asserts! (is-eq (get status project) STATUS-VOTING) ERR-VOTING-CLOSED)
        (asserts! (<= stacks-block-height (get voting-end-block project)) ERR-VOTING-CLOSED)
        (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
        (asserts! (> voting-power u0) ERR-NOT-AUTHORIZED)

        ;; Record the vote
        (map-set member-votes
            { project-id: project-id, voter: caller }
            { vote: vote-for, weight: voting-power }
        )

        ;; Update vote counts
        (if vote-for
            (map-set projects project-id (merge project {
                votes-for: (+ (get votes-for project) voting-power)
            }))
            (map-set projects project-id (merge project {
                votes-against: (+ (get votes-against project) voting-power)
            }))
        )

        ;; Update member vote count
        (map-set members caller (merge member-data {
            total-votes-cast: (+ (get total-votes-cast member-data) u1)
        }))

        (ok true)
    )
)

;; Finalize voting and determine project status
(define-public (finalize-voting (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
            (total-votes (+ (get votes-for project) (get votes-against project)))
            (approval-percentage (if (> total-votes u0)
                                    (/ (* (get votes-for project) u100) total-votes)
                                    u0))
        )
        ;; Verify voting period has ended
        (asserts! (is-eq (get status project) STATUS-VOTING) ERR-VOTING-CLOSED)
        (asserts! (> stacks-block-height (get voting-end-block project)) ERR-VOTING-NOT-ENDED)

        ;; Determine outcome
        (if (>= approval-percentage MIN-APPROVAL-PERCENTAGE)
            (map-set projects project-id (merge project {
                status: STATUS-APPROVED
            }))
            (map-set projects project-id (merge project {
                status: STATUS-REJECTED
            }))
        )

        (ok approval-percentage)
    )
)

;; Contribute funds to the DAO treasury
(define-public (contribute-to-treasury (amount uint))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)

        ;; Transfer STX to contract
        (try! (stx-transfer? amount caller (as-contract tx-sender)))

        ;; Update treasury balance
        (var-set treasury-balance (+ (var-get treasury-balance) amount))

        (ok amount)
    )
)

;; Distribute funds to an approved project
(define-public (distribute-funds (project-id uint) (amount uint))
    (let
        (
            (caller tx-sender)
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
            (recipient (get creator project))
        )
        ;; Only admin can distribute funds
        (asserts! (is-eq caller (var-get contract-admin)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status project) STATUS-APPROVED) ERR-PROJECT-NOT-APPROVED)
        (asserts! (not (get funds-distributed project)) ERR-FUNDS-ALREADY-DISTRIBUTED)
        (asserts! (<= amount (var-get treasury-balance)) ERR-INSUFFICIENT-FUNDS)
        (asserts! (<= amount (get funding-goal project)) ERR-INVALID-AMOUNT)

        ;; Transfer funds from contract to project creator
        (try! (as-contract (stx-transfer? amount tx-sender recipient)))

        ;; Update project
        (map-set projects project-id (merge project {
            funds-received: (+ (get funds-received project) amount),
            status: STATUS-FUNDED,
            funds-distributed: true
        }))

        ;; Record distribution
        (map-set fund-distributions project-id {
            amount: amount,
            recipient: recipient,
            distribution-block: stacks-block-height,
            milestone: u1
        })

        ;; Update treasury
        (var-set treasury-balance (- (var-get treasury-balance) amount))
        (var-set total-distributed (+ (var-get total-distributed) amount))

        (ok amount)
    )
)

;; ==================== ORACLE FUNCTIONS ====================

;; Authorize a new impact assessment oracle
(define-public (authorize-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)

        (map-set authorized-oracles oracle {
            authorized: true,
            assessments-made: u0
        })

        (ok true)
    )
)

;; Revoke oracle authorization
(define-public (revoke-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)

        (map-set authorized-oracles oracle {
            authorized: false,
            assessments-made: u0
        })

        (ok true)
    )
)

;; Submit impact assessment for a project
(define-public (submit-impact-assessment (project-id uint)
                                          (impact-score uint)
                                          (carbon-offset uint)
                                          (notes (string-ascii 200)))
    (let
        (
            (caller tx-sender)
            (oracle-data (unwrap! (map-get? authorized-oracles caller) ERR-ORACLE-NOT-AUTHORIZED))
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
        )
        (asserts! (get authorized oracle-data) ERR-ORACLE-NOT-AUTHORIZED)
        (asserts! (<= impact-score u100) ERR-INVALID-IMPACT-SCORE)

        ;; Record assessment
        (map-set impact-assessments
            { project-id: project-id, oracle: caller }
            {
                impact-score: impact-score,
                carbon-offset: carbon-offset,
                assessment-block: stacks-block-height,
                notes: notes
            }
        )

        ;; Update project impact score
        (map-set projects project-id (merge project {
            impact-score: impact-score
        }))

        ;; Update oracle stats
        (map-set authorized-oracles caller (merge oracle-data {
            assessments-made: (+ (get assessments-made oracle-data) u1)
        }))

        (ok true)
    )
)

;; Mark project as completed (oracle verified)
(define-public (mark-project-completed (project-id uint))
    (let
        (
            (caller tx-sender)
            (oracle-data (unwrap! (map-get? authorized-oracles caller) ERR-ORACLE-NOT-AUTHORIZED))
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
        )
        (asserts! (get authorized oracle-data) ERR-ORACLE-NOT-AUTHORIZED)
        (asserts! (is-eq (get status project) STATUS-FUNDED) ERR-PROJECT-NOT-APPROVED)

        (map-set projects project-id (merge project {
            status: STATUS-COMPLETED
        }))

        (ok true)
    )
)

;; ==================== ADMIN FUNCTIONS ====================

;; Transfer admin role
(define-public (transfer-admin (new-admin principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
        (var-set contract-admin new-admin)
        (ok true)
    )
)

;; Mint additional governance tokens to a member
(define-public (mint-tokens (recipient principal) (amount uint))
    (let
        (
            (member-data (unwrap! (map-get? members recipient) ERR-NOT-MEMBER))
        )
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)

        (try! (ft-mint? climate-token amount recipient))

        ;; Update member voting power
        (map-set members recipient (merge member-data {
            voting-power: (+ (get voting-power member-data) amount)
        }))

        (ok amount)
    )
)

;; ==================== READ-ONLY FUNCTIONS ====================

;; Get project details
(define-read-only (get-project (project-id uint))
    (map-get? projects project-id)
)

;; Get member details
(define-read-only (get-member (member principal))
    (map-get? members member)
)

;; Get member's vote on a project
(define-read-only (get-member-vote (project-id uint) (voter principal))
    (map-get? member-votes { project-id: project-id, voter: voter })
)

;; Get oracle status
(define-read-only (get-oracle-status (oracle principal))
    (map-get? authorized-oracles oracle)
)

;; Get impact assessment
(define-read-only (get-impact-assessment (project-id uint) (oracle principal))
    (map-get? impact-assessments { project-id: project-id, oracle: oracle })
)

;; Get fund distribution record
(define-read-only (get-fund-distribution (project-id uint))
    (map-get? fund-distributions project-id)
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (var-get treasury-balance)
)

;; Get total projects count
(define-read-only (get-project-count)
    (var-get project-counter)
)

;; Get total distributed funds
(define-read-only (get-total-distributed)
    (var-get total-distributed)
)

;; Get contract admin
(define-read-only (get-admin)
    (var-get contract-admin)
)

;; Check if voting is active for a project
(define-read-only (is-voting-active (project-id uint))
    (match (map-get? projects project-id)
        project (and
            (is-eq (get status project) STATUS-VOTING)
            (<= stacks-block-height (get voting-end-block project))
        )
        false
    )
)

;; Calculate approval percentage for a project
(define-read-only (get-approval-percentage (project-id uint))
    (match (map-get? projects project-id)
        project (let
            (
                (total-votes (+ (get votes-for project) (get votes-against project)))
            )
            (if (> total-votes u0)
                (some (/ (* (get votes-for project) u100) total-votes))
                (some u0)
            )
        )
        none
    )
)

;; Get token balance
(define-read-only (get-token-balance (account principal))
    (ft-get-balance climate-token account)
)

;; Get voting power for a member
(define-read-only (get-voting-power (member principal))
    (match (map-get? members member)
        member-data (get voting-power member-data)
        u0
    )
)

;; ==================== PRIVATE FUNCTIONS ====================

;; Verify member exists
(define-private (is-member (account principal))
    (is-some (map-get? members account))
)

;; Verify oracle is authorized
(define-private (is-authorized-oracle (oracle principal))
    (match (map-get? authorized-oracles oracle)
        oracle-data (get authorized oracle-data)
        false
    )
)
