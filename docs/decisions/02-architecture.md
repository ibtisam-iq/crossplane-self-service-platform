# Architecture decisions

How the layers fit together and which component owns what. Back to the [index](README.md).

### D-09. Crossplane for the platform APIs, not Terraform

- **Decision:** services are defined as Crossplane APIs and compositions.
- **Why:** Crossplane keeps comparing the cluster with the request and repairs differences. Terraform acts only when someone runs it. Crossplane also gives a team a Kubernetes API to order from, so RBAC, quotas and Argo CD work on requests without extra tooling.
- **Alternatives:** Terraform modules.
- **Cost:** a control plane to run, and a larger API server: every installed API type uses memory.

### D-10. Crossplane v2 composite resources, not v1 claims

- **Decision:** `Tenant` is cluster-scoped. `Postgres` and `VirtualMachine` are namespaced. There are no claims.
- **Why:** in Crossplane v2 a composite resource can be namespaced, so a team creates it directly in its own namespace and Kubernetes RBAC decides who may do so. `Tenant` is the exception because it creates a namespace, and a namespaced composite can only compose resources inside its own namespace.
- **Alternatives:** the v1 model with a claim in front of a cluster-scoped resource.
- **Cost:** platforms still on v1 look different, so older tutorials do not match these files.
- **Where:** [apis/tenant/xrd.yaml](../../apis/tenant/xrd.yaml), [apis/postgres/xrd.yaml](../../apis/postgres/xrd.yaml)

### D-11. A tenant is one namespace with walls, not a cluster

- **Decision:** a `Tenant` becomes a namespace with a quota, a LimitRange, two NetworkPolicies, a RoleBinding, a ServiceAccount and a SecretStore, plus a kcp workspace.
- **Why:** each object answers one need: a space, a fair share, sane defaults, a closed door, permissions, and access to the team's own secrets.
- **Alternatives:** a cluster per team; an existing multi-tenancy operator, which a real platform would likely compose instead of raw objects.
- **Cost:** tenants share one kernel and one API server. This is namespace-level isolation, not hard multi-tenancy.
- **Where:** [apis/tenant/composition.yaml](../../apis/tenant/composition.yaml)

### D-12. Compose Kubernetes objects directly, use a provider only for another API server

- **Decision:** Crossplane creates the tenant's objects itself. `provider-kubernetes` is used only to reach kcp.
- **Why:** Crossplane v2 can compose any kind in its own cluster. A provider is needed only when the target is somewhere else, and kcp is a different API server.
- **Alternatives:** wrap every in-cluster object in a `provider-kubernetes` Object, as the first draft did.
- **Cost:** Crossplane needs an explicit RBAC rule for every native kind it composes ([platform/rbac/rbac.yaml](../../platform/rbac/rbac.yaml)).

### D-13. The platform installs its own operators

- **Decision:** Crossplane is installed by hand with Helm. CloudNativePG, OpenBao, External Secrets Operator, Reloader, Argo CD and Prometheus are `Release` objects that `provider-helm` installs.
- **Why:** something has to install the first controller. After that, the platform's own tools are declared the same way as everything else. The `Release` objects sit in `platform-system`, and each chart installs into its own namespace, so the request and its result stay apart.
- **Alternatives:** `helm install` for each operator.
- **Cost:** `provider-helm` compares Helm's release record, not the objects inside the chart. A Deployment deleted by hand does not come back while the `Release` still reports Ready ([troubleshooting I-02](../troubleshooting.md)).
- **Where:** [platform/operators/](../../platform/operators/)

### D-14. One owner per object: never use the helm CLI on a Release

- **Decision:** a chart installed by a `Release` is changed or repaired only through that `Release`.
- **Why:** a manual `helm rollback` conflicted with the fields `provider-helm` owns and left the release in a failed state ([troubleshooting I-03](../troubleshooting.md)). An object should have one owner.
- **Alternatives:** repair with the helm CLI, which was tried first.
- **Cost:** deleting and re-applying a `Release` uninstalls the chart, so for the database operator that repair is safe only while no database exists. Afterwards, change the `Release` to force an upgrade.

### D-15. The Postgres API composes two objects and lets operators do the rest

- **Decision:** a `Postgres` becomes one ExternalSecret and one CloudNativePG Cluster.
- **Why:** the operators already know how to fetch a secret and how to run a database. The composition only connects them.
- **Alternatives:** compose the StatefulSet, Services and Jobs directly.
- **Cost:** the API depends on two operators being healthy.
- **Where:** [apis/postgres/composition.yaml](../../apis/postgres/composition.yaml)

### D-16. One Secret, three readers, and rotation through the database operator

- **Decision:** a single Secret is read by the database at creation, by CloudNativePG's managed role, and by the app.
- **Why:** changing a password in a secret store does not change it in PostgreSQL. The first design missed this, and a rotation would have locked the app out. With the managed role, CloudNativePG changes the role's password whenever the Secret changes. One Secret instead of two also means one refresh timer, so both start from the same update. The database may apply it a moment later, which [D-52](05-implementation.md#d-52-an-init-container-waits-until-the-password-works) covers.
- **Alternatives:** update the store and restart the app; separate Secrets for the app and the database.
- **Cost:** more moving parts to explain: the reload label, the Secret type and the managed role are all required.
- **Where:** [apis/postgres/composition.yaml](../../apis/postgres/composition.yaml), proved by [demo/rotate.sh](../../demo/rotate.sh)

### D-17. kcp beside the cluster, with a workspace per tenant

- **Decision:** kcp runs as a separate process on the VM. The `Tenant` composition creates a workspace in it through a second provider configuration.
- **Why:** it shows Crossplane managing a different API server over the network, and a team gets something that looks like its own empty cluster without a cluster being run for it. Why it is a process and not a pod was not written down.
- **Alternatives:** kcp inside the kind cluster; workspaces created by hand.
- **Cost:** kcp does not restart with the VM, and it issues new admin credentials when it starts, so [connect-crossplane.sh](../../platform/kcp/connect-crossplane.sh) must run again. While Crossplane cannot reach kcp, existing Tenants stay Ready, their workspace objects show `SYNCED False`, and a new Tenant does not become Ready.

### D-18. One API published into kcp, for one tenant

- **Decision:** the `Postgres` API is exported from a `producers` workspace and bound into `team-a` only.
- **Why:** the difference between the two teams shows that kcp isolates APIs: `team-a` sees `Postgres` in its workspace, `team-b` does not.
- **Alternatives:** bind it into every tenant's workspace.
- **Cost:** kcp holds a hand-written copy of the schema, without defaults, the storage pattern or status. It has to be kept in step with the XRD.
- **Where:** [platform/kcp/publish-api.sh](../../platform/kcp/publish-api.sh)

### D-19. One repository, split by folder

- **Decision:** the platform team's files are in [platform/](../../platform/) and [apis/](../../apis/), and the tenants' files are in [examples/](../../examples/).
- **Why:** the folders already show who owns what, and Argo CD can follow each one separately.
- **Alternatives:** two repositories, as the first draft had.
- **Cost:** folders do not control access. Anyone who can push can change both sides.

### D-20. Two Argo CD Applications, with different deletion rules

- **Decision:** `platform-apis` follows [apis/](../../apis/) with prune on. `tenants` follows [examples/](../../examples/) with prune off. Both self-heal.
- **Why:** the two folders have two owners. An API removed by the platform team should disappear. A tenant's file removed from Git, perhaps by mistake, must never silently delete a database.
- **Alternatives:** one Application for the repository; prune everywhere.
- **Cost:** removing a tenant service takes a second, deliberate step in the cluster. In the other direction, removing an XRD file from `apis/` deletes that API and everything made from it, databases included.
- **Where:** [gitops/applications.yaml](../../gitops/applications.yaml)

### D-21. Argo CD watches the APIs and the requests, not the platform folder

- **Decision:** operators, RBAC, kcp, KubeVirt and monitoring are applied by hand.
- **Why:** the reason for leaving `platform/` out was not written down. The two folders Argo CD follows are the product itself: the APIs and the requests.
- **Alternatives:** a third Application for `platform/`.
- **Cost:** a change under [platform/](../../platform/) does not reach the cluster through a push.

### D-22. Teams choose from fixed sizes

- **Decision:** sizes are `small` and `medium` for tenants and databases, `v1.small` and `v1.medium` for VMs.
- **Why:** a team cannot ask for a size the platform has not planned for, and the API server refuses anything else before a controller runs.
- **Alternatives:** free CPU and memory fields.
- **Cost:** two sizes only. A new size is a platform change. Storage is a free value with no maximum, and the quota counts requests, not limits.

### D-23. The app belongs to the tenant

- **Decision:** the demo app is an ordinary Deployment in [examples/team-a/app.yaml](../../examples/team-a/app.yaml).
- **Why:** the platform sells namespaces, databases and VMs. The app only consumes one of them.
- **Alternatives:** an `App` API.
- **Cost:** the team writes normal Kubernetes YAML for its app.
