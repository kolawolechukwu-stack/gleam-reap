;; GleamReap - Decentralized Performance Rights Management Platform
;; This contract manages intellectual property rights, royalty distribution,
;; and performance tracking for creators and rights holders

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_PERCENTAGE (err u103))
(define-constant ERR_INSUFFICIENT_BALANCE (err u104))
(define-constant ERR_INVALID_PARAMS (err u105))
(define-constant ERR_PERFORMANCE_NOT_FOUND (err u106))
(define-constant ERR_ALREADY_VERIFIED (err u107))

;; Platform fee (2% represented as 200 basis points out of 10000)
(define-constant PLATFORM_FEE_BPS u200)
(define-constant BASIS_POINTS u10000)

;; Data Variables
(define-data-var content-id-nonce uint u0)
(define-data-var performance-id-nonce uint u0)
(define-data-var platform-treasury principal CONTRACT_OWNER)

;; Data Maps

;; Content Registry - stores intellectual property information
(define-map content-registry
    { content-id: uint }
    {
        creator: principal,
        content-hash: (string-ascii 64),
        title: (string-utf8 256),
        created-at: uint,
        total-performances: uint,
        total-revenue: uint,
        is-active: bool
    }
)

;; Rights Holders - fractional ownership structure
(define-map rights-holders
    { content-id: uint, holder: principal }
    {
        percentage: uint,  ;; Percentage in basis points (10000 = 100%)
        role: (string-ascii 32),  ;; creator, performer, producer, venue
        added-at: uint
    }
)

;; Performance Records - tracks each usage of content
(define-map performance-records
    { performance-id: uint }
    {
        content-id: uint,
        performer: principal,
        venue: (optional principal),
        location-hash: (string-ascii 64),
        timestamp: uint,
        duration: uint,
        revenue: uint,
        verified: bool,
        fingerprint: (string-ascii 128)
    }
)

;; Royalty Balances - pending withdrawals for rights holders
(define-map royalty-balances
    { holder: principal }
    { balance: uint }
)

;; Creator DAO Governance - voting power based on content success
(define-map governance-power
    { creator: principal }
    { voting-power: uint }
)

;; Analytics tracking
(define-map content-analytics
    { content-id: uint }
    {
        total-streams: uint,
        total-venues: uint,
        total-duration: uint,
        average-revenue: uint
    }
)

;; Read-only functions

(define-read-only (get-content (content-id uint))
    (map-get? content-registry { content-id: content-id })
)

(define-read-only (get-rights-holder (content-id uint) (holder principal))
    (map-get? rights-holders { content-id: content-id, holder: holder })
)

(define-read-only (get-performance (performance-id uint))
    (map-get? performance-records { performance-id: performance-id })
)

(define-read-only (get-royalty-balance (holder principal))
    (default-to { balance: u0 }
        (map-get? royalty-balances { holder: holder }))
)

(define-read-only (get-governance-power (creator principal))
    (default-to { voting-power: u0 }
        (map-get? governance-power { creator: creator }))
)

(define-read-only (get-content-analytics (content-id uint))
    (map-get? content-analytics { content-id: content-id })
)

(define-read-only (get-platform-treasury)
    (var-get platform-treasury)
)

(define-read-only (calculate-platform-fee (amount uint))
    (/ (* amount PLATFORM_FEE_BPS) BASIS_POINTS)
)

(define-read-only (calculate-net-revenue (gross-revenue uint))
    (- gross-revenue (calculate-platform-fee gross-revenue))
)

;; Public functions

;; Register new content with initial creator
(define-public (register-content (content-hash (string-ascii 64)) (title (string-utf8 256)))
    (let
        (
            (new-content-id (+ (var-get content-id-nonce) u1))
        )
        (asserts! (> (len content-hash) u0) ERR_INVALID_PARAMS)
        (asserts! (> (len title) u0) ERR_INVALID_PARAMS)

        ;; Create content record
        (map-set content-registry
            { content-id: new-content-id }
            {
                creator: tx-sender,
                content-hash: content-hash,
                title: title,
                created-at: block-height,
                total-performances: u0,
                total-revenue: u0,
                is-active: true
            }
        )

        ;; Assign 100% initial rights to creator
        (map-set rights-holders
            { content-id: new-content-id, holder: tx-sender }
            {
                percentage: u10000,
                role: "creator",
                added-at: block-height
            }
        )

        ;; Initialize analytics
        (map-set content-analytics
            { content-id: new-content-id }
            {
                total-streams: u0,
                total-venues: u0,
                total-duration: u0,
                average-revenue: u0
            }
        )

        ;; Update nonce
        (var-set content-id-nonce new-content-id)

        (ok new-content-id)
    )
)

;; Add or update rights holder for content
(define-public (add-rights-holder (content-id uint) (holder principal) (percentage uint) (role (string-ascii 32)))
    (let
        (
            (content (unwrap! (get-content content-id) ERR_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender (get creator content)) ERR_UNAUTHORIZED)
        (asserts! (<= percentage u10000) ERR_INVALID_PERCENTAGE)
        (asserts! (> percentage u0) ERR_INVALID_PERCENTAGE)

        (map-set rights-holders
            { content-id: content-id, holder: holder }
            {
                percentage: percentage,
                role: role,
                added-at: block-height
            }
        )

        (ok true)
    )
)

;; Record a performance with fingerprint
(define-public (record-performance
    (content-id uint)
    (venue (optional principal))
    (location-hash (string-ascii 64))
    (duration uint)
    (fingerprint (string-ascii 128))
    (revenue uint))
    (let
        (
            (new-performance-id (+ (var-get performance-id-nonce) u1))
            (content (unwrap! (get-content content-id) ERR_NOT_FOUND))
        )
        (asserts! (get is-active content) ERR_INVALID_PARAMS)
        (asserts! (> duration u0) ERR_INVALID_PARAMS)

        ;; Create performance record
        (map-set performance-records
            { performance-id: new-performance-id }
            {
                content-id: content-id,
                performer: tx-sender,
                venue: venue,
                location-hash: location-hash,
                timestamp: block-height,
                duration: duration,
                revenue: revenue,
                verified: false,
                fingerprint: fingerprint
            }
        )

        ;; Update content statistics
        (map-set content-registry
            { content-id: content-id }
            (merge content {
                total-performances: (+ (get total-performances content) u1),
                total-revenue: (+ (get total-revenue content) revenue)
            })
        )

        ;; Update analytics
        (match (get-content-analytics content-id)
            analytics
            (map-set content-analytics
                { content-id: content-id }
                {
                    total-streams: (+ (get total-streams analytics) u1),
                    total-venues: (if (is-some venue)
                                    (+ (get total-venues analytics) u1)
                                    (get total-venues analytics)),
                    total-duration: (+ (get total-duration analytics) duration),
                    average-revenue: (/ (+ (get total-revenue content) revenue)
                                       (+ (get total-performances content) u1))
                }
            )
            false
        )

        ;; Update nonce
        (var-set performance-id-nonce new-performance-id)

        (ok new-performance-id)
    )
)

;; Verify performance and distribute royalties
(define-public (verify-and-distribute (performance-id uint))
    (let
        (
            (performance (unwrap! (get-performance performance-id) ERR_PERFORMANCE_NOT_FOUND))
            (content-id (get content-id performance))
            (gross-revenue (get revenue performance))
            (platform-fee (calculate-platform-fee gross-revenue))
            (net-revenue (- gross-revenue platform-fee))
        )
        (asserts! (not (get verified performance)) ERR_ALREADY_VERIFIED)

        ;; Mark as verified
        (map-set performance-records
            { performance-id: performance-id }
            (merge performance { verified: true })
        )

        ;; Distribute to platform treasury
        (add-to-balance (var-get platform-treasury) platform-fee)

        ;; Note: In a real implementation, we would iterate through all rights holders
        ;; For this contract, we'll demonstrate with the creator
        (let
            (
                (content (unwrap! (get-content content-id) ERR_NOT_FOUND))
                (creator (get creator content))
            )
            ;; Distribute net revenue to creator (simplified - in practice would split among all holders)
            (add-to-balance creator net-revenue)

            ;; Increase governance power for creator
            (increase-governance-power creator net-revenue)
        )

        (ok true)
    )
)

;; Withdraw accumulated royalties
(define-public (withdraw-royalties)
    (let
        (
            (balance-record (get-royalty-balance tx-sender))
            (amount (get balance balance-record))
        )
        (asserts! (> amount u0) ERR_INSUFFICIENT_BALANCE)

        ;; Reset balance
        (map-set royalty-balances
            { holder: tx-sender }
            { balance: u0 }
        )

        ;; In a real implementation, this would transfer STX
        ;; For now, we just update the record
        (ok amount)
    )
)

;; Toggle content active status
(define-public (toggle-content-status (content-id uint))
    (let
        (
            (content (unwrap! (get-content content-id) ERR_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender (get creator content)) ERR_UNAUTHORIZED)

        (map-set content-registry
            { content-id: content-id }
            (merge content { is-active: (not (get is-active content)) })
        )

        (ok true)
    )
)

;; Update platform treasury (only owner)
(define-public (set-platform-treasury (new-treasury principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set platform-treasury new-treasury)
        (ok true)
    )
)

;; Private functions

(define-private (add-to-balance (holder principal) (amount uint))
    (map-set royalty-balances
        { holder: holder }
        { balance: (+ amount (get balance (get-royalty-balance holder))) }
    )
)

(define-private (increase-governance-power (creator principal) (amount uint))
    (let
        (
            (current-power (get voting-power (get-governance-power creator)))
        )
        (map-set governance-power
            { creator: creator }
            { voting-power: (+ current-power amount) }
        )
    )
)
