import { mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";
import { createApp } from "../src/app.js";
import { loadCatalog } from "../src/catalog.js";
import { SessionStore } from "../src/store.js";

const catalogPath = resolve(dirname(fileURLToPath(import.meta.url)), "../../shared/routines.json");

function buildApp() {
  const directory = mkdtempSync(join(tmpdir(), "stationcoach-"));
  const sessionsPath = join(directory, "sessions.json");
  const catalog = loadCatalog(catalogPath);
  const store = new SessionStore(sessionsPath);
  return { app: createApp({ catalog, store }), sessionsPath, catalog };
}

function sessionBody(overrides: Record<string, unknown> = {}) {
  return {
    id: "session-1",
    routineId: "desk-break",
    routineTitle: "Desk Break",
    startedAt: "2026-12-05T15:00:00.000Z",
    finishedAt: "2026-12-05T15:06:00.000Z",
    elapsedSeconds: 310,
    completedStations: 8,
    reachedRound: 2,
    ...overrides,
  };
}

describe("StationCoach API", () => {
  it("reports health and serves the shared catalog", async () => {
    const { app } = buildApp();
    const health = await app.request("/health");
    expect(health.status).toBe(200);
    expect(await health.json()).toEqual({ ok: true, service: "stationcoach" });

    const list = await app.request("/v1/routines");
    const body = (await list.json()) as { routines: { id: string }[] };
    expect(body.routines.map((routine) => routine.id)).toEqual([
      "morning-reset",
      "strength-circuit",
      "desk-break",
    ]);

    const missing = await app.request("/v1/routines/nope");
    expect(missing.status).toBe(404);
  });

  it("stores a finished session and rejects a bad one", async () => {
    const { app, sessionsPath } = buildApp();
    const created = await app.request("/v1/sessions", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(sessionBody()),
    });
    expect(created.status).toBe(201);

    const duplicate = await app.request("/v1/sessions", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(sessionBody()),
    });
    expect(duplicate.status).toBe(409);

    const unknown = await app.request("/v1/sessions", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(sessionBody({ id: "session-2", routineId: "missing" })),
    });
    expect(unknown.status).toBe(400);

    const negative = await app.request("/v1/sessions", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(sessionBody({ id: "session-3", elapsedSeconds: -1 })),
    });
    expect(negative.status).toBe(400);

    const listed = await app.request("/v1/sessions");
    const payload = (await listed.json()) as { sessions: { id: string }[] };
    expect(payload.sessions.map((session) => session.id)).toEqual(["session-1"]);

    const reopened = new SessionStore(sessionsPath);
    expect(reopened.list().map((session) => session.id)).toEqual(["session-1"]);
  });

  it("lists the newest session first", async () => {
    const { app } = buildApp();
    await app.request("/v1/sessions", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(sessionBody({ id: "early", finishedAt: "2026-12-05T15:01:00.000Z" })),
    });
    await app.request("/v1/sessions", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(sessionBody({ id: "late", finishedAt: "2026-12-05T16:01:00.000Z" })),
    });
    const listed = await app.request("/v1/sessions");
    const payload = (await listed.json()) as { sessions: { id: string }[] };
    expect(payload.sessions.map((session) => session.id)).toEqual(["late", "early"]);
  });
});
