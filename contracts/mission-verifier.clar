;; mission-verifier
;; Mission verification and compliance system for agricultural drone operations

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_VERIFICATION_EXISTS (err u201))
(define-constant ERR_VERIFICATION_NOT_FOUND (err u202))
(define-constant ERR_INVALID_MISSION (err u203))
(define-constant ERR_INSUFFICIENT_EVIDENCE (err u204))
(define-constant ERR_EXPIRED_VERIFICATION (err u205))
(define-constant ERR_INVALID_VERIFIER (err u206))
(define-constant ERR_COMPLIANCE_FAILED (err u207))
(define-constant ERR_INVALID_REPORT (err u208))
(define-constant ERR_AUDIT_LOCKED (err u209))

;; Verification status constants
(define-constant VERIFICATION_PENDING u0)
(define-constant VERIFICATION_APPROVED u1)
(define-constant VERIFICATION_REJECTED u2)
(define-constant VERIFICATION_EXPIRED u3)

;; Verification levels
(define-constant LEVEL_BASIC u0)
(define-constant LEVEL_STANDARD u1)
(define-constant LEVEL_PREMIUM u2)
(define-constant LEVEL_REGULATORY u3)

;; Compliance categories
(define-constant COMPLIANCE_ENVIRONMENTAL u0)
(define-constant COMPLIANCE_SAFETY u1)
(define-constant COMPLIANCE_REGULATORY u2)
(define-constant COMPLIANCE_QUALITY u3)

;; data maps and vars
;; Mission verification records
(define-map verifications
    { verification-id: uint }
    {
        mission-id: uint,
        verifier: principal,
        verification-level: uint,
        status: uint,
        created-at: uint,
        verified-at: uint,
        expires-at: uint,
        evidence-hash: (string-ascii 64),
        verification-notes: (string-ascii 500),
        compliance-score: uint,
        environmental-impact: uint,
        safety-rating: uint
    }
)

;; Authorized verifiers and their credentials
(define-map verifiers
    { verifier: principal }
    {
        name: (string-ascii 100),
        organization: (string-ascii 100),
        credentials: (string-ascii 200),
        authorization-level: uint,
        active: bool,
        total-verifications: uint,
        successful-verifications: uint,
        specialization: (string-ascii 100)
    }
)

;; Compliance audit trails
(define-map audit-trails
    { mission-id: uint, audit-id: uint }
    {
        auditor: principal,
        compliance-category: uint,
        findings: (string-ascii 1000),
        recommendations: (string-ascii 500),
        severity-level: uint,
        corrective-actions: (string-ascii 500),
        audit-timestamp: uint,
        follow-up-required: bool
    }
)

;; Evidence documentation for verification
(define-map evidence-records
    { verification-id: uint, evidence-id: uint }
    {
        evidence-type: (string-ascii 50),
        evidence-hash: (string-ascii 64),
        description: (string-ascii 200),
        timestamp: uint,
        metadata: (string-ascii 300),
        verification-weight: uint
    }
)

;; Compliance reports and certifications
(define-map compliance-reports
    { report-id: uint }
    {
        mission-id: uint,
        reporter: principal,
        report-type: (string-ascii 50),
        compliance-status: bool,
        violations: (string-ascii 500),
        corrective-measures: (string-ascii 500),
        certification-status: (string-ascii 50),
        issued-at: uint,
        valid-until: uint
    }
)

;; Regulatory notifications and alerts
(define-map regulatory-alerts
    { alert-id: uint }
    {
        mission-id: uint,
        alert-type: (string-ascii 50),
        severity: uint,
        description: (string-ascii 500),
        regulatory-body: (string-ascii 100),
        issued-at: uint,
        resolved: bool,
        resolution-notes: (string-ascii 300)
    }
)

;; Global counters and state
(define-data-var verification-counter uint u0)
(define-data-var audit-counter uint u0)
(define-data-var evidence-counter uint u0)
(define-data-var report-counter uint u0)
(define-data-var alert-counter uint u0)
(define-data-var total-verifiers uint u0)

;; private functions
;; Check if verifier is authorized for the verification level
(define-private (is-authorized-verifier (verifier principal) (level uint))
    (match (map-get? verifiers { verifier: verifier })
        verifier-data
        (and
            (get active verifier-data)
            (>= (get authorization-level verifier-data) level)
        )
        false
    )
)

;; Calculate compliance score based on multiple factors
(define-private (calculate-compliance-score 
    (environmental uint) 
    (safety uint) 
    (regulatory uint)
)
    (/ (+ (* environmental u40) (* safety u35) (* regulatory u25)) u100)
)

;; Validate evidence hash format
(define-private (is-valid-evidence-hash (hash (string-ascii 64)))
    (> (len hash) u0)
)

;; Check if verification has expired
(define-private (is-verification-expired (expires-at uint))
    (> burn-block-height expires-at)
)

;; Update verifier statistics
(define-private (update-verifier-stats (verifier principal) (successful bool))
    (match (map-get? verifiers { verifier: verifier })
        verifier-data 
        (map-set verifiers
            { verifier: verifier }
            (merge verifier-data
                {
                    total-verifications: (+ (get total-verifications verifier-data) u1),
                    successful-verifications: (if successful 
                        (+ (get successful-verifications verifier-data) u1)
                        (get successful-verifications verifier-data)
                    )
                }
            )
        )
        false
    )
)

;; Calculate verification expiry based on level
(define-private (calculate-expiry (verification-level uint))
    (+ burn-block-height
        (if (is-eq verification-level LEVEL_BASIC)
            u8640   ;; 60 days
            (if (is-eq verification-level LEVEL_STANDARD)
                u17280  ;; 120 days
                (if (is-eq verification-level LEVEL_PREMIUM)
                    u25920  ;; 180 days
                    u43200  ;; 300 days for regulatory
                )
            )
        )
    )
)

;; public functions
;; Register as an authorized verifier
(define-public (register-verifier
    (name (string-ascii 100))
    (organization (string-ascii 100))
    (credentials (string-ascii 200))
    (authorization-level uint)
    (specialization (string-ascii 100))
)
    (let
        (
            (verifier tx-sender)
        )
        (asserts! (is-none (map-get? verifiers { verifier: verifier })) ERR_VERIFICATION_EXISTS)
        (asserts! (<= authorization-level LEVEL_REGULATORY) ERR_INVALID_VERIFIER)
        
        (map-set verifiers
            { verifier: verifier }
            {
                name: name,
                organization: organization,
                credentials: credentials,
                authorization-level: authorization-level,
                active: true,
                total-verifications: u0,
                successful-verifications: u0,
                specialization: specialization
            }
        )
        
        (var-set total-verifiers (+ (var-get total-verifiers) u1))
        (ok verifier)
    )
)

;; Create mission verification
(define-public (create-verification
    (mission-id uint)
    (verification-level uint)
    (evidence-hash (string-ascii 64))
    (verification-notes (string-ascii 500))
    (environmental-impact uint)
    (safety-rating uint)
)
    (let
        (
            (verifier tx-sender)
            (verification-id (+ (var-get verification-counter) u1))
            (current-time burn-block-height)
            (expiry-time (calculate-expiry verification-level))
            (compliance-score (calculate-compliance-score environmental-impact safety-rating u85))
        )
        (asserts! (is-authorized-verifier verifier verification-level) ERR_INVALID_VERIFIER)
        (asserts! (is-valid-evidence-hash evidence-hash) ERR_INSUFFICIENT_EVIDENCE)
        (asserts! (<= verification-level LEVEL_REGULATORY) ERR_INVALID_MISSION)
        
        (map-set verifications
            { verification-id: verification-id }
            {
                mission-id: mission-id,
                verifier: verifier,
                verification-level: verification-level,
                status: VERIFICATION_PENDING,
                created-at: current-time,
                verified-at: u0,
                expires-at: expiry-time,
                evidence-hash: evidence-hash,
                verification-notes: verification-notes,
                compliance-score: compliance-score,
                environmental-impact: environmental-impact,
                safety-rating: safety-rating
            }
        )
        
        (var-set verification-counter verification-id)
        (ok verification-id)
    )
)

;; Approve mission verification
(define-public (approve-verification (verification-id uint))
    (let
        (
            (verifier tx-sender)
            (current-time burn-block-height)
        )
        (match (map-get? verifications { verification-id: verification-id })
            verification-data
            (begin
                (asserts! (is-eq (get verifier verification-data) verifier) ERR_UNAUTHORIZED)
                (asserts! (is-eq (get status verification-data) VERIFICATION_PENDING) ERR_INVALID_MISSION)
                (asserts! (not (is-verification-expired (get expires-at verification-data))) ERR_EXPIRED_VERIFICATION)
                
                (map-set verifications
                    { verification-id: verification-id }
                    (merge verification-data
                        {
                            status: VERIFICATION_APPROVED,
                            verified-at: current-time
                        }
                    )
                )
                
                (update-verifier-stats verifier true)
                (ok true)
            )
            ERR_VERIFICATION_NOT_FOUND
        )
    )
)

;; Reject mission verification
(define-public (reject-verification 
    (verification-id uint)
    (rejection-reason (string-ascii 500))
)
    (let
        (
            (verifier tx-sender)
            (current-time burn-block-height)
        )
        (match (map-get? verifications { verification-id: verification-id })
            verification-data
            (begin
                (asserts! (is-eq (get verifier verification-data) verifier) ERR_UNAUTHORIZED)
                (asserts! (is-eq (get status verification-data) VERIFICATION_PENDING) ERR_INVALID_MISSION)
                
                (map-set verifications
                    { verification-id: verification-id }
                    (merge verification-data
                        {
                            status: VERIFICATION_REJECTED,
                            verified-at: current-time,
                            verification-notes: rejection-reason
                        }
                    )
                )
                
                (update-verifier-stats verifier false)
                (ok true)
            )
            ERR_VERIFICATION_NOT_FOUND
        )
    )
)

;; Submit evidence for verification
(define-public (submit-evidence
    (verification-id uint)
    (evidence-type (string-ascii 50))
    (evidence-hash (string-ascii 64))
    (description (string-ascii 200))
    (metadata (string-ascii 300))
    (verification-weight uint)
)
    (let
        (
            (evidence-id (+ (var-get evidence-counter) u1))
            (current-time burn-block-height)
        )
        (asserts! (is-some (map-get? verifications { verification-id: verification-id })) ERR_VERIFICATION_NOT_FOUND)
        (asserts! (is-valid-evidence-hash evidence-hash) ERR_INSUFFICIENT_EVIDENCE)
        
        (map-set evidence-records
            { verification-id: verification-id, evidence-id: evidence-id }
            {
                evidence-type: evidence-type,
                evidence-hash: evidence-hash,
                description: description,
                timestamp: current-time,
                metadata: metadata,
                verification-weight: verification-weight
            }
        )
        
        (var-set evidence-counter evidence-id)
        (ok evidence-id)
    )
)

;; Create compliance audit
(define-public (create-audit
    (mission-id uint)
    (compliance-category uint)
    (findings (string-ascii 1000))
    (recommendations (string-ascii 500))
    (severity-level uint)
    (corrective-actions (string-ascii 500))
    (follow-up-required bool)
)
    (let
        (
            (auditor tx-sender)
            (audit-id (+ (var-get audit-counter) u1))
            (current-time burn-block-height)
        )
        (asserts! (is-authorized-verifier auditor LEVEL_STANDARD) ERR_UNAUTHORIZED)
        (asserts! (<= compliance-category COMPLIANCE_QUALITY) ERR_INVALID_REPORT)
        (asserts! (<= severity-level u10) ERR_INVALID_REPORT)
        
        (map-set audit-trails
            { mission-id: mission-id, audit-id: audit-id }
            {
                auditor: auditor,
                compliance-category: compliance-category,
                findings: findings,
                recommendations: recommendations,
                severity-level: severity-level,
                corrective-actions: corrective-actions,
                audit-timestamp: current-time,
                follow-up-required: follow-up-required
            }
        )
        
        (var-set audit-counter audit-id)
        (ok audit-id)
    )
)

;; Generate compliance report
(define-public (generate-compliance-report
    (mission-id uint)
    (report-type (string-ascii 50))
    (compliance-status bool)
    (violations (string-ascii 500))
    (corrective-measures (string-ascii 500))
    (certification-status (string-ascii 50))
    (valid-duration uint)
)
    (let
        (
            (reporter tx-sender)
            (report-id (+ (var-get report-counter) u1))
            (current-time burn-block-height)
            (valid-until (+ current-time valid-duration))
        )
        (asserts! (is-authorized-verifier reporter LEVEL_PREMIUM) ERR_UNAUTHORIZED)
        
        (map-set compliance-reports
            { report-id: report-id }
            {
                mission-id: mission-id,
                reporter: reporter,
                report-type: report-type,
                compliance-status: compliance-status,
                violations: violations,
                corrective-measures: corrective-measures,
                certification-status: certification-status,
                issued-at: current-time,
                valid-until: valid-until
            }
        )
        
        (var-set report-counter report-id)
        (ok report-id)
    )
)

;; Issue regulatory alert
(define-public (issue-regulatory-alert
    (mission-id uint)
    (alert-type (string-ascii 50))
    (severity uint)
    (description (string-ascii 500))
    (regulatory-body (string-ascii 100))
)
    (let
        (
            (issuer tx-sender)
            (alert-id (+ (var-get alert-counter) u1))
            (current-time burn-block-height)
        )
        (asserts! (or (is-eq issuer CONTRACT_OWNER) 
                      (is-authorized-verifier issuer LEVEL_REGULATORY)) ERR_UNAUTHORIZED)
        
        (map-set regulatory-alerts
            { alert-id: alert-id }
            {
                mission-id: mission-id,
                alert-type: alert-type,
                severity: severity,
                description: description,
                regulatory-body: regulatory-body,
                issued-at: current-time,
                resolved: false,
                resolution-notes: ""
            }
        )
        
        (var-set alert-counter alert-id)
        (ok alert-id)
    )
)

;; Read-only functions for querying verification data
(define-read-only (get-verification (verification-id uint))
    (map-get? verifications { verification-id: verification-id })
)

(define-read-only (get-verifier (verifier principal))
    (map-get? verifiers { verifier: verifier })
)

(define-read-only (get-audit (mission-id uint) (audit-id uint))
    (map-get? audit-trails { mission-id: mission-id, audit-id: audit-id })
)

(define-read-only (get-evidence (verification-id uint) (evidence-id uint))
    (map-get? evidence-records { verification-id: verification-id, evidence-id: evidence-id })
)

(define-read-only (get-compliance-report (report-id uint))
    (map-get? compliance-reports { report-id: report-id })
)

(define-read-only (get-regulatory-alert (alert-id uint))
    (map-get? regulatory-alerts { alert-id: alert-id })
)

(define-read-only (get-verification-count)
    (var-get verification-counter)
)

(define-read-only (get-total-verifiers)
    (var-get total-verifiers)
)
