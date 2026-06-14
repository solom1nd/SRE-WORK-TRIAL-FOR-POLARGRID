import os
import time
import random
from contextlib import asynccontextmanager

from fastapi import FastAPI, HTTPException
from fastapi.responses import JSONResponse, PlainTextResponse
from pydantic import BaseModel
from prometheus_client import (
    CollectorRegistry,
    Counter,
    Gauge,
    Histogram,
    CONTENT_TYPE_LATEST,
    generate_latest,
)

registry = CollectorRegistry()

REQUESTS = Counter(
    "inference_requests_total",
    "Total inference requests",
    ["location", "version", "status"],
    registry=registry,
)

ERRORS = Counter(
    "inference_errors_total",
    "Total inference errors",
    ["location", "version"],
    registry=registry,
)

LATENCY = Histogram(
    "inference_request_duration_seconds",
    "Inference request latency",
    ["location", "version"],
    buckets=(0.05, 0.1, 0.2, 0.5, 1, 2, 5),
    registry=registry,
)

HEALTH = Gauge(
    "service_health",
    "Health state",
    ["location"],
    registry=registry,
)

READINESS = Gauge(
    "service_readiness",
    "Readiness state",
    ["location"],
    registry=registry,
)

GPU_UTIL = Gauge(
    "simulated_gpu_utilization_percent",
    "Simulated GPU utilization",
    ["location"],
    registry=registry,
)

GPU_MEM = Gauge(
    "simulated_gpu_memory_used_mb",
    "Simulated GPU memory used",
    ["location"],
    registry=registry,
)

DEPLOYMENT = Gauge(
    "deployment_info",
    "Deployment version info",
    ["location", "version"],
    registry=registry,
)


class InferRequest(BaseModel):
    prompt: str


def env(name: str, default: str) -> str:
    return os.getenv(name, default)


def get_cfg():
    return {
        "location": env("LOCATION", "unknown"),
        "version": env("VERSION", "v0.0.0"),
        "base_latency_ms": int(env("BASE_LATENCY_MS", "100")),
        "tail_latency_ms": int(env("TAIL_LATENCY_MS", "800")),
        "tail_probability": float(env("TAIL_PROBABILITY", "0.02")),
        "error_rate": float(env("ERROR_RATE", "0.01")),
        "degraded_mode": env("DEGRADED_MODE", "false").lower() == "true",
        "readiness_fail": env("READINESS_FAIL", "false").lower() == "true",
        "gpu_utilization": float(env("GPU_UTILIZATION", "40")),
        "gpu_memory_used_mb": float(env("GPU_MEMORY_USED_MB", "2000")),
    }


def refresh_static_metrics():
    cfg = get_cfg()
    HEALTH.labels(location=cfg["location"]).set(1)
    READINESS.labels(location=cfg["location"]).set(0 if cfg["readiness_fail"] else 1)
    GPU_UTIL.labels(location=cfg["location"]).set(cfg["gpu_utilization"])
    GPU_MEM.labels(location=cfg["location"]).set(cfg["gpu_memory_used_mb"])
    DEPLOYMENT.labels(location=cfg["location"], version=cfg["version"]).set(1)


@asynccontextmanager
async def lifespan(app: FastAPI):
    refresh_static_metrics()
    yield


app = FastAPI(title="tiny-inference-service", lifespan=lifespan)


@app.get("/healthz")
def healthz():
    cfg = get_cfg()
    HEALTH.labels(location=cfg["location"]).set(1)
    return {
        "status": "ok",
        "location": cfg["location"],
        "version": cfg["version"],
    }


@app.get("/readyz")
def readyz():
    cfg = get_cfg()
    ready = not cfg["readiness_fail"]
    READINESS.labels(location=cfg["location"]).set(1 if ready else 0)

    if not ready:
        return JSONResponse(
            status_code=503,
            content={
                "status": "not_ready",
                "location": cfg["location"],
                "version": cfg["version"],
            },
        )

    return {
        "status": "ready",
        "location": cfg["location"],
        "version": cfg["version"],
    }


@app.get("/metrics")
def metrics():
    refresh_static_metrics()
    data = generate_latest(registry)
    return PlainTextResponse(
        data.decode("utf-8"),
        media_type=CONTENT_TYPE_LATEST,
    )


@app.post("/infer")
def infer(body: InferRequest):
    cfg = get_cfg()
    refresh_static_metrics()

    start = time.time()
    latency_ms = cfg["base_latency_ms"]

    if random.random() < cfg["tail_probability"]:
        latency_ms += cfg["tail_latency_ms"]

    if cfg["degraded_mode"]:
        latency_ms += 300

    time.sleep(latency_ms / 1000.0)

    if random.random() < cfg["error_rate"]:
        REQUESTS.labels(
            location=cfg["location"],
            version=cfg["version"],
            status="error",
        ).inc()

        ERRORS.labels(
            location=cfg["location"],
            version=cfg["version"],
        ).inc()

        LATENCY.labels(
            location=cfg["location"],
            version=cfg["version"],
        ).observe(time.time() - start)

        raise HTTPException(status_code=500, detail="simulated inference failure")

    REQUESTS.labels(
        location=cfg["location"],
        version=cfg["version"],
        status="success",
    ).inc()

    LATENCY.labels(
        location=cfg["location"],
        version=cfg["version"],
    ).observe(time.time() - start)

    completion = f"[{cfg['location']}|{cfg['version']}] deterministic reply to: {body.prompt}"

    return {
        "location": cfg["location"],
        "version": cfg["version"],
        "degraded_mode": cfg["degraded_mode"],
        "completion": completion,
        "tokens_simulated": len(body.prompt.split()) + 8,
        "latency_ms": latency_ms,
    }