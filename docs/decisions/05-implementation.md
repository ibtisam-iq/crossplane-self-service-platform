# Implementation decisions

Single fields and values that carry a reason. The same reasons stand as one-line comments in the files. Back to the [index](README.md).

## Tenant

### D-47. A LimitRange next to the quota

- **Decision:** every tenant gets default requests and limits.
- **Why:** once a quota covers CPU and memory requests, Kubernetes rejects any pod that does not state them.
- **Cost:** the defaults apply to pods the platform creates too, which caused [D-55](#d-55-the-vm-states-its-own-memory-limit).

### D-48. Quota sized for the database plus a rolling update, and team-a on medium

- **Decision:** `small` is 2 CPU, 2Gi and 10 pods. `medium` doubles each. `team-a` uses `medium`.
- **Why:** `small` has to hold one database, the two-pod app, the extra pod of a rolling update and a test pod. When `team-a` added a second database, about 2027Mi of 2048Mi was in use and the app's next rollout was refused ([troubleshooting I-11](../troubleshooting.md)). A team that outgrows its size asks for a bigger one in Git.
- **Alternatives:** raise `small` for everyone, which hides the problem; `maxSurge: 0`, which drops the app to one pod on every rollout.
- **Cost:** 4Gi is a large share of this VM.

### D-49. Readiness is stated for objects that never report it

- **Decision:** the namespace is ready when its phase is `Active`. Quota, LimitRange, policies, RoleBinding and ServiceAccount are ready when they exist.
- **Why:** `function-auto-ready` cannot tell when a quota, LimitRange, policy or RoleBinding is ready, so the `Tenant` would wait forever.
- **Cost:** "exists" is a weak check. [demo/isolation.sh](../../demo/isolation.sh) tests the behaviour instead.

### D-50. The request reports where the result is

- **Decision:** each API returns useful status fields, such as the namespace, the database endpoint and the kcp workspace, and shows them as columns in `kubectl get`.
- **Why:** a team should find what it ordered without reading the composition.
- **Cost:** extra patches from the composed objects back to the request.

## App and rotation

### D-51. Start the new pod before stopping the old one

- **Decision:** two replicas, `maxUnavailable: 0`, `maxSurge: 1`.
- **Why:** the old pods serve until the new one is ready, so the app keeps answering during a rotation. In the recorded one, 0 of 90 health probes failed.
- **Cost:** every rollout needs quota for one more pod. Until the rollout ends, an old pod cannot open a new database connection, because it still holds the old password. The health check does not detect this.

### D-52. An init container waits until the password works

- **Decision:** the pod first loops on a real `psql` login, then starts the app.
- **Why:** the app creates its tables at startup and exits if the login fails. During a rotation, the pod can start before the database has the new password.
- **Alternatives:** let the pod crash and retry.
- **Cost:** a second image and a slightly slower start.

### D-53. Readiness checks the database, liveness does not

- **Decision:** readiness calls `/health`, which runs a query. Liveness only opens the port.
- **Why:** a pod without its database should leave the Service. Restarting it would not bring the database back.

### D-54. Small choices that keep rotation predictable

- **Hex passwords.** The password sits inside a URL, where characters such as `@`, `/` and `:` would break it.
- **Refresh every minute, forced in the demo.** A new password normally arrives within one minute. [rotate.sh](../../demo/rotate.sh) asks for the sync at once, so the measured time is the rotation itself and not the timer.
- **Password first, request second.** The platform team runs [seed.sh](../../platform/openbao/seed.sh) before a database is requested, because the ExternalSecret needs something to read. A Vault provider could do this later.
- **One Gunicorn worker.** The image starts three. One saves memory in the lab.

## Virtual machines

### D-55. The VM states its own memory limit

- **Decision:** the VM sets `limits.memory` equal to the guest's memory.
- **Why:** the pod around a VM needs the guest's memory plus QEMU's overhead. Without an explicit limit it inherited the tenant's 512Mi default, which was too small, and the VM never started.
- **Cost:** a 256Mi guest takes about 555Mi of the tenant's memory quota, judging by the quota total: about 521Mi for the VM container, and the rest for what KubeVirt runs beside it.

### D-56. A local cloud-init disk, with the VM's own name

- **Decision:** a NoCloud disk carries the guest's configuration. The hostname comes from the request's name.
- **Why:** without the disk, the guest retried a metadata service that does not exist here, for minutes. The hostname was once a fixed value, so every VM would have asked for the same one.
- **Cost:** a running VM takes a changed cloud-init disk only at its next restart. Whether CirrOS applies the hostname from it is not confirmed ([troubleshooting I-07](../troubleshooting.md)).

### D-57. Convert the boolean before mapping it

- **Decision:** `running` is turned into a string and then mapped to `Always` or `Halted`.
- **Why:** the `map` transform does not accept a boolean. Offline rendering caught this before a cluster did.

## Platform components

### D-58. Fixed ServiceAccount names for the providers

- **Decision:** a `DeploymentRuntimeConfig` names each provider's ServiceAccount.
- **Why:** the default name ends in a generated suffix, so a ClusterRoleBinding cannot point at it reliably. Functions only compute output and need no permissions, so they keep the default.
- **Where:** [platform/crossplane/packages.yaml](../../platform/crossplane/packages.yaml)

### D-59. A custom health check for the three APIs in Argo CD

- **Decision:** a short Lua check reads the `Synced` and `Ready` conditions of the three APIs. Ownership is tracked by annotation.
- **Why:** Argo CD has no built-in check for this project's own API group. Crossplane's guide for Argo CD requires annotation tracking. It is the default since Argo CD 3.0, and it is kept explicit so the requirement is visible.
- **Cost:** one request that is not Ready turns the whole `tenants` Application to Progressing or Degraded.

### D-60. A small monitoring stack that loads the platform's own rules

- **Decision:** Alertmanager, node-exporter, Dex and Argo CD notifications are off, and Prometheus keeps 6 hours. Monitors and rules are loaded from any namespace, without the chart's label. There are two alerts, on resources that are not Ready and on failed reconciles, and both wait 10 minutes.
- **Why:** memory on one VM, and parts the lab does not need. With the chart's default selector, the platform's alert rules were ignored without an error. Ten minutes covers a normal chart upgrade, which is briefly not Ready.
- **Cost:** alerts are visible but notify nobody, a `Postgres` that is only not ready raises none, and any namespace can add rules.

### D-61. Bad input is refused when the request is made

- **Decision:** `storage` must be a whole number of `Mi` or `Gi`. `owner` cannot be empty.
- **Why:** a typo such as `1gb` used to be accepted and then failed later, inside the database operator. An empty owner would create a RoleBinding to no group.
- **Cost:** other valid Kubernetes sizes, for example `1Ti`, are refused.

### D-62. The real repository address in the Argo CD files

- **Decision:** both `repoURL` lines hold this repository's address.
- **Why:** the paths next to them are already specific to this repository. The file says exactly what the cluster uses, and there is no replacement step to forget.
- **Alternatives:** a placeholder filled in when applying, which was used first.
- **Cost:** a fork must change two lines.

## Checks and scripts

### D-63. Render every API in CI, with the XRD

- **Decision:** GitHub Actions renders all three compositions offline, passes `--xrd`, and looks for the real VM image in the output. It also compares the function versions in the two files that pin them.
- **Why:** without the XRD, defaults are not applied. The render still exits 0 while the image is the word `placeholder`. The second function list exists because offline rendering needs a file that holds only functions, and nothing else would keep the two lists equal.
- **Cost:** CI proves that the recipes build, not that they run in a cluster. It also does not block Argo CD, which syncs `main` on its own.
- **Where:** [.github/workflows/render.yaml](../../.github/workflows/render.yaml)

### D-64. Plain bash for the three proofs

- **Decision:** isolation, drift and rotation are bash scripts built from `kubectl` and `curl`.
- **Why:** each check is a command the reader can also run by hand, so the proof is easy to follow. The isolation test also makes calls that must succeed, so a blocked call means a working rule and not a broken network.
- **Alternatives:** a Kubernetes test framework such as Chainsaw or kuttl.
- **Cost:** less structure, and CI does not run them because they need the full platform.

### D-65. One standard for every script

- **Decision:** strict mode, arguments checked or defaulted, a time limit on every wait, private temporary files, `sudo` only for the step that needs it, and clean `shellcheck`.
- **Why:** the first versions waited forever on a hardcoded value, and one printed "rollout complete" after a timeout.
- **Exception:** [isolation.sh](../../demo/isolation.sh) does not stop at the first error, because it must count every failed check. It still exits non-zero.
