<p align="center">
  <img src="docs/logo.png" alt="EverAI API" width="120">
</p>

# EverAI API Helm Chart

Production-ready Helm chart for deploying a stateless REST API on Kubernetes with comprehensive security hardening, autoscaling, monitoring, and multi-environment support.

## Overview

The `everai-api` chart deploys and manages all Kubernetes resources needed for the EverAI REST API service:

- **Deployment** with health probes, rolling updates, and security contexts
- **Service** (ClusterIP) for internal routing
- **Ingress** (nginx) or **HTTPRoute** (Gateway API) for external access
- **HorizontalPodAutoscaler** with CPU/memory targets and conservative scale-down
- **PodDisruptionBudget** for high availability during disruptions
- **NetworkPolicy** restricting ingress/egress traffic
- **ServiceMonitor** and **PrometheusRule** for Prometheus Operator integration

## Prerequisites

| Component | Required | Notes |
|-----------|----------|-------|
| Kubernetes | >= 1.25 | Required |
| Helm | >= 3.x | Required |
| cert-manager | Optional | Required for TLS in production |
| Prometheus Operator | Optional | Required for ServiceMonitor / PrometheusRule |
| Gateway API CRDs | Optional | Required if using HTTPRoute instead of Ingress |

## Quick Start

```bash
# Non-production (uses values.yaml defaults)
helm install everai-api ./everai-api -n dev --create-namespace

# Production (with overlay)
helm install everai-api ./everai-api -f environments/production.yaml -n production --create-namespace
```

## Multi-Environment Architecture

The chart uses a **values overlay** pattern: `values.yaml` provides non-production defaults, and `environments/production.yaml` overrides specific values for production. Environment-specific overlays live in the `environments/` directory, keeping the chart itself clean and packageable as an artifact.

| Feature | Non-Production | Production |
|---------|---------------|------------|
| Replicas | 2 (fixed) | 3 min, 10 max (HPA) |
| CPU requests / limits | 100m / 250m | 250m / 1000m |
| Memory requests / limits | 128Mi / 256Mi | 256Mi / 512Mi |
| HPA | Disabled | Enabled (CPU 75%, Memory 80%) |
| PDB | Disabled | Enabled (minAvailable: 2) |
| TLS | Disabled | Enabled (cert-manager + Let's Encrypt) |
| Rate Limiting | Disabled | Enabled (100 req/min) |
| Monitoring | Disabled | Enabled (ServiceMonitor + PrometheusRule) |
| Topology Spread | None | Spread across AZs |
| Pod Anti-Affinity | None | Prefer different nodes |
| Domain | `api.everai.local` | `api.everai.com` |

## Installation

### Non-Production

```bash
helm install everai-api ./everai-api \
  --namespace dev \
  --create-namespace
```

This deploys 2 replicas with basic Ingress, no TLS, no autoscaling, and lower resource limits — suitable for development and staging.

### Production

```bash
helm install everai-api ./everai-api \
  -f environments/production.yaml \
  --namespace production \
  --create-namespace
```

Production adds HPA (3–10 replicas), PDB, TLS via cert-manager, rate limiting, topology spread constraints, pod anti-affinity, and Prometheus monitoring.

### Upgrading

```bash
helm upgrade everai-api ./everai-api \
  -f environments/production.yaml \
  --namespace production
```

## Configuration Reference

### Image

| Parameter | Description | Default |
|-----------|-------------|---------|
| `image.repository` | Container image repository | `everai/api` |
| `image.pullPolicy` | Image pull policy | `IfNotPresent` |
| `image.tag` | Image tag (defaults to Chart appVersion if empty) | `""` |
| `imagePullSecrets` | Docker registry secrets | `[]` |

### Environment Variables

| Parameter | Description | Default |
|-----------|-------------|---------|
| `env.LISTEN_HOST` | Host address the API binds to | `0.0.0.0` |
| `env.LISTEN_PORT` | Port the API listens on | `8080` |

All key-value pairs under `env` are injected as container environment variables.

### Service Account

| Parameter | Description | Default |
|-----------|-------------|---------|
| `serviceAccount.create` | Create a dedicated ServiceAccount | `true` |
| `serviceAccount.automount` | Auto-mount API token into pods | `false` |
| `serviceAccount.annotations` | Additional annotations | `{}` |
| `serviceAccount.name` | Override ServiceAccount name | `""` |

### Security

| Parameter | Description | Default |
|-----------|-------------|---------|
| `podSecurityContext.runAsNonRoot` | Enforce non-root execution | `true` |
| `podSecurityContext.runAsUser` | UID for the container process | `65534` |
| `podSecurityContext.runAsGroup` | GID for the container process | `65534` |
| `podSecurityContext.fsGroup` | Filesystem group | `65534` |
| `podSecurityContext.seccompProfile.type` | Seccomp profile | `RuntimeDefault` |
| `securityContext.allowPrivilegeEscalation` | Prevent privilege escalation | `false` |
| `securityContext.readOnlyRootFilesystem` | Mount root filesystem read-only | `true` |
| `securityContext.capabilities.drop` | Linux capabilities to drop | `[ALL]` |

### Service

| Parameter | Description | Default |
|-----------|-------------|---------|
| `service.type` | Kubernetes service type | `ClusterIP` |
| `service.port` | Service port (external) | `80` |
| `service.targetPort` | Container port (must match `env.LISTEN_PORT`) | `8080` |

### Ingress

| Parameter | Description | Default |
|-----------|-------------|---------|
| `ingress.enabled` | Enable Ingress resource | `true` |
| `ingress.className` | Ingress class (e.g., `nginx`, `traefik`) | `nginx` |
| `ingress.annotations` | Ingress annotations (TLS, rate limiting, etc.) | `{}` |
| `ingress.hosts` | List of hosts with paths | `[{host: api.everai.local, paths: [{path: /, pathType: Prefix}]}]` |
| `ingress.tls` | TLS configuration | `[]` |

### HTTPRoute (Gateway API)

| Parameter | Description | Default |
|-----------|-------------|---------|
| `httpRoute.enabled` | Enable HTTPRoute (alternative to Ingress) | `false` |
| `httpRoute.parentRefs` | Gateway references | `[{name: main-gateway, namespace: gateway-system}]` |
| `httpRoute.hostnames` | Route hostnames | `[api.everai.local]` |
| `httpRoute.rules` | Routing rules | Path prefix `/` |

### Resources

| Parameter | Description | Default |
|-----------|-------------|---------|
| `resources.requests.cpu` | CPU request (guaranteed) | `100m` |
| `resources.requests.memory` | Memory request (guaranteed) | `128Mi` |
| `resources.limits.cpu` | CPU limit (maximum) | `250m` |
| `resources.limits.memory` | Memory limit (OOM threshold) | `256Mi` |

### Autoscaling

| Parameter | Description | Default |
|-----------|-------------|---------|
| `autoscaling.enabled` | Enable HPA | `false` |
| `autoscaling.minReplicas` | Minimum replica count | `2` |
| `autoscaling.maxReplicas` | Maximum replica count | `10` |
| `autoscaling.targetCPUUtilizationPercentage` | CPU target for scaling | `75` |
| `autoscaling.targetMemoryUtilizationPercentage` | Memory target for scaling | `80` |
| `autoscaling.behavior` | Scale-up/down policies | See values.yaml |

### Pod Disruption Budget

| Parameter | Description | Default |
|-----------|-------------|---------|
| `pdb.enabled` | Enable PDB | `false` |
| `pdb.minAvailable` | Minimum available pods during disruptions | `1` |

### Network Policy

| Parameter | Description | Default |
|-----------|-------------|---------|
| `networkPolicy.enabled` | Enable NetworkPolicy | `true` |
| `networkPolicy.extraEgressRules` | Additional egress rules (e.g., database access) | `[]` |

### Health Checks

| Parameter | Description | Default |
|-----------|-------------|---------|
| `healthCheck.path` | Health endpoint path | `/health` |
| `healthCheck.liveness.*` | Liveness probe timing | 10s delay, 15s period |
| `healthCheck.readiness.*` | Readiness probe timing | 5s delay, 10s period |
| `healthCheck.startup.*` | Startup probe timing | 2s period, 30 failures |

### Deployment Strategy

| Parameter | Description | Default |
|-----------|-------------|---------|
| `strategy.type` | Deployment strategy | `RollingUpdate` |
| `strategy.rollingUpdate.maxSurge` | Max extra pods during update | `1` |
| `strategy.rollingUpdate.maxUnavailable` | Max unavailable pods during update | `0` |

### Monitoring

| Parameter | Description | Default |
|-----------|-------------|---------|
| `monitoring.serviceMonitor.enabled` | Create ServiceMonitor for Prometheus | `false` |
| `monitoring.serviceMonitor.interval` | Scrape interval | `30s` |
| `monitoring.serviceMonitor.path` | Metrics endpoint path | `/metrics` |
| `monitoring.prometheusRule.enabled` | Create PrometheusRule with alerts | `false` |

### Scheduling

| Parameter | Description | Default |
|-----------|-------------|---------|
| `topologySpreadConstraints` | Topology spread constraints | `[]` |
| `affinity` | Pod affinity/anti-affinity rules | `{}` |
| `nodeSelector` | Node selector labels | `{}` |
| `tolerations` | Pod tolerations | `[]` |

## Security

The chart implements defense-in-depth with multiple security layers:

1. **Non-root execution** — Pods run as UID 65534 (`nobody`), preventing root access inside the container.
2. **Read-only root filesystem** — The container filesystem is mounted read-only, preventing binary planting or config tampering.
3. **Drop ALL capabilities** — All Linux capabilities are dropped, minimizing the kernel attack surface.
4. **No privilege escalation** — `allowPrivilegeEscalation: false` prevents setuid/setgid exploitation.
5. **Seccomp profile** — `RuntimeDefault` seccomp profile restricts available syscalls.
6. **ServiceAccount token not mounted** — `automount: false` prevents the Kubernetes API token from being available inside the pod, mitigating credential theft.
7. **NetworkPolicy** — Ingress is restricted to the container port only. Egress allows only DNS (port 53) plus any explicitly configured extra rules.

## Health Checks

Three probes ensure application reliability:

| Probe | Purpose | Behavior |
|-------|---------|----------|
| **Startup** | Waits for initial readiness | Checks every 2s, allows up to 30 failures (60s total). Prevents liveness/readiness from killing a slow-starting pod. |
| **Readiness** | Controls traffic routing | Checks every 10s. Failing pods are removed from Service endpoints — no traffic until healthy. |
| **Liveness** | Detects deadlocks | Checks every 15s. Failing pods are restarted by the kubelet after 3 consecutive failures. |

All probes target the same `/health` endpoint on the configured `LISTEN_PORT`.

## Monitoring & Alerting

When `monitoring.serviceMonitor.enabled` is `true`, a **ServiceMonitor** is created for automatic Prometheus discovery. Metrics are scraped from the `/metrics` endpoint.

When `monitoring.prometheusRule.enabled` is `true`, the following **PrometheusRule** alerts are deployed:

| Alert | Severity | Description |
|-------|----------|-------------|
| `PodCrashLooping` | Critical | Pod restart rate > 0 over 5 minutes |
| `PodNotReady` | Warning | Pod not ready for more than 5 minutes |
| `HPAMaxedOut` | Warning | HPA at max replicas for 10+ minutes |
| `HighErrorRate` | Critical | More than 5% of requests returning 5xx |
| `HighCPUUsage` | Warning | Average CPU usage above 80% for 10+ minutes |

## Networking

### Ingress (nginx)

Enabled by default using `nginx` IngressClass. In production, annotations configure cert-manager TLS and rate limiting.

### HTTPRoute (Gateway API)

An alternative to Ingress for clusters using the Gateway API. Enable with `httpRoute.enabled: true` and configure `parentRefs` to point to your Gateway resource. Ingress and HTTPRoute can coexist but typically only one should be enabled.

### NetworkPolicy

When enabled, the NetworkPolicy:
- **Ingress**: Allows TCP traffic only to the container port from any source
- **Egress**: Allows only DNS (UDP/TCP port 53) by default. Use `extraEgressRules` to add access to databases or external services

## Autoscaling

The HPA uses both CPU (75%) and memory (80%) utilization targets with asymmetric scaling behavior:

- **Scale-up**: Fast — 30s stabilization window, adds up to 2 pods per 60s period
- **Scale-down**: Conservative — 300s stabilization window, removes only 1 pod per 60s period

This prevents flapping: the system scales up quickly under load but waits before scaling down to confirm the load has truly subsided.

## CI/CD

The GitHub Actions pipeline (`.github/workflows/lint-test.yaml`) runs on every push and PR to `main` that modifies `everai-api/` or `environments/`:

1. **Helm lint** — Validates chart structure for both default and production values
2. **Template render** — Generates manifests to catch template errors
3. **kubeconform** — Validates rendered manifests against Kubernetes API schemas (skips CRDs: ServiceMonitor, PrometheusRule)

## Deploying at Scale

### GitOps with ArgoCD or Flux

Replace manual `helm install` commands with a GitOps workflow. Store environment-specific Helm values in Git and let ArgoCD synchronize cluster state, automatically applying changes across `dev`, `staging`, and `prod` clusters.

### Multi-Region & Global Load Balancing

Deploy identical Kubernetes clusters across regions (e.g., AWS us-east-1 and eu-west-1). Use **ExternalDNS** with Route53 or Cloudflare for dynamic DNS records, and place a global CDN/WAF or cloud load balancer (AWS Global Accelerator) in front for geo-routing.

### Service Mesh (Istio or Linkerd)

A service mesh enables canary deployments (e.g., route 5% of traffic to a new version), enforces mutual TLS (mTLS) for pod-to-pod communication, and provides advanced observability beyond what ServiceMonitor offers.

### Cluster Auto-Scaling

Pair the HPA with **Karpenter** or **Cluster Autoscaler** to ensure node capacity matches pod demand. While HPA scales pods horizontally, Karpenter provisions new nodes when compute resources are exhausted.

## Development

```bash
# Lint the chart
helm lint everai-api/

# Lint with production values
helm lint everai-api/ -f environments/production.yaml

# Render templates (dry-run)
helm template test everai-api/

# Render production templates
helm template test everai-api/ -f environments/production.yaml

# Install (non-production)
helm install everai-api everai-api/ -n dev --create-namespace

# Install (production)
helm install everai-api everai-api/ -f environments/production.yaml -n production --create-namespace

# Run Helm tests
helm test everai-api -n <namespace>

# Validate with kubeconform
helm template test everai-api/ | kubeconform -strict -summary -skip ServiceMonitor,PrometheusRule
```
