# Process decisions

How the work was done and recorded. Back to the [index](README.md).

### D-66. Run it first, then write it down

- **Decision:** every stage was built once as a test, written down, and then built again from the written steps.
- **Why:** commands copied from documentation look right and fail in the details. The first run found 14 such failures, and the second found more, including wrong claims in the written steps.
- **Cost:** the whole build was done more than once.

### D-67. Only reproduced results are claimed

- **Decision:** the README quotes the recorded run, plus one later check ([validation.txt](../../evidence/terminal/validation.txt)). Problems from the first test build are listed separately in the [troubleshooting log](../troubleshooting.md#problems-from-the-first-test-build).
- **Why:** a number is evidence only if the person quoting it can produce it again.

### D-68. Evidence matched to the claim

- **Decision:** terminal output is saved per stage. Two sessions are recorded: a tour of the platform with one database order, and the three proofs. Two screenshots cover Grafana and Argo CD.
- **Why:** a recording is worth making when the proof is in the sequence, such as a rotation while the app is being probed. For a static result, text is enough. The first recording included runs that failed on quota, so it was made again. The failure is kept in the [troubleshooting log](../troubleshooting.md) under I-11.
- **Where:** [evidence/](../../evidence/README.md)

### D-69. Errors are logged when they happen

- **Decision:** each error is written down with its exact output, every attempt, the cause and the fix, in the same session.
- **Why:** written at the end, the exact text and the order of the attempts are lost.
- **Where:** [docs/troubleshooting.md](../troubleshooting.md)

### D-70. One command per block, and a check for every stage

- **Decision:** the guide puts each command in its own block, and every stage ends with a check and its expected output.
- **Why:** grouped output cannot be matched to its command, and a reader should know that a stage works before starting the next one.
- **Cost:** many short blocks. The [README](../../README.md) stays short, and the steps are in the [guide](../guide/README.md).

### D-71. The repository holds the finished state

- **Decision:** files are committed as they are at the end. The guide says when a stage needs only a part of a file.
- **Why:** Argo CD applies what is in the repository, so it has to be the state the platform should have.
- **Cost:** the finished `Tenant` composition cannot be applied at Stage 5, because its kcp workspace needs Stage 9 ([troubleshooting I-04](../troubleshooting.md)).

### D-72. Publish what Argo CD reads first, the rest at the end

- **Decision:** `apis/`, `examples/` and `gitops/` were pushed before Argo CD was connected, after comparing them with the running lab. The other folders come after every stage has run.
- **Why:** Argo CD makes the cluster equal to the repository, so a difference would have changed the running platform. Unfinished documentation did not need to be public.

### D-73. A restart routine instead of persistence

- **Decision:** after each VM restart, four scripts run: [setup.sh](../../platform/openbao/setup.sh), [seed.sh](../../platform/openbao/seed.sh) for each database, [start-kcp.sh](../../platform/kcp/start-kcp.sh) and [connect-crossplane.sh](../../platform/kcp/connect-crossplane.sh).
- **Why:** the lab VM has a limited lifetime. OpenBao loses its memory, kcp stops, and kcp issues new credentials when it starts. All four scripts are safe to run again.
- **Cost:** a few minutes after each restart, and new database passwords each time.
