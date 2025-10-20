;; title: RollChain
;; version: 1.0.0
;; summary: A consecutive dice rolling casino game where each roll increases potential multiplier
;; description: Players can start a game, roll dice consecutively to build up multipliers,
;;              and cash out at any time. The longer the streak, the higher the multiplier.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-game-not-found (err u101))
(define-constant err-game-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-bet (err u104))
(define-constant err-game-over (err u105))
(define-constant err-min-bet-too-low (err u106))

;; Minimum bet amount (0.1 STX = 100000 microSTX)
(define-constant min-bet-amount u100000)

;; Maximum bet amount (100 STX = 100000000 microSTX)
(define-constant max-bet-amount u100000000)

;; House edge percentage (5%)
(define-constant house-edge u5)

;; Base multiplier increase per successful roll (10%)
(define-constant multiplier-increment u10)

;; data vars
(define-data-var house-balance uint u0)
(define-data-var total-games-played uint u0)
(define-data-var total-volume uint u0)

;; data maps
;; Track active games per player
(define-map games
    principal
    {
        bet-amount: uint,
        current-streak: uint,
        current-multiplier: uint,
        is-active: bool,
        total-rolled: uint
    }
)

;; Track player statistics
(define-map player-stats
    principal
    {
        total-wagered: uint,
        total-won: uint,
        games-played: uint,
        best-streak: uint
    }
)

;; Track game history (limited to last game per player for simplicity)
(define-map game-history
    principal
    {
        bet-amount: uint,
        final-streak: uint,
        final-multiplier: uint,
        payout: uint,
        won: bool
    }
)

;; private functions

;; Generate pseudo-random number between 1 and 6 (dice roll)
(define-private (roll-dice (player principal) (nonce uint))
    (let
        (
            (random-seed (unwrap-panic (get-block-info? vrf-seed (- block-height u1))))
            (hash-input (concat (concat random-seed (unwrap-panic (to-consensus-buff? player)))
                               (unwrap-panic (to-consensus-buff? nonce))))
            (hash-result (sha256 hash-input))
            (first-byte (byte-to-uint (unwrap-panic (as-max-len? (unwrap-panic (slice? hash-result u0 u1)) u1))))
        )
        ;; Convert to 1-6 range
        (+ u1 (mod first-byte u6))
    )
)

;; Convert buffer to uint (simplified for single byte)
(define-private (byte-to-uint (byte (buff 1)))
    (let ((value (unwrap-panic (index-of? 0x000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f606162636465666768696a6b6c6d6e6f707172737475767778797a7b7c7d7e7f808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9fa0a1a2a3a4a5a6a7a8a9aaabacadaeafb0b1b2b3b4b5b6b7b8b9babbbcbdbebfc0c1c2c3c4c5c6c7c8c9cacbcccdcecfd0d1d2d3d4d5d6d7d8d9dadbdcdddedfe0e1e2e3e4e5e6e7e8e9eaebecedeeeff0f1f2f3f4f5f6f7f8f9fafbfcfdfeff byte))))
        value
    )
)

;; Calculate multiplier based on streak
(define-private (calculate-multiplier (streak uint))
    (+ u100 (* streak multiplier-increment))
)

;; Calculate payout based on bet and multiplier
(define-private (calculate-payout (bet-amount uint) (multiplier uint))
    (/ (* bet-amount multiplier) u100)
)

;; Update player statistics
(define-private (update-player-stats (player principal) (wagered uint) (won uint) (streak uint))
    (let
        (
            (current-stats (default-to
                {total-wagered: u0, total-won: u0, games-played: u0, best-streak: u0}
                (map-get? player-stats player)))
        )
        (map-set player-stats player
            {
                total-wagered: (+ (get total-wagered current-stats) wagered),
                total-won: (+ (get total-won current-stats) won),
                games-played: (+ (get games-played current-stats) u1),
                best-streak: (if (> streak (get best-streak current-stats))
                                streak
                                (get best-streak current-stats))
            }
        )
    )
)

;; public functions

;; Start a new game
(define-public (start-game (bet-amount uint))
    (let
        (
            (player tx-sender)
            (existing-game (map-get? games player))
        )
        ;; Validate bet amount
        (asserts! (>= bet-amount min-bet-amount) err-invalid-bet)
        (asserts! (<= bet-amount max-bet-amount) err-invalid-bet)

        ;; Ensure no active game exists
        (asserts! (is-none existing-game) err-game-already-exists)

        ;; Transfer bet to contract
        (try! (stx-transfer? bet-amount player (as-contract tx-sender)))

        ;; Create new game
        (map-set games player
            {
                bet-amount: bet-amount,
                current-streak: u0,
                current-multiplier: u100,
                is-active: true,
                total-rolled: u0
            }
        )

        ;; Update house balance
        (var-set house-balance (+ (var-get house-balance) bet-amount))
        (var-set total-volume (+ (var-get total-volume) bet-amount))

        (ok true)
    )
)

;; Roll the dice
(define-public (roll)
    (let
        (
            (player tx-sender)
            (game (unwrap! (map-get? games player) err-game-not-found))
            (dice-result (roll-dice player (get total-rolled game)))
            (won-roll (>= dice-result u4)) ;; Win if dice shows 4, 5, or 6
            (new-streak (if won-roll (+ (get current-streak game) u1) u0))
            (new-multiplier (if won-roll (calculate-multiplier new-streak) u100))
        )
        ;; Ensure game is active
        (asserts! (get is-active game) err-game-over)

        (if won-roll
            ;; Success - update streak and multiplier
            (begin
                (map-set games player
                    {
                        bet-amount: (get bet-amount game),
                        current-streak: new-streak,
                        current-multiplier: new-multiplier,
                        is-active: true,
                        total-rolled: (+ (get total-rolled game) u1)
                    }
                )
                (ok {success: true, dice-result: dice-result, streak: new-streak, multiplier: new-multiplier})
            )
            ;; Failed - game over
            (begin
                ;; Record game history
                (map-set game-history player
                    {
                        bet-amount: (get bet-amount game),
                        final-streak: (get current-streak game),
                        final-multiplier: (get current-multiplier game),
                        payout: u0,
                        won: false
                    }
                )

                ;; Update stats
                (update-player-stats player (get bet-amount game) u0 (get current-streak game))

                ;; Remove game
                (map-delete games player)

                ;; Increment games played
                (var-set total-games-played (+ (var-get total-games-played) u1))

                (ok {success: false, dice-result: dice-result, streak: u0, multiplier: u0})
            )
        )
    )
)

;; Cash out current game
(define-public (cash-out)
    (let
        (
            (player tx-sender)
            (game (unwrap! (map-get? games player) err-game-not-found))
            (payout (calculate-payout (get bet-amount game) (get current-multiplier game)))
        )
        ;; Ensure game is active
        (asserts! (get is-active game) err-game-over)

        ;; Ensure house has enough balance
        (asserts! (>= (var-get house-balance) payout) err-insufficient-balance)

        ;; Transfer payout to player
        (try! (as-contract (stx-transfer? payout tx-sender player)))

        ;; Record game history
        (map-set game-history player
            {
                bet-amount: (get bet-amount game),
                final-streak: (get current-streak game),
                final-multiplier: (get current-multiplier game),
                payout: payout,
                won: true
            }
        )

        ;; Update stats
        (update-player-stats player (get bet-amount game) payout (get current-streak game))

        ;; Update house balance
        (var-set house-balance (- (var-get house-balance) payout))

        ;; Remove game
        (map-delete games player)

        ;; Increment games played
        (var-set total-games-played (+ (var-get total-games-played) u1))

        (ok {payout: payout, streak: (get current-streak game), multiplier: (get current-multiplier game)})
    )
)

;; Owner can deposit STX to house balance
(define-public (fund-house (amount uint))
    (let
        (
            (current-balance (var-get house-balance))
            (new-balance (+ current-balance amount))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set house-balance new-balance)
        (ok true)
    )
)

;; Owner can withdraw from house balance
(define-public (withdraw-house (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (>= (var-get house-balance) amount) err-insufficient-balance)
        (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
        (var-set house-balance (- (var-get house-balance) amount))
        (ok true)
    )
)

;; read only functions

;; Get current game state for a player
(define-read-only (get-game (player principal))
    (map-get? games player)
)

;; Get player statistics
(define-read-only (get-player-stats (player principal))
    (map-get? player-stats player)
)

;; Get last game history for a player
(define-read-only (get-game-history (player principal))
    (map-get? game-history player)
)

;; Get house balance
(define-read-only (get-house-balance)
    (ok (var-get house-balance))
)

;; Get total games played
(define-read-only (get-total-games-played)
    (ok (var-get total-games-played))
)

;; Get total volume
(define-read-only (get-total-volume)
    (ok (var-get total-volume))
)

;; Get contract info
(define-read-only (get-contract-info)
    (ok {
        min-bet: min-bet-amount,
        max-bet: max-bet-amount,
        house-edge: house-edge,
        multiplier-increment: multiplier-increment,
        house-balance: (var-get house-balance),
        total-games: (var-get total-games-played),
        total-volume: (var-get total-volume)
    })
)
