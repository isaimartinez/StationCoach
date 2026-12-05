import { readFileSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import type { Routine } from "./types.js";

const here = dirname(fileURLToPath(import.meta.url));

export function defaultCatalogPath(): string {
  return resolve(here, "../../shared/routines.json");
}

export function loadCatalog(path = defaultCatalogPath()): Routine[] {
  const parsed: unknown = JSON.parse(readFileSync(path, "utf8"));
  if (!Array.isArray(parsed) || parsed.length === 0) {
    throw new Error("The routine catalog is empty.");
  }

  const seen = new Set<string>();
  return parsed.map((entry) => {
    const routine = assertRoutine(entry);
    if (seen.has(routine.id)) {
      throw new Error(`Duplicate routine id ${routine.id}.`);
    }
    seen.add(routine.id);
    return routine;
  });
}

function assertRoutine(value: unknown): Routine {
  if (!isRecord(value)) throw new Error("A routine must be an object.");
  const id = requiredString(value.id, "routine id");
  const title = requiredString(value.title, `${id} title`);
  const summary = requiredString(value.summary, `${id} summary`);
  const rounds = requiredInt(value.rounds, `${id} rounds`);
  if (rounds < 1) throw new Error(`Routine ${id} is not coachable.`);
  if (!Array.isArray(value.stations) || value.stations.length === 0) {
    throw new Error(`Routine ${id} is not coachable.`);
  }

  const stationIds = new Set<string>();
  const stations = value.stations.map((station) => {
    if (!isRecord(station)) throw new Error(`Routine ${id} is not coachable.`);
    const stationId = requiredString(station.id, `${id} station id`);
    if (stationIds.has(stationId)) throw new Error(`Routine ${id} is not coachable.`);
    stationIds.add(stationId);
    const workSeconds = requiredInt(station.workSeconds, `${id} work`);
    const restSeconds = requiredInt(station.restSeconds, `${id} rest`);
    if (workSeconds <= 0 || restSeconds < 0) throw new Error(`Routine ${id} is not coachable.`);
    return {
      id: stationId,
      name: requiredString(station.name, `${id} station name`),
      cue: requiredString(station.cue, `${id} cue`),
      workSeconds,
      restSeconds,
    };
  });

  return { id, title, summary, rounds, stations };
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function requiredString(value: unknown, label: string): string {
  if (typeof value !== "string" || value.trim() === "") {
    throw new Error(`Missing ${label}.`);
  }
  return value;
}

function requiredInt(value: unknown, label: string): number {
  if (typeof value !== "number" || !Number.isInteger(value)) {
    throw new Error(`Missing ${label}.`);
  }
  return value;
}
