# HTTP API

The API is a small Hono server. It has no accounts. Do not put it on the public internet. Use it on your machine, or on a LAN while a TestFlight build is pointed at it.

Base URL in development: `http://127.0.0.1:8787`

## Start

```bash
cd server
npm install
npm start
```

| Variable | Default | Meaning |
| --- | --- | --- |
| `PORT` | `8787` | TCP port |
| `HOST` | `127.0.0.1` | Bind address. Use `0.0.0.0` so a phone on the same Wi-Fi can connect. |
| `SESSIONS_PATH` | `server/data/sessions.json` | Where finished sessions are stored. This file is gitignored. |

`127.0.0.1` on an iPhone is the phone, not your computer. In the app's Settings screen, use `http://<computer-lan-ip>:8787`.

## Routes

### `GET /health`

```json
{ "ok": true, "service": "stationcoach" }
```

### `GET /v1/routines`

Returns the shared catalog, in file order.

```json
{ "routines": [ { "id": "morning-reset", "title": "Morning Reset", "summary": "...", "rounds": 3, "stations": [] } ] }
```

### `GET /v1/routines/:id`

`200` with `{ "routine": { ... } }`, or `404` with `{ "error": "Routine not found." }`.

### `GET /v1/sessions`

Finished sessions, newest `finishedAt` first.

### `POST /v1/sessions`

```json
{
  "id": "6f1c1b4e-7c2a-4d1e-9a55-0b6e1d2a9c10",
  "routineId": "desk-break",
  "routineTitle": "Desk Break",
  "startedAt": "2026-12-05T15:00:00.000Z",
  "finishedAt": "2026-12-05T15:06:00.000Z",
  "elapsedSeconds": 310,
  "completedStations": 8,
  "reachedRound": 2
}
```

| Status | When |
| --- | --- |
| `201` | Stored. The body is `{ "session": { ... } }`. Timestamps are normalized to UTC. |
| `400` | Missing fields, unknown routine, title mismatch, clock going backwards, or counts outside the routine. |
| `409` | That session id was already stored. |
| `500` | The process failed while handling the request. |

`elapsedSeconds` is coached time. It does not include pauses, so it can be shorter than `finishedAt - startedAt`.

## Errors

Error bodies are `{ "error": "sentence" }`. The sentences are English.
