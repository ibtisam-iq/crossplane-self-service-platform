# Tool and environment decisions

Which tool, which mode, and what the lab forced. Back to the [index](README.md).

### D-24. kind, not kubeadm

- **Decision:** one kind node on one Linux microVM.
- **Why:** kind starts in about a minute. A kubeadm bootstrap would give the same single-node result after more setup, and this project is about the platform layer, not the cluster.
- **Alternatives:** my own kubeadm script.
- **Cost:** one node: no node-failure tests, no multi-node scheduling, and never described as bare metal.
- **Where:** [bootstrap/kind.yaml](../../bootstrap/kind.yaml)

### D-25. Calico instead of kind's default network

- **Decision:** `disableDefaultCNI: true`, then Calico.
- **Why:** tenant isolation depends on NetworkPolicy being enforced. Otherwise an isolation test proves nothing. Calico enforces it and is also the default in my kubeadm setup.
- **Alternatives:** kind's own network plugin. Recent kind releases also support NetworkPolicy, so this is a preference, not the only option.
- **Cost:** the node stays NotReady until Calico is installed.

### D-26. KubeVirt under software emulation

- **Decision:** `useEmulation: true`, so QEMU emulates the CPU.
- **Why:** forced by the lab. The VM has no `/dev/kvm`, because the host does not offer nested virtualization. Without emulation no VM can start.
- **Alternatives:** leave KubeVirt out; a host with hardware virtualization, which the lab does not offer.
- **Cost:** VMs boot slowly. The demo shows the API and the lifecycle, not performance. The default image is CirrOS because it is tiny and boots in reasonable time.
- **Where:** [platform/kubevirt/install.sh](../../platform/kubevirt/install.sh)

### D-27. The patch-and-transform function for compositions

- **Decision:** all three compositions use `function-patch-and-transform`, followed by `function-auto-ready`.
- **Why:** it copies fields from the request into templates, which is all these APIs need, and it is the easiest form to read.
- **Alternatives:** a composition language such as KCL, Go templates or Python.
- **Cost:** no loops or conditions. An API that needs them would need another function.

### D-28. CloudNativePG for the database

- **Decision:** the `Postgres` API runs on CloudNativePG.
- **Why:** it can keep a role's password equal to a Secret, which [D-16](02-architecture.md#d-16-one-secret-three-readers-and-rotation-through-the-database-operator) needs.
- **Alternatives:** a hand-written StatefulSet.
- **Cost:** one instance, no failover and no backups here.

### D-29. OpenBao in dev mode

- **Decision:** a real secret store, in its simplest mode.
- **Why:** the project needs what a secret store does: per-tenant policies, Kubernetes logins and rotation. It does not need the work of operating one: storage, unsealing and high availability. The original notes say only that dev mode was chosen on purpose; this is the reasoning behind it as understood now.
- **Alternatives:** plain Kubernetes Secrets, which would remove the point; a production OpenBao.
- **Cost:** everything is in memory. After a restart, [setup.sh](../../platform/openbao/setup.sh) and [seed.sh](../../platform/openbao/seed.sh) must run again ([troubleshooting I-05 and I-09](../troubleshooting.md)).

### D-30. External Secrets Operator, not the OpenBao injector

- **Decision:** the chart's sidecar injector is off. External Secrets Operator copies secrets into Kubernetes Secrets.
- **Why:** External Secrets Operator already delivers the secrets, so the injector is not needed. It also fits the other tools: CloudNativePG and Reloader both work with Kubernetes Secrets.
- **Alternatives:** the injector.
- **Cost:** the password also exists as a Kubernetes Secret in the tenant's namespace.

### D-31. Reloader with the annotations strategy

- **Decision:** Reloader restarts the app when its Secret changes, by writing an annotation on the pod template.
- **Why:** the app reads its database URL once, at startup. Reloader's default strategy adds an environment variable, which Argo CD would report as drift from Git.
- **Alternatives:** the default strategy; restarting by hand.
- **Cost:** none found.
- **Where:** [platform/operators/releases.yaml](../../platform/operators/releases.yaml)

### D-32. An existing Python app as the tenant's workload

- **Decision:** my own Flask application.
- **Why:** it is the only one of my demo apps that uses PostgreSQL, it takes one `DATABASE_URL`, and its `/health` endpoint runs a real query. It also reads that URL only at startup, so it needs a restart on rotation, which is the case to prove.
- **Alternatives:** the Java app, which supports MySQL only; a toy app.
- **Cost:** it creates its tables at startup and exits if the login fails, so it needs the gate in [D-52](05-implementation.md#d-52-an-init-container-waits-until-the-password-works).

### D-33. DebugBox as the test probe

- **Decision:** the network and rotation checks run from my own DebugBox image, lite variant.
- **Why:** it is small and has `curl`, which the Prometheus image, for example, does not.
- **Cost:** one extra pod inside the tenant's quota, and no `psql`, so database logins are checked from the database pod.

### D-34. KubeVirt is installed by a script

- **Decision:** [install.sh](../../platform/kubevirt/install.sh) applies the upstream manifests and turns on emulation.
- **Why:** the reason was not written down.
- **Cost:** KubeVirt is outside Crossplane's control, unlike the other operators.

### D-35. Two adjustments KubeVirt needed

- **Decision:** the VM's inotify limit is raised before anything else is installed, and the KubeVirt manifests are applied with `--server-side`.
- **Why:** KubeVirt crashed with "too many open files" at the default limit of 128 inotify instances. Its main resource definition is also too large for a normal `kubectl apply`, which stores a copy of the object in an annotation.
- **Cost:** one setting lives on the host, outside Kubernetes.
- **Where:** [platform/kubevirt/install.sh](../../platform/kubevirt/install.sh) and [Stage 1](../guide/01-cluster.md#1-raise-the-file-watch-limits) of the guide

### D-36. Latest versions, checked and then pinned

- **Decision:** charts, packages, CLIs and the KubeVirt and kcp releases are pinned to exact versions. Each was the latest at build time and was tested in the lab.
- **Why:** versions written from memory were already out of date when checked. Pinned versions make a second run behave like the first.
- **Alternatives:** older versions that had been tested before; floating versions.
- **Cost:** upgrades are manual.

### D-37. The demo app image uses `latest`

- **Decision:** `mibtisam/python-monolith:latest` in [app.yaml](../../examples/team-a/app.yaml), a deliberate exception to [D-36](#d-36-latest-versions-checked-and-then-pinned). The test script [isolation.sh](../../demo/isolation.sh) also uses a floating tag, `nginx:alpine`.
- **Why:** it is a demo workload and should follow the newest build. A pinned tag exists and was used at first.
- **Alternatives:** the pinned tag, which is the right choice for a production Deployment.
- **Cost:** the same manifest can start a different image tomorrow, and a rollback in Git does not bring the old image back.
