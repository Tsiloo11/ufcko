# UFC Knockout Probability Simulator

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
| `test.sh` | Automated test suite verifying the 7 C unit tests, valid fight scenarios, and invalid input exit codes (`1` and `2`). |
| `Job.yaml` | Kubernetes `Job` that runs a valid UFC simulation (`95 50 1`) and completes successfully. |
| `Job-bad.yaml` | Kubernetes `Job` that passes invalid input (`abc 70 3`) to verify non-zero failure handling. |
| `CronJob.yaml` | Kubernetes `CronJob` that runs scheduled fight simulations every 10 minutes. |
| `server.py` | Lightweight Python HTTP server that serves `index.html`, executes `fight-sim:1.0` via Docker, and exposes `/metrics`. |
| `index.html` | Styled web interface for running live fight simulations in the browser. |
| `test-web.sh` | Automated `curl` test suite verifying the homepage, `/calculate` API, error handling, and `/metrics`. |
| `.github/workflows/ci.yml` | GitHub Actions pipeline for Dockerfile linting, building, `test.sh`, and Kubernetes verification on Minikube. |
| `.github/workflows/ci-website.yml` | GitHub Actions pipeline that starts `server.py` and runs `test-web.sh`. |

---

## Prerequisites

- **Docker Desktop** (with Kubernetes enabled)
- **Python 3.10+**
- **Git Bash** (on Windows) or any POSIX shell (`sh`)

---

## 1. Build & Run with Docker

Build the multi-stage image:
```bash
docker build -t fight-sim:1.0 .

---

## AI Assistance Disclosure

AI tools were used in an advisory capacity for non-core support tasks, including troubleshooting Windows/WSL and Docker Desktop environment issues, refining CSS styling for the HTML interface, brainstorming edge-case inputs for the test scripts, and structuring/formatting this documentation. All architecture decisions, local builds, Kubernetes verifications, and final code reviews were performed and tested independently.
