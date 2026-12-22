# Reloader

**In one sentence:** Reloader restarts an app when a Secret or ConfigMap it uses has changed.

## Why it exists

A pod reads its environment variables once, when it starts. If the Secret behind them changes later, the pod keeps the old value until it is replaced. Someone has to notice and restart it. Reloader does that.

## How it works

```mermaid
flowchart LR
    SEC["Secret changes"] --> REL["Reloader"] --> DEP["Deployment<br/><i>rolling update</i>"] --> POD["New pods<br/><i>read the new value</i>"]

    style REL fill:#1f5fce,color:#fff,stroke:#1f5fce
    style POD fill:#3fb27f,color:#fff,stroke:#3fb27f
```

A Deployment opts in with an annotation that names the Secret:

```yaml
metadata:
  annotations:
    secret.reloader.stakater.com/reload: orders-credentials
```

Reloader only starts the update. Kubernetes replaces the pods by the Deployment's own rules, so `maxUnavailable: 0` and a readiness probe are what prevent downtime.

## In this platform

- The [inventory app](../../examples/team-a/app.yaml) uses it for its database password.
- Reloader is set to record a restart as an annotation. Its default adds an environment variable, which Argo CD would report as an unwanted change.

## Limits here

Reloader does not know whether the database already accepts the new password. The app's init container waits for that ([D-52](../decisions/05-implementation.md#d-52-an-init-container-waits-until-the-password-works)).

## Read more

- [Reloader on GitHub](https://github.com/stakater/Reloader)
- [Stage 7 of the guide](../guide/07-app-and-rotation.md)
