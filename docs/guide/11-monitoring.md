# Stage 11: Monitoring

**Goal:** see when the platform itself has a problem.

Crossplane builds everything here, so Crossplane is what you watch. Prometheus is already installed. This stage tells it what to read and when to warn. The [Prometheus page](../concepts/prometheus.md) explains the terms.

**At the end:** Prometheus reads five Crossplane pods, and two alerts are loaded.

## 1. Tell Prometheus what to read

```bash
kubectl apply -f platform/observability/podmonitors.yaml
```

## 2. Load the alerts

```bash
kubectl apply -f platform/observability/alerts.yaml
```

| Alert | Fires when |
|---|---|
| `CrossplaneManagedResourceNotReady` | Something Crossplane manages is not ready for 10 minutes |
| `CompositeReconcileErrors` | Building a tenant, database or VM keeps failing for 10 minutes |

Alertmanager is turned off to save memory, so alerts show in Prometheus but nobody gets a message.

## Check

Give Prometheus two minutes to load both files. Then save its address in `P`, which lasts until you close the terminal:

```bash
sleep 120
```

```bash
P=http://kube-prometheus-stack-prometheus.monitoring:9090
```

```bash
kubectl -n team-a exec deploy/debugbox -- curl -s "$P/api/v1/targets?state=active" | jq -r '.data.activeTargets[] | select(.labels.namespace=="crossplane-system") | .labels.pod + " " + .health'
```

Expected: five lines that end in `up`.

```bash
kubectl -n team-a exec deploy/debugbox -- curl -s "$P/api/v1/rules?type=alert" | jq -r '.data.groups[].rules[] | select(.name | test("^(Crossplane|Composite)")) | .name + " " + .state'
```

```text
CrossplaneManagedResourceNotReady inactive
CompositeReconcileErrors inactive
```

`inactive` is good: nothing is wrong.

## Optional: look at it in Grafana

Print the password for the user `admin`:

```bash
kubectl -n monitoring get secret kube-prometheus-stack-grafana -o jsonpath='{.data.admin-password}' | base64 -d; echo
```

Open the port. The command keeps running, so use a second terminal for anything else:

```bash
kubectl -n monitoring port-forward --address 0.0.0.0 svc/kube-prometheus-stack-grafana 3000:80
```

Open port 3000 of the VM in a browser. On iximiuz Labs, expose port 3000 from the playground page. The address is private unless you make it public. Remove it when you are done. In **Explore**, run this query:

```text
sum by (gvk) (crossplane_managed_resource_exists) - sum by (gvk) (crossplane_managed_resource_ready)
```

A flat line at `0` means that everything Crossplane manages is ready. [This screenshot](../../evidence/images/stage-11-grafana.png) shows it. Press `Ctrl+C` in the terminal when you are done.

## If something goes wrong

| You see | Cause | Fix |
|---|---|---|
| Fewer than five targets | Prometheus has not reloaded yet | Wait a minute and repeat |
| No alerts in the list | The rules are not loaded yet, or `ruleSelectorNilUsesHelmValues` is missing | Wait a minute, then compare with [gitops-observability.yaml](../../platform/operators/gitops-observability.yaml) |

Real output of this stage: [evidence/terminal/stage-11.txt](../../evidence/terminal/stage-11.txt).

**Next:** [Stage 12, the final tests](12-final-tests.md)
