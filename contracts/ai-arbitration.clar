;; AI Arbitration Contract
;; A decentralized system for resolving AI liability disputes through structured arbitration

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INVALID_DISPUTE (err u101))
(define-constant ERR_DISPUTE_NOT_FOUND (err u102))
(define-constant ERR_DISPUTE_ALREADY_RESOLVED (err u103))
(define-constant ERR_INSUFFICIENT_STAKE (err u104))
(define-constant ERR_INVALID_VOTE (err u105))
(define-constant ERR_VOTING_ENDED (err u106))
(define-constant ERR_VOTING_NOT_ENDED (err u107))
(define-constant ERR_ALREADY_VOTED (err u108))
(define-constant ERR_NOT_ARBITRATOR (err u109))
(define-constant ERR_INSUFFICIENT_FUNDS (err u110))
(define-constant ERR_INVALID_AMOUNT (err u111))

;; Dispute status constants
(define-constant STATUS_OPEN u0)
(define-constant STATUS_VOTING u1)
(define-constant STATUS_RESOLVED u2)
(define-constant STATUS_APPEALED u3)

;; Minimum stake amounts (in microSTX)
(define-constant MIN_DISPUTE_STAKE u1000000) ;; 1 STX
(define-constant MIN_ARBITRATOR_STAKE u5000000) ;; 5 STX
(define-constant VOTING_PERIOD u144) ;; ~24 hours in blocks

;; Data Variables
(define-data-var dispute-counter uint u0)
(define-data-var arbitrator-counter uint u0)
(define-data-var contract-balance uint u0)

;; Data Maps

;; Dispute structure
(define-map disputes uint {
    plaintiff: principal,
    defendant: principal,
    ai-system: (string-ascii 100),
    description: (string-ascii 500),
    evidence-hash: (string-ascii 64),
    stake-amount: uint,
    status: uint,
    created-at: uint,
    voting-end: uint,
    votes-for: uint,
    votes-against: uint,
    resolution: (optional (string-ascii 200)),
    winner: (optional principal),
    resolved-at: (optional uint)
})

;; Arbitrator registration
(define-map arbitrators principal {
    stake: uint,
    reputation: uint,
    cases-handled: uint,
    active: bool,
    registered-at: uint
})

;; Arbitrator votes on disputes
(define-map arbitrator-votes {dispute-id: uint, arbitrator: principal} {
    vote: bool, ;; true for plaintiff, false for defendant
    voted-at: uint,
    reasoning: (string-ascii 200)
})

;; Dispute participation tracking
(define-map dispute-participants uint (list 20 principal))

;; User stake balances
(define-map user-stakes principal uint)

;; AI system liability records
(define-map ai-system-records (string-ascii 100) {
    total-disputes: uint,
    resolved-against: uint,
    total-liability: uint,
    reputation-score: uint
})

;; Public Functions

;; Register as an arbitrator
(define-public (register-arbitrator (stake-amount uint))
    (let (
        (caller tx-sender)
        (current-balance (default-to u0 (map-get? user-stakes caller)))
    )
        (asserts! (>= stake-amount MIN_ARBITRATOR_STAKE) ERR_INSUFFICIENT_STAKE)
        (asserts! (>= current-balance stake-amount) ERR_INSUFFICIENT_FUNDS)
        
        (map-set arbitrators caller {
            stake: stake-amount,
            reputation: u100, ;; Starting reputation
            cases-handled: u0,
            active: true,
            registered-at: stacks-block-height
        })
        
        (map-set user-stakes caller (- current-balance stake-amount))
        (var-set arbitrator-counter (+ (var-get arbitrator-counter) u1))
        (ok true)
    )
)

;; Deregister as an arbitrator
(define-public (deregister-arbitrator)
    (let (
        (caller tx-sender)
        (arbitrator-info (unwrap! (map-get? arbitrators caller) ERR_NOT_ARBITRATOR))
        (current-balance (default-to u0 (map-get? user-stakes caller)))
    )
        (map-set arbitrators caller (merge arbitrator-info {active: false}))
        (map-set user-stakes caller (+ current-balance (get stake arbitrator-info)))
        (ok true)
    )
)

;; Deposit funds for staking
(define-public (deposit-stake (amount uint))
    (let (
        (caller tx-sender)
        (current-balance (default-to u0 (map-get? user-stakes caller)))
    )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (try! (stx-transfer? amount caller (as-contract tx-sender)))
        (map-set user-stakes caller (+ current-balance amount))
        (var-set contract-balance (+ (var-get contract-balance) amount))
        (ok true)
    )
)

;; Withdraw stake funds
(define-public (withdraw-stake (amount uint))
    (let (
        (caller tx-sender)
        (current-balance (default-to u0 (map-get? user-stakes caller)))
    )
        (asserts! (<= amount current-balance) ERR_INSUFFICIENT_FUNDS)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        
        (try! (as-contract (stx-transfer? amount tx-sender caller)))
        (map-set user-stakes caller (- current-balance amount))
        (var-set contract-balance (- (var-get contract-balance) amount))
        (ok true)
    )
)

;; File a dispute against an AI system
(define-public (file-dispute 
    (defendant principal)
    (ai-system (string-ascii 100))
    (description (string-ascii 500))
    (evidence-hash (string-ascii 64))
    (stake-amount uint)
)
    (let (
        (caller tx-sender)
        (dispute-id (+ (var-get dispute-counter) u1))
        (current-balance (default-to u0 (map-get? user-stakes caller)))
    )
        (asserts! (>= stake-amount MIN_DISPUTE_STAKE) ERR_INSUFFICIENT_STAKE)
        (asserts! (>= current-balance stake-amount) ERR_INSUFFICIENT_FUNDS)
        (asserts! (not (is-eq caller defendant)) ERR_INVALID_DISPUTE)
        
        (map-set disputes dispute-id {
            plaintiff: caller,
            defendant: defendant,
            ai-system: ai-system,
            description: description,
            evidence-hash: evidence-hash,
            stake-amount: stake-amount,
            status: STATUS_OPEN,
            created-at: stacks-block-height,
            voting-end: u0,
            votes-for: u0,
            votes-against: u0,
            resolution: none,
            winner: none,
            resolved-at: none
        })
        
        (map-set user-stakes caller (- current-balance stake-amount))
        (var-set dispute-counter dispute-id)
        
        ;; Update AI system records
        (update-ai-system-record ai-system)
        
        (ok dispute-id)
    )
)

;; Respond to a dispute (defendant)
(define-public (respond-to-dispute (dispute-id uint) (response (string-ascii 500)))
    (let (
        (caller tx-sender)
        (dispute (unwrap! (map-get? disputes dispute-id) ERR_DISPUTE_NOT_FOUND))
    )
        (asserts! (is-eq caller (get defendant dispute)) ERR_NOT_AUTHORIZED)
        (asserts! (is-eq (get status dispute) STATUS_OPEN) ERR_DISPUTE_ALREADY_RESOLVED)
        
        ;; Move to voting phase
        (map-set disputes dispute-id (merge dispute {
            status: STATUS_VOTING,
            voting-end: (+ stacks-block-height VOTING_PERIOD)
        }))
        
        (ok true)
    )
)

;; Vote on a dispute (arbitrators only)
(define-public (vote-on-dispute 
    (dispute-id uint) 
    (vote bool) ;; true for plaintiff, false for defendant
    (reasoning (string-ascii 200))
)
    (let (
        (caller tx-sender)
        (dispute (unwrap! (map-get? disputes dispute-id) ERR_DISPUTE_NOT_FOUND))
        (arbitrator (unwrap! (map-get? arbitrators caller) ERR_NOT_ARBITRATOR))
    )
        (asserts! (get active arbitrator) ERR_NOT_AUTHORIZED)
        (asserts! (is-eq (get status dispute) STATUS_VOTING) ERR_INVALID_VOTE)
        (asserts! (< stacks-block-height (get voting-end dispute)) ERR_VOTING_ENDED)
        (asserts! (is-none (map-get? arbitrator-votes {dispute-id: dispute-id, arbitrator: caller})) ERR_ALREADY_VOTED)
        
        ;; Record the vote
        (map-set arbitrator-votes {dispute-id: dispute-id, arbitrator: caller} {
            vote: vote,
            voted-at: stacks-block-height,
            reasoning: reasoning
        })
        
        ;; Update vote counts
        (if vote
            (map-set disputes dispute-id (merge dispute {
                votes-for: (+ (get votes-for dispute) u1)
            }))
            (map-set disputes dispute-id (merge dispute {
                votes-against: (+ (get votes-against dispute) u1)
            }))
        )
        
        ;; Update arbitrator stats
        (map-set arbitrators caller (merge arbitrator {
            cases-handled: (+ (get cases-handled arbitrator) u1)
        }))
        
        (ok true)
    )
)

;; Resolve a dispute based on votes
(define-public (resolve-dispute (dispute-id uint))
    (let (
        (dispute (unwrap! (map-get? disputes dispute-id) ERR_DISPUTE_NOT_FOUND))
        (votes-for (get votes-for dispute))
        (votes-against (get votes-against dispute))
        (total-votes (+ votes-for votes-against))
        (plaintiff-wins (> votes-for votes-against))
        (winner (if plaintiff-wins (get plaintiff dispute) (get defendant dispute)))
        (loser (if plaintiff-wins (get defendant dispute) (get plaintiff dispute)))
    )
        (asserts! (is-eq (get status dispute) STATUS_VOTING) ERR_INVALID_DISPUTE)
        (asserts! (>= stacks-block-height (get voting-end dispute)) ERR_VOTING_NOT_ENDED)
        (asserts! (> total-votes u0) ERR_INVALID_VOTE)
        
        ;; Mark dispute as resolved
        (map-set disputes dispute-id (merge dispute {
            status: STATUS_RESOLVED,
            winner: (some winner),
            resolved-at: (some stacks-block-height),
            resolution: (some (if plaintiff-wins 
                "Ruling in favor of plaintiff" 
                "Ruling in favor of defendant"
            ))
        }))
        
        ;; Transfer stake to winner
        (let (
            (winner-balance (default-to u0 (map-get? user-stakes winner)))
            (stake-amount (get stake-amount dispute))
        )
            (map-set user-stakes winner (+ winner-balance stake-amount))
        )
        
        ;; Update AI system liability if plaintiff wins
        (if plaintiff-wins
            (update-ai-system-liability (get ai-system dispute) (get stake-amount dispute))
            true
        )
        
        (ok true)
    )
)

;; Read-only Functions

;; Get dispute details
(define-read-only (get-dispute (dispute-id uint))
    (map-get? disputes dispute-id)
)

;; Get arbitrator info
(define-read-only (get-arbitrator (arbitrator principal))
    (map-get? arbitrators arbitrator)
)

;; Get user stake balance
(define-read-only (get-user-stake (user principal))
    (default-to u0 (map-get? user-stakes user))
)

;; Get AI system record
(define-read-only (get-ai-system-record (ai-system (string-ascii 100)))
    (default-to 
        {total-disputes: u0, resolved-against: u0, total-liability: u0, reputation-score: u100}
        (map-get? ai-system-records ai-system)
    )
)

;; Get arbitrator vote on specific dispute
(define-read-only (get-arbitrator-vote (dispute-id uint) (arbitrator principal))
    (map-get? arbitrator-votes {dispute-id: dispute-id, arbitrator: arbitrator})
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    {
        total-disputes: (var-get dispute-counter),
        total-arbitrators: (var-get arbitrator-counter),
        contract-balance: (var-get contract-balance)
    }
)

;; Check if user is authorized arbitrator
(define-read-only (is-authorized-arbitrator (arbitrator principal))
    (match (map-get? arbitrators arbitrator)
        arbitrator-info (get active arbitrator-info)
        false
    )
)

;; Get dispute status text
(define-read-only (get-dispute-status-text (status uint))
    (if (is-eq status STATUS_OPEN)
        "Open"
        (if (is-eq status STATUS_VOTING)
            "Voting"
            (if (is-eq status STATUS_RESOLVED)
                "Resolved"
                "Appealed"
            )
        )
    )
)

;; Private Functions

;; Update AI system record when dispute is filed
(define-private (update-ai-system-record (ai-system (string-ascii 100)))
    (let (
        (current-record (default-to 
            {total-disputes: u0, resolved-against: u0, total-liability: u0, reputation-score: u100}
            (map-get? ai-system-records ai-system)
        ))
    )
        (map-set ai-system-records ai-system (merge current-record {
            total-disputes: (+ (get total-disputes current-record) u1)
        }))
    )
)

;; Update AI system liability when ruled against
(define-private (update-ai-system-liability (ai-system (string-ascii 100)) (liability-amount uint))
    (let (
        (current-record (default-to 
            {total-disputes: u0, resolved-against: u0, total-liability: u0, reputation-score: u100}
            (map-get? ai-system-records ai-system)
        ))
        (new-resolved-against (+ (get resolved-against current-record) u1))
        (new-total-liability (+ (get total-liability current-record) liability-amount))
        (total-disputes (get total-disputes current-record))
        (new-reputation (if (> total-disputes u0)
            (/ (* (- total-disputes new-resolved-against) u100) total-disputes)
            u100
        ))
    )
        (map-set ai-system-records ai-system (merge current-record {
            resolved-against: new-resolved-against,
            total-liability: new-total-liability,
            reputation-score: new-reputation
        }))
        true
    )
)