;; title: CurateVote
;; version: 1.0.0
;; summary: Decentralized music curation contract for community-driven playlist governance
;; description: A smart contract that enables community voting on music playlists,
;;              tracks listening experiences, and manages on-chain royalty aggregation

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-playlist-closed (err u106))
(define-constant err-insufficient-balance (err u107))

;; data vars
;;
(define-data-var playlist-counter uint u0)
(define-data-var song-counter uint u0)
(define-data-var total-royalties uint u0)

;; data maps
;;

;; Playlist structure
(define-map playlists
  { playlist-id: uint }
  {
    creator: principal,
    name: (string-ascii 100),
    description: (string-utf8 500),
    created-at: uint,
    is-active: bool,
    total-votes: uint,
    total-songs: uint
  }
)

;; Song structure
(define-map songs
  { song-id: uint }
  {
    artist: principal,
    title: (string-utf8 200),
    uri: (string-ascii 256),
    added-at: uint,
    total-votes: uint,
    total-plays: uint,
    royalties-earned: uint
  }
)

;; Playlist songs mapping
(define-map playlist-songs
  { playlist-id: uint, song-id: uint }
  {
    added-by: principal,
    added-at: uint,
    votes: uint,
    is-approved: bool
  }
)

;; User votes on songs in playlists
(define-map user-votes
  { voter: principal, playlist-id: uint, song-id: uint }
  { voted-at: uint, vote-weight: uint }
)

;; User listening sessions
(define-map listening-sessions
  { user: principal, song-id: uint }
  { play-count: uint, last-played: uint }
)

;; Artist royalty balances
(define-map royalty-balances
  { artist: principal }
  { balance: uint, total-earned: uint }
)

;; Curator reputation
(define-map curator-reputation
  { curator: principal }
  { playlists-created: uint, songs-added: uint, total-votes-received: uint }
)

;; public functions
;;

;; Create a new playlist
(define-public (create-playlist (name (string-ascii 100)) (description (string-utf8 500)))
  (let
    (
      (playlist-id (+ (var-get playlist-counter) u1))
    )
    (asserts! (> (len name) u0) err-invalid-amount)
    (map-set playlists
      { playlist-id: playlist-id }
      {
        creator: tx-sender,
        name: name,
        description: description,
        created-at: stacks-block-height,
        is-active: true,
        total-votes: u0,
        total-songs: u0
      }
    )
    (var-set playlist-counter playlist-id)
    (update-curator-stats tx-sender u1 u0 u0)
    (ok playlist-id)
  )
)

;; Add a new song to the contract
(define-public (add-song (title (string-utf8 200)) (uri (string-ascii 256)))
  (let
    (
      (song-id (+ (var-get song-counter) u1))
    )
    (asserts! (> (len title) u0) err-invalid-amount)
    (asserts! (> (len uri) u0) err-invalid-amount)
    (map-set songs
      { song-id: song-id }
      {
        artist: tx-sender,
        title: title,
        uri: uri,
        added-at: stacks-block-height,
        total-votes: u0,
        total-plays: u0,
        royalties-earned: u0
      }
    )
    (var-set song-counter song-id)
    (ok song-id)
  )
)

;; Add a song to a playlist
(define-public (add-song-to-playlist (playlist-id uint) (song-id uint))
  (let
    (
      (playlist (unwrap! (map-get? playlists { playlist-id: playlist-id }) err-not-found))
      (song (unwrap! (map-get? songs { song-id: song-id }) err-not-found))
    )
    (asserts! (get is-active playlist) err-playlist-closed)
    (asserts! (is-none (map-get? playlist-songs { playlist-id: playlist-id, song-id: song-id })) err-already-exists)

    (map-set playlist-songs
      { playlist-id: playlist-id, song-id: song-id }
      {
        added-by: tx-sender,
        added-at: stacks-block-height,
        votes: u0,
        is-approved: false
      }
    )

    (map-set playlists
      { playlist-id: playlist-id }
      (merge playlist { total-songs: (+ (get total-songs playlist) u1) })
    )

    (update-curator-stats tx-sender u0 u1 u0)
    (ok true)
  )
)

;; Vote for a song in a playlist
(define-public (vote-for-song (playlist-id uint) (song-id uint) (vote-weight uint))
  (let
    (
      (playlist (unwrap! (map-get? playlists { playlist-id: playlist-id }) err-not-found))
      (playlist-song (unwrap! (map-get? playlist-songs { playlist-id: playlist-id, song-id: song-id }) err-not-found))
      (song (unwrap! (map-get? songs { song-id: song-id }) err-not-found))
    )
    (asserts! (get is-active playlist) err-playlist-closed)
    (asserts! (> vote-weight u0) err-invalid-amount)
    (asserts! (is-none (map-get? user-votes { voter: tx-sender, playlist-id: playlist-id, song-id: song-id })) err-already-voted)

    ;; Record the vote
    (map-set user-votes
      { voter: tx-sender, playlist-id: playlist-id, song-id: song-id }
      { voted-at: stacks-block-height, vote-weight: vote-weight }
    )

    ;; Update playlist-song votes
    (map-set playlist-songs
      { playlist-id: playlist-id, song-id: song-id }
      (merge playlist-song {
        votes: (+ (get votes playlist-song) vote-weight),
        is-approved: (>= (+ (get votes playlist-song) vote-weight) u10)
      })
    )

    ;; Update song total votes
    (map-set songs
      { song-id: song-id }
      (merge song { total-votes: (+ (get total-votes song) vote-weight) })
    )

    ;; Update playlist total votes
    (map-set playlists
      { playlist-id: playlist-id }
      (merge playlist { total-votes: (+ (get total-votes playlist) vote-weight) })
    )

    ;; Update curator reputation for the song adder
    (update-curator-stats (get added-by playlist-song) u0 u0 vote-weight)

    (ok true)
  )
)

;; Record a listening session and distribute royalties
(define-public (record-play (song-id uint) (royalty-amount uint))
  (let
    (
      (song (unwrap! (map-get? songs { song-id: song-id }) err-not-found))
      (artist (get artist song))
      (current-session (default-to
        { play-count: u0, last-played: u0 }
        (map-get? listening-sessions { user: tx-sender, song-id: song-id })
      ))
      (current-royalty (default-to
        { balance: u0, total-earned: u0 }
        (map-get? royalty-balances { artist: artist })
      ))
    )
    (asserts! (> royalty-amount u0) err-invalid-amount)

    ;; Update listening session
    (map-set listening-sessions
      { user: tx-sender, song-id: song-id }
      {
        play-count: (+ (get play-count current-session) u1),
        last-played: stacks-block-height
      }
    )

    ;; Update song play count and royalties
    (map-set songs
      { song-id: song-id }
      (merge song {
        total-plays: (+ (get total-plays song) u1),
        royalties-earned: (+ (get royalties-earned song) royalty-amount)
      })
    )

    ;; Update artist royalty balance
    (map-set royalty-balances
      { artist: artist }
      {
        balance: (+ (get balance current-royalty) royalty-amount),
        total-earned: (+ (get total-earned current-royalty) royalty-amount)
      }
    )

    ;; Update total royalties
    (var-set total-royalties (+ (var-get total-royalties) royalty-amount))

    (ok true)
  )
)

;; Withdraw royalties (for artists)
(define-public (withdraw-royalties)
  (let
    (
      (royalty-data (unwrap! (map-get? royalty-balances { artist: tx-sender }) err-not-found))
      (balance (get balance royalty-data))
    )
    (asserts! (> balance u0) err-insufficient-balance)

    ;; Reset balance
    (map-set royalty-balances
      { artist: tx-sender }
      (merge royalty-data { balance: u0 })
    )

    ;; In a real implementation, this would transfer STX or tokens
    ;; For now, we just update the balance
    (ok balance)
  )
)

;; Toggle playlist active status (creator only)
(define-public (toggle-playlist-status (playlist-id uint))
  (let
    (
      (playlist (unwrap! (map-get? playlists { playlist-id: playlist-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator playlist)) err-unauthorized)

    (map-set playlists
      { playlist-id: playlist-id }
      (merge playlist { is-active: (not (get is-active playlist)) })
    )

    (ok true)
  )
)

;; read only functions
;;

;; Get playlist details
(define-read-only (get-playlist (playlist-id uint))
  (ok (map-get? playlists { playlist-id: playlist-id }))
)

;; Get song details
(define-read-only (get-song (song-id uint))
  (ok (map-get? songs { song-id: song-id }))
)

;; Get playlist-song details
(define-read-only (get-playlist-song (playlist-id uint) (song-id uint))
  (ok (map-get? playlist-songs { playlist-id: playlist-id, song-id: song-id }))
)

;; Check if user has voted
(define-read-only (has-user-voted (voter principal) (playlist-id uint) (song-id uint))
  (ok (is-some (map-get? user-votes { voter: voter, playlist-id: playlist-id, song-id: song-id })))
)

;; Get user's listening session
(define-read-only (get-listening-session (user principal) (song-id uint))
  (ok (map-get? listening-sessions { user: user, song-id: song-id }))
)

;; Get artist royalty balance
(define-read-only (get-royalty-balance (artist principal))
  (ok (map-get? royalty-balances { artist: artist }))
)

;; Get curator reputation
(define-read-only (get-curator-reputation (curator principal))
  (ok (map-get? curator-reputation { curator: curator }))
)

;; Get total playlists count
(define-read-only (get-playlist-counter)
  (ok (var-get playlist-counter))
)

;; Get total songs count
(define-read-only (get-song-counter)
  (ok (var-get song-counter))
)

;; Get total royalties distributed
(define-read-only (get-total-royalties)
  (ok (var-get total-royalties))
)

;; private functions
;;

;; Update curator statistics
(define-private (update-curator-stats
  (curator principal)
  (playlists-delta uint)
  (songs-delta uint)
  (votes-delta uint))
  (let
    (
      (current-stats (default-to
        { playlists-created: u0, songs-added: u0, total-votes-received: u0 }
        (map-get? curator-reputation { curator: curator })
      ))
    )
    (map-set curator-reputation
      { curator: curator }
      {
        playlists-created: (+ (get playlists-created current-stats) playlists-delta),
        songs-added: (+ (get songs-added current-stats) songs-delta),
        total-votes-received: (+ (get total-votes-received current-stats) votes-delta)
      }
    )
    true
  )
)
