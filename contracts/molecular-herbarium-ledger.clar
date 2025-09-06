;; Molecular Herbarium Chain System
;; Immutable botanical documentation system utilizing distributed ledger technology
;; for scientific specimen verification, collaborative research management, and
;; comprehensive taxonomic data preservation with authenticated access control mechanisms

;; ===============================
;; DATA STRUCTURE DEFINITIONS
;; ===============================

;; Central specimen documentation repository
(define-map botanical-specimen-registry
  { specimen-id: uint }
  {
    scientific-designation: (string-ascii 80),
    specimen-curator: principal,
    measurement-data: uint,
    registration-block: uint,
    research-notes: (string-ascii 256),
    molecular-identifiers: (list 8 (string-ascii 40))
  }
)

;; Research collaboration access management system
(define-map research-access-permissions
  { specimen-id: uint, researcher: principal }
  { access-granted: bool }
)

;; ===============================
;; PROTOCOL CONFIGURATION CONSTANTS
;; ===============================

;; System administration parameters
(define-constant CONTRACT_ADMINISTRATOR tx-sender)
(define-constant ERROR_INSUFFICIENT_PRIVILEGES (err u705))
(define-constant ERROR_INVALID_SPECIMEN_ID (err u701))
(define-constant ERROR_SPECIMEN_ALREADY_EXISTS (err u702))
(define-constant ERROR_INVALID_SCIENTIFIC_NAME (err u703))
(define-constant ERROR_MEASUREMENT_OUT_OF_RANGE (err u704))
(define-constant ERROR_UNAUTHORIZED_ACCESS (err u700))

;; Sequential specimen identification counter
(define-data-var specimen-counter uint u0)

;; ===============================
;; INTERNAL VALIDATION MECHANISMS
;; ===============================

;; Verifies specimen record existence in registry
(define-private (specimen-record-exists (specimen-id uint))
  (is-some (map-get? botanical-specimen-registry { specimen-id: specimen-id }))
)

;; Validates molecular identifier format compliance
(define-private (validate-molecular-markers (identifiers (list 8 (string-ascii 40))))
  (and
    (> (len identifiers) u0)
    (<= (len identifiers) u8)
    (is-eq (len (filter validate-single-marker identifiers)) (len identifiers))
  )
)

;; Confirms curator authorization for specimen management
(define-private (verify-curator-authority (specimen-id uint) (curator principal))
  (match (map-get? botanical-specimen-registry { specimen-id: specimen-id })
    specimen-record (is-eq (get specimen-curator specimen-record) curator)
    false
  )
)

;; Retrieves measurement value from specimen record
(define-private (get-specimen-measurement (specimen-id uint))
  (default-to u0 
    (get measurement-data 
      (map-get? botanical-specimen-registry { specimen-id: specimen-id })
    )
  )
)

;; Individual molecular marker format validation
(define-private (validate-single-marker (identifier (string-ascii 40)))
  (and 
    (> (len identifier) u0)
    (< (len identifier) u41)
  )
)

;; ===============================
;; PRIMARY INTERFACE FUNCTIONS
;; ===============================

;; Comprehensive specimen data retrieval for research visualization
(define-public (retrieve-specimen-details (specimen-id uint))
  (let
    (
      (specimen-record (unwrap! (map-get? botanical-specimen-registry { specimen-id: specimen-id }) ERROR_INVALID_SPECIMEN_ID))
    )
    ;; Construct detailed specimen information package
    (ok {
      display-category: "Botanical Specimen Details",
      scientific-designation: (get scientific-designation specimen-record),
      specimen-curator: (get specimen-curator specimen-record),
      research-notes: (get research-notes specimen-record),
      molecular-identifiers: (get molecular-identifiers specimen-record)
    })
  )
)

;; Primary specimen registration function with comprehensive validation
(define-public (register-botanical-specimen (designation (string-ascii 80)) (measurements uint) (notes (string-ascii 256)) (identifiers (list 8 (string-ascii 40))))
  (let
    (
      (new-specimen-id (+ (var-get specimen-counter) u1))
    )
    ;; Comprehensive input parameter validation
    (asserts! (> (len designation) u0) ERROR_INVALID_SCIENTIFIC_NAME)
    (asserts! (< (len designation) u81) ERROR_INVALID_SCIENTIFIC_NAME)
    (asserts! (> measurements u0) ERROR_MEASUREMENT_OUT_OF_RANGE)
    (asserts! (< measurements u2000000000) ERROR_MEASUREMENT_OUT_OF_RANGE)
    (asserts! (> (len notes) u0) ERROR_INVALID_SCIENTIFIC_NAME)
    (asserts! (< (len notes) u257) ERROR_INVALID_SCIENTIFIC_NAME)
    (asserts! (validate-molecular-markers identifiers) ERROR_INVALID_SCIENTIFIC_NAME)

    ;; Commit specimen data to immutable ledger
    (map-insert botanical-specimen-registry
      { specimen-id: new-specimen-id }
      {
        scientific-designation: designation,
        specimen-curator: tx-sender,
        measurement-data: measurements,
        registration-block: block-height,
        research-notes: notes,
        molecular-identifiers: identifiers
      }
    )

    ;; Initialize curator access permissions
    (map-insert research-access-permissions
      { specimen-id: new-specimen-id, researcher: tx-sender }
      { access-granted: true }
    )

    ;; Update specimen identification sequence
    (var-set specimen-counter new-specimen-id)
    (ok new-specimen-id)
  )
)

;; Alternative specimen documentation method with identical core functionality
(define-public (document-plant-specimen (designation (string-ascii 80)) (measurements uint) (notes (string-ascii 256)) (identifiers (list 8 (string-ascii 40))))
  (let
    (
      (next-specimen-id (+ (var-get specimen-counter) u1))
    )
    ;; Scientific designation validation protocols
    (asserts! (> (len designation) u0) ERROR_INVALID_SCIENTIFIC_NAME)
    (asserts! (< (len designation) u81) ERROR_INVALID_SCIENTIFIC_NAME)
    ;; Morphometric measurement range verification
    (asserts! (> measurements u0) ERROR_MEASUREMENT_OUT_OF_RANGE)
    (asserts! (< measurements u2000000000) ERROR_MEASUREMENT_OUT_OF_RANGE)
    ;; Research documentation validation
    (asserts! (> (len notes) u0) ERROR_INVALID_SCIENTIFIC_NAME)
    (asserts! (< (len notes) u257) ERROR_INVALID_SCIENTIFIC_NAME)
    ;; Molecular identifier format verification
    (asserts! (validate-molecular-markers identifiers) ERROR_INVALID_SCIENTIFIC_NAME)

    ;; Permanent specimen record creation
    (map-insert botanical-specimen-registry
      { specimen-id: next-specimen-id }
      {
        scientific-designation: designation,
        specimen-curator: tx-sender,
        measurement-data: measurements,
        registration-block: block-height,
        research-notes: notes,
        molecular-identifiers: identifiers
      }
    )

    ;; Establish initial research access rights
    (map-insert research-access-permissions
      { specimen-id: next-specimen-id, researcher: tx-sender }
      { access-granted: true }
    )

    ;; Increment specimen identification counter
    (var-set specimen-counter next-specimen-id)
    (ok next-specimen-id)
  )
)

;; Specimen record modification function for authorized curators
(define-public (modify-specimen-record (specimen-id uint) (updated-designation (string-ascii 80)) (updated-measurements uint) (updated-notes (string-ascii 256)) (updated-identifiers (list 8 (string-ascii 40))))
  (let
    (
      (current-record (unwrap! (map-get? botanical-specimen-registry { specimen-id: specimen-id }) ERROR_INVALID_SPECIMEN_ID))
    )
    ;; Authorization and existence verification
    (asserts! (specimen-record-exists specimen-id) ERROR_INVALID_SPECIMEN_ID)
    (asserts! (is-eq (get specimen-curator current-record) tx-sender) ERROR_INSUFFICIENT_PRIVILEGES)

    ;; Updated parameter validation
    (asserts! (> (len updated-designation) u0) ERROR_INVALID_SCIENTIFIC_NAME)
    (asserts! (< (len updated-designation) u81) ERROR_INVALID_SCIENTIFIC_NAME)
    (asserts! (> updated-measurements u0) ERROR_MEASUREMENT_OUT_OF_RANGE)
    (asserts! (< updated-measurements u2000000000) ERROR_MEASUREMENT_OUT_OF_RANGE)
    (asserts! (> (len updated-notes) u0) ERROR_INVALID_SCIENTIFIC_NAME)
    (asserts! (< (len updated-notes) u257) ERROR_INVALID_SCIENTIFIC_NAME)
    (asserts! (validate-molecular-markers updated-identifiers) ERROR_INVALID_SCIENTIFIC_NAME)

    ;; Apply modifications to existing specimen record
    (map-set botanical-specimen-registry
      { specimen-id: specimen-id }
      (merge current-record { 
        scientific-designation: updated-designation, 
        measurement-data: updated-measurements, 
        research-notes: updated-notes, 
        molecular-identifiers: updated-identifiers 
      })
    )
    (ok true)
  )
)

;; Specimen record removal function for authorized curators
(define-public (remove-specimen-record (specimen-id uint))
  (let
    (
      (specimen-record (unwrap! (map-get? botanical-specimen-registry { specimen-id: specimen-id }) ERROR_INVALID_SPECIMEN_ID))
    )
    ;; Verify specimen existence and curator authorization
    (asserts! (specimen-record-exists specimen-id) ERROR_INVALID_SPECIMEN_ID)
    (asserts! (is-eq (get specimen-curator specimen-record) tx-sender) ERROR_INSUFFICIENT_PRIVILEGES)

    ;; Execute permanent specimen record deletion
    (map-delete botanical-specimen-registry { specimen-id: specimen-id })
    (ok true)
  )
)

;; ===============================
;; OPTIMIZED QUERY FUNCTIONS
;; ===============================

;; Lightweight specimen data retrieval for efficient blockchain operations
(define-public (get-basic-specimen-info (specimen-id uint))
  (let
    (
      (specimen-record (unwrap! (map-get? botanical-specimen-registry { specimen-id: specimen-id }) ERROR_INVALID_SPECIMEN_ID))
    )
    ;; Return essential specimen data with minimal computational overhead
    (ok {
      scientific-designation: (get scientific-designation specimen-record),
      specimen-curator: (get specimen-curator specimen-record),
      measurement-data: (get measurement-data specimen-record)
    })
  )
)

;; Complete specimen information assembly for research applications
(define-public (compile-specimen-visualization (specimen-id uint))
  (let
    (
      (specimen-record (unwrap! (map-get? botanical-specimen-registry { specimen-id: specimen-id }) ERROR_INVALID_SPECIMEN_ID))
    )
    ;; Generate comprehensive specimen data package
    (ok {
      designation: (get scientific-designation specimen-record),
      curator: (get specimen-curator specimen-record),
      measurements: (get measurement-data specimen-record),
      notes: (get research-notes specimen-record),
      identifiers: (get molecular-identifiers specimen-record)
    })
  )
)

;; Minimal specimen identification data for citation purposes
(define-public (get-specimen-identification (specimen-id uint))
  (let
    (
      (specimen-record (unwrap! (map-get? botanical-specimen-registry { specimen-id: specimen-id }) ERROR_INVALID_SPECIMEN_ID))
    )
    ;; Provide citation-ready minimal specimen information
    (ok {
      scientific-designation: (get scientific-designation specimen-record),
      specimen-curator: (get specimen-curator specimen-record)
    })
  )
)

;; Research notes extraction function for collaborative studies
(define-public (get-research-documentation (specimen-id uint))
  (let
    (
      (specimen-record (unwrap! (map-get? botanical-specimen-registry { specimen-id: specimen-id }) ERROR_INVALID_SPECIMEN_ID))
    )
    (ok (get research-notes specimen-record))
  )
)

;; Parameter validation utility for specimen registration verification
(define-public (verify-registration-parameters (designation (string-ascii 80)) (measurements uint) (notes (string-ascii 256)) (identifiers (list 8 (string-ascii 40))))
  (begin
    ;; Scientific designation format validation
    (asserts! (> (len designation) u0) ERROR_INVALID_SCIENTIFIC_NAME)
    (asserts! (< (len designation) u81) ERROR_INVALID_SCIENTIFIC_NAME)
    ;; Morphometric measurement validation
    (asserts! (> measurements u0) ERROR_MEASUREMENT_OUT_OF_RANGE)
    (asserts! (< measurements u2000000000) ERROR_MEASUREMENT_OUT_OF_RANGE)
    ;; Research documentation validation
    (asserts! (> (len notes) u0) ERROR_INVALID_SCIENTIFIC_NAME)
    (asserts! (< (len notes) u257) ERROR_INVALID_SCIENTIFIC_NAME)
    ;; Molecular identifier validation
    (asserts! (validate-molecular-markers identifiers) ERROR_INVALID_SCIENTIFIC_NAME)
    (ok true)
  )
)

