# CloudNativePG

**In one sentence:** CloudNativePG is an operator that runs PostgreSQL on Kubernetes.

## Why it exists

Starting a PostgreSQL pod is easy. Running one is not: someone has to create users, keep the data disk, change passwords, add a standby and replace a failed server. An **operator** is a program that does this work. You describe the database you want, and it keeps the database that way.

## How it works

```mermaid
flowchart LR
    C["Cluster<br/><i>the description</i>"]
    OP["CloudNativePG<br/>operator"]
    POD["Pod<br/><i>orders-1</i>"]
    DISK[("Disk<br/><i>1Gi</i>")]
    SVC["Service<br/><i>orders-rw</i>"]
    SEC["Secret<br/><i>orders-credentials</i>"]
    APP(["App"])

    C --> OP --> POD --> DISK
    SEC -- "password" --> OP
    APP --> SVC --> POD

    style OP fill:#1f5fce,color:#fff,stroke:#1f5fce
    style POD fill:#3fb27f,color:#fff,stroke:#3fb27f
```

- A **Cluster** describes one PostgreSQL installation. It is not a Kubernetes cluster.
- `orders-rw` is the Service for reading and writing. It always points to the primary server.
- A **managed role** is a database user whose password follows a Secret. When the Secret changes, the operator changes the password in PostgreSQL.

## In this platform

- A team writes `kind: Postgres` and never sees the `Cluster`. The [Composition](../../apis/postgres/composition.yaml) creates it.
- The managed role is what makes a password change work without downtime ([D-16](../decisions/02-architecture.md#d-16-one-secret-three-readers-and-rotation-through-the-database-operator)).
- The operator must reach each database pod on port 8000, so every tenant has a network rule that allows it.

## Limits here

There is one server per database: no standby and no backups. If its pod stops, the database is unavailable until Kubernetes starts it again. Production needs at least one standby and tested restores.

## Read more

- [CloudNativePG documentation](https://cloudnative-pg.io/docs/)
- [Managing roles and passwords](https://cloudnative-pg.io/documentation/current/declarative_role_management/)
- [Stage 6 of the guide](../guide/06-postgres.md)
