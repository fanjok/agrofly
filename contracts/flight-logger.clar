;; flight-logger
;; Comprehensive agricultural drone flight logging system for pesticide and survey missions

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_MISSION_EXISTS (err u101))
(define-constant ERR_MISSION_NOT_FOUND (err u102))
(define-constant ERR_INVALID_STATUS (err u103))
(define-constant ERR_OPERATOR_NOT_FOUND (err u104))
(define-constant ERR_INVALID_COORDINATES (err u105))
(define-constant ERR_INVALID_PARAMETERS (err u106))
(define-constant ERR_MISSION_COMPLETED (err u107))
(define-constant ERR_WEATHER_CONDITIONS (err u108))
(define-constant ERR_EQUIPMENT_FAILURE (err u109))
(define-constant ERR_INSUFFICIENT_CHEMICAL (err u110))

;; Mission status constants
(define-constant STATUS_PLANNED u0)
(define-constant STATUS_IN_PROGRESS u1)
(define-constant STATUS_COMPLETED u2)
(define-constant STATUS_CANCELLED u3)
(define-constant STATUS_FAILED u4)

;; Mission type constants
(define-constant TYPE_PESTICIDE u0)
(define-constant TYPE_SURVEY u1)
(define-constant TYPE_MAPPING u2)
(define-constant TYPE_MONITORING u3)

;; data maps and vars
;; Operator registration and management
(define-map operators
    { operator: principal }
    {
        name: (string-ascii 100),
        certification: (string-ascii 50),
        license-number: (string-ascii 30),
        registration-block: uint,
        active: bool,
        total-missions: uint,
        successful-missions: uint
    }
)

;; Mission tracking and details
(define-map missions
    { mission-id: uint }
    {
        operator: principal,
        mission-type: uint,
        field-name: (string-ascii 100),
        area-hectares: uint,
        start-latitude: int,
        start-longitude: int,
        end-latitude: int,
        end-longitude: int,
        planned-altitude: uint,
        actual-altitude: uint,
        chemical-type: (string-ascii 50),
        chemical-amount: uint,
        weather-conditions: (string-ascii 200),
        wind-speed: uint,
        temperature: int,
        humidity: uint,
        status: uint,
        start-time: uint,
        end-time: uint,
        created-at: uint,
        completion-proof: (string-ascii 500)
    }
)

;; Flight path tracking for detailed logging
(define-map flight-paths
    { mission-id: uint, waypoint-id: uint }
    {
        latitude: int,
        longitude: int,
        altitude: uint,
        timestamp: uint,
        speed: uint,
        heading: uint,
        spray-rate: uint
    }
)

;; Equipment and drone specifications
(define-map equipment
    { equipment-id: uint }
    {
        operator: principal,
        drone-model: (string-ascii 50),
        registration: (string-ascii 30),
        max-payload: uint,
        flight-time: uint,
        last-maintenance: uint,
        status: (string-ascii 20),
        total-flight-hours: uint
    }
)

;; Chemical usage tracking for compliance
(define-map chemical-usage
    { mission-id: uint }
    {
        chemical-name: (string-ascii 50),
        concentration: uint,
        application-rate: uint,
        total-applied: uint,
        regulatory-approval: (string-ascii 100),
        safety-interval: uint,
        environmental-conditions: (string-ascii 200)
    }
)

;; Global counters and state
(define-data-var mission-counter uint u0)
(define-data-var equipment-counter uint u0)
(define-data-var total-operators uint u0)
(define-data-var total-missions uint u0)
(define-data-var emergency-stop bool false)

;; private functions
;; Validate mission parameters
(define-private (is-valid-mission-type (mission-type uint))
    (or 
        (is-eq mission-type TYPE_PESTICIDE)
        (or
            (is-eq mission-type TYPE_SURVEY)
            (or
                (is-eq mission-type TYPE_MAPPING)
                (is-eq mission-type TYPE_MONITORING)
            )
        )
    )
)

;; Validate coordinates are within reasonable bounds
(define-private (is-valid-coordinates (lat int) (lon int))
    (and
        (and (>= lat -90000000) (<= lat 90000000))  ;; Latitude in micro-degrees
        (and (>= lon -180000000) (<= lon 180000000)) ;; Longitude in micro-degrees
    )
)

;; Check weather conditions are suitable for flight
(define-private (is-weather-suitable (wind-speed uint) (temperature int))
    (and
        (<= wind-speed u25) ;; Maximum 25 km/h wind speed
        (and (>= temperature -10) (<= temperature 45)) ;; Temperature range in Celsius
    )
)

;; Validate operator is authorized and active
(define-private (is-authorized-operator (operator principal))
    (match (map-get? operators { operator: operator })
        operator-data (get active operator-data)
        false
    )
)

;; Calculate mission duration in minutes
(define-private (calculate-duration (start-time uint) (end-time uint))
    (if (> end-time start-time)
        (- end-time start-time)
        u0
    )
)

;; Update operator statistics
(define-private (update-operator-stats (operator principal) (successful bool))
    (match (map-get? operators { operator: operator })
        operator-data 
        (map-set operators
            { operator: operator }
            (merge operator-data
                {
                    total-missions: (+ (get total-missions operator-data) u1),
                    successful-missions: (if successful 
                        (+ (get successful-missions operator-data) u1)
                        (get successful-missions operator-data)
                    )
                }
            )
        )
        false
    )
)

;; public functions
;; Register a new drone operator
(define-public (register-operator 
    (name (string-ascii 100)) 
    (certification (string-ascii 50)) 
    (license-number (string-ascii 30))
)
    (let
        (
            (operator tx-sender)
            (current-block burn-block-height)
        )
        (asserts! (is-none (map-get? operators { operator: operator })) ERR_MISSION_EXISTS)
        (map-set operators
            { operator: operator }
            {
                name: name,
                certification: certification,
                license-number: license-number,
                registration-block: current-block,
                active: true,
                total-missions: u0,
                successful-missions: u0
            }
        )
        (var-set total-operators (+ (var-get total-operators) u1))
        (ok operator)
    )
)

;; Create a new mission
(define-public (create-mission
    (mission-type uint)
    (field-name (string-ascii 100))
    (area-hectares uint)
    (start-lat int)
    (start-lon int)
    (end-lat int)
    (end-lon int)
    (planned-altitude uint)
    (chemical-type (string-ascii 50))
    (chemical-amount uint)
    (weather-conditions (string-ascii 200))
    (wind-speed uint)
    (temperature int)
    (humidity uint)
)
    (let
        (
            (operator tx-sender)
            (mission-id (+ (var-get mission-counter) u1))
            (current-time burn-block-height)
        )
        (asserts! (not (var-get emergency-stop)) ERR_INVALID_STATUS)
        (asserts! (is-authorized-operator operator) ERR_OPERATOR_NOT_FOUND)
        (asserts! (is-valid-mission-type mission-type) ERR_INVALID_PARAMETERS)
        (asserts! (is-valid-coordinates start-lat start-lon) ERR_INVALID_COORDINATES)
        (asserts! (is-valid-coordinates end-lat end-lon) ERR_INVALID_COORDINATES)
        (asserts! (is-weather-suitable wind-speed temperature) ERR_WEATHER_CONDITIONS)
        (asserts! (> area-hectares u0) ERR_INVALID_PARAMETERS)
        
        (map-set missions
            { mission-id: mission-id }
            {
                operator: operator,
                mission-type: mission-type,
                field-name: field-name,
                area-hectares: area-hectares,
                start-latitude: start-lat,
                start-longitude: start-lon,
                end-latitude: end-lat,
                end-longitude: end-lon,
                planned-altitude: planned-altitude,
                actual-altitude: u0,
                chemical-type: chemical-type,
                chemical-amount: chemical-amount,
                weather-conditions: weather-conditions,
                wind-speed: wind-speed,
                temperature: temperature,
                humidity: humidity,
                status: STATUS_PLANNED,
                start-time: u0,
                end-time: u0,
                created-at: current-time,
                completion-proof: ""
            }
        )
        
        (var-set mission-counter mission-id)
        (var-set total-missions (+ (var-get total-missions) u1))
        (ok mission-id)
    )
)

;; Start a mission
(define-public (start-mission (mission-id uint) (actual-altitude uint))
    (let
        (
            (operator tx-sender)
            (current-time burn-block-height)
        )
        (match (map-get? missions { mission-id: mission-id })
            mission-data
            (begin
                (asserts! (is-eq (get operator mission-data) operator) ERR_UNAUTHORIZED)
                (asserts! (is-eq (get status mission-data) STATUS_PLANNED) ERR_INVALID_STATUS)
                
                (map-set missions
                    { mission-id: mission-id }
                    (merge mission-data
                        {
                            status: STATUS_IN_PROGRESS,
                            start-time: current-time,
                            actual-altitude: actual-altitude
                        }
                    )
                )
                (ok true)
            )
            ERR_MISSION_NOT_FOUND
        )
    )
)

;; Complete a mission with proof
(define-public (complete-mission 
    (mission-id uint) 
    (completion-proof (string-ascii 500))
)
    (let
        (
            (operator tx-sender)
            (current-time burn-block-height)
        )
        (match (map-get? missions { mission-id: mission-id })
            mission-data
            (begin
                (asserts! (is-eq (get operator mission-data) operator) ERR_UNAUTHORIZED)
                (asserts! (is-eq (get status mission-data) STATUS_IN_PROGRESS) ERR_INVALID_STATUS)
                
                (map-set missions
                    { mission-id: mission-id }
                    (merge mission-data
                        {
                            status: STATUS_COMPLETED,
                            end-time: current-time,
                            completion-proof: completion-proof
                        }
                    )
                )
                
                (update-operator-stats operator true)
                (ok true)
            )
            ERR_MISSION_NOT_FOUND
        )
    )
)

;; Log flight path waypoints
(define-public (log-waypoint
    (mission-id uint)
    (waypoint-id uint)
    (latitude int)
    (longitude int)
    (altitude uint)
    (speed uint)
    (heading uint)
    (spray-rate uint)
)
    (let
        (
            (operator tx-sender)
            (current-time burn-block-height)
        )
        (match (map-get? missions { mission-id: mission-id })
            mission-data
            (begin
                (asserts! (is-eq (get operator mission-data) operator) ERR_UNAUTHORIZED)
                (asserts! (is-eq (get status mission-data) STATUS_IN_PROGRESS) ERR_INVALID_STATUS)
                (asserts! (is-valid-coordinates latitude longitude) ERR_INVALID_COORDINATES)
                
                (map-set flight-paths
                    { mission-id: mission-id, waypoint-id: waypoint-id }
                    {
                        latitude: latitude,
                        longitude: longitude,
                        altitude: altitude,
                        timestamp: current-time,
                        speed: speed,
                        heading: heading,
                        spray-rate: spray-rate
                    }
                )
                (ok true)
            )
            ERR_MISSION_NOT_FOUND
        )
    )
)

;; Register equipment
(define-public (register-equipment
    (drone-model (string-ascii 50))
    (registration (string-ascii 30))
    (max-payload uint)
    (flight-time uint)
)
    (let
        (
            (operator tx-sender)
            (equipment-id (+ (var-get equipment-counter) u1))
            (current-time burn-block-height)
        )
        (asserts! (is-authorized-operator operator) ERR_OPERATOR_NOT_FOUND)
        
        (map-set equipment
            { equipment-id: equipment-id }
            {
                operator: operator,
                drone-model: drone-model,
                registration: registration,
                max-payload: max-payload,
                flight-time: flight-time,
                last-maintenance: current-time,
                status: "active",
                total-flight-hours: u0
            }
        )
        
        (var-set equipment-counter equipment-id)
        (ok equipment-id)
    )
)

;; Emergency stop function (only owner)
(define-public (emergency-stop-operations)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set emergency-stop true)
        (ok true)
    )
)

;; Resume operations (only owner)
(define-public (resume-operations)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set emergency-stop false)
        (ok true)
    )
)

;; Read-only functions for querying data
(define-read-only (get-mission (mission-id uint))
    (map-get? missions { mission-id: mission-id })
)

(define-read-only (get-operator (operator principal))
    (map-get? operators { operator: operator })
)

(define-read-only (get-waypoint (mission-id uint) (waypoint-id uint))
    (map-get? flight-paths { mission-id: mission-id, waypoint-id: waypoint-id })
)

(define-read-only (get-equipment (equipment-id uint))
    (map-get? equipment { equipment-id: equipment-id })
)

(define-read-only (get-mission-count)
    (var-get mission-counter)
)

(define-read-only (get-total-operators)
    (var-get total-operators)
)

(define-read-only (is-emergency-mode)
    (var-get emergency-stop)
)
