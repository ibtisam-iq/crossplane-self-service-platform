# OpenBao

**In one sentence:** OpenBao is a server that stores secrets and decides who may read each one.

## Why it exists

A password in Git is readable by everyone who can read the repository, and it stays in the history. A secret store keeps it in one place, checks every reader and keeps old versions. OpenBao is an open source fork of HashiCorp Vault and has the same API.

## How it works

```mermaid
flowchart LR
    SA(["ServiceAccount<br/><i>secrets-reader in team-a</i>"])
    BAO["OpenBao"]
    ROLE["Role tenant-team-a<br/><i>who may log in</i>"]
    POL["Policy tenant-team-a<br/><i>what they may read</i>"]
    A[("tenants/team-a/")]
    B[("tenants/team-b/")]

    SA -- "token, sent by External<br/>Secrets Operator" --> BAO --> ROLE --> POL
    POL -- "allowed" --> A
    POL -. "403" .-> B

    style BAO fill:#9c6bde,color:#fff,stroke:#9c6bde
    style A fill:#3fb27f,color:#fff,stroke:#3fb27f
```

- A **secrets engine** is a storage area. Here it is `tenants/`, which keeps versions of each value.
- An **auth method** is a way to log in. Here External Secrets Operator shows a token of the team's ServiceAccount, and OpenBao asks the cluster whether it is real.
- A **policy** lists the paths someone may read.
- A **role** connects a Kubernetes identity to a policy.

## In this platform

- Each team has one role and one policy, created by [setup.sh](../../platform/openbao/setup.sh).
- Passwords are written by [seed.sh](../../platform/openbao/seed.sh) and never pass through Git.
- A network policy lets only External Secrets Operator connect ([D-40](../decisions/04-security.md#d-40-a-network-policy-protects-openbao)).

## Limits here

OpenBao runs in **dev mode**: one server, no encryption on the network, and all data in memory. A restart empties it, which is why the guide has a page for [after a restart](../guide/after-a-restart.md). Production needs disk storage, TLS and a safe way to unseal it.

## Read more

- [OpenBao documentation](https://openbao.org/docs/)
- [Kubernetes login](https://openbao.org/docs/auth/kubernetes/) and [dev mode](https://openbao.org/docs/concepts/dev-server/)
- [Stage 4 of the guide](../guide/04-openbao.md)
