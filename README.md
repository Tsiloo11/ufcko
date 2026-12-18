# UFC Knockout Probability Simulator

![CI](https://github.com/Tsiloo11/ufcko/actions/workflows/ci.yml/badge.svg)
![CI Website](https://github.com/Tsiloo11/ufcko/actions/workflows/ci-website.yml/badge.svg)

A containerized C application that calculates the knockout (KO/TKO) probability in a 5-round UFC fight using exponential stamina/chin decay and a logistic S-curve. Built with a full DevOps pipeline covering multi-stage Docker builds, automated C and shell testing, Kubernetes orchestration, a Python/HTML web interface, and GitHub Actions CI/CD.

---

## How the Math Works

Given a striker's **Power** (`1–100`), an opponent's **Chin** (`1–100`), and the **Round** (`1–5`), `fight_sim.c` models fatigue and cumulative damage across rounds:

1. **Exponential Stamina Decay:** Fighters lose 6% explosive power per round:
   `effective_power = power * (0.94 ^ (round - 1))`
2. **Exponential Chin Degradation:** Cumulative strikes weaken chin durability by 4% per round:
   `effective_chin = chin * (0.96 ^ (round - 1))`
3. **Logistic S-Curve:** Maps the power-vs-chin differential to a realistic probability clamped between `1.0%` and `99.0%`:
   `ko_prob = 100 / (1 + exp(-(effective_power - effective_chin) / 14.0))`

### Fight Verdicts
| KO Probability | Verdict |
| :--- | :--- |
| `>= 75.0%` | `HIGH KO/TKO FINISH` |
| `50.0% – 74.9%` | `TKO LIKELY` |
| `30.0% – 49.9%` | `DECISION / GRAPPLE HEAVY` |
| `< 30.0%` | `UPSET / CHIN HOLDS` |

---

## Repository Structure

| File | Purpose |
| :--- | :--- |
| `fight_sim.c` | Core C program with strict input validation, exponential/logistic KO math, and 7 built-in unit tests (`--test`). |
| `Dockerfile` | Multi-stage build (`alpine:3.20` -> `scratch`) producing a minimal static binary running as non-root (`65534:65534`). |
| `.dockerignore` | Excludes non-build files from the Docker build context. |
| `test.sh` | Automated test suite verifying the 7 C unit tests, valid fight scenarios, and invalid input exit codes (`1` and `2`). |
| `Job.yaml` | Kubernetes `Job` that runs a valid UFC simulation (`95 50 1`) and completes successfully. |
| `Job-bad.yaml` | Kubernetes `Job` that passes invalid input (`abc 70 3`) to verify non-zero failure handling. |
| `CronJob.yaml` | Kubernetes `CronJob` that runs scheduled fight simulations (`88 72 3`) every 10 minutes. |
| `server.py` | Lightweight Python HTTP server that serves `index.html`, runs `fight-sim:1.0` via Docker, and exposes `/health` and `/metrics`. |
| `index.html` | Styled dark-mode web interface with quick-fill UFC matchup presets. |
| `test-web.sh` | Automated `curl` test suite verifying the homepage, `/calculate` API, error handling, `/metrics`, and `/health`. |
| `.github/workflows/ci.yml` | GitHub Actions pipeline for Dockerfile linting, building, `test.sh`, and Kubernetes verification on Minikube. |
| `.github/workflows/ci-website.yml` | GitHub Actions pipeline that starts `server.py` and runs `test-web.sh`. |

---

## Prerequisites

- **Docker Desktop** (with Kubernetes or Minikube)
- **Python 3.10+**
- **Git Bash** (on Windows) or any POSIX shell (`sh`)

---

## 1. Build & Run with Docker

Build the multi-stage image:
```bash
docker build -t fight-sim:1.0 .
```

Run a fight simulation (`<power 1-100> <chin 1-100> <round 1-5>`):
```bash
docker run --rm fight-sim:1.0 95 50 1
# Output: Power: 95 | Chin: 50 | Round: 1 -> KO Chance: 96.1% (HIGH KO/TKO FINISH)
```

Run the 7 built-in C unit tests:
```bash
docker run --rm fight-sim:1.0 --test
```

Run the full automated container test suite:
```bash
sh test.sh
```

---

## 2. Run on Kubernetes

Run the valid simulation `Job`:
```bash
kubectl apply -f Job.yaml
kubectl wait --for=condition=complete job/fight-sim-job --timeout=60s
kubectl logs job/fight-sim-job
```

Run the invalid-input `Job` (expected to fail cleanly):
```bash
kubectl apply -f Job-bad.yaml
kubectl wait --for=condition=failed job/fight-sim-bad-job --timeout=60s
kubectl logs job/fight-sim-bad-job
```

Deploy and manually trigger the scheduled `CronJob`:
```bash
kubectl apply -f CronJob.yaml
kubectl create job fight-sim-manual --from=cronjob/fight-sim-cron
kubectl wait --for=condition=complete job/fight-sim-manual --timeout=60s
kubectl logs job/fight-sim-manual
```

---

## 3. Run the Web Interface

Start the local Python server:
```bash
HOST=127.0.0.1 python server.py
```

Open `http://127.0.0.1:8000` in your browser to use the simulator (or check `/health` and `/metrics`).

In a second terminal, run the automated web test suite:
```bash
sh test-web.sh [http://127.0.0.1:8000](http://127.0.0.1:8000)
```

---

## 4. CI/CD Pipelines

Every push and pull request to `main` automatically triggers two GitHub Actions workflows:
1. **CI (`ci.yml`):** Lints `Dockerfile` with Hadolint, builds `fight-sim:1.0`, runs `test.sh`, spins up Minikube, and validates `Job.yaml`, `Job-bad.yaml`, and `CronJob.yaml`.
2. **CI Website (`ci-website.yml`):** Builds `fight-sim:1.0`, launches `server.py`, and verifies all HTTP endpoints using `test-web.sh`.

---

## AI Assistance Disclosure

AI tools were used in an advisory capacity for non-core support tasks, including troubleshooting Windows/WSL and Docker Desktop environment issues, refining CSS styling for the HTML interface, brainstorming edge-case inputs for the test scripts, and structuring/formatting this documentation. All architecture decisions, local builds, Kubernetes verifications, and final code reviews were performed and tested independently.