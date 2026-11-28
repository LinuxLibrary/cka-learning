# Lab Solution Env Variables Optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Lab-Solution-Env-Variables-Optional/page.md

> Kubernetes lab demonstrating inspecting and modifying Pod environment variables, changing app color, creating and consuming a ConfigMap, and recreating a Pod to update immutable fields.

In this lab we will inspect Pod environment variables, update a Pod to change the app color, create and consume a ConfigMap, and replace an immutable Pod spec by recreating the Pod from an edited manifest.

## Pod inspection and environment variables

1. Check how many pods exist in the cluster:

```bash theme={null}
kubectl get pods
```

For this exercise there is a single pod named `webapp-color`.

2. Inspect the Pod to view container details and environment variables:

```bash theme={null}
kubectl describe pod webapp-color
```

Relevant portion of the `describe` output:

```text theme={null}
Image ID:        docker.io/kodekloud/webapp-color@sha256:99c3821ea49b89c7a22d3eebab5c2e1ec651452e7675af243485034a72eb1423
Port:            <none>
Host Port:       <none>
State:           Running
  Started:       Sat, 16 Apr 2022 22:49:49 +0000
Ready:           True
Restart Count:   0
Environment:
  APP_COLOR:     pink
Mounts:
  /var/run/secrets/kubernetes.io/serviceaccount from kube-api-access-2nbfl (ro)
...
```

From this output:

* Environment variable name: `APP_COLOR`
* Current value: `pink`

Open the web application UI (the cluster usually provides a link) and confirm the page background is pink.

## Change the Pod color to green

Goal: update the environment variable so the web app displays a green background.

Important: Many Pod spec fields are immutable. Attempting to edit and save certain fields for a running Pod will produce an error. Example error when trying to update immutable fields:

```text theme={null}
# pods "webapp-color" was not valid:
# * spec: Forbidden: pod updates may not change fields other than `spec.containers[*].image`, `spec.initContainers[*].image`,
#   `spec.activeDeadlineSeconds`, `spec.tolerations` (only additions to existing tolerations) or
#   `spec.terminationGracePeriodSeconds` ...
```

Direct edits to immutable Pod fields will be rejected. Use `kubectl edit` to create a local copy of your changes (kubectl saves the attempted edit to a temp file), then replace the Pod by deleting and recreating it from that edited manifest.

Recommended workflow:

1. Run `kubectl edit pod webapp-color` and change the `env` value for `APP_COLOR` from `pink` to `green`. When you save, the API will reject the edit, but kubectl keeps your changed manifest in a temporary file (for example: `/tmp/kubectl-edit-3135302771.yaml`).

2. Replace the Pod using the saved file:

```bash theme={null}
kubectl replace --force -f /tmp/kubectl-edit-3135302771.yaml
```

Example output:

```text theme={null}
pod "webapp-color" deleted
pod/webapp-color replaced
```

3. After the Pod is recreated and Ready, open the web UI again and verify the background color is now green.

Pod specs have many immutable fields. If you need to change an immutable field for a Pod, recreate it with the updated manifest or use higher-level controllers (for example, a Deployment) which support rolling updates.

## ConfigMaps: list and inspect

1. List ConfigMaps in the `default` namespace:

```bash theme={null}
kubectl get configmap
```

Sample output:

```text theme={null}
NAME               DATA   AGE
kube-root-ca.crt   1      16m
db-config          3      22s
```

In this example there are two ConfigMaps in the `default` namespace.

2. Inspect the `db-config` ConfigMap to find the database host:

```bash theme={null}
kubectl describe configmap db-config
```

Relevant output:

```text theme={null}
Name:         db-config
Namespace:    default
Labels:       <none>
Annotations:  <none>

Data
====
DB_HOST:
-----
SQL01.example.com
DB_NAME:
-----
SQL01
DB_PORT:
-----
3306
```

From this ConfigMap, the database host is `SQL01.example.com`.

## Create a ConfigMap for the webapp

Create a ConfigMap that provides `APP_COLOR='dark blue'` for the webapp:

```bash theme={null}
kubectl create configmap webapp-config-map --from-literal=APP_COLOR='dark blue'
```

Verify the ConfigMap:

```bash theme={null}
kubectl get configmap webapp-config-map -o yaml
```

You should see `APP_COLOR: "dark blue"` under `data:`.

## Update the Pod to consume the ConfigMap

There are two common ways to expose ConfigMap data to a container as environment variables:

* Set individual env vars using `valueFrom.configMapKeyRef` for specific keys.
* Import all keys from a ConfigMap using `envFrom` with `configMapRef`.

We will use `envFrom` to import every key from `webapp-config-map`.

Because the Pod spec is immutable for many fields, follow the same replace workflow:

1. Run `kubectl edit pod webapp-color` and modify the container spec to include `envFrom`. The container section should resemble:

```yaml theme={null}
spec:
  containers:
  - name: webapp-color
    image: kodekloud/webapp-color
    imagePullPolicy: Always
    envFrom:
      - configMapRef:
          name: webapp-config-map
    resources: {}
    volumeMounts:
      - mountPath: /var/run/secrets/kubernetes.io/serviceaccount
        name: kube-api-access-2nbfl
        readOnly: true
```

2. Save the edit (kubectl typically stores it at a path like `/tmp/kubectl-edit-1925296777.yaml`) and then force-replace the Pod:

```bash theme={null}
kubectl replace --force -f /tmp/kubectl-edit-1925296777.yaml
```

You will see:

```text theme={null}
pod "webapp-color" deleted
pod/webapp-color replaced
```

3. Verify the Pod now consumes the ConfigMap:

```bash theme={null}
kubectl describe pod webapp-color
```

Look for the Environment Variables source information:

```text theme={null}
Containers:
  webapp-color:
    ...
    Environment Variables from:
      webapp-config-map   ConfigMap  Optional: false
    Environment:    <none>
    ...
```

Open the web app again — the background should now be `dark blue` as supplied by the `webapp-config-map`.

## Quick reference: common ConfigMap-to-env methods

| Method | Use case | Example snippet |
| - | - | - |
| Import all keys | When you want every key in the ConfigMap available as env vars | `yaml\nenvFrom:\n  - configMapRef:\n      name: special-config\n` |
| Single key only | When you need a specific ConfigMap key as a specific env var | `yaml\nenv:\n  - name: SPECIAL_LEVEL_KEY\n    valueFrom:\n      configMapKeyRef:\n        name: special-config\n        key: special.how\n` |

## Additional examples and references

* Kubernetes docs on ConfigMaps: [Configure a Pod to use a ConfigMap](https://kubernetes.io/docs/tasks/configure-pod-container/configmap/)

Example Pod snippet using `valueFrom.configMapKeyRef`:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: dapi-test-pod
spec:
  containers:
  - name: test-container
    image: k8s.gcr.io/busybox
    command: [ "/bin/sh", "-c", "env" ]
    env:
      - name: SPECIAL_LEVEL_KEY
        valueFrom:
          configMapKeyRef:
            name: special-config
            key: special.how
  restartPolicy: Never
```

Example Pod snippet using `envFrom` to import all keys:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: dapi-test-pod
spec:
  containers:
  - name: test-container
    image: k8s.gcr.io/busybox
    command: [ "/bin/sh", "-c", "env" ]
    envFrom:
      - configMapRef:
          name: special-config
  restartPolicy: Never
```

## Summary

* We inspected a Pod's environment variables and identified `APP_COLOR`.
* We attempted to change the Pod env var (immutable fields prevent direct updates), used `kubectl edit` to create a local manifest, then replaced the Pod with `kubectl replace --force`.
* We created a ConfigMap (`webapp-config-map`) and updated the Pod to import that ConfigMap using `envFrom`.
* Finally, we verified the application picked up the new color provided by the ConfigMap.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/2ddcf79b-abb0-4aeb-ad0c-3d54c7b4fc64/lesson/f77d10fe-6407-4607-9462-fdd46cd16e61)
