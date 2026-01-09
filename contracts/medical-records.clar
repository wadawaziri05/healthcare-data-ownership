;; Healthcare Data Ownership Platform - Medical Records Contract
;; Patients control access to their medical records via smart contracts

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-RECORD-NOT-FOUND (err u101))
(define-constant ERR-RECORD-ALREADY-EXISTS (err u102))
(define-constant ERR-PROVIDER-NOT-FOUND (err u103))
(define-constant ERR-PROVIDER-ALREADY-EXISTS (err u104))
(define-constant ERR-ACCESS-DENIED (err u105))
(define-constant ERR-ACCESS-EXPIRED (err u106))
(define-constant ERR-INVALID-EXPIRATION (err u107))
(define-constant ERR-PERMISSION-NOT-FOUND (err u108))
(define-constant ERR-INVALID-ACCESS-TYPE (err u109))
(define-constant ERR-AUDIT-ENTRY-FAILED (err u110))
(define-constant ERR-INVALID-RECORD-DATA (err u111))

;; Access type constants
(define-constant ACCESS-TYPE-READ-ONLY u1)
(define-constant ACCESS-TYPE-READ-WRITE u2)
(define-constant ACCESS-TYPE-EMERGENCY u3)

;; Data Variables
(define-data-var record-id-nonce uint u0)
(define-data-var provider-id-nonce uint u0)
(define-data-var audit-id-nonce uint u0)
(define-data-var permission-id-nonce uint u0)

;; Data Maps

;; Patient Medical Records
(define-map medical-records
  { record-id: uint }
  {
    patient: principal,
    data-hash: (string-ascii 64),
    record-type: (string-ascii 50),
    created-at: uint,
    updated-at: uint,
    is-active: bool,
    metadata: (string-utf8 256)
  }
)

;; Patient to Records mapping (for efficient lookups)
(define-map patient-records
  { patient: principal, record-id: uint }
  { exists: bool }
)

;; Healthcare Provider Registry
(define-map healthcare-providers
  { provider-id: uint }
  {
    provider: principal,
    name: (string-utf8 100),
    specialty: (string-utf8 50),
    license-hash: (string-ascii 64),
    registered-at: uint,
    is-active: bool,
    access-count: uint
  }
)

;; Provider principal to ID mapping
(define-map provider-principal-to-id
  { provider: principal }
  { provider-id: uint }
)

;; Access Permissions
(define-map access-permissions
  { permission-id: uint }
  {
    patient: principal,
    provider: principal,
    record-id: uint,
    access-type: uint,
    granted-at: uint,
    expires-at: uint,
    is-active: bool
  }
)

;; Permission lookup by patient and provider
(define-map permission-lookup
  { patient: principal, provider: principal, record-id: uint }
  { permission-id: uint }
)

;; Audit Trail
(define-map audit-trail
  { audit-id: uint }
  {
    record-id: uint,
    accessor: principal,
    action: (string-ascii 50),
    timestamp: uint,
    success: bool
  }
)

;; Record access count
(define-map record-access-count
  { record-id: uint }
  { count: uint }
)

;; Read-only functions

;; Get medical record by ID
(define-read-only (get-medical-record (record-id uint))
  (map-get? medical-records { record-id: record-id })
)

;; Get healthcare provider by ID
(define-read-only (get-provider (provider-id uint))
  (map-get? healthcare-providers { provider-id: provider-id })
)

;; Get provider ID by principal
(define-read-only (get-provider-id (provider principal))
  (map-get? provider-principal-to-id { provider: provider })
)

;; Check if patient owns record
(define-read-only (is-record-owner (record-id uint) (patient principal))
  (match (map-get? medical-records { record-id: record-id })
    record (is-eq (get patient record) patient)
    false
  )
)

;; Check if provider has access to record
(define-read-only (has-access (record-id uint) (provider principal))
  (match (map-get? medical-records { record-id: record-id })
    record
      (let
        (
          (patient-principal (get patient record))
        )
        (match (map-get? permission-lookup { patient: patient-principal, provider: provider, record-id: record-id })
          perm-lookup
            (match (map-get? access-permissions { permission-id: (get permission-id perm-lookup) })
              permission
                (and
                  (get is-active permission)
                  (or
                    (is-eq (get expires-at permission) u0)
                    (> (get expires-at permission) stacks-block-height)
                  )
                )
              false
            )
          false
        )
      )
    false
  )
)

;; Get access permission details
(define-read-only (get-permission (permission-id uint))
  (map-get? access-permissions { permission-id: permission-id })
)

;; Get permission by patient, provider, and record
(define-read-only (get-permission-by-parties (patient principal) (provider principal) (record-id uint))
  (match (map-get? permission-lookup { patient: patient, provider: provider, record-id: record-id })
    lookup (map-get? access-permissions { permission-id: (get permission-id lookup) })
    none
  )
)

;; Get audit entry
(define-read-only (get-audit-entry (audit-id uint))
  (map-get? audit-trail { audit-id: audit-id })
)

;; Get record access count
(define-read-only (get-access-count (record-id uint))
  (default-to { count: u0 } (map-get? record-access-count { record-id: record-id }))
)

;; Check if patient has a specific record
(define-read-only (patient-has-record (patient principal) (record-id uint))
  (default-to false 
    (get exists (map-get? patient-records { patient: patient, record-id: record-id }))
  )
)

;; Get current nonces
(define-read-only (get-record-nonce)
  (var-get record-id-nonce)
)

(define-read-only (get-provider-nonce)
  (var-get provider-id-nonce)
)

(define-read-only (get-audit-nonce)
  (var-get audit-id-nonce)
)

(define-read-only (get-permission-nonce)
  (var-get permission-id-nonce)
)

;; Public functions

;; Register a new medical record
(define-public (register-medical-record 
  (data-hash (string-ascii 64))
  (record-type (string-ascii 50))
  (metadata (string-utf8 256))
)
  (let
    (
      (new-record-id (+ (var-get record-id-nonce) u1))
      (patient tx-sender)
    )
    ;; Validate input
    (asserts! (> (len data-hash) u0) ERR-INVALID-RECORD-DATA)
    (asserts! (> (len record-type) u0) ERR-INVALID-RECORD-DATA)
    
    ;; Create record
    (map-set medical-records
      { record-id: new-record-id }
      {
        patient: patient,
        data-hash: data-hash,
        record-type: record-type,
        created-at: stacks-block-height,
        updated-at: stacks-block-height,
        is-active: true,
        metadata: metadata
      }
    )
    
    ;; Add to patient records lookup
    (map-set patient-records
      { patient: patient, record-id: new-record-id }
      { exists: true }
    )
    
    ;; Initialize access count
    (map-set record-access-count
      { record-id: new-record-id }
      { count: u0 }
    )
    
    ;; Update nonce
    (var-set record-id-nonce new-record-id)
    
    ;; Log audit entry
    (unwrap-panic (log-audit-entry new-record-id patient "RECORD_CREATED" true))
    
    (ok new-record-id)
  )
)

;; Update medical record metadata
(define-public (update-record-metadata
  (record-id uint)
  (new-data-hash (string-ascii 64))
  (new-metadata (string-utf8 256))
)
  (let
    (
      (record (unwrap! (map-get? medical-records { record-id: record-id }) ERR-RECORD-NOT-FOUND))
    )
    ;; Only record owner can update
    (asserts! (is-eq (get patient record) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active record) ERR-RECORD-NOT-FOUND)
    (asserts! (> (len new-data-hash) u0) ERR-INVALID-RECORD-DATA)
    
    ;; Update record
    (map-set medical-records
      { record-id: record-id }
      (merge record {
        data-hash: new-data-hash,
        metadata: new-metadata,
        updated-at: stacks-block-height
      })
    )
    
    ;; Log audit entry
    (unwrap-panic (log-audit-entry record-id tx-sender "RECORD_UPDATED" true))
    
    (ok true)
  )
)

;; Deactivate a medical record
(define-public (deactivate-record (record-id uint))
  (let
    (
      (record (unwrap! (map-get? medical-records { record-id: record-id }) ERR-RECORD-NOT-FOUND))
    )
    ;; Only record owner can deactivate
    (asserts! (is-eq (get patient record) tx-sender) ERR-NOT-AUTHORIZED)
    
    ;; Deactivate record
    (map-set medical-records
      { record-id: record-id }
      (merge record { is-active: false, updated-at: stacks-block-height })
    )
    
    ;; Log audit entry
    (unwrap-panic (log-audit-entry record-id tx-sender "RECORD_DEACTIVATED" true))
    
    (ok true)
  )
)

;; Register as healthcare provider
(define-public (register-provider
  (name (string-utf8 100))
  (specialty (string-utf8 50))
  (license-hash (string-ascii 64))
)
  (let
    (
      (new-provider-id (+ (var-get provider-id-nonce) u1))
      (provider tx-sender)
    )
    ;; Check if provider already exists
    (asserts! (is-none (map-get? provider-principal-to-id { provider: provider })) ERR-PROVIDER-ALREADY-EXISTS)
    (asserts! (> (len name) u0) ERR-INVALID-RECORD-DATA)
    (asserts! (> (len license-hash) u0) ERR-INVALID-RECORD-DATA)
    
    ;; Create provider record
    (map-set healthcare-providers
      { provider-id: new-provider-id }
      {
        provider: provider,
        name: name,
        specialty: specialty,
        license-hash: license-hash,
        registered-at: stacks-block-height,
        is-active: true,
        access-count: u0
      }
    )
    
    ;; Map provider principal to ID
    (map-set provider-principal-to-id
      { provider: provider }
      { provider-id: new-provider-id }
    )
    
    ;; Update nonce
    (var-set provider-id-nonce new-provider-id)
    
    (ok new-provider-id)
  )
)

;; Grant access to a healthcare provider
(define-public (grant-access
  (provider principal)
  (record-id uint)
  (access-type uint)
  (expires-at uint)
)
  (let
    (
      (record (unwrap! (map-get? medical-records { record-id: record-id }) ERR-RECORD-NOT-FOUND))
      (provider-lookup (unwrap! (map-get? provider-principal-to-id { provider: provider }) ERR-PROVIDER-NOT-FOUND))
      (new-permission-id (+ (var-get permission-id-nonce) u1))
      (patient tx-sender)
    )
    ;; Validate
    (asserts! (is-eq (get patient record) patient) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active record) ERR-RECORD-NOT-FOUND)
    (asserts! (or (is-eq expires-at u0) (> expires-at stacks-block-height)) ERR-INVALID-EXPIRATION)
    (asserts! (or (is-eq access-type ACCESS-TYPE-READ-ONLY)
                  (is-eq access-type ACCESS-TYPE-READ-WRITE)
                  (is-eq access-type ACCESS-TYPE-EMERGENCY)) ERR-INVALID-ACCESS-TYPE)
    
    ;; Create permission
    (map-set access-permissions
      { permission-id: new-permission-id }
      {
        patient: patient,
        provider: provider,
        record-id: record-id,
        access-type: access-type,
        granted-at: stacks-block-height,
        expires-at: expires-at,
        is-active: true
      }
    )
    
    ;; Create lookup entry
    (map-set permission-lookup
      { patient: patient, provider: provider, record-id: record-id }
      { permission-id: new-permission-id }
    )
    
    ;; Update nonce
    (var-set permission-id-nonce new-permission-id)
    
    ;; Log audit entry
    (unwrap-panic (log-audit-entry record-id patient "ACCESS_GRANTED" true))
    
    (ok new-permission-id)
  )
)

;; Revoke access from a healthcare provider
(define-public (revoke-access
  (provider principal)
  (record-id uint)
)
  (let
    (
      (record (unwrap! (map-get? medical-records { record-id: record-id }) ERR-RECORD-NOT-FOUND))
      (patient tx-sender)
      (perm-lookup (unwrap! (map-get? permission-lookup { patient: patient, provider: provider, record-id: record-id }) ERR-PERMISSION-NOT-FOUND))
      (permission (unwrap! (map-get? access-permissions { permission-id: (get permission-id perm-lookup) }) ERR-PERMISSION-NOT-FOUND))
    )
    ;; Validate
    (asserts! (is-eq (get patient record) patient) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active permission) ERR-PERMISSION-NOT-FOUND)
    
    ;; Revoke permission
    (map-set access-permissions
      { permission-id: (get permission-id perm-lookup) }
      (merge permission { is-active: false })
    )
    
    ;; Log audit entry
    (unwrap-panic (log-audit-entry record-id patient "ACCESS_REVOKED" true))
    
    (ok true)
  )
)

;; Access a medical record (for providers)
(define-public (access-record (record-id uint))
  (let
    (
      (record (unwrap! (map-get? medical-records { record-id: record-id }) ERR-RECORD-NOT-FOUND))
      (patient (get patient record))
      (provider tx-sender)
      (perm-lookup (unwrap! (map-get? permission-lookup { patient: patient, provider: provider, record-id: record-id }) ERR-ACCESS-DENIED))
      (permission (unwrap! (map-get? access-permissions { permission-id: (get permission-id perm-lookup) }) ERR-ACCESS-DENIED))
      (provider-id-data (unwrap! (map-get? provider-principal-to-id { provider: provider }) ERR-PROVIDER-NOT-FOUND))
      (provider-data (unwrap! (map-get? healthcare-providers { provider-id: (get provider-id provider-id-data) }) ERR-PROVIDER-NOT-FOUND))
      (current-count (get count (get-access-count record-id)))
    )
    ;; Validate access
    (asserts! (get is-active record) ERR-RECORD-NOT-FOUND)
    (asserts! (get is-active permission) ERR-ACCESS-DENIED)
    (asserts! (or (is-eq (get expires-at permission) u0)
                  (> (get expires-at permission) stacks-block-height)) ERR-ACCESS-EXPIRED)
    
    ;; Update access count for record
    (map-set record-access-count
      { record-id: record-id }
      { count: (+ current-count u1) }
    )
    
    ;; Update provider access count
    (map-set healthcare-providers
      { provider-id: (get provider-id provider-id-data) }
      (merge provider-data { access-count: (+ (get access-count provider-data) u1) })
    )
    
    ;; Log audit entry
    (unwrap-panic (log-audit-entry record-id provider "RECORD_ACCESSED" true))
    
    (ok record)
  )
)

;; Private functions

;; Log audit entry
(define-private (log-audit-entry
  (record-id uint)
  (accessor principal)
  (action (string-ascii 50))
  (success bool)
)
  (let
    (
      (new-audit-id (+ (var-get audit-id-nonce) u1))
    )
    (map-set audit-trail
      { audit-id: new-audit-id }
      {
        record-id: record-id,
        accessor: accessor,
        action: action,
        timestamp: stacks-block-height,
        success: success
      }
    )
    
    (var-set audit-id-nonce new-audit-id)
    (ok new-audit-id)
  )
)

;; title: medical-records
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

