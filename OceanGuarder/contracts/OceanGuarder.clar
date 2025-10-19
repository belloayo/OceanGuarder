;; OceanGuard Smart Contract - Marine Conservation Initiative Funding

;; Define conservation initiative status
(define-constant STATUS-RESEARCH u1)
(define-constant STATUS-PROTECTING u2)
(define-constant STATUS-ABANDONED u3)
(define-constant STATUS-EXPIRED u4)

;; Error constants
(define-constant ERR_INITIATIVE_NOT_FOUND (err u400))
(define-constant ERR_FUNDING_LIMIT_REACHED (err u401))
(define-constant ERR_INITIATIVE_FAILED (err u402))
(define-constant ERR_NOT_INITIATIVE_LEAD (err u403))
(define-constant ERR_MILESTONES_INCOMPLETE (err u404))
(define-constant ERR_INVALID_FUNDING_GOAL (err u405))
(define-constant ERR_INVALID_MILESTONES (err u406))
(define-constant ERR_INVALID_CONTRIBUTION (err u407))
(define-constant ERR_INVALID_INITIATIVE_ID (err u408))
(define-constant ERR_INVALID_STATUS (err u409))
(define-constant ERR_INITIATIVE_EXPIRED (err u410))
(define-constant ERR_INVALID_DURATION (err u411))

(define-map conservation-initiatives 
    uint 
    {
        initiative-lead: principal, 
        funding-goal: uint, 
        contributions-collected: uint, 
        total-milestones: uint, 
        milestones-achieved: uint,
        status: uint,
        abandoned: bool,
        deadline-block: uint
    })

(define-map supporter-contributions 
    {
        initiative-id: uint, 
        supporter: principal
    } 
    uint)

(define-data-var initiative-counter uint u0)

;; Validation helper functions
(define-private (is-valid-funding-goal (goal uint))
    (> goal u0))

(define-private (is-valid-milestones (milestones uint))
    (and (> milestones u0) (<= milestones u10)))

(define-private (is-valid-duration (duration uint))
    (and 
        (> duration u0)
        (<= duration u52560)
    ))

(define-private (is-valid-initiative-id (initiative-id uint))
    (< initiative-id (var-get initiative-counter)))

(define-private (is-researching (initiative uint))
    (let ((initiative-data (unwrap! (map-get? conservation-initiatives initiative) false)))
        (is-eq (get status initiative-data) STATUS-RESEARCH)))

(define-private (is-expired (initiative uint))
    (let ((initiative-data (unwrap! (map-get? conservation-initiatives initiative) false)))
        (and (is-eq (get status initiative-data) STATUS-RESEARCH)
             (>= block-height (get deadline-block initiative-data)))))

(define-public (launch-initiative (funding-goal uint) (total-milestones uint) (duration uint))
    (begin
        (asserts! (is-valid-funding-goal funding-goal) ERR_INVALID_FUNDING_GOAL)
        (asserts! (is-valid-milestones total-milestones) ERR_INVALID_MILESTONES)
        (asserts! (is-valid-duration duration) ERR_INVALID_DURATION)
        (let ((id (var-get initiative-counter)))
            (map-set conservation-initiatives id {
                initiative-lead: tx-sender, 
                funding-goal: funding-goal, 
                contributions-collected: u0, 
                total-milestones: total-milestones, 
                milestones-achieved: u0,
                status: STATUS-RESEARCH,
                abandoned: false,
                deadline-block: (+ block-height duration)
            })
            (var-set initiative-counter (+ id u1))
            (ok id)
        )
    )
)

(define-public (contribute-to-initiative (initiative-id uint) (contribution uint))
    (begin
        (asserts! (is-valid-initiative-id initiative-id) ERR_INVALID_INITIATIVE_ID)
        (asserts! (> contribution u0) ERR_INVALID_CONTRIBUTION)
        (asserts! (is-researching initiative-id) ERR_INVALID_STATUS)
        (asserts! (not (is-expired initiative-id)) ERR_INITIATIVE_EXPIRED)
        (let ((initiative (unwrap! (map-get? conservation-initiatives initiative-id) ERR_INITIATIVE_NOT_FOUND)))
            (let ((contributions-collected (get contributions-collected initiative)))
                (if (< contributions-collected (get funding-goal initiative))
                    (let ((new-contributions (+ contributions-collected contribution)))
                        (begin
                            (try! (stx-transfer? contribution tx-sender (get initiative-lead initiative)))
                            (map-set conservation-initiatives initiative-id (merge initiative {contributions-collected: new-contributions}))
                            (map-set supporter-contributions {initiative-id: initiative-id, supporter: tx-sender} contribution)
                            (ok true)
                        ))
                    (ok false)
                )
            )
        )
    )
)

(define-public (achieve-milestone (initiative-id uint))
    (begin
        (asserts! (is-valid-initiative-id initiative-id) ERR_INVALID_INITIATIVE_ID)
        (asserts! (is-researching initiative-id) ERR_INVALID_STATUS)
        (asserts! (not (is-expired initiative-id)) ERR_INITIATIVE_EXPIRED)
        (let ((initiative (unwrap! (map-get? conservation-initiatives initiative-id) ERR_INITIATIVE_NOT_FOUND)))
            (asserts! (is-eq tx-sender (get initiative-lead initiative)) ERR_NOT_INITIATIVE_LEAD)
            (let ((milestones-achieved (get milestones-achieved initiative))
                  (total-milestones (get total-milestones initiative)))
                (if (< milestones-achieved total-milestones)
                    (let ((new-milestones-achieved (+ milestones-achieved u1)))
                        (map-set conservation-initiatives initiative-id 
                            (merge initiative {
                                milestones-achieved: new-milestones-achieved,
                                status: (if (is-eq new-milestones-achieved total-milestones) 
                                            STATUS-PROTECTING 
                                            STATUS-RESEARCH)
                            }))
                        (ok true))
                    ERR_MILESTONES_INCOMPLETE
                )
            )
        )
    )
)

(define-public (release-conservation-funds (initiative-id uint))
    (begin
        (asserts! (is-valid-initiative-id initiative-id) ERR_INVALID_INITIATIVE_ID)
        (asserts! (not (is-expired initiative-id)) ERR_INITIATIVE_EXPIRED)
        (let ((initiative (unwrap! (map-get? conservation-initiatives initiative-id) ERR_INITIATIVE_NOT_FOUND)))
            (asserts! (is-eq tx-sender (get initiative-lead initiative)) ERR_NOT_INITIATIVE_LEAD)
            (asserts! (is-eq (get status initiative) STATUS-PROTECTING) ERR_MILESTONES_INCOMPLETE)
            (let ((milestones-achieved (get milestones-achieved initiative))
                  (funding-goal (get funding-goal initiative))
                  (contributions-collected (get contributions-collected initiative)))
                (if (>= contributions-collected funding-goal)
                    (begin
                        (try! (stx-transfer? 
                            (* (/ milestones-achieved (get total-milestones initiative)) contributions-collected) 
                            (get initiative-lead initiative) 
                            tx-sender))
                        (ok true))
                    (ok false)
                )
            )
        )
    )
)

(define-private (process-supporter-refund (initiative-id uint))
    (let ((initiative (unwrap! (map-get? conservation-initiatives initiative-id) ERR_INITIATIVE_NOT_FOUND)))
        (if (or (< (get milestones-achieved initiative) (get total-milestones initiative))
                (is-expired initiative-id))
            (let ((contribution (unwrap! (map-get? supporter-contributions {initiative-id: initiative-id, supporter: tx-sender}) ERR_INITIATIVE_FAILED)))
                (begin
                    (try! (stx-transfer? contribution (get initiative-lead initiative) tx-sender))
                    (map-set conservation-initiatives initiative-id 
                        (merge initiative {
                            status: STATUS-ABANDONED,
                            abandoned: true
                        }))
                    (ok true))
            )
            (ok false)
        )
    )
)

(define-public (withdraw-contribution (initiative-id uint))
    (begin
        (asserts! (is-valid-initiative-id initiative-id) ERR_INVALID_INITIATIVE_ID)
        (let ((initiative (unwrap! (map-get? conservation-initiatives initiative-id) ERR_INITIATIVE_NOT_FOUND)))
            (if (is-eq (get status initiative) STATUS-RESEARCH)
                (process-supporter-refund initiative-id)
                ERR_INVALID_STATUS
            )
        )
    )
)