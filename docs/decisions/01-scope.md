# Scope decisions

What this project is, what it leaves out, and why. Back to the [index](README.md).

### D-01. A lab sized for about a week

- **Decision:** cover the working core of each tool and join the tools into one platform that can be finished in about a week.
- **Why:** every tool here is deep enough for a project of its own. Rebuilding enterprise depth in a demo would take months and would leave no difference between the demo and the real thing. Single-command demos would not show how the tools work together. This project is a small system that does: identity, secrets, isolation, drift and rotation all cross tool boundaries.
- **Alternatives:** an enterprise-grade build of one tool; separate small demos.
- **Cost:** no tool is covered in full depth. The simplifications are listed in [D-05](#d-05-know-the-production-way-run-the-simple-way).

### D-02. All tools in one platform

- **Decision:** all tools live in one platform, where each does a job for another. Crossplane installs the operators, OpenBao feeds the database and the app, Argo CD delivers the APIs, Prometheus watches Crossplane.
- **Why:** in a real platform these tools are layers of one system. Most of the problems appear where two tools meet, and separate demos do not show them.
- **Alternatives:** the first draft had two projects, a service catalog and a separate one for virtual control planes and VMs.
- **Cost:** everything shares one VM of about 10 GiB, and a broken layer blocks the layers above it.

### D-03. Breadth first, after a narrower plan was dropped

- **Decision:** include KubeVirt, kcp, Argo CD and Prometheus from the start, each at the level the platform needs.
- **Why:** the goal is hands-on work with the whole set, because each tool covers a layer of a platform: VMs, separate APIs, delivery and monitoring.
- **Alternatives:** the plan before this one built only `Tenant`, `Postgres` and password rotation, with kcp and Argo CD later and KubeVirt as private notes. It was deeper on fewer tools.
- **Cost:** less polish per tool, and more memory pressure on one VM.

### D-04. Three APIs: Tenant, Postgres, VirtualMachine

- **Decision:** the catalog has three products. `Tenant` was built first.
- **Why:** each one exercises a different kind of composition. `Tenant` composes plain Kubernetes objects, `Postgres` hands work to operators, and `VirtualMachine` puts a VM behind the same kind of request. `Tenant` comes first because a database or a VM has to live inside a tenant's namespace. Three is what the project needed, not a limit.
- **Alternatives:** more services, for example a cache, a bucket or a queue.
- **Cost:** the catalog is small.

### D-05. Know the production way, run the simple way

- **Decision:** where the production form of something adds work but teaches nothing new for this project, use the simple form and say so.
- **Why:** complexity that the project does not need is over-engineering. A reader should still see that the production form is known.
- **Cost:** the platform must never be described as production.

| Topic | In this lab | In production |
|---|---|---|
| Cluster | one kind node on one VM | several nodes, spread over failure zones |
| OpenBao | dev mode: in memory, unsealed, plain HTTP, root token | persistent storage, high availability, unsealing, TLS, audit log, no root token in daily use |
| Provider permissions | `cluster-admin` | only the kinds each provider manages |
| kcp credentials | the admin kubeconfig | an identity limited to workspaces |
| Database | one instance, no backup | several instances, backups and tested restores |
| New database password | written by a script | created with the request, for example by a Vault provider |
| Tenant network | inbound rules only | outbound rules too, with exceptions for DNS and the API server |
| Argo CD project | `default` for everything | one project per tenant, limiting kinds and namespaces |
| Alerts | visible in Prometheus only | Alertmanager with routing to people |
| Demo app image | `latest` | a pinned version |

### D-06. kcp without api-syncagent

- **Decision:** Crossplane creates a kcp workspace per tenant, and the `Postgres` API can be bound into a workspace. Nothing carries a request from kcp back to the cluster.
- **Why:** left out of the first build on purpose. The specific reason was not written down at the time.
- **Alternatives:** run api-syncagent, so that a request in kcp creates a real database.
- **Cost:** a `Postgres` created inside kcp is stored, not fulfilled. The [README](../../README.md#limits) says this.

### D-07. OpenShift is not here

- **Decision:** this platform runs on upstream Kubernetes only.
- **Why:** OpenShift cannot run on the lab: there is no nested virtualization and the VM's memory is already used. Its lesson is also a different one, namely what changes when the platform enforces user IDs, Routes and its own operators.
- **Alternatives:** OpenShift as a layer of this project.
- **Cost:** nothing in this repository is evidence of OpenShift work.

### D-08. No cloud account

- **Decision:** the platform manages only things inside the lab VM: Helm releases and a second API server.
- **Why:** a cloud provider needs a real paid account, and anyone following the guide would need one too.
- **Alternatives:** an AWS provider creating, for example, an S3 bucket.
- **Cost:** no cloud resource was ever created by this platform.
