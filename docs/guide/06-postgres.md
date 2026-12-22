# Stage 6: The Postgres API

**Goal:** a team orders a database with nine lines of YAML and never handles the password.

**At the end:** `team-a` has a running database, and an attempt to read `team-b`'s password fails.

> [!WARNING]
> Did the VM restart since Stage 4? OpenBao is empty now. Do [After a restart](after-a-restart.md) first.

## 1. Store the passwords

The platform team writes a random password to OpenBao before the database exists. Create one for each team:

```bash
./platform/openbao/seed.sh team-a orders
```

```bash
./platform/openbao/seed.sh team-b orders
```

Expected each time: `wrote tenants/<team>/orders (new password, ...)`. The password itself is never shown.

## 2. Publish the API

```bash
kubectl apply -f apis/postgres/xrd.yaml
```

```bash
kubectl wait xrd postgres.platform.ibtisam-iq.com --for=condition=Established --timeout=60s
```

```bash
kubectl apply -f apis/postgres/composition.yaml
```

<details>
<summary>What does the Composition build?</summary>

1. An **ExternalSecret**. It copies the password from OpenBao into the Secret `orders-credentials`. The path comes from the namespace and name of the request, so a request can only point at its own password.
2. A CloudNativePG **Cluster**. It creates the database with that Secret, and keeps following the Secret afterwards. That is what makes the rotation in Stage 7 possible.

</details>

## 3. Order a database

```bash
kubectl apply -f examples/team-a/orders-db.yaml
```

The first database takes a few minutes, because the PostgreSQL image is large:

```bash
kubectl -n team-a wait postgres orders --for=condition=Ready --timeout=600s
```

## 4. Try to steal a password

[demo/steal-secret.yaml](../../demo/steal-secret.yaml) sits in `team-a` and asks for `team-b`'s password:

```bash
kubectl apply -f demo/steal-secret.yaml
```

```bash
sleep 15; kubectl -n team-a get externalsecret steal-team-b
```

```text
NAME           STORETYPE     STORE     REFRESH INTERVAL   STATUS              READY   LAST SYNC
steal-team-b   SecretStore   openbao   30s                SecretSyncedError   False
```

The error is the right result: OpenBao refused the request. Clean up:

```bash
kubectl -n team-a delete externalsecret steal-team-b
```

## Check

```bash
crossplane resource trace postgres/orders -n team-a
```

```text
NAME                                            SYNCED   READY   STATUS
Postgres/orders (team-a)                        True     True    Available
├─ ExternalSecret/orders-credentials (team-a)   -        True    SecretSynced: secret synced
└─ Cluster/orders (team-a)                      -        True    ClusterIsReady: Cluster is Ready
```

```bash
./demo/isolation.sh
```

Expected: 8 lines with `PASS` and none with `FAIL`.

## If something goes wrong

| You see | Cause | Fix |
|---|---|---|
| `403` from `seed.sh` | OpenBao lost its memory in a restart | [After a restart](after-a-restart.md) |
| `SecretSyncedError` on `orders-credentials` | There is no password for this database | Run `seed.sh` with the same team and name, then wait a minute |
| The pod `orders-1` stays `Pending` or `ContainerCreating` | The image is still downloading, or memory is short | `kubectl -n team-a describe pod orders-1`, then `free -m` |

Real output of this stage: [evidence/terminal/stage-06.txt](../../evidence/terminal/stage-06.txt).

**Next:** [Stage 7, an app and a password change](07-app-and-rotation.md)
