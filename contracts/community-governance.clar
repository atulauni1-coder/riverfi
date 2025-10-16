;; RiverFi - Community Governance Contract
;; Community verification and governance system for cleanup activities

;; ===== CONSTANTS =====

;; Error codes
(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_ACTIVITY_NOT_FOUND (err u201))
(define-constant ERR_ALREADY_VERIFIED (err u202))
(define-constant ERR_ALREADY_VOTED (err u203))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u204))
(define-constant ERR_VOTING_ENDED (err u205))
(define-constant ERR_INVALID_PROPOSAL_DATA (err u206))
(define-constant ERR_INSUFFICIENT_REPUTATION (err u207))
(define-constant ERR_CONTRACT_PAUSED (err u208))
(define-constant ERR_DISPUTE_NOT_FOUND (err u209))
(define-constant ERR_INVALID_VERIFICATION_DATA (err u210))
(define-constant ERR_VALIDATOR_NOT_FOUND (err u211))
(define-constant ERR_ALREADY_VALIDATOR (err u212))

;; Verification statuses
(define-constant STATUS_PENDING "Pending")
(define-constant STATUS_VERIFIED "Verified")
(define-constant STATUS_REJECTED "Rejected")
(define-constant STATUS_DISPUTED "Disputed")

;; Proposal types
(define-constant PROPOSAL_LOCATION "location-proposal")
(define-constant PROPOSAL_POLICY "policy-proposal")
(define-constant PROPOSAL_FUNDING "funding-proposal")
(define-constant PROPOSAL_VALIDATOR "validator-proposal")

;; Proposal statuses
(define-constant PROPOSAL_ACTIVE "Active")
(define-constant PROPOSAL_PASSED "Passed")
(define-constant PROPOSAL_REJECTED "Rejected")
(define-constant PROPOSAL_EXPIRED "Expired")

;; Reputation thresholds
(define-constant MIN_REPUTATION_TO_VERIFY u50)
(define-constant MIN_REPUTATION_TO_PROPOSE u75)
(define-constant MIN_REPUTATION_TO_VALIDATE u100)
(define-constant MIN_VOTES_TO_VERIFY u3)
(define-constant MIN_VOTES_TO_PASS_PROPOSAL u10)

;; Voting periods (in blocks)
(define-constant DEFAULT_VOTING_PERIOD u1440)  ;; ~1 day
(define-constant MAX_VOTING_PERIOD u10080)     ;; ~1 week

;; ===== DATA VARIABLES =====

;; Contract management
(define-data-var contract-owner principal tx-sender)
(define-data-var contract-paused bool false)
(define-data-var proposal-counter uint u0)
(define-data-var dispute-counter uint u0)
(define-data-var verification-counter uint u0)

;; ===== DATA MAPS =====

;; Activity verifications
(define-map activity-verifications uint {
    activity-id: uint,
    verifier: principal,
    verification-type: (string-ascii 50),
    approved: bool,
    comments: (string-ascii 500),
    reputation-weight: uint,
    verified-at: uint
})

;; Community votes on activities
(define-map activity-votes {activity-id: uint, voter: principal} {
    vote: bool,
    weight: uint,
    voted-at: uint,
    comments: (optional (string-ascii 200))
})

;; Activity voting summary
(define-map activity-vote-summary uint {
    total-votes: uint,
    votes-for: uint,
    votes-against: uint,
    weighted-score: uint,
    verification-status: (string-ascii 20),
    final-verifier: (optional principal),
    finalized-at: (optional uint)
})

;; Governance proposals
(define-map governance-proposals uint {
    id: uint,
    proposer: principal,
    title: (string-ascii 200),
    description: (string-ascii 1000),
    proposal-type: (string-ascii 50),
    target-location: (optional (string-ascii 100)),
    funding-amount: (optional uint),
    target-principal: (optional principal),
    voting-period: uint,
    votes-for: uint,
    votes-against: uint,
    total-voters: uint,
    status: (string-ascii 20),
    created-at: uint,
    expires-at: uint,
    executed: bool
})

;; Proposal votes
(define-map proposal-votes {proposal-id: uint, voter: principal} {
    vote: bool,
    weight: uint,
    voted-at: uint,
    comments: (optional (string-ascii 200))
})

;; Validator applications
(define-map validator-applications principal {
    applicant: principal,
    application-text: (string-ascii 500),
    endorsements: uint,
    applied-at: uint,
    status: (string-ascii 20)
})

;; Authorized validators
(define-map authorized-validators principal {
    validator: principal,
    authorized-at: uint,
    total-verifications: uint,
    accuracy-score: uint,
    specializations: (list 10 (string-ascii 50))
})

;; Community reputation scores
(define-map community-reputation principal {
    base-score: uint,
    verification-bonus: uint,
    proposal-bonus: uint,
    consistency-bonus: uint,
    penalty-deductions: uint,
    total-score: uint,
    last-updated: uint
})

;; Disputes
(define-map activity-disputes uint {
    dispute-id: uint,
    activity-id: uint,
    disputer: principal,
    reason: (string-ascii 500),
    evidence: (string-ascii 500),
    resolution: (optional (string-ascii 500)),
    resolved: bool,
    resolver: (optional principal),
    created-at: uint,
    resolved-at: (optional uint)
})

;; Validator endorsements
(define-map validator-endorsements {validator: principal, endorser: principal} {
    endorsed: bool,
    endorsed-at: uint,
    comments: (optional (string-ascii 200))
})

;; ===== PRIVATE FUNCTIONS =====

;; Get community reputation score
(define-private (get-reputation-score (participant principal))
    (let 
        ((reputation-data (map-get? community-reputation participant)))
        (if (is-some reputation-data)
            (get total-score (unwrap-panic reputation-data))
            u100  ;; Default reputation for new participants
        )
    )
)

;; Update reputation score
(define-private (update-reputation-score (participant principal) (bonus int) (reason (string-ascii 50)))
    (let 
        ((current-reputation (default-to 
            {base-score: u100, verification-bonus: u0, proposal-bonus: u0, 
             consistency-bonus: u0, penalty-deductions: u0, total-score: u100,
             last-updated: stacks-block-height}
            (map-get? community-reputation participant)))
         (new-score (if (> bonus 0)
                       (+ (get total-score current-reputation) (to-uint bonus))
                       (if (>= (get total-score current-reputation) (to-uint (- bonus)))
                           (- (get total-score current-reputation) (to-uint (- bonus)))
                           u0))))
        (map-set community-reputation participant 
            (merge current-reputation {
                total-score: new-score,
                last-updated: stacks-block-height
            })
        )
    )
)

;; Calculate voting weight based on reputation
(define-private (calculate-voting-weight (participant principal))
    (let 
        ((reputation (get-reputation-score participant)))
        (if (>= reputation u200) 
            u3  ;; High reputation: 3x weight
            (if (>= reputation u150)
                u2  ;; Medium reputation: 2x weight
                u1  ;; Base reputation: 1x weight
            )
        )
    )
)

;; Check if user can verify activities
(define-private (can-verify (participant principal))
    (>= (get-reputation-score participant) MIN_REPUTATION_TO_VERIFY)
)

;; Check if user can create proposals
(define-private (can-propose (participant principal))
    (>= (get-reputation-score participant) MIN_REPUTATION_TO_PROPOSE)
)

;; Check if user can become validator
(define-private (can-validate (participant principal))
    (>= (get-reputation-score participant) MIN_REPUTATION_TO_VALIDATE)
)

;; Finalize activity verification based on votes
(define-private (finalize-activity-verification (activity-id uint))
    (let 
        ((vote-summary (map-get? activity-vote-summary activity-id)))
        (match vote-summary
            summary-data
            (if (and 
                    (>= (get total-votes summary-data) MIN_VOTES_TO_VERIFY)
                    (> (get votes-for summary-data) (get votes-against summary-data)))
                (map-set activity-vote-summary activity-id 
                    (merge summary-data {
                        verification-status: STATUS_VERIFIED,
                        finalized-at: (some stacks-block-height)
                    })
                )
                (map-set activity-vote-summary activity-id 
                    (merge summary-data {
                        verification-status: STATUS_REJECTED,
                        finalized-at: (some stacks-block-height)
                    })
                )
            )
            false
        )
    )
)

;; ===== PUBLIC FUNCTIONS =====

;; Verify cleanup activity
(define-public (verify-cleanup 
    (activity-id uint) 
    (approved bool)
    (comments (string-ascii 500))
)
    (begin
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (asserts! (can-verify tx-sender) ERR_INSUFFICIENT_REPUTATION)
        
        ;; Check if already voted on this activity
        (asserts! (is-none (map-get? activity-votes {activity-id: activity-id, voter: tx-sender})) ERR_ALREADY_VOTED)
        
        (let 
            ((reputation (get-reputation-score tx-sender))
             (vote-weight (calculate-voting-weight tx-sender))
             (current-summary (default-to 
                {total-votes: u0, votes-for: u0, votes-against: u0, 
                 weighted-score: u0, verification-status: STATUS_PENDING,
                 final-verifier: none, finalized-at: none}
                (map-get? activity-vote-summary activity-id))))
            
            ;; Record the vote
            (map-set activity-votes {activity-id: activity-id, voter: tx-sender} {
                vote: approved,
                weight: vote-weight,
                voted-at: stacks-block-height,
                comments: (some (unwrap-panic (as-max-len? comments u200)))
            })
            
            ;; Update vote summary
            (map-set activity-vote-summary activity-id {
                total-votes: (+ (get total-votes current-summary) u1),
                votes-for: (if approved 
                              (+ (get votes-for current-summary) vote-weight)
                              (get votes-for current-summary)),
                votes-against: (if (not approved)
                                  (+ (get votes-against current-summary) vote-weight)
                                  (get votes-against current-summary)),
                weighted-score: (+ (get weighted-score current-summary) vote-weight),
                verification-status: (get verification-status current-summary),
                final-verifier: (get final-verifier current-summary),
                finalized-at: (get finalized-at current-summary)
            })
            
            ;; Update verifier reputation
            (update-reputation-score tx-sender 5 "verification")
            
            ;; Check if we should finalize the verification
            (finalize-activity-verification activity-id)
            
            (ok true)
        )
    )
)

;; Submit governance proposal
(define-public (submit-proposal
    (title (string-ascii 200))
    (description (string-ascii 1000))
    (proposal-type (string-ascii 50))
    (target-location (optional (string-ascii 100)))
    (funding-amount (optional uint))
    (voting-period uint)
)
    (begin
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (asserts! (can-propose tx-sender) ERR_INSUFFICIENT_REPUTATION)
        (asserts! (> (len title) u0) ERR_INVALID_PROPOSAL_DATA)
        (asserts! (> (len description) u0) ERR_INVALID_PROPOSAL_DATA)
        (asserts! (and (> voting-period u0) (<= voting-period MAX_VOTING_PERIOD)) ERR_INVALID_PROPOSAL_DATA)
        
        ;; Increment counter and create proposal
        (var-set proposal-counter (+ (var-get proposal-counter) u1))
        (let 
            ((proposal-id (var-get proposal-counter))
             (expires-at (+ stacks-block-height voting-period)))
            
            (map-set governance-proposals proposal-id {
                id: proposal-id,
                proposer: tx-sender,
                title: title,
                description: description,
                proposal-type: proposal-type,
                target-location: target-location,
                funding-amount: funding-amount,
                target-principal: none,
                voting-period: voting-period,
                votes-for: u0,
                votes-against: u0,
                total-voters: u0,
                status: PROPOSAL_ACTIVE,
                created-at: stacks-block-height,
                expires-at: expires-at,
                executed: false
            })
            
            ;; Update proposer reputation
            (update-reputation-score tx-sender 10 "proposal")
            
            (ok proposal-id)
        )
    )
)

;; Vote on governance proposal
(define-public (vote-on-proposal (proposal-id uint) (vote bool) (comments (optional (string-ascii 200))))
    (begin
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        
        (match (map-get? governance-proposals proposal-id)
            proposal-data
            (begin
                ;; Check if proposal is still active
                (asserts! (is-eq (get status proposal-data) PROPOSAL_ACTIVE) ERR_VOTING_ENDED)
                (asserts! (< stacks-block-height (get expires-at proposal-data)) ERR_VOTING_ENDED)
                
                ;; Check if already voted
                (asserts! (is-none (map-get? proposal-votes {proposal-id: proposal-id, voter: tx-sender})) ERR_ALREADY_VOTED)
                
                (let 
                    ((vote-weight (calculate-voting-weight tx-sender)))
                    
                    ;; Record vote
                    (map-set proposal-votes {proposal-id: proposal-id, voter: tx-sender} {
                        vote: vote,
                        weight: vote-weight,
                        voted-at: stacks-block-height,
                        comments: comments
                    })
                    
                    ;; Update proposal vote counts
                    (map-set governance-proposals proposal-id 
                        (merge proposal-data {
                            votes-for: (if vote 
                                          (+ (get votes-for proposal-data) vote-weight)
                                          (get votes-for proposal-data)),
                            votes-against: (if (not vote)
                                              (+ (get votes-against proposal-data) vote-weight)
                                              (get votes-against proposal-data)),
                            total-voters: (+ (get total-voters proposal-data) u1)
                        })
                    )
                    
                    ;; Update voter reputation
                    (update-reputation-score tx-sender 3 "voting")
                    
                    (ok true)
                )
            )
            ERR_PROPOSAL_NOT_FOUND
        )
    )
)

;; Finalize proposal voting
(define-public (finalize-proposal (proposal-id uint))
    (begin
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        
        (match (map-get? governance-proposals proposal-id)
            proposal-data
            (begin
                ;; Check if voting period has ended
                (asserts! (>= stacks-block-height (get expires-at proposal-data)) ERR_VOTING_ENDED)
                (asserts! (is-eq (get status proposal-data) PROPOSAL_ACTIVE) ERR_ALREADY_VERIFIED)
                
                (let 
                    ((new-status (if (and 
                                        (>= (get total-voters proposal-data) MIN_VOTES_TO_PASS_PROPOSAL)
                                        (> (get votes-for proposal-data) (get votes-against proposal-data)))
                                    PROPOSAL_PASSED
                                    PROPOSAL_REJECTED)))
                    
                    ;; Update proposal status
                    (map-set governance-proposals proposal-id 
                        (merge proposal-data {status: new-status})
                    )
                    
                    (ok new-status)
                )
            )
            ERR_PROPOSAL_NOT_FOUND
        )
    )
)

;; Apply to become validator
(define-public (become-validator (application-text (string-ascii 500)))
    (begin
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (asserts! (can-validate tx-sender) ERR_INSUFFICIENT_REPUTATION)
        (asserts! (is-none (map-get? authorized-validators tx-sender)) ERR_ALREADY_VALIDATOR)
        (asserts! (> (len application-text) u0) ERR_INVALID_VERIFICATION_DATA)
        
        (map-set validator-applications tx-sender {
            applicant: tx-sender,
            application-text: application-text,
            endorsements: u0,
            applied-at: stacks-block-height,
            status: STATUS_PENDING
        })
        
        (ok true)
    )
)

;; Endorse validator application
(define-public (endorse-validator (validator principal))
    (begin
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (asserts! (can-verify tx-sender) ERR_INSUFFICIENT_REPUTATION)
        
        ;; Check if validator application exists
        (match (map-get? validator-applications validator)
            app-data
            (begin
                ;; Check if already endorsed
                (asserts! (is-none (map-get? validator-endorsements {validator: validator, endorser: tx-sender})) ERR_ALREADY_VOTED)
                
                ;; Record endorsement
                (map-set validator-endorsements {validator: validator, endorser: tx-sender} {
                    endorsed: true,
                    endorsed-at: stacks-block-height,
                    comments: none
                })
                
                ;; Update application endorsement count
                (map-set validator-applications validator 
                    (merge app-data {
                        endorsements: (+ (get endorsements app-data) u1)
                    })
                )
                
                (ok true)
            )
            ERR_VALIDATOR_NOT_FOUND
        )
    )
)

;; Dispute cleanup activity
(define-public (dispute-activity 
    (activity-id uint)
    (reason (string-ascii 500))
    (evidence (string-ascii 500))
)
    (begin
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (asserts! (can-verify tx-sender) ERR_INSUFFICIENT_REPUTATION)
        (asserts! (> (len reason) u0) ERR_INVALID_VERIFICATION_DATA)
        
        ;; Create dispute
        (var-set dispute-counter (+ (var-get dispute-counter) u1))
        (let 
            ((dispute-id (var-get dispute-counter)))
            
            (map-set activity-disputes dispute-id {
                dispute-id: dispute-id,
                activity-id: activity-id,
                disputer: tx-sender,
                reason: reason,
                evidence: evidence,
                resolution: none,
                resolved: false,
                resolver: none,
                created-at: stacks-block-height,
                resolved-at: none
            })
            
            (ok dispute-id)
        )
    )
)

;; ===== ADMIN FUNCTIONS =====

;; Authorize validator
(define-public (authorize-validator (validator principal) (specializations (list 10 (string-ascii 50))))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (asserts! (is-some (map-get? validator-applications validator)) ERR_VALIDATOR_NOT_FOUND)
        
        (map-set authorized-validators validator {
            validator: validator,
            authorized-at: stacks-block-height,
            total-verifications: u0,
            accuracy-score: u100,
            specializations: specializations
        })
        
        ;; Update application status
        (match (map-get? validator-applications validator)
            app-data
            (map-set validator-applications validator 
                (merge app-data {status: STATUS_VERIFIED})
            )
            false
        )
        
        (ok true)
    )
)

;; Resolve dispute
(define-public (resolve-dispute (dispute-id uint) (resolution (string-ascii 500)))
    (begin
        (asserts! (or (is-eq tx-sender (var-get contract-owner))
                     (is-some (map-get? authorized-validators tx-sender))) ERR_NOT_AUTHORIZED)
        
        (match (map-get? activity-disputes dispute-id)
            dispute-data
            (begin
                (asserts! (not (get resolved dispute-data)) ERR_ALREADY_VERIFIED)
                
                (map-set activity-disputes dispute-id 
                    (merge dispute-data {
                        resolution: (some resolution),
                        resolved: true,
                        resolver: (some tx-sender),
                        resolved-at: (some stacks-block-height)
                    })
                )
                
                (ok true)
            )
            ERR_DISPUTE_NOT_FOUND
        )
    )
)

;; Pause contract
(define-public (pause-contract)
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (var-set contract-paused true)
        (ok true)
    )
)

;; Unpause contract
(define-public (unpause-contract)
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (var-set contract-paused false)
        (ok true)
    )
)

;; Transfer ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; ===== READ-ONLY FUNCTIONS =====

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? governance-proposals proposal-id)
)

;; Get activity verification status
(define-read-only (get-verification-status (activity-id uint))
    (map-get? activity-vote-summary activity-id)
)

;; Get community reputation
(define-read-only (get-reputation-score-public (participant principal))
    (get-reputation-score participant)
)

;; Get validator information
(define-read-only (get-validator-info (validator principal))
    (map-get? authorized-validators validator)
)

;; Get validator application
(define-read-only (get-validator-application (applicant principal))
    (map-get? validator-applications applicant)
)

;; Get dispute information
(define-read-only (get-dispute (dispute-id uint))
    (map-get? activity-disputes dispute-id)
)

;; Check if user has voted on activity
(define-read-only (has-voted-on-activity (activity-id uint) (voter principal))
    (is-some (map-get? activity-votes {activity-id: activity-id, voter: voter}))
)

;; Check if user has voted on proposal
(define-read-only (has-voted-on-proposal (proposal-id uint) (voter principal))
    (is-some (map-get? proposal-votes {proposal-id: proposal-id, voter: voter}))
)

;; Get community stats
(define-read-only (get-community-stats)
    {
        total-proposals: (var-get proposal-counter),
        total-disputes: (var-get dispute-counter),
        total-verifications: (var-get verification-counter)
    }
)

;; Check various permissions
(define-read-only (can-user-verify (participant principal))
    (can-verify participant)
)

(define-read-only (can-user-propose (participant principal))
    (can-propose participant)
)

(define-read-only (can-user-validate (participant principal))
    (can-validate participant)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

;; Check if contract is paused
(define-read-only (is-contract-paused)
    (var-get contract-paused)
)

;; title: community-governance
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

