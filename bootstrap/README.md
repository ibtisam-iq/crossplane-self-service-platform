# bootstrap

What must exist before Crossplane can take over.

| File | What it does | Stage |
|---|---|---|
| [kind.yaml](kind.yaml) | Describes the one-node cluster, without a default network | [1](../docs/guide/01-cluster.md) |
| [secrets.sh](secrets.sh) | Creates a random OpenBao token in a Secret. It never reaches Git | [4](../docs/guide/04-openbao.md) |
