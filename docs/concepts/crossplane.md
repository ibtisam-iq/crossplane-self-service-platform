# Crossplane

**In one sentence:** Crossplane lets you add your own kinds to Kubernetes and decide what gets built when someone uses them.

## Why it exists

A database for a team needs many objects: a Secret, a database cluster, storage, network rules. Without a platform, each team copies that YAML and changes it a little. With Crossplane, the platform team writes it once, and teams see only a short request such as `kind: Postgres`.

## How it works

```mermaid
flowchart LR
    XRD["XRD<br/><i>what a team may write</i>"]
    REQ(["Request<br/><i>kind: Postgres</i>"])
    XP["Crossplane"]
    COMP["Composition<br/><i>what gets built</i>"]
    OUT["Objects in the cluster<br/><i>ExternalSecret, database Cluster</i>"]

    XRD -- "checks" --> REQ --> XP --> OUT
    COMP --> XP
    XP -. "repairs a change by hand" .-> OUT

    style XP fill:#1f5fce,color:#fff,stroke:#1f5fce
    style OUT fill:#3fb27f,color:#fff,stroke:#3fb27f
```

- An **XRD** (CompositeResourceDefinition) creates the new kind and its rules. The API server refuses a request that breaks them.
- A **Composition** is the recipe. It turns one request into the real objects.
- A **function** is one step of the recipe. Here one step fills in the templates, and the next decides whether the request is ready.
- A **provider** connects Crossplane to something outside its own cluster API, such as Helm or a cloud. Each object of a provider's kind is called a **managed resource**.
- A **provider config** tells a provider where to connect and with which credentials.

Two columns appear on every request. `SYNCED` means that the last attempt to apply it worked. `READY` means that the result can be used.

## In this platform

- It serves three APIs: `Tenant`, `Postgres` and `VirtualMachine`, all in [apis/](../../apis/).
- `provider-helm` installs the other tools from [platform/operators/](../../platform/operators/).
- `provider-kubernetes` creates the kcp workspaces.
- Crossplane v2 creates ordinary Kubernetes objects without a provider. It needs permission for each kind, which [rbac.yaml](../../platform/rbac/rbac.yaml) grants.

## Limits here

Both providers have `cluster-admin`. On a shared platform, each would get only the kinds it manages ([D-46](../decisions/04-security.md#d-46-providers-run-as-cluster-admin)).

## Read more

- [Crossplane documentation](https://docs.crossplane.io/latest/)
- [Composite Resource Definitions](https://docs.crossplane.io/latest/composition/composite-resource-definitions/) and [Compositions](https://docs.crossplane.io/latest/composition/compositions/)
- [Stage 2 of the guide](../guide/02-crossplane.md)
