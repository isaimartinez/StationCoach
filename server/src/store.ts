import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname } from "node:path";
import type { Routine, SessionLog } from "./types.js";

export class SessionStore {
  constructor(private readonly filePath: string) {}

  list(): SessionLog[] {
    return this.read().sort((a, b) => (a.finishedAt < b.finishedAt ? 1 : -1));
  }

  add(log: SessionLog): SessionLog {
    const current = this.read();
    if (current.some((entry) => entry.id === log.id)) {
      const error = new Error(`Session ${log.id} already exists.`);
      error.name = "ConflictError";
      throw error;
    }
    current.push(log);
    this.write(current);
    return log;
  }

  private read(): SessionLog[] {
    if (!existsSync(this.filePath)) return [];
    const parsed: unknown = JSON.parse(readFileSync(this.filePath, "utf8"));
    if (!Array.isArray(parsed)) return [];
    return parsed as SessionLog[];
  }

  private write(entries: SessionLog[]): void {
    mkdirSync(dirname(this.filePath), { recursive: true });
    writeFileSync(this.filePath, JSON.stringify(entries, null, 2));
  }
}

export function validateSession(
  value: unknown,
  catalog: Routine[],
): { ok: true; value: SessionLog } | { ok: false; error: string } {
  if (!isRecord(value)) return { ok: false, error: "Session body must be an object." };

  const id = stringField(value.id);
  const routineId = stringField(value.routineId);
  const routineTitle = stringField(value.routineTitle);
  const startedAt = stringField(value.startedAt);
  const finishedAt = stringField(value.finishedAt);
  if (!id || !routineId || !routineTitle || !startedAt || !finishedAt) {
    return { ok: false, error: "Session is missing an id, routine, or timestamp." };
  }

  const routine = catalog.find((entry) => entry.id === routineId);
  if (!routine) return { ok: false, error: `Unknown routine ${routineId}.` };
  if (routineTitle !== routine.title) {
    return { ok: false, error: "Routine title does not match the catalog." };
  }

  const started = Date.parse(startedAt);
  const finished = Date.parse(finishedAt);
  if (Number.isNaN(started) || Number.isNaN(finished) || finished < started) {
    return { ok: false, error: "Session timestamps are not in order." };
  }

  const elapsedSeconds = intField(value.elapsedSeconds);
  const completedStations = intField(value.completedStations);
  const reachedRound = intField(value.reachedRound);
  if (elapsedSeconds === null || elapsedSeconds < 0) {
    return { ok: false, error: "Elapsed time must be zero or more." };
  }
  if (completedStations === null || completedStations < 0) {
    return { ok: false, error: "Completed stations must be zero or more." };
  }
  const plannedStations = routine.rounds * routine.stations.length;
  if (completedStations > plannedStations) {
    return { ok: false, error: "Completed stations exceed the routine." };
  }
  if (reachedRound === null || reachedRound < 1 || reachedRound > routine.rounds) {
    return { ok: false, error: "Reached round is outside the routine." };
  }

  return {
    ok: true,
    value: {
      id,
      routineId,
      routineTitle,
      startedAt: new Date(started).toISOString(),
      finishedAt: new Date(finished).toISOString(),
      elapsedSeconds,
      completedStations,
      reachedRound,
    },
  };
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function stringField(value: unknown): string | null {
  return typeof value === "string" && value.trim() !== "" ? value : null;
}

function intField(value: unknown): number | null {
  return typeof value === "number" && Number.isInteger(value) ? value : null;
}
