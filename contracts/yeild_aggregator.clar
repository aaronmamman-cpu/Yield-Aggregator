(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-pool-not-found (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-rebalance-not-needed (err u105))
(define-constant err-withdrawal-failed (err u106))
(define-constant err-deposit-failed (err u107))
(define-constant err-no-position (err u108))
(define-constant err-pool-inactive (err u109))
(define-constant err-no-pools-available (err u110))
(define-constant err-underflow (err u111))
(define-constant min-rebalance-threshold u500)

(define-map pools
    { pool-id: uint }
    {
        name: (string-ascii 50),
        apy: uint,
        total-deposited: uint,
        active: bool,
        protocol: (string-ascii 30)
    }
)

(define-map user-positions
    { user: principal }
    {
        total-staked: uint,
        current-pool: uint,
        last-rebalance: uint,
        rewards-earned: uint
    }
)

(define-map pool-allocations
    { pool-id: uint, user: principal }
    { amount: uint }
)

(define-data-var next-pool-id uint u1)
(define-data-var total-tvl uint u0)
(define-data-var rebalance-fee uint u50)
(define-data-var performance-fee uint u200)

(define-read-only (get-pool (pool-id uint))
    (map-get? pools { pool-id: pool-id })
)

(define-read-only (get-user-position (user principal))
    (map-get? user-positions { user: user })
)

(define-read-only (get-allocation (pool-id uint) (user principal))
    (map-get? pool-allocations { pool-id: pool-id, user: user })
)

(define-read-only (get-total-tvl)
    (ok (var-get total-tvl))
)

(define-read-only (get-highest-apy-pool)
    (let
        (
            (result (fold find-highest-apy-pool (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) { best-pool: u0, best-apy: u0 }))
        )
        (if (is-eq (get best-pool result) u0)
            err-no-pools-available
            (ok result)
        )
    )
)

(define-read-only (calculate-rewards (user principal))
    (match (get-user-position user)
        position (match (get-pool (get current-pool position))
            pool-data (let
                (
                    (amount (get total-staked position))
                    (apy (get apy pool-data))
                    (last-rebalance-height (get last-rebalance position))
                    (current-height stacks-block-height)
                )
                (if (>= current-height last-rebalance-height)
                    (ok (/ (* (* amount apy) (- current-height last-rebalance-height)) u5256000))
                    (ok u0)
                )
            )
            (ok u0)
        )
        (ok u0)
    )
)

(define-read-only (should-rebalance (user principal))
    (let
        (
            (position (unwrap! (get-user-position user) (ok false)))
            (current-pool-id (get current-pool position))
            (current-pool (unwrap! (get-pool current-pool-id) (ok false)))
            (current-apy (get apy current-pool))
            (best-pool-data (unwrap! (get-highest-apy-pool) (ok false)))
            (best-apy (get best-apy best-pool-data))
        )
        (ok (and
            (> best-apy current-apy)
            (>= (- best-apy current-apy) min-rebalance-threshold)
        ))
    )
)

(define-private (find-highest-apy-pool (pool-id uint) (acc { best-pool: uint, best-apy: uint }))
    (let
        (
            (pool-opt (get-pool pool-id))
        )
        (match pool-opt
            pool (if (and (get active pool) (> (get apy pool) (get best-apy acc)))
                    { best-pool: pool-id, best-apy: (get apy pool) }
                    acc)
            acc
        )
    )
)

(define-public (register-pool (name (string-ascii 50)) (apy uint) (protocol (string-ascii 30)))
    (let
        (
            (pool-id (var-get next-pool-id))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (get-pool pool-id)) err-already-exists)
        (map-set pools
            { pool-id: pool-id }
            {
                name: name,
                apy: apy,
                total-deposited: u0,
                active: true,
                protocol: protocol
            }
        )
        (var-set next-pool-id (+ pool-id u1))
        (ok pool-id)
    )
)

(define-public (update-pool-apy (pool-id uint) (new-apy uint))
    (let
        (
            (pool (unwrap! (get-pool pool-id) err-pool-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set pools
            { pool-id: pool-id }
            (merge pool { apy: new-apy })
        )
        (ok true)
    )
)

(define-public (toggle-pool-status (pool-id uint))
    (let
        (
            (pool (unwrap! (get-pool pool-id) err-pool-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set pools
            { pool-id: pool-id }
            (merge pool { active: (not (get active pool)) })
        )
        (ok true)
    )
)

(define-public (deposit (amount uint))
    (let
        (
            (best-pool-data (unwrap! (get-highest-apy-pool) err-no-pools-available))
            (best-pool-id (get best-pool best-pool-data))
            (pool (unwrap! (get-pool best-pool-id) err-pool-not-found))
            (current-position (get-user-position tx-sender))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (get active pool) err-pool-inactive)
        (match current-position
            pos (let
                (
                    (old-pool-id (get current-pool pos))
                    (pending-rewards (unwrap! (calculate-rewards tx-sender) err-deposit-failed))
                )
                (if (is-eq old-pool-id best-pool-id)
                    (let
                        (
                            (current-allocation (default-to u0 (get amount (get-allocation best-pool-id tx-sender))))
                            (new-total-staked (+ (get total-staked pos) amount))
                        )
                        (map-set user-positions
                            { user: tx-sender }
                            {
                                total-staked: new-total-staked,
                                current-pool: best-pool-id,
                                last-rebalance: stacks-block-height,
                                rewards-earned: (+ (get rewards-earned pos) pending-rewards)
                            }
                        )
                        (map-set pool-allocations
                            { pool-id: best-pool-id, user: tx-sender }
                            { amount: (+ current-allocation amount) }
                        )
                        (map-set pools
                            { pool-id: best-pool-id }
                            (merge pool { total-deposited: (+ (get total-deposited pool) amount) })
                        )
                        (var-set total-tvl (+ (var-get total-tvl) amount))
                        (ok best-pool-id)
                    )
                    (let
                        (
                            (old-pool (unwrap! (get-pool old-pool-id) err-pool-not-found))
                            (old-user-amount (get total-staked pos))
                            (new-total-staked (+ old-user-amount amount))
                        )
                        (asserts! (>= (get total-deposited old-pool) old-user-amount) err-underflow)
                        (map-set pool-allocations
                            { pool-id: old-pool-id, user: tx-sender }
                            { amount: u0 }
                        )
                        (map-set pools
                            { pool-id: old-pool-id }
                            (merge old-pool { total-deposited: (- (get total-deposited old-pool) old-user-amount) })
                        )
                        (map-set user-positions
                            { user: tx-sender }
                            {
                                total-staked: new-total-staked,
                                current-pool: best-pool-id,
                                last-rebalance: stacks-block-height,
                                rewards-earned: (+ (get rewards-earned pos) pending-rewards)
                            }
                        )
                        (map-set pool-allocations
                            { pool-id: best-pool-id, user: tx-sender }
                            { amount: new-total-staked }
                        )
                        (map-set pools
                            { pool-id: best-pool-id }
                            (merge pool { total-deposited: (+ (get total-deposited pool) new-total-staked) })
                        )
                        (var-set total-tvl (+ (var-get total-tvl) amount))
                        (ok best-pool-id)
                    )
                )
            )
            (begin
                (map-set user-positions
                    { user: tx-sender }
                    {
                        total-staked: amount,
                        current-pool: best-pool-id,
                        last-rebalance: stacks-block-height,
                        rewards-earned: u0
                    }
                )
                (map-set pool-allocations
                    { pool-id: best-pool-id, user: tx-sender }
                    { amount: amount }
                )
                (map-set pools
                    { pool-id: best-pool-id }
                    (merge pool { total-deposited: (+ (get total-deposited pool) amount) })
                )
                (var-set total-tvl (+ (var-get total-tvl) amount))
                (ok best-pool-id)
            )
        )
    )
)

(define-public (withdraw (amount uint))
    (let
        (
            (position (unwrap! (get-user-position tx-sender) err-no-position))
            (pool-id (get current-pool position))
            (pool (unwrap! (get-pool pool-id) err-pool-not-found))
            (user-allocation (unwrap! (get-allocation pool-id tx-sender) err-no-position))
            (allocation-amount (get amount user-allocation))
            (rewards (unwrap! (calculate-rewards tx-sender) err-withdrawal-failed))
            (total-available (+ (get total-staked position) rewards))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= total-available amount) err-insufficient-balance)
        (asserts! (>= allocation-amount amount) err-insufficient-balance)
        (asserts! (>= (get total-deposited pool) amount) err-underflow)
        (asserts! (>= (var-get total-tvl) amount) err-underflow)
        (map-set user-positions
            { user: tx-sender }
            (merge position {
                total-staked: (- total-available amount),
                rewards-earned: u0,
                last-rebalance: stacks-block-height
            })
        )
        (map-set pool-allocations
            { pool-id: pool-id, user: tx-sender }
            { amount: (- allocation-amount amount) }
        )
        (map-set pools
            { pool-id: pool-id }
            (merge pool { total-deposited: (- (get total-deposited pool) amount) })
        )
        (var-set total-tvl (- (var-get total-tvl) amount))
        (ok amount)
    )
)

(define-public (rebalance)
    (let
        (
            (position (unwrap! (get-user-position tx-sender) err-no-position))
            (old-pool-id (get current-pool position))
            (old-pool (unwrap! (get-pool old-pool-id) err-pool-not-found))
            (best-pool-data (unwrap! (get-highest-apy-pool) err-no-pools-available))
            (new-pool-id (get best-pool best-pool-data))
            (new-pool (unwrap! (get-pool new-pool-id) err-pool-not-found))
            (user-amount (get total-staked position))
            (old-allocation (unwrap! (get-allocation old-pool-id tx-sender) err-no-position))
            (rewards (unwrap! (calculate-rewards tx-sender) err-rebalance-not-needed))
            (fee (/ (* user-amount (var-get rebalance-fee)) u10000))
        )
        (asserts! (unwrap! (should-rebalance tx-sender) err-rebalance-not-needed) err-rebalance-not-needed)
        (asserts! (get active new-pool) err-pool-inactive)
        (asserts! (>= user-amount fee) err-underflow)
        (asserts! (>= (get total-deposited old-pool) user-amount) err-underflow)
        (let
            (
                (amount-after-fee (- user-amount fee))
                (new-pool-current-allocation (default-to u0 (get amount (get-allocation new-pool-id tx-sender))))
            )
            (map-set pool-allocations
                { pool-id: old-pool-id, user: tx-sender }
                { amount: u0 }
            )
            (map-set pools
                { pool-id: old-pool-id }
                (merge old-pool { total-deposited: (- (get total-deposited old-pool) user-amount) })
            )
            (map-set pool-allocations
                { pool-id: new-pool-id, user: tx-sender }
                { amount: (+ new-pool-current-allocation amount-after-fee) }
            )
            (map-set pools
                { pool-id: new-pool-id }
                (merge new-pool { total-deposited: (+ (get total-deposited new-pool) amount-after-fee) })
            )
            (map-set user-positions
                { user: tx-sender }
                {
                    total-staked: amount-after-fee,
                    current-pool: new-pool-id,
                    last-rebalance: stacks-block-height,
                    rewards-earned: (+ (get rewards-earned position) rewards)
                }
            )
            (ok new-pool-id)
        )
    )
)

(define-public (claim-rewards)
    (let
        (
            (position (unwrap! (get-user-position tx-sender) err-no-position))
            (pending-rewards (unwrap! (calculate-rewards tx-sender) err-invalid-amount))
            (total-rewards (+ (get rewards-earned position) pending-rewards))
            (fee (/ (* total-rewards (var-get performance-fee)) u10000))
        )
        (asserts! (> total-rewards u0) err-invalid-amount)
        (asserts! (>= total-rewards fee) err-underflow)
        (let
            (
                (rewards-after-fee (- total-rewards fee))
            )
            (map-set user-positions
                { user: tx-sender }
                (merge position {
                    rewards-earned: u0,
                    last-rebalance: stacks-block-height
                })
            )
            (ok rewards-after-fee)
        )
    )
)

(define-public (set-rebalance-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set rebalance-fee new-fee)
        (ok true)
    )
)

(define-public (set-performance-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set performance-fee new-fee)
        (ok true)
    )
)