# Evidence

Terminal output from the recorded build of this platform, 19 to 22 Dec 2026, on one [iximiuz Labs](https://labs.iximiuz.com) VM. There is one file per stage of the [guide](../docs/guide/README.md).

Each file starts with a short summary that was added afterwards: what was done, the result and the problems. The output below it is unedited, apart from the [redactions](#redactions).

## What each file holds

| File | Stage | What it shows |
|---|---|---|
| [terminal/stage-01.txt](terminal/stage-01.txt) | 1 | VM checks (no `/dev/kvm`), sysctl, kind install, cluster create, Calico |
| [terminal/stage-02.txt](terminal/stage-02.txt) | 2 | Crossplane Helm install, its pods and CRDs, the Crossplane CLI |
| [terminal/stage-03.txt](terminal/stage-03.txt) | 3 | Providers and functions, provider configs, the CNPG Release, and the CNPG drift drill (troubleshooting I-02 and I-03) |
| [terminal/stage-04.txt](terminal/stage-04.txt) | 4 | `secrets.sh`, OpenBao token checks, `setup.sh`, the secrets engine, auth, policies, and the OpenBao NetworkPolicy check (not found yet: in this run it was created in Stage 5) |
| [terminal/stage-05.txt](terminal/stage-05.txt) | 5 | The Tenant XRD and composition, both tenants, composition revisions, `crossplane resource trace` |
| [terminal/restart-recovery.txt](terminal/restart-recovery.txt) | Between Stages 5 and 6 | A new session after the VM restarted: kubeconfig re-export, OpenBao dev mode having lost `tenants/`, `setup.sh` and `seed.sh` re-run (troubleshooting I-05) |
| [terminal/stage-06.txt](terminal/stage-06.txt) | 6 | The Postgres XRD and composition, `orders-db`, ExternalSecret and CNPG checks, the steal-secret attempt, `isolation.sh` |
| [terminal/stage-07.txt](terminal/stage-07.txt) | 7 | The tenant app, quota, Reloader, `rotate.sh` |
| [terminal/stage-08.txt](terminal/stage-08.txt) | 8 | KubeVirt install, the VirtualMachine XRD and composition, `vm.yaml`, the guest console |
| [terminal/stage-09.txt](terminal/stage-09.txt) | 9 | kcp install and start, `connect-crossplane.sh`, resource 9 re-added, workspaces, `publish-api.sh` |
| [terminal/stage-10.txt](terminal/stage-10.txt) | 10 | Memory checks, Argo CD and Prometheus pods and kinds, the two Applications, and the `payments` database requested by a commit |
| [terminal/stage-11.txt](terminal/stage-11.txt) | 11 | PodMonitors, five targets up, the four Crossplane queries, both alert rules loaded |
| [terminal/stage-12.txt](terminal/stage-12.txt) | 12 | The proofs, including the rotation that ran out of quota and its fix (troubleshooting I-11), and the offline renders |
| [terminal/stage-12.cast](terminal/stage-12.cast) | 12 | The clean recording of the three proofs; play it with `asciinema play` |
| [terminal/order.cast](terminal/order.cast) | 10 | A tour of the finished platform on 22 Dec 2026, and `team-b` ordering a database with a commit; play it with `asciinema play` |
| [terminal/validation.txt](terminal/validation.txt) | 6 | From a later build on 22 Dec 2026: two bad requests that the API refuses, and a privileged pod that the cluster accepts from a team |

## Notes on reading them

- The guide was written after this run and is shorter. The order is the same, but some commands differ, and the comments between the commands come from the earlier version.
- The prompt shows an earlier folder name. Some APIs and scripts were improved after the recording, so small details differ.
- Stages 1 to 5 were run as `root` (prompt `root@dev-machine`); from the restart onward, as the normal user `ibtisam`.
- The CirrOS login shown in Stage 8 (`cirros` / `gocubsgo`) is the image's public default, not a secret.
- The OpenBao dev token never appears: it is only captured into a variable, or shown failing as the chart's public default `root`.

## Redactions

- The first 47 lines of the original session (copying the files from a laptop onto the play) are left out: they held only a laptop hostname and tool banners.
- The laptop's host name in Stages 10 and 12 is replaced with `laptop`.
- The generated Grafana admin password in Stage 11 is replaced with `<redacted>`.

## images/

[images/](images/) holds screenshots: [stage-11-grafana.png](images/stage-11-grafana.png) is the Grafana view from Stage 11. The browser address bar is kept on purpose: the `iximiuz.com` host name shows that the run took place on an iximiuz Labs play. Plays are temporary, so the address stops working when the play ends.
