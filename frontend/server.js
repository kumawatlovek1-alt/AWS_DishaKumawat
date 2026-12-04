import os from "os";
import path from "path";
import { fileURLToPath } from "url";
import dotenv from "dotenv";
import express from "express";

dotenv.config();

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const app = express();
const PORT = Number(process.env.PORT || 3000);
const HOST = process.env.HOST || "0.0.0.0";
const BACKEND_URL = (process.env.BACKEND_URL || "http://127.0.0.1:5000").replace(/\/+$/, "");
const DEPLOYMENT_MODE = process.env.DEPLOYMENT_MODE || "local";
const REQUEST_TIMEOUT_MS = Number(process.env.REQUEST_TIMEOUT_MS || 5000);

app.use(express.json({ limit: "1mb" }));
app.use(express.static(path.join(__dirname, "public")));

async function forwardToBackend(endpointPath, options = {}) {
  const targetUrl = `${BACKEND_URL}${endpointPath}`;
  const start = Date.now();

  try {
    const response = await fetch(targetUrl, {
      ...options,
      signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
      headers: {
        Accept: "application/json",
        ...(options.headers || {}),
      },
    });

    const latencyMs = Date.now() - start;
    const contentType = response.headers.get("content-type") || "";
    const data = contentType.includes("application/json")
      ? await response.json()
      : { raw: await response.text() };

    return {
      ok: response.ok,
      status: response.status,
      latencyMs,
      targetUrl,
      data,
    };
  } catch (err) {
    const latencyMs = Date.now() - start;
    const isTimeout = err?.name === "TimeoutError" || err?.name === "AbortError";
    return {
      ok: false,
      status: 502,
      latencyMs,
      targetUrl,
      data: {
        success: false,
        connected: false,
        error: isTimeout
          ? `Backend request timed out after ${REQUEST_TIMEOUT_MS}ms.`
          : `Unable to reach Flask backend (${err?.cause?.code || err?.message || "Connection failed"}).`,
      },
    };
  }
}

app.get("/health", (_req, res) => {
  res.status(200).json({
    status: "healthy",
    service: "aws-dishakumawat-express-frontend",
    deployment_mode: DEPLOYMENT_MODE,
    frontend_host: os.hostname(),
    backend_target: BACKEND_URL,
    timestamp: new Date().toISOString(),
  });
});

app.get("/api/config", (_req, res) => {
  res.status(200).json({
    project: "AWS_DishaKumawat",
    deployment_mode: DEPLOYMENT_MODE,
    frontend_host: os.hostname(),
    backend_target: BACKEND_URL,
    port: PORT,
  });
});

app.get("/api/proxy/health", async (_req, res) => {
  const result = await forwardToBackend("/api/health", { method: "GET" });
  res.status(result.status).json({
    connected: result.ok,
    latency_ms: result.latencyMs,
    frontend_host: os.hostname(),
    backend_target: BACKEND_URL,
    backend: result.data,
  });
});

app.get("/api/proxy/message", async (_req, res) => {
  const result = await forwardToBackend("/api/message", { method: "GET" });
  res.status(result.status).json({
    connected: result.ok,
    latency_ms: result.latencyMs,
    backend: result.data,
  });
});

app.get("/api/proxy/submissions", async (_req, res) => {
  const result = await forwardToBackend("/api/submissions", { method: "GET" });
  res.status(result.status).json({
    connected: result.ok,
    latency_ms: result.latencyMs,
    backend: result.data,
  });
});

app.post("/api/proxy/submit", async (req, res) => {
  const result = await forwardToBackend("/api/submit", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(req.body || {}),
  });

  res.status(result.status).json({
    connected: result.status < 500,
    latency_ms: result.latencyMs,
    backend: result.data,
  });
});

app.use((err, _req, res, _next) => {
  console.error("Express server error:", err);
  res.status(500).json({
    success: false,
    error: "Internal error in Express frontend server.",
  });
});

app.get("*", (_req, res) => {
  res.sendFile(path.join(__dirname, "public", "index.html"));
});

app.listen(PORT, HOST, () => {
  console.log(
    `[Express Frontend] Running on http://${HOST}:${PORT} | Mode=${DEPLOYMENT_MODE} | Backend=${BACKEND_URL}`
  );
});
