from collections import deque
from datetime import datetime, timezone
import os
import platform
import socket
import threading
import time
import uuid

from dotenv import load_dotenv
from flask import Flask, jsonify, request
from flask_cors import CORS
from werkzeug.exceptions import HTTPException

load_dotenv()

START_TIME = time.time()
SUBMISSIONS_LOCK = threading.Lock()
SUBMISSIONS = deque(maxlen=50)

# Seed one initial verification record so GET /api/submissions is non-empty on boot
SUBMISSIONS.appendleft(
    {
        "id": "init-001",
        "name": "Disha Kumawat",
        "email": "disha@example.com",
        "environment": os.getenv("DEPLOYMENT_MODE", "local"),
        "message": "Initial backend verification entry ready for AWS deployment testing.",
        "created_at": datetime.now(timezone.utc).isoformat(),
    }
)


def create_app() -> Flask:
    app = Flask(__name__)

    cors_origins = os.getenv("CORS_ORIGINS", "*")
    origins = [o.strip() for o in cors_origins.split(",") if o.strip()] if cors_origins != "*" else "*"
    CORS(app, resources={r"/api/*": {"origins": origins}})

    @app.get("/")
    def root():
        return jsonify(
            {
                "service": "AWS_DishaKumawat Flask Backend",
                "status": "running",
                "endpoints": ["/api/health", "/api/message", "/api/submit", "/api/submissions"],
            }
        ), 200

    @app.get("/api/health")
    def health():
        uptime_seconds = round(time.time() - START_TIME, 2)
        return jsonify(
            {
                "status": "healthy",
                "service": "aws-dishakumawat-flask-backend",
                "environment": os.getenv("APP_ENV", "development"),
                "deployment_mode": os.getenv("DEPLOYMENT_MODE", "local"),
                "hostname": socket.gethostname(),
                "python_version": platform.python_version(),
                "uptime_seconds": uptime_seconds,
                "timestamp": datetime.now(timezone.utc).isoformat(),
            }
        ), 200

    @app.get("/api/message")
    def get_message():
        custom_msg = os.getenv(
            "APP_MESSAGE",
            "Hello from the Flask Backend API! Express Frontend <-> Flask Backend communication is working.",
        )
        with SUBMISSIONS_LOCK:
            recent = list(SUBMISSIONS)[:5]
            total = len(SUBMISSIONS)

        return jsonify(
            {
                "success": True,
                "message": custom_msg,
                "project": "AWS_DishaKumawat",
                "deployment_mode": os.getenv("DEPLOYMENT_MODE", "local"),
                "backend_host": socket.gethostname(),
                "total_submissions": total,
                "recent_submissions": recent,
                "timestamp": datetime.now(timezone.utc).isoformat(),
            }
        ), 200

    @app.get("/api/submissions")
    def list_submissions():
        with SUBMISSIONS_LOCK:
            items = list(SUBMISSIONS)
        return jsonify(
            {
                "success": True,
                "count": len(items),
                "submissions": items,
            }
        ), 200

    @app.post("/api/submit")
    def submit_data():
        if not request.is_json:
            return jsonify(
                {
                    "success": False,
                    "error": "Content-Type must be application/json.",
                }
            ), 400

        payload = request.get_json(silent=True)
        if not isinstance(payload, dict):
            return jsonify(
                {
                    "success": False,
                    "error": "Invalid JSON body provided.",
                }
            ), 400

        name = str(payload.get("name", "")).strip()
        email = str(payload.get("email", "")).strip()
        environment = str(payload.get("environment", os.getenv("DEPLOYMENT_MODE", "local"))).strip()
        message = str(payload.get("message", "")).strip()

        if not name or len(name) < 2:
            return jsonify(
                {
                    "success": False,
                    "error": "Field 'name' is required and must be at least 2 characters.",
                }
            ), 400

        if len(name) > 80:
            return jsonify(
                {
                    "success": False,
                    "error": "Field 'name' must not exceed 80 characters.",
                }
            ), 400

        if email and ("@" not in email or "." not in email.split("@")[-1]):
            return jsonify(
                {
                    "success": False,
                    "error": "Field 'email' must be a valid email address when provided.",
                }
            ), 400

        if not message or len(message) < 3:
            return jsonify(
                {
                    "success": False,
                    "error": "Field 'message' is required and must be at least 3 characters.",
                }
            ), 400

        if len(message) > 500:
            return jsonify(
                {
                    "success": False,
                    "error": "Field 'message' must not exceed 500 characters.",
                }
            ), 400

        record = {
            "id": str(uuid.uuid4())[:8],
            "name": name,
            "email": email or "not-provided",
            "environment": environment or "local",
            "message": message,
            "handled_by": socket.gethostname(),
            "created_at": datetime.now(timezone.utc).isoformat(),
        }

        with SUBMISSIONS_LOCK:
            SUBMISSIONS.appendleft(record)
            total = len(SUBMISSIONS)

        return jsonify(
            {
                "success": True,
                "message": "Data submitted and recorded by Flask backend.",
                "data": record,
                "total_submissions": total,
            }
        ), 201

    @app.errorhandler(404)
    def handle_not_found(_err):
        return jsonify(
            {
                "success": False,
                "error": f"Endpoint '{request.path}' not found on Flask backend.",
            }
        ), 404

    @app.errorhandler(405)
    def handle_method_not_allowed(_err):
        return jsonify(
            {
                "success": False,
                "error": f"HTTP method '{request.method}' is not allowed for '{request.path}'.",
            }
        ), 405

    @app.errorhandler(Exception)
    def handle_unexpected_error(err):
        if isinstance(err, HTTPException):
            return jsonify({"success": False, "error": err.description}), err.code
        app.logger.exception("Unhandled backend exception: %s", err)
        return jsonify(
            {
                "success": False,
                "error": "Internal server error occurred in Flask backend.",
            }
        ), 500

    return app


app = create_app()

if __name__ == "__main__":
    host = os.getenv("HOST", "0.0.0.0")
    port = int(os.getenv("PORT", "5000"))
    debug = os.getenv("FLASK_DEBUG", "false").lower() == "true"
    app.run(host=host, port=port, debug=debug)
