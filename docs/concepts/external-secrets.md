# External Secrets Operator

**In one sentence:** External Secrets Operator (ESO) copies secrets from a store such as OpenBao into Kubernetes Secrets, and keeps them up to date.

## Why it exists

Apps and operators on Kubernetes know how to read a Secret. They do not know how to log in to OpenBao. ESO does that part, so nothing else has to.

## How it works

```mermaid
flowchart LR
    BAO[("OpenBao<br/><i>tenants/team-a/orders</i>")]
    ESO["External Secrets<br/>Operator"]
    SS["SecretStore<br/><i>where, and as whom</i>"]
    ES["ExternalSecret<br/><i>what to copy</i>"]
    SEC["Secret<br/><i>orders-credentials</i>"]

    BAO -- "every minute" --> ESO --> SEC
    SS --> ESO
    ES --> ESO

    style BAO fill:#9c6bde,color:#fff,stroke:#9c6bde
    style ESO fill:#1f5fce,color:#fff,stroke:#1f5fce
    style SEC fill:#3fb27f,color:#fff,stroke:#3fb27f
```

- A **SecretStore** says which store to use and which identity logs in.
- An **ExternalSecret** says which value to copy, and into which Secret. It holds a path, never a password, so it is safe in Git.

## In this platform

- Every tenant gets its own SecretStore, so a team logs in as itself and cannot read another team's folder ([D-41](../decisions/04-security.md#d-41-one-secretstore-per-tenant)).
- The `Postgres` API creates the ExternalSecret. The team never writes one.
- ESO connects with its Vault provider, because OpenBao keeps Vault's API.

## Limits here

A new password arrives at the next refresh, within a minute. The rotation script asks for a refresh at once.

## Read more

- [External Secrets Operator documentation](https://external-secrets.io/latest/)
- [The Vault provider](https://external-secrets.io/latest/provider/hashicorp-vault/)
- [Stage 4 of the guide](../guide/04-openbao.md)
