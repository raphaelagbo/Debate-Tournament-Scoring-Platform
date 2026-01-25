(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-score (err u103))
(define-constant err-tournament-not-active (err u104))
(define-constant err-debate-not-found (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-invalid-round (err u107))
(define-constant err-debate-already-scored (err u108))
(define-constant err-participant-not-found (err u109))
(define-constant err-appeal-already-exists (err u110))
(define-constant err-appeal-not-found (err u111))
(define-constant err-appeal-already-resolved (err u112))

(define-data-var tournament-counter uint u0)
(define-data-var appeal-counter uint u0)
(define-data-var debate-counter uint u0)

(define-map tournaments
  uint
  {
    name: (string-ascii 64),
    organizer: principal,
    start-block: uint,
    end-block: uint,
    status: (string-ascii 16),
    max-participants: uint,
    current-round: uint,
    total-rounds: uint
  })

(define-map tournament-participants
  { tournament-id: uint, participant: principal }
  {
    name: (string-ascii 32),
    school: (string-ascii 32),
    total-score: uint,
    debates-won: uint,
    debates-lost: uint,
    active: bool
  })

(define-map debates
  uint
  {
    tournament-id: uint,
    round: uint,
    participant-a: principal,
    participant-b: principal,
    judge: principal,
    score-a: uint,
    score-b: uint,
    winner: (optional principal),
    topic: (string-ascii 128),
    status: (string-ascii 16),
    debate-block: uint
  })

(define-map judges
  { tournament-id: uint, judge: principal }
  {
    name: (string-ascii 32),
    certified: bool,
    debates-judged: uint
  })

(define-map tournament-settings
  uint
  {
    min-score: uint,
    max-score: uint,
    scoring-system: (string-ascii 16)
  })

(define-map appeals
  uint
  {
    debate-id: uint,
    appellant: principal,
    reason: (string-ascii 256),
    status: (string-ascii 16),
    created-at: uint,
    resolved-at: uint,
    resolution: (string-ascii 64)
  })

(define-map debate-appeals
  uint
  uint)

(define-read-only (get-tournament (tournament-id uint))
  (map-get? tournaments tournament-id))

(define-read-only (get-participant (tournament-id uint) (participant principal))
  (map-get? tournament-participants { tournament-id: tournament-id, participant: participant }))

(define-read-only (get-debate (debate-id uint))
  (map-get? debates debate-id))

(define-read-only (get-judge (tournament-id uint) (judge principal))
  (map-get? judges { tournament-id: tournament-id, judge: judge }))

(define-read-only (get-tournament-settings (tournament-id uint))
  (map-get? tournament-settings tournament-id))

(define-read-only (get-appeal (appeal-id uint))
  (map-get? appeals appeal-id))

(define-read-only (get-debate-appeal (debate-id uint))
  (map-get? debate-appeals debate-id))

(define-read-only (get-appeal-counter)
  (var-get appeal-counter))

(define-read-only (get-tournament-counter)
  (var-get tournament-counter))

(define-read-only (get-debate-counter)
  (var-get debate-counter))

(define-public (create-tournament 
  (name (string-ascii 64))
  (duration-blocks uint)
  (max-participants uint)
  (total-rounds uint)
  (min-score uint)
  (max-score uint))
  (let
    ((tournament-id (+ (var-get tournament-counter) u1))
     (current-block stacks-block-height))
    (asserts! (> max-participants u1) err-invalid-score)
    (asserts! (> total-rounds u0) err-invalid-round)
    (asserts! (< min-score max-score) err-invalid-score)
    (map-set tournaments tournament-id
      {
        name: name,
        organizer: tx-sender,
        start-block: current-block,
        end-block: (+ current-block duration-blocks),
        status: "active",
        max-participants: max-participants,
        current-round: u1,
        total-rounds: total-rounds
      })
    (map-set tournament-settings tournament-id
      {
        min-score: min-score,
        max-score: max-score,
        scoring-system: "points"
      })
    (var-set tournament-counter tournament-id)
    (ok tournament-id)))

(define-public (register-participant
  (tournament-id uint)
  (name (string-ascii 32))
  (school (string-ascii 32)))
  (let
    ((tournament (unwrap! (map-get? tournaments tournament-id) err-not-found))
     (existing-participant (map-get? tournament-participants { tournament-id: tournament-id, participant: tx-sender })))
    (asserts! (is-eq (get status tournament) "active") err-tournament-not-active)
    (asserts! (is-none existing-participant) err-already-exists)
    (map-set tournament-participants
      { tournament-id: tournament-id, participant: tx-sender }
      {
        name: name,
        school: school,
        total-score: u0,
        debates-won: u0,
        debates-lost: u0,
        active: true
      })
    (ok true)))

(define-public (add-judge
  (tournament-id uint)
  (judge principal)
  (name (string-ascii 32)))
  (let
    ((tournament (unwrap! (map-get? tournaments tournament-id) err-not-found)))
    (asserts! (is-eq (get organizer tournament) tx-sender) err-owner-only)
    (asserts! (is-eq (get status tournament) "active") err-tournament-not-active)
    (map-set judges
      { tournament-id: tournament-id, judge: judge }
      {
        name: name,
        certified: true,
        debates-judged: u0
      })
    (ok true)))

(define-public (create-debate
  (tournament-id uint)
  (round uint)
  (participant-a principal)
  (participant-b principal)
  (judge principal)
  (topic (string-ascii 128)))
  (let
    ((tournament (unwrap! (map-get? tournaments tournament-id) err-not-found))
     (debate-id (+ (var-get debate-counter) u1))
     (participant-a-data (unwrap! (map-get? tournament-participants { tournament-id: tournament-id, participant: participant-a }) err-participant-not-found))
     (participant-b-data (unwrap! (map-get? tournament-participants { tournament-id: tournament-id, participant: participant-b }) err-participant-not-found))
     (judge-data (unwrap! (map-get? judges { tournament-id: tournament-id, judge: judge }) err-not-found)))
    (asserts! (is-eq (get organizer tournament) tx-sender) err-owner-only)
    (asserts! (is-eq (get status tournament) "active") err-tournament-not-active)
    (asserts! (<= round (get total-rounds tournament)) err-invalid-round)
    (asserts! (not (is-eq participant-a participant-b)) err-invalid-score)
    (map-set debates debate-id
      {
        tournament-id: tournament-id,
        round: round,
        participant-a: participant-a,
        participant-b: participant-b,
        judge: judge,
        score-a: u0,
        score-b: u0,
        winner: none,
        topic: topic,
        status: "pending",
        debate-block: stacks-block-height
      })
    (var-set debate-counter debate-id)
    (ok debate-id)))

(define-public (score-debate
  (debate-id uint)
  (score-a uint)
  (score-b uint))
  (let
    ((debate (unwrap! (map-get? debates debate-id) err-debate-not-found))
     (tournament-id (get tournament-id debate))
     (settings (unwrap! (map-get? tournament-settings tournament-id) err-not-found))
     (participant-a (get participant-a debate))
     (participant-b (get participant-b debate))
     (participant-a-data (unwrap! (map-get? tournament-participants { tournament-id: tournament-id, participant: participant-a }) err-participant-not-found))
     (participant-b-data (unwrap! (map-get? tournament-participants { tournament-id: tournament-id, participant: participant-b }) err-participant-not-found))
     (winner (if (> score-a score-b) participant-a participant-b)))
    (asserts! (is-eq (get judge debate) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status debate) "pending") err-debate-already-scored)
    (asserts! (and (>= score-a (get min-score settings)) (<= score-a (get max-score settings))) err-invalid-score)
    (asserts! (and (>= score-b (get min-score settings)) (<= score-b (get max-score settings))) err-invalid-score)
    (map-set debates debate-id
      (merge debate {
        score-a: score-a,
        score-b: score-b,
        winner: (some winner),
        status: "completed"
      }))
    (map-set tournament-participants
      { tournament-id: tournament-id, participant: participant-a }
      (merge participant-a-data {
        total-score: (+ (get total-score participant-a-data) score-a),
        debates-won: (if (is-eq winner participant-a) (+ (get debates-won participant-a-data) u1) (get debates-won participant-a-data)),
        debates-lost: (if (is-eq winner participant-b) (+ (get debates-lost participant-a-data) u1) (get debates-lost participant-a-data))
      }))
    (map-set tournament-participants
      { tournament-id: tournament-id, participant: participant-b }
      (merge participant-b-data {
        total-score: (+ (get total-score participant-b-data) score-b),
        debates-won: (if (is-eq winner participant-b) (+ (get debates-won participant-b-data) u1) (get debates-won participant-b-data)),
        debates-lost: (if (is-eq winner participant-a) (+ (get debates-lost participant-b-data) u1) (get debates-lost participant-b-data))
      }))
    (map-set judges
      { tournament-id: tournament-id, judge: tx-sender }
      (merge (unwrap! (map-get? judges { tournament-id: tournament-id, judge: tx-sender }) err-not-found) {
        debates-judged: (+ (get debates-judged (unwrap! (map-get? judges { tournament-id: tournament-id, judge: tx-sender }) err-not-found)) u1)
      }))
    (ok true)))

(define-public (advance-tournament-round (tournament-id uint))
  (let
    ((tournament (unwrap! (map-get? tournaments tournament-id) err-not-found)))
    (asserts! (is-eq (get organizer tournament) tx-sender) err-owner-only)
    (asserts! (is-eq (get status tournament) "active") err-tournament-not-active)
    (asserts! (< (get current-round tournament) (get total-rounds tournament)) err-invalid-round)
    (map-set tournaments tournament-id
      (merge tournament {
        current-round: (+ (get current-round tournament) u1)
      }))
    (ok true)))

(define-public (end-tournament (tournament-id uint))
  (let
    ((tournament (unwrap! (map-get? tournaments tournament-id) err-not-found)))
    (asserts! (is-eq (get organizer tournament) tx-sender) err-owner-only)
    (asserts! (is-eq (get status tournament) "active") err-tournament-not-active)
    (map-set tournaments tournament-id
      (merge tournament { status: "completed" }))
    (ok true)))

(define-read-only (get-participant-ranking (tournament-id uint) (participant principal))
  (let
    ((participant-data (map-get? tournament-participants { tournament-id: tournament-id, participant: participant })))
    (match participant-data
      data (some {
        participant: participant,
        total-score: (get total-score data),
        debates-won: (get debates-won data),
        debates-lost: (get debates-lost data),
        win-rate: (if (is-eq (+ (get debates-won data) (get debates-lost data)) u0)
                    u0
                    (/ (* (get debates-won data) u100) (+ (get debates-won data) (get debates-lost data))))
      })
      none)))

(define-read-only (is-tournament-active (tournament-id uint))
  (match (map-get? tournaments tournament-id)
    tournament (and 
      (is-eq (get status tournament) "active")
      (<= stacks-block-height (get end-block tournament)))
    false))

(define-read-only (get-debate-history (tournament-id uint) (participant principal))
  (ok {
    participant: participant,
    tournament-id: tournament-id,
    total-debates: (+ 
      (default-to u0 (get debates-won (map-get? tournament-participants { tournament-id: tournament-id, participant: participant })))
      (default-to u0 (get debates-lost (map-get? tournament-participants { tournament-id: tournament-id, participant: participant }))))
  }))

(define-public (update-tournament-settings
  (tournament-id uint)
  (min-score uint)
  (max-score uint)
  (scoring-system (string-ascii 16)))
  (let
    ((tournament (unwrap! (map-get? tournaments tournament-id) err-not-found)))
    (asserts! (is-eq (get organizer tournament) tx-sender) err-owner-only)
    (asserts! (< min-score max-score) err-invalid-score)
    (map-set tournament-settings tournament-id
      {
        min-score: min-score,
        max-score: max-score,
        scoring-system: scoring-system
      })
    (ok true)))

(define-public (remove-participant
  (tournament-id uint)
  (participant principal))
  (let
    ((tournament (unwrap! (map-get? tournaments tournament-id) err-not-found))
     (participant-data (unwrap! (map-get? tournament-participants { tournament-id: tournament-id, participant: participant }) err-participant-not-found)))
    (asserts! (is-eq (get organizer tournament) tx-sender) err-owner-only)
    (map-set tournament-participants
      { tournament-id: tournament-id, participant: participant }
      (merge participant-data { active: false }))
    (ok true)))

(define-read-only (get-tournament-stats (tournament-id uint))
  (let
    ((tournament (map-get? tournaments tournament-id)))
    (match tournament
      data (some {
        tournament-id: tournament-id,
        name: (get name data),
        current-round: (get current-round data),
        total-rounds: (get total-rounds data),
        status: (get status data),
        blocks-remaining: (if (> (get end-block data) stacks-block-height)
                            (- (get end-block data) stacks-block-height)
                            u0)
      })
      none)))

(define-public (submit-appeal
  (debate-id uint)
  (reason (string-ascii 256)))
  (let
    ((debate (unwrap! (map-get? debates debate-id) err-debate-not-found))
     (tournament-id (get tournament-id debate))
     (tournament (unwrap! (map-get? tournaments tournament-id) err-not-found))
     (appeal-id (+ (var-get appeal-counter) u1))
     (existing-appeal (map-get? debate-appeals debate-id)))
    (asserts! (is-eq (get status debate) "completed") err-debate-not-found)
    (asserts! (is-eq (get status tournament) "active") err-tournament-not-active)
    (asserts! (or (is-eq tx-sender (get participant-a debate)) (is-eq tx-sender (get participant-b debate))) err-unauthorized)
    (asserts! (is-none existing-appeal) err-appeal-already-exists)
    (map-set appeals appeal-id
      {
        debate-id: debate-id,
        appellant: tx-sender,
        reason: reason,
        status: "pending",
        created-at: stacks-block-height,
        resolved-at: u0,
        resolution: ""
      })
    (map-set debate-appeals debate-id appeal-id)
    (var-set appeal-counter appeal-id)
    (ok appeal-id)))

(define-public (resolve-appeal
  (appeal-id uint)
  (approved bool)
  (resolution (string-ascii 64)))
  (let
    ((appeal (unwrap! (map-get? appeals appeal-id) err-appeal-not-found))
     (debate (unwrap! (map-get? debates (get debate-id appeal)) err-debate-not-found))
     (tournament-id (get tournament-id debate))
     (tournament (unwrap! (map-get? tournaments tournament-id) err-not-found)))
    (asserts! (is-eq (get organizer tournament) tx-sender) err-owner-only)
    (asserts! (is-eq (get status appeal) "pending") err-appeal-already-resolved)
    (map-set appeals appeal-id
      (merge appeal {
        status: (if approved "approved" "rejected"),
        resolved-at: stacks-block-height,
        resolution: resolution
      }))
    (ok true)))

(define-public (overturn-debate
  (appeal-id uint)
  (new-score-a uint)
  (new-score-b uint))
  (let
    ((appeal (unwrap! (map-get? appeals appeal-id) err-appeal-not-found))
     (debate-id (get debate-id appeal))
     (debate (unwrap! (map-get? debates debate-id) err-debate-not-found))
     (tournament-id (get tournament-id debate))
     (tournament (unwrap! (map-get? tournaments tournament-id) err-not-found))
     (settings (unwrap! (map-get? tournament-settings tournament-id) err-not-found))
     (old-score-a (get score-a debate))
     (old-score-b (get score-b debate))
     (participant-a (get participant-a debate))
     (participant-b (get participant-b debate))
     (participant-a-data (unwrap! (map-get? tournament-participants { tournament-id: tournament-id, participant: participant-a }) err-participant-not-found))
     (participant-b-data (unwrap! (map-get? tournament-participants { tournament-id: tournament-id, participant: participant-b }) err-participant-not-found))
     (old-winner (get winner debate))
     (new-winner (if (> new-score-a new-score-b) participant-a participant-b)))
    (asserts! (is-eq (get organizer tournament) tx-sender) err-owner-only)
    (asserts! (is-eq (get status appeal) "approved") err-appeal-not-found)
    (asserts! (and (>= new-score-a (get min-score settings)) (<= new-score-a (get max-score settings))) err-invalid-score)
    (asserts! (and (>= new-score-b (get min-score settings)) (<= new-score-b (get max-score settings))) err-invalid-score)
    (map-set debates debate-id
      (merge debate {
        score-a: new-score-a,
        score-b: new-score-b,
        winner: (some new-winner),
        status: "overturned"
      }))
    (map-set tournament-participants
      { tournament-id: tournament-id, participant: participant-a }
      (merge participant-a-data {
        total-score: (+ (- (get total-score participant-a-data) old-score-a) new-score-a),
        debates-won: (+ (- (get debates-won participant-a-data) (if (is-eq (unwrap-panic old-winner) participant-a) u1 u0)) (if (is-eq new-winner participant-a) u1 u0)),
        debates-lost: (+ (- (get debates-lost participant-a-data) (if (is-eq (unwrap-panic old-winner) participant-b) u1 u0)) (if (is-eq new-winner participant-b) u1 u0))
      }))
    (map-set tournament-participants
      { tournament-id: tournament-id, participant: participant-b }
      (merge participant-b-data {
        total-score: (+ (- (get total-score participant-b-data) old-score-b) new-score-b),
        debates-won: (+ (- (get debates-won participant-b-data) (if (is-eq (unwrap-panic old-winner) participant-b) u1 u0)) (if (is-eq new-winner participant-b) u1 u0)),
        debates-lost: (+ (- (get debates-lost participant-b-data) (if (is-eq (unwrap-panic old-winner) participant-a) u1 u0)) (if (is-eq new-winner participant-a) u1 u0))
      }))
    (ok true)))

