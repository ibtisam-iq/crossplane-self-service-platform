# Decisions

Why this project looks the way it does: 73 decisions on scope, architecture, tools, security, implementation and process.

Each entry names the decision, the reason, the alternatives where they were recorded, and the cost that came with it. Where a reason was not written down at the time, the entry says so.

The same reasons appear in short form as comments in the YAML files and scripts, next to the line they explain. Errors that led to a decision are in the [troubleshooting log](../troubleshooting.md).

**If you read only five:** [the size of the project](01-scope.md#d-01-a-lab-sized-for-about-a-week), [lab against production](01-scope.md#d-05-know-the-production-way-run-the-simple-way), [password rotation](02-architecture.md#d-16-one-secret-three-readers-and-rotation-through-the-database-operator), [protecting OpenBao](04-security.md#d-40-a-network-policy-protects-openbao), [deletion rules in Git](02-architecture.md#d-20-two-argo-cd-applications-with-different-deletion-rules).

### [Scope](01-scope.md)

| ID | Decision |
|---|---|
| D-01 | [A lab sized for about a week](01-scope.md#d-01-a-lab-sized-for-about-a-week) |
| D-02 | [All tools in one platform](01-scope.md#d-02-all-tools-in-one-platform) |
| D-03 | [Breadth first, after a narrower plan was dropped](01-scope.md#d-03-breadth-first-after-a-narrower-plan-was-dropped) |
| D-04 | [Three APIs: Tenant, Postgres, VirtualMachine](01-scope.md#d-04-three-apis-tenant-postgres-virtualmachine) |
| D-05 | [Know the production way, run the simple way](01-scope.md#d-05-know-the-production-way-run-the-simple-way) |
| D-06 | [kcp without api-syncagent](01-scope.md#d-06-kcp-without-api-syncagent) |
| D-07 | [OpenShift is not here](01-scope.md#d-07-openshift-is-not-here) |
| D-08 | [No cloud account](01-scope.md#d-08-no-cloud-account) |

### [Architecture](02-architecture.md)

| ID | Decision |
|---|---|
| D-09 | [Crossplane for the platform APIs, not Terraform](02-architecture.md#d-09-crossplane-for-the-platform-apis-not-terraform) |
| D-10 | [Crossplane v2 composite resources, not v1 claims](02-architecture.md#d-10-crossplane-v2-composite-resources-not-v1-claims) |
| D-11 | [A tenant is one namespace with walls, not a cluster](02-architecture.md#d-11-a-tenant-is-one-namespace-with-walls-not-a-cluster) |
| D-12 | [Compose Kubernetes objects directly, use a provider only for another API server](02-architecture.md#d-12-compose-kubernetes-objects-directly-use-a-provider-only-for-another-api-server) |
| D-13 | [The platform installs its own operators](02-architecture.md#d-13-the-platform-installs-its-own-operators) |
| D-14 | [One owner per object: never use the helm CLI on a Release](02-architecture.md#d-14-one-owner-per-object-never-use-the-helm-cli-on-a-release) |
| D-15 | [The Postgres API composes two objects and lets operators do the rest](02-architecture.md#d-15-the-postgres-api-composes-two-objects-and-lets-operators-do-the-rest) |
| D-16 | [One Secret, three readers, and rotation through the database operator](02-architecture.md#d-16-one-secret-three-readers-and-rotation-through-the-database-operator) |
| D-17 | [kcp beside the cluster, with a workspace per tenant](02-architecture.md#d-17-kcp-beside-the-cluster-with-a-workspace-per-tenant) |
| D-18 | [One API published into kcp, for one tenant](02-architecture.md#d-18-one-api-published-into-kcp-for-one-tenant) |
| D-19 | [One repository, split by folder](02-architecture.md#d-19-one-repository-split-by-folder) |
| D-20 | [Two Argo CD Applications, with different deletion rules](02-architecture.md#d-20-two-argo-cd-applications-with-different-deletion-rules) |
| D-21 | [Argo CD watches the APIs and the requests, not the platform folder](02-architecture.md#d-21-argo-cd-watches-the-apis-and-the-requests-not-the-platform-folder) |
| D-22 | [Teams choose from fixed sizes](02-architecture.md#d-22-teams-choose-from-fixed-sizes) |
| D-23 | [The app belongs to the tenant](02-architecture.md#d-23-the-app-belongs-to-the-tenant) |

### [Tools and environment](03-tools.md)

| ID | Decision |
|---|---|
| D-24 | [kind, not kubeadm](03-tools.md#d-24-kind-not-kubeadm) |
| D-25 | [Calico instead of kind's default network](03-tools.md#d-25-calico-instead-of-kinds-default-network) |
| D-26 | [KubeVirt under software emulation](03-tools.md#d-26-kubevirt-under-software-emulation) |
| D-27 | [The patch-and-transform function for compositions](03-tools.md#d-27-the-patch-and-transform-function-for-compositions) |
| D-28 | [CloudNativePG for the database](03-tools.md#d-28-cloudnativepg-for-the-database) |
| D-29 | [OpenBao in dev mode](03-tools.md#d-29-openbao-in-dev-mode) |
| D-30 | [External Secrets Operator, not the OpenBao injector](03-tools.md#d-30-external-secrets-operator-not-the-openbao-injector) |
| D-31 | [Reloader with the annotations strategy](03-tools.md#d-31-reloader-with-the-annotations-strategy) |
| D-32 | [An existing Python app as the tenant's workload](03-tools.md#d-32-an-existing-python-app-as-the-tenants-workload) |
| D-33 | [DebugBox as the test probe](03-tools.md#d-33-debugbox-as-the-test-probe) |
| D-34 | [KubeVirt is installed by a script](03-tools.md#d-34-kubevirt-is-installed-by-a-script) |
| D-35 | [Two adjustments KubeVirt needed](03-tools.md#d-35-two-adjustments-kubevirt-needed) |
| D-36 | [Latest versions, checked and then pinned](03-tools.md#d-36-latest-versions-checked-and-then-pinned) |
| D-37 | [The demo app image uses `latest`](03-tools.md#d-37-the-demo-app-image-uses-latest) |

### [Security and tenancy](04-security.md)

| ID | Decision |
|---|---|
| D-38 | [One fixed tenant role that Crossplane may only bind](04-security.md#d-38-one-fixed-tenant-role-that-crossplane-may-only-bind) |
| D-39 | [A team can order services but cannot move its own walls](04-security.md#d-39-a-team-can-order-services-but-cannot-move-its-own-walls) |
| D-40 | [A network policy protects OpenBao](04-security.md#d-40-a-network-policy-protects-openbao) |
| D-41 | [One SecretStore per tenant](04-security.md#d-41-one-secretstore-per-tenant) |
| D-42 | [Kubernetes identity instead of a stored credential](04-security.md#d-42-kubernetes-identity-instead-of-a-stored-credential) |
| D-43 | [One static policy per tenant, written by a script](04-security.md#d-43-one-static-policy-per-tenant-written-by-a-script) |
| D-44 | [The secret path comes from the request's own namespace and name](04-security.md#d-44-the-secret-path-comes-from-the-requests-own-namespace-and-name) |
| D-45 | [Inbound network rules only](04-security.md#d-45-inbound-network-rules-only) |
| D-46 | [Providers run as cluster-admin](04-security.md#d-46-providers-run-as-cluster-admin) |

### [Implementation](05-implementation.md)

| ID | Decision |
|---|---|
| D-47 | [A LimitRange next to the quota](05-implementation.md#d-47-a-limitrange-next-to-the-quota) |
| D-48 | [Quota sized for the database plus a rolling update, and team-a on medium](05-implementation.md#d-48-quota-sized-for-the-database-plus-a-rolling-update-and-team-a-on-medium) |
| D-49 | [Readiness is stated for objects that never report it](05-implementation.md#d-49-readiness-is-stated-for-objects-that-never-report-it) |
| D-50 | [The request reports where the result is](05-implementation.md#d-50-the-request-reports-where-the-result-is) |
| D-51 | [Start the new pod before stopping the old one](05-implementation.md#d-51-start-the-new-pod-before-stopping-the-old-one) |
| D-52 | [An init container waits until the password works](05-implementation.md#d-52-an-init-container-waits-until-the-password-works) |
| D-53 | [Readiness checks the database, liveness does not](05-implementation.md#d-53-readiness-checks-the-database-liveness-does-not) |
| D-54 | [Small choices that keep rotation predictable](05-implementation.md#d-54-small-choices-that-keep-rotation-predictable) |
| D-55 | [The VM states its own memory limit](05-implementation.md#d-55-the-vm-states-its-own-memory-limit) |
| D-56 | [A local cloud-init disk, with the VM's own name](05-implementation.md#d-56-a-local-cloud-init-disk-with-the-vms-own-name) |
| D-57 | [Convert the boolean before mapping it](05-implementation.md#d-57-convert-the-boolean-before-mapping-it) |
| D-58 | [Fixed ServiceAccount names for the providers](05-implementation.md#d-58-fixed-serviceaccount-names-for-the-providers) |
| D-59 | [A custom health check for the three APIs in Argo CD](05-implementation.md#d-59-a-custom-health-check-for-the-three-apis-in-argo-cd) |
| D-60 | [A small monitoring stack that loads the platform's own rules](05-implementation.md#d-60-a-small-monitoring-stack-that-loads-the-platforms-own-rules) |
| D-61 | [Bad input is refused when the request is made](05-implementation.md#d-61-bad-input-is-refused-when-the-request-is-made) |
| D-62 | [The real repository address in the Argo CD files](05-implementation.md#d-62-the-real-repository-address-in-the-argo-cd-files) |
| D-63 | [Render every API in CI, with the XRD](05-implementation.md#d-63-render-every-api-in-ci-with-the-xrd) |
| D-64 | [Plain bash for the three proofs](05-implementation.md#d-64-plain-bash-for-the-three-proofs) |
| D-65 | [One standard for every script](05-implementation.md#d-65-one-standard-for-every-script) |

### [Process](06-process.md)

| ID | Decision |
|---|---|
| D-66 | [Run it first, then write it down](06-process.md#d-66-run-it-first-then-write-it-down) |
| D-67 | [Only reproduced results are claimed](06-process.md#d-67-only-reproduced-results-are-claimed) |
| D-68 | [Evidence matched to the claim](06-process.md#d-68-evidence-matched-to-the-claim) |
| D-69 | [Errors are logged when they happen](06-process.md#d-69-errors-are-logged-when-they-happen) |
| D-70 | [One command per block, and a check for every stage](06-process.md#d-70-one-command-per-block-and-a-check-for-every-stage) |
| D-71 | [The repository holds the finished state](06-process.md#d-71-the-repository-holds-the-finished-state) |
| D-72 | [Publish what Argo CD reads first, the rest at the end](06-process.md#d-72-publish-what-argo-cd-reads-first-the-rest-at-the-end) |
| D-73 | [A restart routine instead of persistence](06-process.md#d-73-a-restart-routine-instead-of-persistence) |
