
;; title: ContractorChoice
;; version: 1.0.0
;; summary: A transparent bidding system for service provider selection and vendor performance rating
;; description: This contract allows clients to post projects, contractors to submit bids,
;;              and provides a rating system for contractor performance tracking.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INVALID-BID (err u400))
(define-constant ERR-PROJECT-CLOSED (err u403))
(define-constant ERR-ALREADY-RATED (err u409))
(define-constant ERR-INVALID-RATING (err u422))

;; data vars
;;
(define-data-var next-project-id uint u1)
(define-data-var next-bid-id uint u1)

;; data maps
;;
;; Project structure
(define-map projects
    { project-id: uint }
    {
        client: principal,
        title: (string-ascii 128),
        description: (string-ascii 512),
        budget: uint,
        deadline: uint,
        status: (string-ascii 20), ;; "open", "assigned", "completed", "cancelled"
        selected-bid-id: (optional uint),
        created-at: uint
    }
)

;; Bid structure
(define-map bids
    { bid-id: uint }
    {
        project-id: uint,
        contractor: principal,
        amount: uint,
        proposal: (string-ascii 512),
        submitted-at: uint,
        status: (string-ascii 20) ;; "pending", "selected", "rejected"
    }
)

;; Contractor ratings
(define-map contractor-ratings
    { contractor: principal, project-id: uint }
    {
        rating: uint, ;; 1-5 stars
        feedback: (string-ascii 256),
        rated-by: principal,
        rated-at: uint
    }
)

;; Contractor profile aggregated data
(define-map contractor-profiles
    { contractor: principal }
    {
        total-projects: uint,
        total-rating: uint,
        rating-count: uint,
        average-rating: uint
    }
)

;; Project bids tracking
(define-map project-bids
    { project-id: uint, contractor: principal }
    { bid-id: uint }
)

;; public functions
;;

;; Create a new project
(define-public (create-project (title (string-ascii 128)) (description (string-ascii 512)) (budget uint) (deadline uint))
    (let ((project-id (var-get next-project-id)))
        (map-set projects
            { project-id: project-id }
            {
                client: tx-sender,
                title: title,
                description: description,
                budget: budget,
                deadline: deadline,
                status: "open",
                selected-bid-id: none,
                created-at: block-height
            }
        )
        (var-set next-project-id (+ project-id u1))
        (ok project-id)
    )
)

;; Submit a bid for a project
(define-public (submit-bid (project-id uint) (amount uint) (proposal (string-ascii 512)))
    (let (
        (project (unwrap! (map-get? projects { project-id: project-id }) ERR-NOT-FOUND))
        (bid-id (var-get next-bid-id))
    )
        ;; Check if project is open
        (asserts! (is-eq (get status project) "open") ERR-PROJECT-CLOSED)

        ;; Check if contractor hasn't already bid on this project
        (asserts! (is-none (map-get? project-bids { project-id: project-id, contractor: tx-sender })) ERR-INVALID-BID)

        ;; Store the bid
        (map-set bids
            { bid-id: bid-id }
            {
                project-id: project-id,
                contractor: tx-sender,
                amount: amount,
                proposal: proposal,
                submitted-at: block-height,
                status: "pending"
            }
        )

        ;; Track bid for this project
        (map-set project-bids
            { project-id: project-id, contractor: tx-sender }
            { bid-id: bid-id }
        )

        (var-set next-bid-id (+ bid-id u1))
        (ok bid-id)
    )
)

;; Select a winning bid (only project client can do this)
(define-public (select-bid (project-id uint) (bid-id uint))
    (let (
        (project (unwrap! (map-get? projects { project-id: project-id }) ERR-NOT-FOUND))
        (bid (unwrap! (map-get? bids { bid-id: bid-id }) ERR-NOT-FOUND))
    )
        ;; Only project client can select bid
        (asserts! (is-eq tx-sender (get client project)) ERR-UNAUTHORIZED)

        ;; Project must be open
        (asserts! (is-eq (get status project) "open") ERR-PROJECT-CLOSED)

        ;; Bid must be for this project
        (asserts! (is-eq (get project-id bid) project-id) ERR-INVALID-BID)

        ;; Update project status
        (map-set projects
            { project-id: project-id }
            (merge project {
                status: "assigned",
                selected-bid-id: (some bid-id)
            })
        )

        ;; Update winning bid status
        (map-set bids
            { bid-id: bid-id }
            (merge bid { status: "selected" })
        )

        (ok true)
    )
)

;; Mark project as completed (only client can do this)
(define-public (complete-project (project-id uint))
    (let ((project (unwrap! (map-get? projects { project-id: project-id }) ERR-NOT-FOUND)))
        ;; Only project client can complete
        (asserts! (is-eq tx-sender (get client project)) ERR-UNAUTHORIZED)

        ;; Project must be assigned
        (asserts! (is-eq (get status project) "assigned") ERR-PROJECT-CLOSED)

        ;; Update project status
        (map-set projects
            { project-id: project-id }
            (merge project { status: "completed" })
        )

        (ok true)
    )
)

;; Rate a contractor after project completion
(define-public (rate-contractor (project-id uint) (contractor principal) (rating uint) (feedback (string-ascii 256)))
    (let (
        (project (unwrap! (map-get? projects { project-id: project-id }) ERR-NOT-FOUND))
        (current-profile (default-to
            { total-projects: u0, total-rating: u0, rating-count: u0, average-rating: u0 }
            (map-get? contractor-profiles { contractor: contractor })
        ))
    )
        ;; Only project client can rate
        (asserts! (is-eq tx-sender (get client project)) ERR-UNAUTHORIZED)

        ;; Project must be completed
        (asserts! (is-eq (get status project) "completed") ERR-PROJECT-CLOSED)

        ;; Rating must be between 1-5
        (asserts! (and (>= rating u1) (<= rating u5)) ERR-INVALID-RATING)

        ;; Check if already rated
        (asserts! (is-none (map-get? contractor-ratings { contractor: contractor, project-id: project-id })) ERR-ALREADY-RATED)

        ;; Store the rating
        (map-set contractor-ratings
            { contractor: contractor, project-id: project-id }
            {
                rating: rating,
                feedback: feedback,
                rated-by: tx-sender,
                rated-at: block-height
            }
        )

        ;; Update contractor profile
        (let (
            (new-rating-count (+ (get rating-count current-profile) u1))
            (new-total-rating (+ (get total-rating current-profile) rating))
            (new-average (/ new-total-rating new-rating-count))
        )
            (map-set contractor-profiles
                { contractor: contractor }
                {
                    total-projects: (+ (get total-projects current-profile) u1),
                    total-rating: new-total-rating,
                    rating-count: new-rating-count,
                    average-rating: new-average
                }
            )
        )

        (ok true)
    )
)

;; read only functions
;;

;; Get project details
(define-read-only (get-project (project-id uint))
    (map-get? projects { project-id: project-id })
)

;; Get bid details
(define-read-only (get-bid (bid-id uint))
    (map-get? bids { bid-id: bid-id })
)

;; Get contractor's bid for a specific project
(define-read-only (get-contractor-bid (project-id uint) (contractor principal))
    (match (map-get? project-bids { project-id: project-id, contractor: contractor })
        bid-ref (map-get? bids { bid-id: (get bid-id bid-ref) })
        none
    )
)

;; Get contractor profile/rating
(define-read-only (get-contractor-profile (contractor principal))
    (map-get? contractor-profiles { contractor: contractor })
)

;; Get rating for a specific project
(define-read-only (get-project-rating (contractor principal) (project-id uint))
    (map-get? contractor-ratings { contractor: contractor, project-id: project-id })
)

;; Get next project ID
(define-read-only (get-next-project-id)
    (var-get next-project-id)
)

;; Get next bid ID
(define-read-only (get-next-bid-id)
    (var-get next-bid-id)
)

;; private functions
;;
