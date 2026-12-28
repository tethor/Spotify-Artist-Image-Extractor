# Spotify Artist Image Extractor — Blood

Public tool that extracts high-quality artist images from Spotify links or names, served as a
single native Blood binary. It keeps the original static frontend (Pocapay GO design) and
replaces the Node/Express + Puppeteer/Browserless backend.

## How it works

- **Input**: `https://open.spotify.com/artist/<id>`, `open.spotify.com/intl-xx/artist/<id>`,
  `spotify:artist:<id>`, or a plain artist name (search).
- **Upstream**: Spotify's Web Player pathfinder GraphQL (`queryArtistOverview` and
  `searchDesktop`) using a cached anonymous access token from the embed player's
  `__NEXT_DATA__`. No Spotify developer credentials, no Chromium, no Browserless and no npm are
  needed.
- **Modes**: `mobile` returns the avatar (`visuals.avatarImage.sources`, largest square first);
  `desktop` returns the header banner (`headerImage.data.sources`, real dimensions and largest
  area first).
- **Download**: `/api/download` validates the image URL against Spotify CDN hosts, fetches the
  bytes and sends `Content-Disposition: attachment` with a server-generated filename.

> The pathfinder persisted-query hashes and the anonymous embed token belong to Spotify's web
> player and may change without notice. If desktop extraction starts failing with an upstream
> status, update `ARTIST_OVERVIEW_HASH` / `SEARCH_DESKTOP_HASH` (or the request headers) in
> `spotify.blood`; do not put credentials or a headless browser back in.

## API

### `POST /api/extract-artist-image`

Request:

```json
{ "spotifyUrl": "https://open.spotify.com/artist/3Nrfpe0tUJi4K4DXYWgMUX", "imageType": "desktop" }
```

`imageType` is `mobile` or `desktop`. Success (200):

```json
{
  "artistName": "BTS",
  "artistId": "3Nrfpe0tUJi4K4DXYWgMUX",
  "selectedImage": { "url": "https://image-cdn-ak.spotifycdn.com/image/...", "width": 2660, "height": 1140 },
  "allImages": [ ... ],
  "method": "spotify_web_player",
  "followers": 92272274,
  "monthlyListeners": 29755414,
  "downloadUrl": "/api/download?url=...&name=BTS&type=desktop&w=2660&h=1140"
}
```

Errors are `{"error":"<message>"}`: 400 invalid input/body, 404 artist or banner not found,
429 rate limited (`Retry-After`), 502 upstream failure.

### `GET /api/download?url=...&name=...&type=...&w=...&h=...`

Proxies an allowlisted Spotify CDN image (`https` only) as an attachment. The filename is
`<ASCII artist>_<w>x<h>_<mobile_profile|desktop_banner>.<jpg|png|webp>`.

### `GET /healthz`

Returns `ok`.

## Limits and security

- Per-IP limit: 30 API requests per 60 s; global limit: 180 per 60 s. Client key is
  `CF-Connecting-IP`, then the first `X-Forwarded-For` value, else `local`; run behind
  Cloudflare/Traefik as in production.
- Static assets are served by `pkg/http` (`http.serve_file`) from `PUBLIC_DIR`.
- No CORS headers are emitted: the frontend is same-origin.
- Dependencies: `pkg/http` (HTTP/1.1 server and client, TLS). See the Blood toolchain warning
  that TLS is pre-alpha/unaudited.

## Build and run

Requires Blood `0.0.23` and Clang 16+ (`BLOOD_CC`).

```sh
blood check
blood test
blood build pocapay_spotify.main.main -o pocapay-spotify
PORT=3000 PUBLIC_DIR=public ./pocapay-spotify
```

## Configuration

- `PORT` — listen port on `0.0.0.0` (default `3000`, 1..65535).
- `PUBLIC_DIR` — static directory containing `index.html` (default `public`).

## License

GPL-3.0, inherited from the original project.
