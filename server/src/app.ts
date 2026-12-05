import { Hono } from "hono";
import { cors } from "hono/cors";
import type { Routine } from "./types.js";
import { SessionStore, validateSession } from "./store.js";

export interface AppDeps {
  catalog: Routine[];
  store: SessionStore;
}

export function createApp(deps: AppDeps): Hono {
  const app = new Hono();
  app.use("*", cors());

  app.get("/health", (c) => c.json({ ok: true, service: "stationcoach" }));

  app.get("/v1/routines", (c) => c.json({ routines: deps.catalog }));

  app.get("/v1/routines/:id", (c) => {
    const routine = deps.catalog.find((entry) => entry.id === c.req.param("id"));
    if (!routine) return c.json({ error: "Routine not found." }, 404);
    return c.json({ routine });
  });

  app.get("/v1/sessions", (c) => c.json({ sessions: deps.store.list() }));

  app.post("/v1/sessions", async (c) => {
    let body: unknown;
    try {
      body = await c.req.json();
    } catch {
      return c.json({ error: "Session body must be JSON." }, 400);
    }

    const parsed = validateSession(body, deps.catalog);
    if (!parsed.ok) return c.json({ error: parsed.error }, 400);

    try {
      const saved = deps.store.add(parsed.value);
      return c.json({ session: saved }, 201);
    } catch (error) {
      if (error instanceof Error && error.name === "ConflictError") {
        return c.json({ error: error.message }, 409);
      }
      throw error;
    }
  });

  return app;
}
