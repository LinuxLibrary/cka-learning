# Lab Solution Labels and Selectors

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Scheduling/Lab-Solution-Labels-and-Selectors/page.md

> Hands-on lab teaching Kubernetes labels and selectors, counting and combining selectors, filtering objects, and fixing ReplicaSet selector versus pod template label mismatches.

In this lab you’ll practice Kubernetes labels and selectors: filtering objects by labels, counting matched objects, combining multiple label selectors, and fixing a ReplicaSet manifest that fails validation because its selector does not match the pod template labels.

What you’ll learn

* How to filter Kubernetes objects with label selectors (`-l` / `--selector`)
* How to count matched objects using `--no-headers` and `wc -l`
* How to require multiple labels in a single selector
* How to resolve ReplicaSet validation errors caused by mismatched selectors and pod template labels

Overview of the scenario

* Several pods are deployed and labeled with `env`, `bu`, and `tier`.
* Tasks: count pods in label groups, list objects matching selectors, find pods matching multiple labels, and correct a ReplicaSet manifest that fails validation.

## Inspect available pods

First, list pods to see the objects you can filter:

```bash theme={null}
kubectl get pods
```

This shows pod names, readiness, status, restarts, and age. Labels are key=value pairs and selectors filter objects by those pairs. Labels are case-sensitive.

Example: get pods for the `dev` environment:

```bash theme={null}
kubectl get pods --selector env=dev
# or shorthand
kubectl get pods -l env=dev
```

## Count matched objects

When many objects match a selector, count them using `--no-headers` and `wc -l` to avoid counting the column header:

```bash theme={null}
kubectl get pods -l env=dev --no-headers | wc -l
```

This returns the number of pods labeled `env=dev`.

Count pods for the `finance` business unit (`bu` label):

```bash theme={null}
kubectl get pods -l bu=finance --no-headers | wc -l
```

Count all object types in a specific environment (pods, Services, ReplicaSets, etc.):

```bash theme={null}
kubectl get all -l env=prod --no-headers | wc -l
```

Example outputs and counting

```bash theme={null}
# List pods with env=prod
kubectl get pods -l env=prod --no-headers
db-2-prm79           1/1   Running   0    3m13s
auth                 1/1   Running   0    3m13s
app-2-z5fgv          1/1   Running   0    3m13s
app-1-zzxdf          1/1   Running   0    3m13s

# List all objects with env=prod
kubectl get all -l env=prod --no-headers
pod/db-2-prm79           1/1   Running   0    3m13s
pod/auth                 1/1   Running   0    3m13s
pod/app-2-z5fgv          1/1   Running   0    3m13s
pod/app-1-zzxdf          1/1   Running   0    3m13s
service/app-1            ClusterIP   10.43.108.231   <none>   3306/TCP   3m12s
replicaset.apps/db-2     1   1   1   3m13s
replicaset.apps/app-2    1   1   1   3m13s

# Count total objects returned by kubectl get all with selector
kubectl get all -l env=prod --no-headers | wc -l
7
```

## Find a pod matching multiple labels

Combine multiple label expressions with commas to require all labels. For example:

```bash theme={null}
kubectl get pods -l env=prod,bu=finance,tier=frontend
```

Example output:

```bash theme={null}
kubectl get pods -l env=prod,bu=finance,tier=frontend
NAME                  READY   STATUS    RESTARTS   AGE
app-1-zzxdf           1/1     Running   0          4m7s
```

## Common selector patterns

| Pattern | Description | Example |
| -: | - | - |
| equality | select objects that match a key=value | `-l env=prod` |
| multiple labels | require all listed key=value pairs | `-l env=prod,bu=finance,tier=frontend` |
| shorthand | `-l` equals `--selector` | `kubectl get pods -l env=dev` |
| count results | remove header, pipe to `wc -l` | `kubectl get pods -l bu=finance --no-headers \| wc -l` |

## ReplicaSet validation error and how to fix it

If a ReplicaSet is rejected with an error like:

"spec.template.metadata.labels: Invalid value: map\[string]string\{"tier":"nginx"}: `selector` does not match template `labels`"

then the ReplicaSet selector (`spec.selector.matchLabels`) does not match the labels on the pod template (`spec.template.metadata.labels`). Kubernetes requires that the selector selects the same labels that are on the pod template.

Problematic manifest (replicaset-definition-1.yaml):

```yaml theme={null}
# replicaset-definition-1.yaml (invalid)
apiVersion: apps/v1
kind: ReplicaSet
metadata:
  name: replicaset-1
spec:
  replicas: 2
  selector:
    matchLabels:
      tier: front-end
  template:
    metadata:
      labels:
        tier: nginx
    spec:
      containers:
      - name: nginx
        image: nginx
```

The selector expects `tier=front-end` but the pod template has `tier=nginx`. To fix this, make the selector and the template labels identical. You can either change the selector to match the template labels or change the template labels to match the selector.

Fixed manifest (both selector and template set to `tier: nginx`):

```yaml theme={null}
# replicaset-definition-1.yaml (fixed)
apiVersion: apps/v1
kind: ReplicaSet
metadata:
  name: replicaset-1
spec:
  replicas: 2
  selector:
    matchLabels:
      tier: nginx
  template:
    metadata:
      labels:
        tier: nginx
    spec:
      containers:
      - name: nginx
        image: nginx
```

Create the ReplicaSet and verify:

```bash theme={null}
kubectl create -f replicaset-definition-1.yaml
# Expected output:
kubectl get rs
# Example output:
# NAME            DESIRED   CURRENT   READY   AGE
# replicaset-1   2         2         2       10s
```

A ReplicaSet's `spec.selector.matchLabels` must match labels on the pod template (`spec.template.metadata.labels`). If they do not match, Kubernetes will reject the ReplicaSet as invalid. Keep selector keys and values identical to the template labels you expect the ReplicaSet to manage.

## Troubleshooting tips

* If `kubectl create -f` fails with a selector/template mismatch, inspect both `spec.selector.matchLabels` and `spec.template.metadata.labels` for spelling, hyphens, and case differences.
* Use `kubectl get pods --show-labels` to see current labels applied to pods.
* Remember label keys and values are case-sensitive: `env=Prod` ≠ `env=prod`.

## Summary / Best practices

* Use `kubectl get` with `-l`/`--selector` to filter objects by labels.
* Use `--no-headers` with `wc -l` to count results reliably.
* Combine multiple labels with commas to require all conditions (AND logic).
* Always ensure selectors on controllers (ReplicaSet, Deployment) exactly match the pod template labels to avoid validation failures.

## Links and references

* [Kubernetes labels and selectors](https://kubernetes.io/docs/concepts/overview/working-with-objects/labels/)
* [Working with ReplicaSets](https://kubernetes.io/docs/concepts/workloads/controllers/replicaset/)
* kubectl documentation: `kubectl --help`

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/973feb09-9555-4376-9c4b-01b913fc3388)
