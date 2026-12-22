# kcp

**In one sentence:** kcp is a Kubernetes API server without nodes or pods, divided into workspaces that each look like their own cluster.

## Why it exists

Namespaces share one API. If one team needs a new kind, every team sees it, and all teams depend on the same version. Giving every team a real cluster solves that but costs a lot. A kcp **workspace** is in between: its own API, without its own machines.

## How it works

```mermaid
flowchart LR
    subgraph KCP["kcp"]
        P["Workspace producers<br/><i>APIExport: Postgres</i>"]
        A["Workspace team-a<br/><i>APIBinding</i>"]
        B["Workspace team-b<br/><i>no binding</i>"]
    end
    XP["Crossplane"]

    XP -- "creates" --> A
    XP -- "creates" --> B
    A -- "uses the API of" --> P

    style XP fill:#1f5fce,color:#fff,stroke:#1f5fce
    style P fill:#9c6bde,color:#fff,stroke:#9c6bde
    style A fill:#3fb27f,color:#fff,stroke:#3fb27f
```

- A **workspace** is an isolated API with its own objects and kinds.
- An **APIExport** offers an API to other workspaces.
- An **APIBinding** accepts that offer inside one workspace.

## In this platform

- kcp runs as one process on the VM, beside the cluster and not inside it.
- Every `Tenant` gets a workspace. Crossplane creates it through `provider-kubernetes`, with kcp as a second target.
- [publish-api.sh](../../platform/kcp/publish-api.sh) offers the `Postgres` API to one team.

## Limits here

A `Postgres` created in a workspace is stored, and no database is built. kcp has no controllers for it. A component named api-syncagent would carry the request to the cluster; this project leaves it out ([D-06](../decisions/01-scope.md#d-06-kcp-without-api-syncagent)).

Teams have no login for their workspace yet: every test used the admin credentials. Crossplane uses them too. Production would give it a limited identity.

## Read more

- [kcp documentation](https://docs.kcp.io/kcp/latest/)
- [Workspaces](https://docs.kcp.io/kcp/latest/concepts/workspaces/) and [exporting APIs](https://docs.kcp.io/kcp/latest/concepts/apis/)
- [Stage 9 of the guide](../guide/09-kcp.md)
