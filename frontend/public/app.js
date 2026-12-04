const connectionBadge = document.getElementById("connection-badge");
const deploymentModeEl = document.getElementById("deployment-mode");
const frontendHostEl = document.getElementById("frontend-host");
const backendTargetEl = document.getElementById("backend-target");
const apiLatencyEl = document.getElementById("api-latency");
const errorBanner = document.getElementById("error-banner");
const errorMessageEl = document.getElementById("error-message");

const messageTimestampEl = document.getElementById("message-timestamp");
const backendMessageEl = document.getElementById("backend-message");
const messageJsonEl = document.getElementById("message-json");

const healthUptimeEl = document.getElementById("health-uptime");
const healthStatusEl = document.getElementById("health-status");
const healthHostEl = document.getElementById("health-host");
const healthEnvEl = document.getElementById("health-env");
const healthPythonEl = document.getElementById("health-python");
const healthJsonEl = document.getElementById("health-json");

const form = document.getElementById("submission-form");
const submitBtn = document.getElementById("submit-btn");
const formFeedback = document.getElementById("form-feedback");
const submissionsCountEl = document.getElementById("submissions-count");
const submissionsListEl = document.getElementById("submissions-list");

const refreshBtn = document.getElementById("refresh-btn");
const retryBtn = document.getElementById("retry-btn");

function setConnectionState(connected, message) {
  if (connected) {
    connectionBadge.textContent = "Connected (Healthy)";
    connectionBadge.className = "status-value status-connected";
    errorBanner.classList.add("hidden");
  } else {
    connectionBadge.textContent = "Disconnected (Error)";
    connectionBadge.className = "status-value status-error";
    errorMessageEl.textContent = message || "Flask backend is unreachable.";
    errorBanner.classList.remove("hidden");
  }
}

function escapeHtml(text) {
  const div = document.createElement("div");
  div.textContent = String(text ?? "");
  return div.innerHTML;
}

function renderSubmissions(submissions) {
  submissionsCountEl.textContent = `${submissions.length} record${submissions.length === 1 ? "" : "s"}`;

  if (!submissions.length) {
    submissionsListEl.innerHTML = `<p class="empty-state">No submissions recorded yet. Submit the form to test POST /api/submit.</p>`;
    return;
  }

  submissionsListEl.innerHTML = submissions
    .map(
      (item) => `
      <div class="submission-item">
        <div class="submission-top">
          <strong>${escapeHtml(item.name)}</strong>
          <span class="submission-meta tabular-nums">${escapeHtml(item.environment)} · ${escapeHtml(
            new Date(item.created_at).toLocaleString()
          )}</span>
        </div>
        <div class="submission-meta">${escapeHtml(item.email)} · ID: ${escapeHtml(item.id)}</div>
        <p class="submission-msg">${escapeHtml(item.message)}</p>
      </div>
    `
    )
    .join("");
}

async function loadAllData() {
  refreshBtn.disabled = true;
  refreshBtn.textContent = "Checking...";

  try {
    const configRes = await fetch("/api/config");
    if (configRes.ok) {
      const cfg = await configRes.json();
      deploymentModeEl.textContent = cfg.deployment_mode;
      frontendHostEl.textContent = cfg.frontend_host;
      backendTargetEl.textContent = cfg.backend_target;
    }

    const [healthRes, msgRes, subRes] = await Promise.all([
      fetch("/api/proxy/health"),
      fetch("/api/proxy/message"),
      fetch("/api/proxy/submissions"),
    ]);

    const healthPayload = await healthRes.json();
    const msgPayload = await msgRes.json();
    const subPayload = await subRes.json();

    if (!healthRes.ok || !healthPayload.connected) {
      const errText = healthPayload?.backend?.error || "Health check failed.";
      setConnectionState(false, errText);
      apiLatencyEl.textContent = `${healthPayload.latency_ms ?? "—"} ms`;
      healthJsonEl.textContent = JSON.stringify(healthPayload, null, 2);
      messageJsonEl.textContent = JSON.stringify(msgPayload, null, 2);
      backendMessageEl.textContent = "Backend unreachable. Fix Flask connection and click Retry.";
      return;
    }

    setConnectionState(true);
    apiLatencyEl.textContent = `${healthPayload.latency_ms} ms`;

    const h = healthPayload.backend;
    healthStatusEl.textContent = h.status;
    healthHostEl.textContent = h.hostname;
    healthEnvEl.textContent = `${h.environment} (${h.deployment_mode})`;
    healthPythonEl.textContent = `Python ${h.python_version}`;
    healthUptimeEl.textContent = `Uptime: ${h.uptime_seconds}s`;
    healthJsonEl.textContent = JSON.stringify(h, null, 2);

    const m = msgPayload.backend;
    backendMessageEl.textContent = m.message;
    messageTimestampEl.textContent = new Date(m.timestamp).toLocaleTimeString();
    messageJsonEl.textContent = JSON.stringify(m, null, 2);

    const subs = subPayload?.backend?.submissions || [];
    renderSubmissions(subs);
  } catch (err) {
    setConnectionState(false, err.message || "Network error communicating with Express server.");
  } finally {
    refreshBtn.disabled = false;
    refreshBtn.textContent = "Refresh Status";
  }
}

form.addEventListener("submit", async (event) => {
  event.preventDefault();
  formFeedback.textContent = "";
  formFeedback.className = "form-feedback";

  const payload = {
    name: document.getElementById("input-name").value.trim(),
    email: document.getElementById("input-email").value.trim(),
    environment: document.getElementById("input-env").value,
    message: document.getElementById("input-message").value.trim(),
  };

  if (!payload.name || !payload.message) {
    formFeedback.textContent = "Please enter both your name and a verification note.";
    formFeedback.className = "form-feedback err";
    return;
  }

  submitBtn.disabled = true;
  submitBtn.textContent = "Sending...";

  try {
    const res = await fetch("/api/proxy/submit", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(payload),
    });

    const result = await res.json();
    if (!res.ok || !result?.backend?.success) {
      formFeedback.textContent = result?.backend?.error || "Submission failed.";
      formFeedback.className = "form-feedback err";
      return;
    }

    formFeedback.textContent = `Recorded (ID: ${result.backend.data.id}) in ${result.latency_ms}ms.`;
    formFeedback.className = "form-feedback ok";
    document.getElementById("input-message").value = "";
    await loadAllData();
  } catch (err) {
    formFeedback.textContent = err.message || "Request failed.";
    formFeedback.className = "form-feedback err";
  } finally {
    submitBtn.disabled = false;
    submitBtn.textContent = "Send to Flask API";
  }
});

refreshBtn.addEventListener("click", loadAllData);
retryBtn.addEventListener("click", loadAllData);

loadAllData();
