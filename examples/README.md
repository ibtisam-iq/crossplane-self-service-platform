# examples

What teams ask for. A file committed here becomes real in the cluster.

| File | What it asks for |
|---|---|
| [tenants.yaml](tenants.yaml) | Two teams, `team-a` and `team-b` |
| [team-a/orders-db.yaml](team-a/orders-db.yaml) | A database |
| [team-a/payments-db.yaml](team-a/payments-db.yaml) | A second database, first ordered through a Git commit |
| [team-a/app.yaml](team-a/app.yaml) | An app that uses the `orders` database |
| [team-a/vm.yaml](team-a/vm.yaml) | A virtual machine |

- **Applied by:** the Argo CD Application `tenants`. Prune is off: deleting a file does not delete the database.
- **Before ordering a database:** the platform team stores its password with [seed.sh](../platform/openbao/seed.sh).
- **Used in:** Stages 5 to 8 and 10 of the [guide](../docs/guide/README.md).
