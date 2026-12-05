import { createServer, type IncomingMessage } from "node:http";
import { resolve } from "node:path";
import { createApp } from "./app.js";
import { loadCatalog } from "./catalog.js";
import { SessionStore } from "./store.js";

const port = Number(process.env.PORT ?? 8787);
const host = process.env.HOST ?? "127.0.0.1";
const sessionsPath = process.env.SESSIONS_PATH ?? resolve(process.cwd(), "data/sessions.json");

if (!Number.isInteger(port) || port < 1 || port > 65535) {
  throw new Error("PORT must be a TCP port.");
}

const app = createApp({
  catalog: loadCatalog(),
  store: new SessionStore(sessionsPath),
});

const server = createServer(async (req, res) => {
  try {
    const request = await toRequest(req);
    const response = await app.fetch(request);
    res.statusCode = response.status;
    response.headers.forEach((value, key) => {
      res.setHeader(key, value);
    });
    res.end(Buffer.from(await response.arrayBuffer()));
  } catch (error) {
    console.error(error);
    res.statusCode = 500;
    res.setHeader("content-type", "application/json");
    res.end(JSON.stringify({ error: "The server failed to handle that request." }));
  }
});

server.listen(port, host, () => {
  console.log(`StationCoach API listening on http://${host}:${port}`);
});

async function toRequest(req: IncomingMessage): Promise<Request> {
  const hostHeader = req.headers.host ?? `${host}:${port}`;
  const url = new URL(req.url ?? "/", `http://${hostHeader}`);
  const method = req.method ?? "GET";
  const headers = new Headers();
  for (const [key, value] of Object.entries(req.headers)) {
    if (typeof value === "string") headers.set(key, value);
    else if (Array.isArray(value)) headers.set(key, value.join(", "));
  }
  const hasBody = method !== "GET" && method !== "HEAD";
  const body = hasBody ? await readBody(req) : undefined;
  return new Request(url, {
    method,
    headers,
    body: body && body.length > 0 ? new Uint8Array(body) : undefined,
  });
}

function readBody(req: IncomingMessage): Promise<Buffer> {
  return new Promise((resolveBody, reject) => {
    const chunks: Buffer[] = [];
    req.on("data", (chunk: Buffer) => chunks.push(chunk));
    req.on("end", () => resolveBody(Buffer.concat(chunks)));
    req.on("error", reject);
  });
}
