# SRE Work Trial — Multi-Location Deployment Automation

## Overview

This submission implements a local simulation of a distributed inference deployment environment across five locations:

- vancouver
- toronto
- london
- frankfurt
- singapore

Each location runs an independent instance of the same tiny inference-like service, with its own configuration for:

- location name
- deployment version
- base latency
- tail latency behavior
- error rate
- degraded mode
- simulated GPU utilization
- simulated GPU memory usage

The solution includes:

- repeatable deployment automation
- per-location deployment control
- per-location rollback
- Prometheus monitoring
- Grafana dashboards
- failure simulation
- local run instructions
- operator documentation

## Architecture

### Service design

The service is a lightweight FastAPI application that exposes:

- `GET /healthz`
- `GET /readyz`
- `GET /metrics`
- `POST /infer`

The `/infer` endpoint does not run a real model. It returns a deterministic fake completion and simulates latency and error characteristics using per-location configuration.

### Location simulation

Each location is represented by its own Docker Compose service instance:

- `inference-vancouver`
- `inference-toronto`
- `inference-london`
- `inference-frankfurt`
- `inference-singapore`

Every instance has:

- its own environment file
- its own container
- its own health/readiness state
- its own performance behavior
- its own version value

This provides clear operational separation without requiring cloud infrastructure or specialized hardware.

### Monitoring

Prometheus scrapes all five service instances and collects:

- request throughput
- latency
- error count
- health state
- readiness state
- simulated GPU utilization
- simulated GPU memory usage
- deployment version information

Grafana visualizes those metrics in a single local dashboard.

### Rollout and rollback model

Deployments are version-aware and location-specific.

A deployment updates:

1. the location’s env file
2. the location’s `.previous` state file
3. the location’s `.current` state file
4. the specific container for that location

Rollback restores the version recorded in `<location>.previous` and restarts only that location.

## Repository layout

```text
sre-work-trial/
├── README.md
├── docker-compose.yml
├── Makefile
├── service/
│   ├── Dockerfile
│   ├── requirements.txt
│   └── app.py
├── configs/
│   ├── vancouver.env
│   ├── toronto.env
│   ├── london.env
│   ├── frankfurt.env
│   ├── singapore.env
│   └── state/
│       ├── vancouver.current
│       ├── vancouver.previous
│       ├── toronto.current
│       ├── toronto.previous
│       ├── london.current
│       ├── london.previous
│       ├── frankfurt.current
│       ├── frankfurt.previous
│       ├── singapore.current
│       └── singapore.previous
├── prometheus/
│   └── prometheus.yml
├── grafana/
│   └── provisioning/
│       ├── datasources/
│       │   └── prometheus.yml
│       └── dashboards/
│           ├── dashboards.yml
│           └── multi-location.json
└── scripts/
    ├── deploy_location.sh
    ├── rollback_location.sh
    ├── fail_location.sh
    ├── recover_location.sh
    └── status.sh
```

## Prerequisites

- Docker Engine
- Docker Compose plugin
- GNU Make
- curl

## Setup

Build the local stack:

```bash
make setup
```

## Deploy

### Deploy all locations at the same version

```bash
make deploy-all VERSION=v1.0.0
```

### Deploy one location only

```bash
make deploy LOCATION=toronto VERSION=v1.1.0
```

## Status and inspection

### Check deployment status

```bash
make status
```

### Test a location manually

```bash
curl http://localhost:8001/healthz
curl http://localhost:8001/readyz
curl -X POST http://localhost:8001/infer \
  -H "Content-Type: application/json" \
  -d '{"prompt":"hello"}'
curl http://localhost:8001/metrics | head
```

## Monitoring

### Prometheus

- URL: `http://localhost:9090`

### Grafana

- URL: `http://localhost:3000`
- Username: `admin`
- Password: `admin`

### Dashboard questions answered

The dashboard allows an operator to quickly determine:

- which locations are healthy
- which locations are ready
- which location has the highest p95 latency
- which locations are erroring
- which locations appear overloaded
- which version is running where

## Failure simulation

### Simulate a degraded location

```bash
make fail LOCATION=frankfurt
```

This modifies Frankfurt’s config to simulate:

- elevated tail latency
- higher error rate
- abnormal simulated GPU usage
- failed readiness

### Recover the location

```bash
make recover LOCATION=frankfurt
```

## Safe rollout workflow

A safe rollout is performed incrementally.

### Example

1. Deploy the new version to Vancouver:
   ```bash
   make deploy LOCATION=vancouver VERSION=v1.1.0
   ```

2. Validate:
   - `/readyz` returns success
   - latency remains acceptable
   - error rate remains acceptable
   - resource metrics remain normal

3. Promote to Toronto:
   ```bash
   make deploy LOCATION=toronto VERSION=v1.1.0
   ```

4. Continue rollout only after the canary location remains healthy.

## Rollback

Rollback one location:

```bash
make rollback LOCATION=vancouver
```

This restores the version stored in `configs/state/vancouver.previous`.

## Teardown

Remove the stack:

```bash
make teardown
```

## Tradeoffs

### Optimized for

- local runnability
- clear operator workflow
- explicit per-location control
- fast reviewer setup
- readable documentation

### Shortcuts taken

- Docker Compose instead of a cluster orchestrator
- local state files instead of a deployment controller
- simulated GPU metrics instead of real hardware telemetry
- location-based rollout instead of weighted traffic shifting

### Production changes

In production, I would likely replace:

- Docker Compose with Kubernetes or Nomad
- local env files with Git-managed deployment configuration
- manual validation with alerts and rollout policy gates
- local rollback scripts with controller-driven deployment history

The local design keeps the operational workflows executable while remaining simple and easy to review.