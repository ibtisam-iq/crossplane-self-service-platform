# apis

The product of this platform: the three APIs that teams use.

| API | A team writes | It gets |
|---|---|---|
| [tenant/](tenant/) | an owner group and a size | a namespace with quota, network rules, access rules, a link to its own passwords and a kcp workspace |
| [postgres/](postgres/) | a size and storage | a PostgreSQL database and a Secret with its login |
| [virtualmachine/](virtualmachine/) | a size | a VM and a Service for SSH |

Each folder has two files. `xrd.yaml` defines what a team may write and refuses bad input. `composition.yaml` defines what gets built.

- **Used in:** Stages 5, 6 and 8 of the [guide](../docs/guide/README.md).
- **Applied by:** the Argo CD Application `platform-apis`, after a commit to `main`. Prune is on: removing an `xrd.yaml` deletes that API and everything made from it.
- **Tested by:** [render.yaml](../.github/workflows/render.yaml) on every push.
- **Example requests:** [examples/](../examples/).
