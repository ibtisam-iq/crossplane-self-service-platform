# Security and tenancy decisions

Who may do what, and where each boundary is enforced. Back to the [index](README.md).

### D-38. One fixed tenant role that Crossplane may only bind

- **Decision:** `tenant-admin` is a static ClusterRole. Crossplane creates a RoleBinding to it and holds the `bind` verb on that one name.
- **Why:** Kubernetes does not let a controller grant rights it does not hold, unless it has the `escalate` verb. `escalate` on roles would let Crossplane write any permission for anyone. `bind` on one named role is the smallest right that works.
- **Alternatives:** compose a Role per tenant and give Crossplane `escalate`.
- **Cost:** every tenant gets the same rights.
- **Where:** [platform/rbac/rbac.yaml](../../platform/rbac/rbac.yaml)

### D-39. A team can order services but cannot move its own walls

- **Decision:** `tenant-admin` can manage databases, VMs, Deployments, Pods, Services and ConfigMaps. Quota, limits, network policies and ExternalSecrets are read-only. `Tenant` and Secrets are not in the role.
- **Why:** if a team could edit its own quota or network policies, they would not protect anyone. A `Tenant` is ordered by the platform team.
- **Alternatives:** Kubernetes' built-in `admin` role.
- **Cost:** no StatefulSets, Jobs or Ingresses until the platform team adds them. Leaving Secrets out is also not a hard barrier: whoever can create a pod in a namespace can mount that namespace's Secrets. Nothing blocks privileged, `hostPath` or `hostNetwork` pods either ([test](../../evidence/terminal/validation.txt)). The walls stop mistakes, not a hostile team. Pod Security Admission would close this gap.
- **Proof:** [demo/isolation.sh](../../demo/isolation.sh)

### D-40. A network policy protects OpenBao

- **Decision:** a NetworkPolicy lets only External Secrets Operator reach OpenBao, on port 8200. The dev root token is random and is created in a Secret by [bootstrap/secrets.sh](../../bootstrap/secrets.sh).
- **Why:** tenant policies limit traffic into tenants, not out of them. With the chart's default token, which is the word `root`, any tenant pod could have read every team's passwords.
- **Alternatives:** the chart defaults.
- **Cost:** `bao` commands have to run inside the OpenBao pod, and one script must run before the operators are installed.

### D-41. One SecretStore per tenant

- **Decision:** every tenant namespace has its own SecretStore, with its own OpenBao role.
- **Why:** a ClusterSecretStore with one fixed ServiceAccount logs in with one identity, and through it every tenant could read every other tenant's secrets.
- **Alternatives:** a ClusterSecretStore.
- **Cost:** one more object and one more OpenBao role for each tenant.
- **Where:** [apis/tenant/composition.yaml](../../apis/tenant/composition.yaml)

### D-42. Kubernetes identity instead of a stored credential

- **Decision:** each tenant logs in to OpenBao with its own ServiceAccount token.
- **Why:** no static OpenBao password or token has to be stored in the tenant's namespace.
- **Alternatives:** a token per team, kept in a Secret.
- **Cost:** OpenBao needs permission to verify ServiceAccount tokens. The chart grants it.

### D-43. One static policy per tenant, written by a script

- **Decision:** [setup.sh](../../platform/openbao/setup.sh) writes a policy and a role for each tenant.
- **Why:** a single templated policy was planned, so that a new tenant would need no script. It was dropped because the template depends on an identifier that changes whenever dev-mode OpenBao restarts, and it had not been tested.
- **Alternatives:** the templated policy.
- **Cost:** a new tenant needs a script run, which weakens the self-service claim.

### D-44. The secret path comes from the request's own namespace and name

- **Decision:** the composition builds the OpenBao path as `<namespace>/<name>`. There is no path field for a team to fill in.
- **Why:** through this API a team can only point at its own path. OpenBao checks the namespace part a second time, so the boundary does not depend on the template.
- **Alternatives:** a path parameter.
- **Cost:** a fixed path layout.
- **Proof:** [demo/steal-secret.yaml](../../demo/steal-secret.yaml) bypasses the API and asks for another team's path. OpenBao answers 403.

### D-45. Inbound network rules only

- **Decision:** a tenant accepts traffic from its own namespace, and from the database operator on port 8000. Outbound traffic is open.
- **Why:** outbound rules also need exceptions for DNS and the API server, and a mistake there breaks CloudNativePG. The inbound rule is enough to separate tenants. The exception for port 8000 exists because the operator could not read the state of its own database without it.
- **Alternatives:** outbound rules too.
- **Cost:** a tenant pod can call anything that does not refuse it. This is why OpenBao needs [D-40](#d-40-a-network-policy-protects-openbao).

### D-46. Providers run as cluster-admin

- **Decision:** both providers are bound to `cluster-admin`.
- **Why:** a lab shortcut. `provider-helm` installs charts that create many kinds, including cluster-wide ones. `provider-kubernetes` only talks to kcp and does not need this right.
- **Alternatives:** a role per provider with only the kinds it manages, which is the right answer on a shared platform.
- **Cost:** whoever controls a provider controls the cluster.
- **Where:** [platform/crossplane/provider-configs.yaml](../../platform/crossplane/provider-configs.yaml)
