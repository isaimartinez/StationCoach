export interface Station {
  id: string;
  name: string;
  cue: string;
  workSeconds: number;
  restSeconds: number;
}

export interface Routine {
  id: string;
  title: string;
  summary: string;
  rounds: number;
  stations: Station[];
}

export interface SessionLog {
  id: string;
  routineId: string;
  routineTitle: string;
  startedAt: string;
  finishedAt: string;
  elapsedSeconds: number;
  completedStations: number;
  reachedRound: number;
}
