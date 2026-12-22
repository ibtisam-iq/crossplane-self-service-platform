# Crossplane self-service platform

[![render](https://github.com/ibtisam-iq/crossplane-self-service-platform/actions/workflows/render.yaml/badge.svg)](https://github.com/ibtisam-iq/crossplane-self-service-platform/actions/workflows/render.yaml)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-1.37-326CE5?logo=kubernetes&logoColor=white)](docs/guide/01-cluster.md)
[![Crossplane](https://img.shields.io/badge/Crossplane-2.5-1f5fce)](docs/guide/02-crossplane.md)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

A developer team commits about 10 lines of YAML and gets a PostgreSQL database or a virtual machine, inside its own isolated namespace. The platform team sets up the namespace and stores the first password. Everything else is automatic.

> [!IMPORTANT]
> This is a lab on one [iximiuz Labs](https://labs.iximiuz.com) VM, not production. [Limits](#limits) lists what is simplified.

```mermaid
flowchart LR
    DEV(["Developer team<br/><i>commits 10 lines of YAML</i>"])
    GIT[("Git<br/><i>this repository</i>")]
    ARGO["Argo CD<br/><i>applies the commit</i>"]
    XP["Crossplane<br/><i>builds what<br/>was requested</i>"]

    subgraph OUT["What the team gets, ready to use"]
        T["Tenant<br/><i>namespace, quota, network rules,<br/>access rules, kcp workspace</i>"]
        P["Postgres<br/><i>CloudNativePG database</i>"]
        V["VirtualMachine<br/><i>KubeVirt VM, SSH port open</i>"]
    end

    BAO[("OpenBao<br/><i>passwords</i>")]

    DEV --> GIT --> ARGO --> XP
    XP --> T
    XP --> P
    XP --> V
    BAO -- "External Secrets" --> P

    style XP fill:#1f5fce,color:#fff,stroke:#1f5fce
    style ARGO fill:#e6813a,color:#fff,stroke:#e6813a
    style T fill:#3fb27f,color:#fff,stroke:#3fb27f
    style P fill:#3fb27f,color:#fff,stroke:#3fb27f
    style V fill:#3fb27f,color:#fff,stroke:#3fb27f
    style BAO fill:#9c6bde,color:#fff,stroke:#9c6bde
```

This is the whole request for a database ([examples/team-a/orders-db.yaml](examples/team-a/orders-db.yaml)):

```yaml
apiVersion: platform.ibtisam-iq.com/v1alpha1
kind: Postgres
metadata:
  name: orders
  namespace: team-a
spec:
  parameters:
    size: small
    storage: 1Gi
```

## See it work

### 1. The platform

One node, the tools that Crossplane installed, the three APIs, and everything that one `Tenant` creates.

![Terminal: one node, six Helm releases, three APIs, two tenants and the objects of team-a](docs/images/demo-1-platform.gif)

### 2. A team orders a database

`team-b` has no database. Its commit arrives, Argo CD applies it, and PostgreSQL answers a query. Here the database was ready 15 seconds after the request reached the cluster.

![Terminal: a commit with nine lines of YAML becomes a running PostgreSQL database](docs/images/demo-2-order.gif)

The same order in Argo CD. The commit is at the top. Below it, one `Postgres` request (left) has become a password, a database cluster, a pod, storage and services (right).

![Argo CD: the tenants application is Synced and Healthy, and the orders request of team-b with every object created from it](docs/images/argocd-tenants.png)

### 3. A virtual machine and kcp

The VM's SSH port answers from inside the team's namespace, and each team has its own kcp workspace.

![Terminal: a running virtual machine, its open SSH port and the kcp workspaces](docs/images/demo-3-vm-kcp.gif)

### 4. The guarantees hold

Teams stay separated, manual changes are undone, and a password changes while the app keeps answering. "Exit code 28" means that a connection timed out. Here that is a pass: the traffic was blocked.

![Terminal: the isolation, drift and rotation scripts run one after the other](docs/images/demo-4-guarantees.gif)

*Cut from two real recordings: [parts 1 to 3](evidence/terminal/order.cast) and [part 4](evidence/terminal/stage-12.cast). Typing, waiting times, the prompt and the window frame are edited, the output is not. `k` is short for `kubectl`.*

| Test | Result | Script |
|---|---|---|
| Can one team reach another team or the password store? | 8 of 8 checks pass | [isolation.sh](demo/isolation.sh) |
| Someone deletes a team's network policy by hand | Restored after 1 second | [drift.sh](demo/drift.sh) |
| Someone raises a team's quota by hand | Reverted in under 1 second | [drift.sh](demo/drift.sh) |
| The database password changes while the app is in use | App on the new password in 5 seconds, 0 of 90 health checks failed | [rotate.sh](demo/rotate.sh) |

The health check runs a database query, once a second. These are timings from a single-node lab. The terminal output of every stage is in [evidence/](evidence/README.md).

## What the platform consists of

Three APIs, the configuration that connects the tools, the scripts and the tests. The tools themselves are open source projects.

| Part | What it does | Code |
|---|---|---|
| Three platform APIs | `Tenant`, `Postgres` and `VirtualMachine`: each has a schema that [refuses bad input](evidence/terminal/validation.txt) and a recipe that builds the objects | [apis/](apis/README.md) |
| Platform add-ons | After Helm installs Crossplane, Crossplane installs CloudNativePG, OpenBao, External Secrets Operator, Reloader, Argo CD and Prometheus | [platform/operators/](platform/operators/) |
| Password delivery | Each team reads only its own passwords, using its Kubernetes identity and no stored credential. Inside a team, everyone who can create pods can read them | [platform/openbao/](platform/openbao/) |
| kcp workspaces | An experiment: every team also gets a workspace on [kcp](docs/concepts/kcp.md), a separate Kubernetes-style API server. Teams have no login for it yet | [platform/kcp/](platform/kcp/) |
| GitOps | Two Argo CD Applications: one for the platform team, one for the teams' requests | [gitops/](gitops/) |
| Monitoring | Prometheus watches Crossplane itself, with two alert rules | [platform/observability/](platform/observability/) |
| CI | Every push renders all three APIs without a cluster | [render.yaml](.github/workflows/render.yaml) |

## How a password changes while the app keeps running

Changing a password in a secret store does not change it in PostgreSQL. If only the app is told, it is locked out. Here one Secret feeds both sides:

```mermaid
flowchart LR
    R(["rotate.sh<br/><i>writes a new password</i>"])
    BAO[("OpenBao")]
    ESO["External Secrets<br/>Operator"]
    SEC["Kubernetes Secret<br/><i>orders-credentials</i>"]
    CNPG["CloudNativePG<br/><i>changes the password<br/>in the database</i>"]
    REL["Reloader<br/><i>starts a rolling update</i>"]
    APP["App pods<br/><i>new pod is Ready before<br/>an old one stops</i>"]
    DB[("PostgreSQL")]

    R --> BAO --> ESO --> SEC
    SEC --> CNPG --> DB
    SEC --> REL --> APP
    APP -- "logs in with the new password" --> DB

    style BAO fill:#9c6bde,color:#fff,stroke:#9c6bde
    style SEC fill:#1f5fce,color:#fff,stroke:#1f5fce
    style DB fill:#3fb27f,color:#fff,stroke:#3fb27f
    style APP fill:#3fb27f,color:#fff,stroke:#3fb27f
```

`rotate.sh` asks External Secrets Operator to sync at once. Without that, the change arrives at the next refresh, within a minute.

## Design decisions

| Decision | Why |
|---|---|
| [Deleting a request from Git does not delete the database](docs/decisions/02-architecture.md#d-20-two-argo-cd-applications-with-different-deletion-rules) | A file removed by mistake must not destroy a team's data. Removing the API file itself still does |
| [One Secret for the database and the app](docs/decisions/02-architecture.md#d-16-one-secret-three-readers-and-rotation-through-the-database-operator) | Both sides start from the same change, so a rotation does not lock the app out |
| [Only External Secrets Operator can reach OpenBao](docs/decisions/04-security.md#d-40-a-network-policy-protects-openbao) | Ordinary tenant pods are blocked at the network, before a token matters |
| [Teams choose from fixed sizes](docs/decisions/02-architecture.md#d-22-teams-choose-from-fixed-sizes) | A request stays short, and CPU and memory stay within what the platform planned. Storage has no upper limit |
| [One owner per object](docs/decisions/02-architecture.md#d-14-one-owner-per-object-never-use-the-helm-cli-on-a-release) | Learned from a failed `helm rollback` on a chart that Crossplane manages |

The other decisions, with alternatives and costs, are in [docs/decisions/](docs/decisions/README.md). The errors met on the way, with cause and fix, are in the [troubleshooting log](docs/troubleshooting.md).

## Limits

| In this lab | In production |
|---|---|
| One kind node on one VM | A multi-node cluster |
| OpenBao in dev mode: data is in memory and lost at restart | Persistent storage, unsealing and backups |
| The platform team runs a script for each [new tenant](platform/openbao/setup.sh) and each [new database password](platform/openbao/seed.sh) | Both happen as part of the request |
| One PostgreSQL instance, no backups | A standby and tested restores |
| VMs run under software emulation, because the lab has no `/dev/kvm` | Hardware virtualization |
| A request made inside kcp is stored but not fulfilled | A sync agent between kcp and the cluster |
| Pods are not restricted: a team can start a privileged pod and take over the node ([test](evidence/terminal/validation.txt)) | Pod Security Admission on every tenant namespace |
| Outbound traffic is open: a tenant pod can query Prometheus and reach kcp | Outbound rules, and a login on shared services |
| Whoever can push to this repository can change every team | One Argo CD project and one repository per team |
| The Crossplane providers are cluster-admin | One narrow role per provider |

## Tools and versions

| Tool | Used for | Version |
|---|---|---|
| kind, Calico | The cluster and its network rules | Kubernetes 1.37.0, Calico 3.31.3 |
| [Crossplane](docs/concepts/crossplane.md) | The platform APIs | 2.5.0 |
| [Argo CD](docs/concepts/argo-cd.md) | Applies commits to the cluster | chart 10.20.12 |
| [CloudNativePG](docs/concepts/cloudnativepg.md) | PostgreSQL databases | chart 0.30.0 |
| [OpenBao](docs/concepts/openbao.md) | Password store | chart 0.30.9 |
| [External Secrets Operator](docs/concepts/external-secrets.md) | Brings passwords into Kubernetes | chart 3.0.0 |
| [Reloader](docs/concepts/reloader.md) | Restarts an app when its password changes | chart 2.2.21 |
| [KubeVirt](docs/concepts/kubevirt.md) | Virtual machines | 1.10.0 |
| [kcp](docs/concepts/kcp.md) | A workspace per team | 0.34.1 |
| [Prometheus and Grafana](docs/concepts/prometheus.md) | Metrics, alert rules and graphs | kube-prometheus-stack chart 96.9.0 |

## Repository structure

```text
crossplane-self-service-platform/
├── apis/                  the three platform APIs: a schema and a recipe for each
│   ├── tenant/
│   ├── postgres/
│   └── virtualmachine/
├── bootstrap/             the kind cluster and the first secret
├── platform/              what the platform team installs
│   ├── crossplane/        providers, functions and their configuration
│   ├── operators/         the six tools that Crossplane installs with Helm
│   ├── rbac/              what teams and Crossplane are allowed to do
│   ├── openbao/           sets up a team and stores a database password
│   ├── kubevirt/          installs KubeVirt with software emulation
│   ├── kcp/               starts kcp, connects Crossplane, publishes an API
│   └── observability/     what Prometheus watches, and the alert rules
├── gitops/                the two Argo CD Applications
├── examples/              what teams ask for: tenants, databases, an app, a VM
├── demo/                  the isolation, drift and rotation tests
├── docs/
│   ├── guide/             12 stages, from an empty VM to the platform
│   ├── concepts/          one page per tool
│   ├── decisions/         what was chosen, why, and what it costs
│   ├── images/            the pictures in this README
│   ├── lab.md             the VM behind this project
│   └── troubleshooting.md every error, with cause and fix
├── evidence/              terminal output of every stage, recordings, a Grafana view
└── .github/workflows/     renders the APIs on every push
```

## Build it yourself

The [step-by-step guide](docs/guide/README.md) goes from an empty Linux VM to the finished platform in 12 stages. It assumes basic Kubernetes and explains every other tool. You need 4 CPUs, 10 GiB of memory and Docker; the guide links a ready-made lab VM.

New to one of the tools? Start with the [concept pages](docs/concepts/README.md).

## Thanks

This project was built on [iximiuz Labs](https://labs.iximiuz.com), created by [Ivan Velichko](https://github.com/iximiuz). A VM that boots from my own image and keeps its disk between sessions made it possible to build all of this without a cloud account. [What the lab provided](docs/lab.md).

## License

[MIT](LICENSE)
