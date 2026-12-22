# gitops

[applications.yaml](applications.yaml) tells Argo CD which folders of this repository to follow.

| Application | Folder | If a file is deleted |
|---|---|---|
| `platform-apis` | [apis/](../apis/) | The API and everything made from it are deleted, databases included |
| `tenants` | [examples/](../examples/) | Nothing is deleted |

- **In a fork:** change both `repoURL` lines to your repository.
- **Used in:** [Stage 10](../docs/guide/10-gitops.md) of the guide.
- **Why two:** [D-20](../docs/decisions/02-architecture.md#d-20-two-argo-cd-applications-with-different-deletion-rules).
