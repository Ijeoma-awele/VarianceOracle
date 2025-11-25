;; title: VarianceOracle
;; version: 1.0.0
;; summary: Bitcoin volatility index calculation oracle system
;; description: A decentralized oracle system for calculating and storing Bitcoin volatility indices
;; using historical price data. Provides variance and volatility metrics for DeFi applications.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-price (err u102))
(define-constant err-insufficient-data (err u103))
(define-constant err-timestamp-exists (err u104))
(define-constant err-invalid-window (err u105))

;; Minimum number of price points needed for volatility calculation
(define-constant min-data-points u10)
(define-constant max-data-points u100)

;; Data Variables
(define-data-var oracle-enabled bool true)
(define-data-var data-point-count uint u0)
(define-data-var latest-volatility uint u0)
(define-data-var latest-variance uint u0)
(define-data-var last-update-block uint u0)
(define-data-var temp-mean uint u0)  ;; Temporary variable for variance calculation

;; Data Maps

;; Map to store authorized oracle operators
(define-map authorized-operators principal bool)

;; Map to store price data points: timestamp -> price (in sats, 8 decimals)
(define-map price-data uint uint)

;; Map to store calculated volatility at specific timestamps
(define-map historical-volatility uint uint)

;; Map to track which timestamps have been recorded
(define-map timestamp-registry uint bool)

;; Initialize contract owner as authorized operator
(map-set authorized-operators contract-owner true)

;; Authorization Functions

;; Add an authorized operator who can submit price data
(define-public (add-operator (operator principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-operators operator true))
    )
)

;; Remove an authorized operator
(define-public (remove-operator (operator principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-delete authorized-operators operator))
    )
)

;; Toggle oracle enabled/disabled state
(define-public (toggle-oracle)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set oracle-enabled (not (var-get oracle-enabled))))
    )
)

;; Oracle Data Submission

;; Submit a new BTC price data point
(define-public (submit-price (timestamp uint) (price uint))
    (begin
        (asserts! (var-get oracle-enabled) err-not-authorized)
        (asserts! (is-authorized tx-sender) err-not-authorized)
        (asserts! (> price u0) err-invalid-price)
        (asserts! (is-none (map-get? timestamp-registry timestamp)) err-timestamp-exists)

        ;; Store the price data
        (map-set price-data timestamp price)
        (map-set timestamp-registry timestamp true)

        ;; Increment data point counter
        (var-set data-point-count (+ (var-get data-point-count) u1))
        (var-set last-update-block stacks-block-height)

        (ok true)
    )
)

;; Submit multiple price data points in batch
(define-public (submit-prices-batch (data (list 20 {timestamp: uint, price: uint})))
    (begin
        (asserts! (var-get oracle-enabled) err-not-authorized)
        (asserts! (is-authorized tx-sender) err-not-authorized)
        (ok (fold process-price-submission data true))
    )
)

;; Helper function for batch submission
(define-private (process-price-submission (data-point {timestamp: uint, price: uint}) (prev-result bool))
    (if prev-result
        (match (submit-price (get timestamp data-point) (get price data-point))
            success true
            error false
        )
        false
    )
)

;; Volatility Calculation Functions

;; Calculate and store variance based on recent price data
;; This uses a simplified variance calculation: Var = Sum((Xi - Mean)^2) / N
(define-public (calculate-variance (timestamps (list 100 uint)))
    (let
        (
            (prices (map get-price-or-zero timestamps))
            (count (len timestamps))
        )
        (asserts! (>= count min-data-points) err-insufficient-data)
        (asserts! (<= count max-data-points) err-invalid-window)

        (let
            (
                (mean (calculate-mean prices))
                (variance (calculate-variance-from-mean prices mean))
            )
            (var-set latest-variance variance)
            (var-set latest-volatility (sqrt-approx variance))
            (map-set historical-volatility stacks-block-height variance)
            (ok variance)
        )
    )
)

;; Helper: Get price or return zero if not found
(define-private (get-price-or-zero (timestamp uint))
    (default-to u0 (map-get? price-data timestamp))
)

;; Helper: Sum accumulator for fold
(define-private (sum-fold (item uint) (acc uint))
    (+ acc item)
)

;; Helper: Calculate mean of a list of prices
(define-private (calculate-mean (prices (list 100 uint)))
    (let
        (
            (sum (fold sum-fold prices u0))
            (count (len prices))
        )
        (if (> count u0)
            (/ sum count)
            u0
        )
    )
)

;; Helper: Calculate variance from mean
(define-private (calculate-variance-from-mean (prices (list 100 uint)) (mean uint))
    (begin
        ;; Store mean in temp variable for fold function to access
        (var-set temp-mean mean)
        (let
            (
                (sum-squared-diffs (fold accumulate-squared-diff-from-mean prices u0))
                (count (len prices))
            )
            (if (> count u0)
                (/ sum-squared-diffs count)
                u0
            )
        )
    )
)

;; Helper: Accumulate squared differences from mean (uses temp-mean var)
(define-private (accumulate-squared-diff-from-mean (price uint) (acc uint))
    (+ acc (square-diff price (var-get temp-mean)))
)

;; Helper: Calculate squared difference from mean
(define-private (square-diff (value uint) (mean uint))
    (let
        (
            (diff (if (>= value mean)
                     (- value mean)
                     (- mean value)))
        )
        (* diff diff)
    )
)

;; Helper: Simplified square root approximation
;; For volatility calculation, we use a simplified approach
;; Returns the approximate square root of n
(define-private (sqrt-approx (n uint))
    (if (<= n u1)
        n
        ;; Use a simplified formula: for large numbers, sqrt(n) approximately equals n / sqrt(n)
        ;; We'll iterate a few times with Newton's method manually
        (let ((x1 (/ n u2)))
            (let ((x2 (/ (+ x1 (/ n x1)) u2)))
                (let ((x3 (/ (+ x2 (/ n x2)) u2)))
                    (let ((x4 (/ (+ x3 (/ n x3)) u2)))
                        (let ((x5 (/ (+ x4 (/ n x4)) u2)))
                            x5
                        )
                    )
                )
            )
        )
    )
)

;; Read-Only Functions

;; Check if a principal is an authorized operator
(define-read-only (is-authorized (operator principal))
    (default-to false (map-get? authorized-operators operator))
)

;; Get price at a specific timestamp
(define-read-only (get-price (timestamp uint))
    (map-get? price-data timestamp)
)

;; Get the latest calculated volatility
(define-read-only (get-latest-volatility)
    (ok {
        volatility: (var-get latest-volatility),
        variance: (var-get latest-variance),
        last-update: (var-get last-update-block)
    })
)

;; Get historical volatility at a specific block
(define-read-only (get-historical-volatility (block-height-param uint))
    (map-get? historical-volatility block-height-param)
)

;; Get total number of data points stored
(define-read-only (get-data-point-count)
    (ok (var-get data-point-count))
)

;; Check if oracle is enabled
(define-read-only (is-oracle-enabled)
    (ok (var-get oracle-enabled))
)

;; Get contract owner
(define-read-only (get-owner)
    (ok contract-owner)
)

;; Check if timestamp has been recorded
(define-read-only (has-timestamp (timestamp uint))
    (ok (default-to false (map-get? timestamp-registry timestamp)))
)

;; Get oracle status summary
(define-read-only (get-oracle-status)
    (ok {
        enabled: (var-get oracle-enabled),
        data-points: (var-get data-point-count),
        latest-volatility: (var-get latest-volatility),
        latest-variance: (var-get latest-variance),
        last-update: (var-get last-update-block)
    })
)
