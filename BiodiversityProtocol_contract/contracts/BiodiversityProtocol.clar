;; title: BiodiversityProtocol
;; version: 1.0.0
;; summary: Biodiversity protection voting contract with token-weighted governance
;; description: Enables community-driven species management decisions and preservation priority setting via token-weighted governance mechanics

;; traits
;;

;; token definitions
;; Governance token for voting power
(define-fungible-token governance-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-proposal-ended (err u103))
(define-constant err-proposal-active (err u104))
(define-constant err-insufficient-tokens (err u105))
(define-constant err-invalid-parameters (err u106))
(define-constant err-unauthorized (err u107))

;; Proposal types
(define-constant proposal-type-species-protection u1)
(define-constant proposal-type-habitat-preservation u2)
(define-constant proposal-type-funding-allocation u3)
(define-constant proposal-type-policy-change u4)

;; Voting period in blocks (approximately 7 days at 10 min/block)
(define-constant default-voting-period u1008)

;; data vars
;;
(define-data-var proposal-nonce uint u0)
(define-data-var total-governance-supply uint u0)

;; data maps
;;

;; Store species proposals
(define-map proposals
    { proposal-id: uint }
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposal-type: uint,
        species-name: (optional (string-ascii 100)),
        location: (optional (string-ascii 100)),
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        passed: bool
    }
)

;; Track user votes per proposal
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote-amount: uint,
        vote-for: bool
    }
)

;; Track user governance token balances
(define-map token-holders
    { holder: principal }
    { balance: uint }
)

;; Track species protection status
(define-map protected-species
    { species-name: (string-ascii 100) }
    {
        protection-level: uint,
        votes-received: uint,
        added-at-block: uint,
        location: (string-ascii 100)
    }
)

;; public functions
;;

;; Mint governance tokens (owner only for initial distribution)
(define-public (mint-governance-tokens (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-parameters)
        (try! (ft-mint? governance-token amount recipient))
        (map-set token-holders { holder: recipient }
            { balance: (+ (get-token-balance recipient) amount) })
        (var-set total-governance-supply (+ (var-get total-governance-supply) amount))
        (ok true)
    )
)

;; Transfer governance tokens
(define-public (transfer-tokens (amount uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) err-unauthorized)
        (asserts! (>= (get-token-balance sender) amount) err-insufficient-tokens)
        (try! (ft-transfer? governance-token amount sender recipient))
        (map-set token-holders { holder: sender }
            { balance: (- (get-token-balance sender) amount) })
        (map-set token-holders { holder: recipient }
            { balance: (+ (get-token-balance recipient) amount) })
        (ok true)
    )
)

;; Create a new biodiversity proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (proposal-type uint)
    (species-name (optional (string-ascii 100)))
    (location (optional (string-ascii 100))))
    (let
        (
            (proposal-id (+ (var-get proposal-nonce) u1))
            (proposer-balance (get-token-balance tx-sender))
        )
        (asserts! (> proposer-balance u0) err-insufficient-tokens)
        (asserts! (and (>= proposal-type u1) (<= proposal-type u4)) err-invalid-parameters)

        (map-set proposals
            { proposal-id: proposal-id }
            {
                proposer: tx-sender,
                title: title,
                description: description,
                proposal-type: proposal-type,
                species-name: species-name,
                location: location,
                votes-for: u0,
                votes-against: u0,
                start-block: burn-block-height,
                end-block: (+ burn-block-height default-voting-period),
                executed: false,
                passed: false
            }
        )
        (var-set proposal-nonce proposal-id)
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal (token-weighted)
(define-public (vote (proposal-id uint) (vote-for bool) (vote-amount uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
            (voter-balance (get-token-balance tx-sender))
            (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
        )
        (asserts! (is-none existing-vote) err-already-voted)
        (asserts! (<= burn-block-height (get end-block proposal)) err-proposal-ended)
        (asserts! (<= vote-amount voter-balance) err-insufficient-tokens)
        (asserts! (> vote-amount u0) err-invalid-parameters)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote-amount: vote-amount, vote-for: vote-for }
        )

        ;; Update proposal vote counts
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal {
                votes-for: (if vote-for
                    (+ (get votes-for proposal) vote-amount)
                    (get votes-for proposal)),
                votes-against: (if (not vote-for)
                    (+ (get votes-against proposal) vote-amount)
                    (get votes-against proposal))
            })
        )
        (ok true)
    )
)

;; Execute a proposal after voting period ends
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
        )
        (asserts! (> burn-block-height (get end-block proposal)) err-proposal-active)
        (asserts! (not (get executed proposal)) err-invalid-parameters)

        (let
            (
                (passed (> (get votes-for proposal) (get votes-against proposal)))
            )
            ;; Mark proposal as executed
            (map-set proposals
                { proposal-id: proposal-id }
                (merge proposal { executed: true, passed: passed })
            )

            ;; If passed and it's a species protection proposal, add to protected species
            (if (and passed (is-eq (get proposal-type proposal) proposal-type-species-protection))
                (match (get species-name proposal)
                    species
                    (begin
                        (map-set protected-species
                            { species-name: species }
                            {
                                protection-level: u1,
                                votes-received: (get votes-for proposal),
                                added-at-block: burn-block-height,
                                location: (default-to "" (get location proposal))
                            }
                        )
                        (ok { executed: true, passed: passed, protected: true })
                    )
                    (ok { executed: true, passed: passed, protected: false })
                )
                (ok { executed: true, passed: passed, protected: false })
            )
        )
    )
)

;; Update species protection level (requires new proposal and execution)
(define-public (update-protection-level (species-name (string-ascii 100)) (new-level uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (let
            (
                (species-data (unwrap! (map-get? protected-species { species-name: species-name }) err-not-found))
            )
            (map-set protected-species
                { species-name: species-name }
                (merge species-data { protection-level: new-level })
            )
            (ok true)
        )
    )
)

;; read only functions
;;

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals { proposal-id: proposal-id })
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get token balance
(define-read-only (get-token-balance (account principal))
    (default-to u0 (get balance (map-get? token-holders { holder: account })))
)

;; Get total token supply
(define-read-only (get-total-supply)
    (ok (var-get total-governance-supply))
)

;; Get current proposal nonce
(define-read-only (get-proposal-count)
    (ok (var-get proposal-nonce))
)

;; Get protected species info
(define-read-only (get-protected-species (species-name (string-ascii 100)))
    (map-get? protected-species { species-name: species-name })
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal (ok (and
            (<= burn-block-height (get end-block proposal))
            (not (get executed proposal))
        ))
        (ok false)
    )
)

;; Get voting power of an address
(define-read-only (get-voting-power (account principal))
    (ok (get-token-balance account))
)

;; private functions
;;
