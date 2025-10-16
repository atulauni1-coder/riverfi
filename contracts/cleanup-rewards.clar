;; RiverFi - Cleanup Rewards Contract
;; Community-driven river cleanup incentive system

;; ===== CONSTANTS =====

;; Error codes
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INVALID_ACTIVITY_DATA (err u101))
(define-constant ERR_ACTIVITY_NOT_FOUND (err u102))
(define-constant ERR_ALREADY_CLAIMED (err u103))
(define-constant ERR_INSUFFICIENT_BALANCE (err u104))
(define-constant ERR_INVALID_COORDINATES (err u105))
(define-constant ERR_INVALID_WASTE_AMOUNT (err u106))
(define-constant ERR_INVALID_AREA_SIZE (err u107))
(define-constant ERR_CONTRACT_PAUSED (err u108))
(define-constant ERR_PARTICIPANT_NOT_FOUND (err u109))
(define-constant ERR_MILESTONE_NOT_ACHIEVED (err u110))
(define-constant ERR_CAMPAIGN_NOT_ACTIVE (err u111))

;; Activity types
(define-constant ACTIVITY_GENERAL "General")
(define-constant ACTIVITY_PLASTIC "Plastic")
(define-constant ACTIVITY_HAZARDOUS "Hazardous")
(define-constant ACTIVITY_ORGANIC "Organic")
(define-constant ACTIVITY_METAL "Metal")

;; Verification statuses
(define-constant STATUS_PENDING "Pending")
(define-constant STATUS_VERIFIED "Verified")
(define-constant STATUS_REJECTED "Rejected")

;; Reward multipliers (scaled by 100)
(define-constant BASE_REWARD_PER_KG u100)       ;; 1.00 tokens per kg
(define-constant AREA_BONUS_PER_SQM u5)         ;; 0.05 tokens per sqm
(define-constant PLASTIC_MULTIPLIER u150)       ;; 1.5x for plastic waste
(define-constant HAZARDOUS_MULTIPLIER u300)     ;; 3.0x for hazardous waste
(define-constant CONSISTENCY_BONUS u50)         ;; 0.5 tokens daily streak bonus

;; Milestone thresholds
(define-constant MILESTONE_WASTE_WARRIOR u100)     ;; 100kg collected
(define-constant MILESTONE_AREA_GUARDIAN u1000)    ;; 1000 sqm cleaned
(define-constant MILESTONE_STREAK_MASTER u30)      ;; 30-day streak
(define-constant MILESTONE_COMMUNITY_HERO u50)     ;; 50 activities

;; Maximum values for validation
(define-constant MAX_WASTE_KG u1000)
(define-constant MAX_AREA_SQM u10000)
(define-constant MAX_DURATION_MINUTES u480)    ;; 8 hours
(define-constant MIN_LATITUDE -90000000)        ;; -90 degrees scaled
(define-constant MAX_LATITUDE 90000000)         ;; 90 degrees scaled
(define-constant MIN_LONGITUDE -180000000)      ;; -180 degrees scaled
(define-constant MAX_LONGITUDE 180000000)       ;; 180 degrees scaled

;; ===== DATA VARIABLES =====

;; Contract management
(define-data-var contract-owner principal tx-sender)
(define-data-var contract-paused bool false)
(define-data-var activity-counter uint u0)
(define-data-var total-tokens-distributed uint u0)
(define-data-var total-waste-collected uint u0)
(define-data-var total-area-cleaned uint u0)

;; Token treasury
(define-data-var token-treasury uint u1000000000) ;; 10M tokens initial supply

;; Seasonal campaign
(define-data-var current-campaign-active bool false)
(define-data-var campaign-multiplier uint u200)   ;; 2x during campaigns
(define-data-var campaign-end-time uint u0)

;; ===== DATA MAPS =====

;; Cleanup activities
(define-map cleanup-activities uint {
    id: uint,
    participant: principal,
    river-name: (string-ascii 100),
    latitude: int,
    longitude: int,
    region: (string-ascii 100),
    waste-collected-kg: uint,
    area-cleaned-sqm: uint,
    activity-type: (string-ascii 50),
    duration-minutes: uint,
    photo-hash: (string-ascii 100),
    base-tokens: uint,
    bonus-tokens: uint,
    total-tokens: uint,
    verification-status: (string-ascii 20),
    verifier: (optional principal),
    community-votes: uint,
    created-at: uint,
    verified-at: (optional uint)
})

;; Participant profiles
(define-map participant-profiles principal {
    username: (string-ascii 50),
    total-cleanups: uint,
    total-tokens-earned: uint,
    total-waste-collected: uint,
    total-area-cleaned: uint,
    streak-days: uint,
    last-activity-date: uint,
    reputation-score: uint,
    join-date: uint,
    badges: (list 20 (string-ascii 30))
})

;; Token balances
(define-map token-balances principal uint)

;; Claimed tokens tracking
(define-map claimed-tokens {participant: principal, activity-id: uint} bool)

;; Milestone achievements
(define-map milestone-achievements {participant: principal, milestone: (string-ascii 30)} {
    achieved: bool,
    achieved-at: uint,
    reward-claimed: bool
})

;; Daily participation tracking
(define-map daily-participation {participant: principal, date: uint} uint)

;; Leaderboard rankings
(define-map monthly-leaderboard uint principal)
(define-map all-time-leaderboard uint principal)

;; Location-based activities
(define-map location-activities (string-ascii 100) (list 1000 uint))

;; Activity type statistics
(define-map activity-type-stats (string-ascii 50) {
    total-activities: uint,
    total-waste: uint,
    total-area: uint,
    total-tokens: uint
})

;; ===== PRIVATE FUNCTIONS =====

;; Validate coordinates
(define-private (is-valid-coordinates (lat int) (lng int))
    (and 
        (>= lat MIN_LATITUDE)
        (<= lat MAX_LATITUDE)
        (>= lng MIN_LONGITUDE)
        (<= lng MAX_LONGITUDE)
    )
)

;; Validate activity type
(define-private (is-valid-activity-type (activity-type (string-ascii 50)))
    (or 
        (is-eq activity-type ACTIVITY_GENERAL)
        (is-eq activity-type ACTIVITY_PLASTIC)
        (is-eq activity-type ACTIVITY_HAZARDOUS)
        (is-eq activity-type ACTIVITY_ORGANIC)
        (is-eq activity-type ACTIVITY_METAL)
    )
)

;; Calculate base rewards
(define-private (calculate-base-rewards (waste-kg uint) (area-sqm uint))
    (+ 
        (* waste-kg BASE_REWARD_PER_KG)
        (* area-sqm AREA_BONUS_PER_SQM)
    )
)

;; Calculate activity type multiplier
(define-private (get-activity-multiplier (activity-type (string-ascii 50)))
    (if (is-eq activity-type ACTIVITY_PLASTIC) 
        PLASTIC_MULTIPLIER
        (if (is-eq activity-type ACTIVITY_HAZARDOUS)
            HAZARDOUS_MULTIPLIER
            u100  ;; 1.0x for other types
        )
    )
)

;; Calculate streak bonus
(define-private (calculate-streak-bonus (streak-days uint))
    (* streak-days CONSISTENCY_BONUS)
)

;; Update participant streak
(define-private (update-participant-streak (participant principal))
    (let 
        ((profile (default-to 
            {username: "", total-cleanups: u0, total-tokens-earned: u0, 
             total-waste-collected: u0, total-area-cleaned: u0, streak-days: u0,
             last-activity-date: u0, reputation-score: u100, join-date: stacks-block-height,
             badges: (list)}
            (map-get? participant-profiles participant)))
         (current-date (/ stacks-block-height u144))  ;; Approximate daily blocks
         (last-date (/ (get last-activity-date profile) u144))
         (new-streak (if (is-eq current-date (+ last-date u1))
                        (+ (get streak-days profile) u1)
                        u1)))
        (map-set participant-profiles participant 
            (merge profile {
                streak-days: new-streak,
                last-activity-date: stacks-block-height
            })
        )
        new-streak
    )
)

;; Add activity to location index
(define-private (add-to-location-index (region (string-ascii 100)) (activity-id uint))
    (begin
        (let 
            ((current-list (default-to (list) (map-get? location-activities region))))
            (map-set location-activities region (unwrap-panic (as-max-len? (append current-list activity-id) u1000)))
        )
        true
    )
)

;; Update activity type statistics
(define-private (update-activity-stats 
    (activity-type (string-ascii 50))
    (waste-kg uint)
    (area-sqm uint)
    (tokens uint)
)
    (let 
        ((current-stats (default-to 
            {total-activities: u0, total-waste: u0, total-area: u0, total-tokens: u0}
            (map-get? activity-type-stats activity-type))))
        (map-set activity-type-stats activity-type {
            total-activities: (+ (get total-activities current-stats) u1),
            total-waste: (+ (get total-waste current-stats) waste-kg),
            total-area: (+ (get total-area current-stats) area-sqm),
            total-tokens: (+ (get total-tokens current-stats) tokens)
        })
    )
)

;; Check milestone achievement
(define-private (check-milestone-achievement (participant principal) (milestone (string-ascii 30)) (value uint))
    (let 
        ((threshold (if (is-eq milestone "waste-warrior") 
                       MILESTONE_WASTE_WARRIOR
                       (if (is-eq milestone "area-guardian")
                           MILESTONE_AREA_GUARDIAN
                           (if (is-eq milestone "streak-master")
                               MILESTONE_STREAK_MASTER
                               (if (is-eq milestone "community-hero")
                                   MILESTONE_COMMUNITY_HERO
                                   u0))))))
        (if (and (> threshold u0) (>= value threshold))
            (let 
                ((existing (map-get? milestone-achievements {participant: participant, milestone: milestone})))
                (if (is-none existing)
                    (map-set milestone-achievements {participant: participant, milestone: milestone} {
                        achieved: true,
                        achieved-at: stacks-block-height,
                        reward-claimed: false
                    })
                    false
                )
            )
            false
        )
    )
)

;; ===== PUBLIC FUNCTIONS =====

;; Record cleanup activity
(define-public (record-cleanup-activity
    (river-name (string-ascii 100))
    (latitude int)
    (longitude int)
    (region (string-ascii 100))
    (waste-collected-kg uint)
    (area-cleaned-sqm uint)
    (activity-type (string-ascii 50))
    (duration-minutes uint)
    (photo-hash (string-ascii 100))
)
    (begin
        ;; Check if contract is paused
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        
        ;; Validate inputs
        (asserts! (is-valid-coordinates latitude longitude) ERR_INVALID_COORDINATES)
        (asserts! (and (> waste-collected-kg u0) (<= waste-collected-kg MAX_WASTE_KG)) ERR_INVALID_WASTE_AMOUNT)
        (asserts! (and (> area-cleaned-sqm u0) (<= area-cleaned-sqm MAX_AREA_SQM)) ERR_INVALID_AREA_SIZE)
        (asserts! (is-valid-activity-type activity-type) ERR_INVALID_ACTIVITY_DATA)
        (asserts! (and (> duration-minutes u0) (<= duration-minutes MAX_DURATION_MINUTES)) ERR_INVALID_ACTIVITY_DATA)
        (asserts! (> (len photo-hash) u0) ERR_INVALID_ACTIVITY_DATA)
        
        ;; Increment counter and get new ID
        (var-set activity-counter (+ (var-get activity-counter) u1))
        (let 
            ((activity-id (var-get activity-counter))
             (participant tx-sender)
             (base-rewards (calculate-base-rewards waste-collected-kg area-cleaned-sqm))
             (activity-multiplier (get-activity-multiplier activity-type))
             (streak-days (update-participant-streak participant))
             (streak-bonus (calculate-streak-bonus streak-days))
             (campaign-bonus (if (var-get current-campaign-active) 
                               (* base-rewards (- (var-get campaign-multiplier) u100))
                               u0))
             (total-bonus (+ streak-bonus campaign-bonus))
             (total-tokens (+ (/ (* base-rewards activity-multiplier) u100) total-bonus)))
            
            ;; Create activity record
            (map-set cleanup-activities activity-id {
                id: activity-id,
                participant: participant,
                river-name: river-name,
                latitude: latitude,
                longitude: longitude,
                region: region,
                waste-collected-kg: waste-collected-kg,
                area-cleaned-sqm: area-cleaned-sqm,
                activity-type: activity-type,
                duration-minutes: duration-minutes,
                photo-hash: photo-hash,
                base-tokens: base-rewards,
                bonus-tokens: total-bonus,
                total-tokens: total-tokens,
                verification-status: STATUS_PENDING,
                verifier: none,
                community-votes: u0,
                created-at: stacks-block-height,
                verified-at: none
            })
            
            ;; Update participant profile
            (let 
                ((profile (default-to 
                    {username: "", total-cleanups: u0, total-tokens-earned: u0,
                     total-waste-collected: u0, total-area-cleaned: u0, streak-days: u0,
                     last-activity-date: u0, reputation-score: u100, join-date: stacks-block-height,
                     badges: (list)}
                    (map-get? participant-profiles participant))))
                (map-set participant-profiles participant 
                    (merge profile {
                        total-cleanups: (+ (get total-cleanups profile) u1),
                        total-waste-collected: (+ (get total-waste-collected profile) waste-collected-kg),
                        total-area-cleaned: (+ (get total-area-cleaned profile) area-cleaned-sqm),
                        last-activity-date: stacks-block-height
                    })
                )
            )
            
            ;; Add to location index
            (add-to-location-index region activity-id)
            
            ;; Update activity statistics
            (update-activity-stats activity-type waste-collected-kg area-cleaned-sqm total-tokens)
            
            ;; Update global statistics
            (var-set total-waste-collected (+ (var-get total-waste-collected) waste-collected-kg))
            (var-set total-area-cleaned (+ (var-get total-area-cleaned) area-cleaned-sqm))
            
            ;; Check milestone achievements
            (check-milestone-achievement participant "waste-warrior" 
                (+ (get total-waste-collected (unwrap-panic (map-get? participant-profiles participant))) waste-collected-kg))
            (check-milestone-achievement participant "area-guardian" 
                (+ (get total-area-cleaned (unwrap-panic (map-get? participant-profiles participant))) area-cleaned-sqm))
            (check-milestone-achievement participant "streak-master" streak-days)
            (check-milestone-achievement participant "community-hero" 
                (+ (get total-cleanups (unwrap-panic (map-get? participant-profiles participant))) u1))
            
            (ok activity-id)
        )
    )
)

;; Claim token rewards for verified activity
(define-public (claim-tokens (activity-id uint))
    (begin
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        
        (match (map-get? cleanup-activities activity-id)
            activity-data
            (begin
                ;; Check if activity is verified
                (asserts! (is-eq (get verification-status activity-data) STATUS_VERIFIED) ERR_INVALID_ACTIVITY_DATA)
                
                ;; Check if tokens already claimed
                (asserts! (is-none (map-get? claimed-tokens {participant: tx-sender, activity-id: activity-id})) ERR_ALREADY_CLAIMED)
                
                ;; Check if caller is the participant
                (asserts! (is-eq tx-sender (get participant activity-data)) ERR_NOT_AUTHORIZED)
                
                (let 
                    ((tokens-to-claim (get total-tokens activity-data))
                     (current-balance (default-to u0 (map-get? token-balances tx-sender))))
                    
                    ;; Check treasury has enough tokens
                    (asserts! (>= (var-get token-treasury) tokens-to-claim) ERR_INSUFFICIENT_BALANCE)
                    
                    ;; Update balances
                    (map-set token-balances tx-sender (+ current-balance tokens-to-claim))
                    (var-set token-treasury (- (var-get token-treasury) tokens-to-claim))
                    (var-set total-tokens-distributed (+ (var-get total-tokens-distributed) tokens-to-claim))
                    
                    ;; Mark as claimed
                    (map-set claimed-tokens {participant: tx-sender, activity-id: activity-id} true)
                    
                    ;; Update participant profile
                    (let 
                        ((profile (unwrap-panic (map-get? participant-profiles tx-sender))))
                        (map-set participant-profiles tx-sender 
                            (merge profile {
                                total-tokens-earned: (+ (get total-tokens-earned profile) tokens-to-claim)
                            })
                        )
                    )
                    
                    (ok tokens-to-claim)
                )
            )
            ERR_ACTIVITY_NOT_FOUND
        )
    )
)

;; Claim milestone reward
(define-public (claim-milestone-reward (milestone (string-ascii 30)))
    (begin
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        
        (match (map-get? milestone-achievements {participant: tx-sender, milestone: milestone})
            achievement-data
            (begin
                (asserts! (get achieved achievement-data) ERR_MILESTONE_NOT_ACHIEVED)
                (asserts! (not (get reward-claimed achievement-data)) ERR_ALREADY_CLAIMED)
                
                (let 
                    ((milestone-reward u1000)  ;; Base milestone reward
                     (current-balance (default-to u0 (map-get? token-balances tx-sender))))
                    
                    ;; Check treasury has enough tokens
                    (asserts! (>= (var-get token-treasury) milestone-reward) ERR_INSUFFICIENT_BALANCE)
                    
                    ;; Update balances
                    (map-set token-balances tx-sender (+ current-balance milestone-reward))
                    (var-set token-treasury (- (var-get token-treasury) milestone-reward))
                    
                    ;; Mark milestone reward as claimed
                    (map-set milestone-achievements {participant: tx-sender, milestone: milestone}
                        (merge achievement-data {reward-claimed: true})
                    )
                    
                    (ok milestone-reward)
                )
            )
            ERR_MILESTONE_NOT_ACHIEVED
        )
    )
)

;; Update participant username
(define-public (update-participant-profile (username (string-ascii 50)))
    (begin
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (asserts! (> (len username) u0) ERR_INVALID_ACTIVITY_DATA)
        
        (let 
            ((profile (default-to 
                {username: "", total-cleanups: u0, total-tokens-earned: u0,
                 total-waste-collected: u0, total-area-cleaned: u0, streak-days: u0,
                 last-activity-date: u0, reputation-score: u100, join-date: stacks-block-height,
                 badges: (list)}
                (map-get? participant-profiles tx-sender))))
            (map-set participant-profiles tx-sender 
                (merge profile {username: username})
            )
        )
        (ok true)
    )
)

;; ===== ADMIN FUNCTIONS =====

;; Start seasonal campaign
(define-public (start-seasonal-campaign (duration-blocks uint) (multiplier uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (var-set current-campaign-active true)
        (var-set campaign-multiplier multiplier)
        (var-set campaign-end-time (+ stacks-block-height duration-blocks))
        (ok true)
    )
)

;; End seasonal campaign
(define-public (end-seasonal-campaign)
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (var-set current-campaign-active false)
        (ok true)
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

;; Get cleanup activity
(define-read-only (get-cleanup-activity (activity-id uint))
    (map-get? cleanup-activities activity-id)
)

;; Get participant profile
(define-read-only (get-participant-profile (participant principal))
    (map-get? participant-profiles participant)
)

;; Get token balance
(define-read-only (get-token-balance (participant principal))
    (default-to u0 (map-get? token-balances participant))
)

;; Get total impact statistics
(define-read-only (get-total-impact)
    {
        total-activities: (var-get activity-counter),
        total-tokens-distributed: (var-get total-tokens-distributed),
        total-waste-collected: (var-get total-waste-collected),
        total-area-cleaned: (var-get total-area-cleaned),
        token-treasury: (var-get token-treasury)
    }
)

;; Calculate rewards preview
(define-read-only (calculate-rewards (waste-kg uint) (area-sqm uint) (activity-type (string-ascii 50)))
    (let 
        ((base-rewards (calculate-base-rewards waste-kg area-sqm))
         (multiplier (get-activity-multiplier activity-type))
         (campaign-bonus (if (var-get current-campaign-active) 
                           (* base-rewards (- (var-get campaign-multiplier) u100))
                           u0)))
        {
            base-rewards: base-rewards,
            multiplier: multiplier,
            campaign-bonus: campaign-bonus,
            total-tokens: (+ (/ (* base-rewards multiplier) u100) campaign-bonus)
        }
    )
)

;; Get activities by location
(define-read-only (get-activities-by-location (region (string-ascii 100)))
    (default-to (list) (map-get? location-activities region))
)

;; Get activity type statistics
(define-read-only (get-activity-type-stats (activity-type (string-ascii 50)))
    (map-get? activity-type-stats activity-type)
)

;; Check milestone achievement
(define-read-only (get-milestone-achievement (participant principal) (milestone (string-ascii 30)))
    (map-get? milestone-achievements {participant: participant, milestone: milestone})
)

;; Get current campaign info
(define-read-only (get-current-campaign)
    {
        active: (var-get current-campaign-active),
        multiplier: (var-get campaign-multiplier),
        end-time: (var-get campaign-end-time)
    }
)

;; Check if tokens claimed
(define-read-only (has-claimed-tokens (participant principal) (activity-id uint))
    (default-to false (map-get? claimed-tokens {participant: participant, activity-id: activity-id}))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

;; Check if contract is paused
(define-read-only (is-contract-paused)
    (var-get contract-paused)
)

;; title: cleanup-rewards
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

