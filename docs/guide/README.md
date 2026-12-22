# Build the platform, step by step

Twelve stages take you from an empty Linux VM to a platform that creates namespaces, databases and virtual machines from Git commits.

## Before you start

**What you should know:** basic Kubernetes (pods, Deployments, Services, namespaces, `kubectl apply`) and basic Git. Everything else is explained when it first appears.

**What you need:**

| Item | Detail |
|---|---|
| A Linux VM, x86-64 | 4 CPUs, 10 GiB of memory, 30 GB of free disk |
| Tools on it | Docker, `kubectl`, `helm`, `git`, `openssl`, `curl`, `jq` |
| A GitHub account | From Stage 10, Argo CD reads your fork |

The platform was built on the [SilverStack Dev Machine](https://labs.iximiuz.com/playgrounds/SilverStack-dev-machine-e672bcf7), an iximiuz Labs playground that has the right size and all of these tools. You can stop it and continue on another day: its [disk is kept](https://labs.iximiuz.com/docs/playgrounds/persistent-playgrounds). When you return, do [After a restart](after-a-restart.md) first.

This size and the saved disk need a [paid plan](https://labs.iximiuz.com/pricing). The free plan has 2 CPUs, 4 GB of memory and one hour a day, which is too small for this guide. Any other Linux VM that matches the table should work too, but only this one was tested. More about the VM: [the lab](../lab.md).

> [!WARNING]
> Memory is tight. With everything installed, a little over 2 GiB of the 10 GiB is left. If something fails for no clear reason, run `free -m` first.

**Get the code.** Fork [the repository](https://github.com/ibtisam-iq/crossplane-self-service-platform) on GitHub, then clone your fork on the VM. Replace `<your-user>` with your GitHub name:

```bash
git clone https://github.com/<your-user>/crossplane-self-service-platform.git
```

```bash
cd crossplane-self-service-platform
```

Run every command in the guide from this folder, as a normal user with `sudo` rights.

## The stages

| Stage | You build | You can then |
|---|---|---|
| [1](01-cluster.md) | A Kubernetes cluster with Calico | Enforce network rules between teams |
| [2](02-crossplane.md) | Crossplane | Add your own APIs to Kubernetes |
| [3](03-providers.md) | Providers and the first operator | Install software through Crossplane |
| [4](04-openbao.md) | OpenBao | Keep each team's passwords apart |
| [5](05-tenant.md) | The `Tenant` API | Create an isolated team from one object |
| [6](06-postgres.md) | The `Postgres` API | Order a database |
| [7](07-app-and-rotation.md) | A team's app | Change its password with no downtime |
| [8](08-virtual-machine.md) | The `VirtualMachine` API | Order a VM |
| [9](09-kcp.md) | kcp workspaces | Give each team its own API endpoint |
| [10](10-gitops.md) | Argo CD | Get all of this from a Git commit |
| [11](11-monitoring.md) | Monitoring | See when Crossplane has a problem |
| [12](12-final-tests.md) | The final tests | Prove that it works, then clean up |

## How each page works

Every stage has the same parts: the goal, the steps, a check with the expected output, and the errors you are most likely to meet. Names, counts and `True`/`False` should match the page. Ages, IP addresses and random suffixes will differ.
