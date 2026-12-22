# demo

Scripts that test what the platform promises.

| File | What it proves | Time |
|---|---|---|
| [isolation.sh](isolation.sh) | A team's ordinary pods cannot reach another team or OpenBao. Exits with an error if a check fails | About a minute |
| [drift.sh](drift.sh) | Crossplane repairs changes made by hand | Seconds |
| [rotate.sh](rotate.sh) | A database password changes while the app keeps answering | About 90 seconds |
| [steal-secret.yaml](steal-secret.yaml) | A team that asks for another team's password gets an error | Seconds |

Run `isolation.sh` first: it creates the debug pod that `rotate.sh` uses.

- **Used in:** Stages 5, 6, 7 and 12 of the [guide](../docs/guide/README.md).
- **Recorded results:** [evidence/](../evidence/README.md).
