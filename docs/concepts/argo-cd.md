# Argo CD

**In one sentence:** Argo CD watches a Git repository and makes the cluster match it.

## Why it exists

With `kubectl apply`, nobody can say later who changed what, or whether the cluster still matches the files. With GitOps, Git is the only place where changes are made. Every change is a commit with an author, and undoing it is another commit.

## How it works

```mermaid
flowchart LR
    DEV(["Team<br/><i>commits a file</i>"])
    GIT[("Git")]
    ARGO["Argo CD"]
    K8S["Cluster"]

    DEV --> GIT -- "read every few minutes" --> ARGO -- "applies the difference" --> K8S
    ARGO -. "undoes a change by hand" .-> K8S

    style ARGO fill:#e6813a,color:#fff,stroke:#e6813a
    style K8S fill:#3fb27f,color:#fff,stroke:#3fb27f
```

- An **Application** connects one folder in Git to one cluster.
- **Synced** means that the cluster matches Git. **Healthy** means that the objects work.
- **Self-heal** undoes changes made by hand.
- **Prune** deletes objects whose file was removed from Git.

## In this platform

- There are two Applications, in [gitops/applications.yaml](../../gitops/applications.yaml). `platform-apis` follows `apis/` and prunes. `tenants` follows `examples/` and does not, so a deleted file never deletes a database ([D-20](../decisions/02-architecture.md#d-20-two-argo-cd-applications-with-different-deletion-rules)).
- Argo CD does not know the platform's own kinds. A short script in [gitops-observability.yaml](../../platform/operators/gitops-observability.yaml) tells it when a `Tenant`, `Postgres` or `VirtualMachine` is healthy.
- Argo CD applies the request, and Crossplane builds the rest. Each repairs only what it owns.

## Limits here

The tools in `platform/` are applied by hand, not by Argo CD. Both Applications use the `default` project, which allows every kind in every namespace. Production would restrict each team with an AppProject.

## Read more

- [Argo CD documentation](https://argo-cd.readthedocs.io/en/stable/)
- [Automatic sync, prune and self-heal](https://argo-cd.readthedocs.io/en/stable/user-guide/auto_sync/)
- [Using Crossplane with Argo CD](https://docs.crossplane.io/latest/guides/crossplane-with-argo-cd/)
- [Stage 10 of the guide](../guide/10-gitops.md)
