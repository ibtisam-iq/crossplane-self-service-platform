# Prometheus

**In one sentence:** Prometheus collects numbers from running programs, stores them over time and raises an alert when a rule is broken.

## Why it exists

`kubectl get` shows the state now. It does not show how long something has been failing. Prometheus keeps the history and checks rules against it all the time.

## How it works

```mermaid
flowchart LR
    XP["Crossplane pods<br/><i>metrics port</i>"]
    PROM["Prometheus"]
    PM["PodMonitor<br/><i>which pods to read</i>"]
    RULE["PrometheusRule<br/><i>when to alert</i>"]
    GRAF["Grafana<br/><i>graphs</i>"]

    PROM -- "reads" --> XP
    PM --> PROM
    RULE --> PROM
    GRAF -- "queries" --> PROM

    style PROM fill:#e6813a,color:#fff,stroke:#e6813a
    style XP fill:#1f5fce,color:#fff,stroke:#1f5fce
```

- A **metric** is a named number, such as `crossplane_managed_resource_ready`.
- A **PodMonitor** tells Prometheus which pods to read.
- A **PrometheusRule** holds the alert rules.
- **Grafana** draws graphs from Prometheus data.

## In this platform

- It watches Crossplane, its providers and its functions: five pods in total.
- Two alerts are loaded from [alerts.yaml](../../platform/observability/alerts.yaml): a Helm release or kcp object is not ready for 10 minutes, or Crossplane keeps failing to process a request.
- The Helm chart ignores rules without its own label by default. A setting in [gitops-observability.yaml](../../platform/operators/gitops-observability.yaml) turns that off.

## Limits here

Alertmanager is off to save memory, so an alert shows in Prometheus but nobody gets a message. Data is kept for 6 hours. The databases and the VMs are not monitored.

A `Postgres` that is only not ready, without an error, raises no alert. Neither alert has been tested by causing a failure.

## Read more

- [Prometheus overview](https://prometheus.io/docs/introduction/overview/)
- [Prometheus Operator](https://prometheus-operator.dev/docs/getting-started/introduction/)
- [Stage 11 of the guide](../guide/11-monitoring.md)
