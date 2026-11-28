# Lab Solution Security Contexts

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Security/Lab-Solution-Security-Contexts/page.md

> Walkthrough for Kubernetes securityContext that shows how to inspect container UID, override Pod user per container, and add Linux capabilities like SYS_TIME and NET_ADMIN

This walkthrough shows the commands and YAML edits needed to complete the Kubernetes security context lab: inspecting the user inside a container, overriding Pod-level user settings at the container level, and adding Linux capabilities such as `SYS_TIME` and `NET_ADMIN`. Each step preserves the original sequence and provides validation commands.

Use `kubectl exec` to run `whoami` or `id -u` inside a container to determine which user or UID the process is running as. `whoami` prints a username (if one exists for the UID), while `id -u` prints the numeric UID.

***

## 1) Which user is used to execute the sleep process inside the ubuntu-sleeper Pod?

First confirm the Pod exists, then exec into it:

```bash theme={null}
kubectl get pods

kubectl exec -it ubuntu-sleeper -- whoami
```

Expected output when the container runs as root:

```text theme={null}
root
```

If there is no passwd entry for the numeric UID, `whoami` may not return a username—use `id -u` instead:

```bash theme={null}
kubectl exec -it ubuntu-sleeper -- id -u
```

Answer: Root

***

## 2) Edit the ubuntu-sleeper Pod so the sleep process runs with UID 1010

Steps to change the Pod to run as UID `1010`:

1. Export the Pod manifest to a file so you can make the required change:

```bash theme={null}
kubectl get pod ubuntu-sleeper -o yaml > ubuntu-sleeper.yaml
```

2. Edit `ubuntu-sleeper.yaml`. Add (or update) the Pod-level `securityContext.runAsUser` under `spec`:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: ubuntu-sleeper
spec:
  securityContext:
    runAsUser: 1010
  containers:
  - name: ubuntu
    image: ubuntu
    command: ["sleep", "4800"]
    imagePullPolicy: Always
    resources: {}
    terminationMessagePath: /dev/termination-log
    terminationMessagePolicy: File
    volumeMounts:
    - mountPath: /var/run/secrets/kubernetes.io/serviceaccount
      name: kube-api-access
      readOnly: true
  restartPolicy: Always
  serviceAccountName: default
  terminationGracePeriodSeconds: 30
```

3. Delete and recreate the Pod. Many Pod fields cannot be updated in-place, so recreate the Pod after editing the manifest.

Using `--force` and immediate deletion can leave the old process running on the node briefly. Prefer graceful deletion when possible.

```bash theme={null}
kubectl delete pod ubuntu-sleeper --force
kubectl apply -f ubuntu-sleeper.yaml
kubectl get pods
```

4. Validate the numeric UID inside the container:

```bash theme={null}
kubectl exec -it ubuntu-sleeper -- id -u
```

Expected output:

```text theme={null}
1010
```

***

## 3) Given `multi-pod.yaml`: with what user are processes in the `web` container started?

Inspect the manifest. The Pod-level `securityContext` sets `runAsUser: 1001`, but the `web` container has its own container-level `securityContext`:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: multi-pod
spec:
  securityContext:
    runAsUser: 1001
  containers:
  - image: ubuntu
    name: web
    command: ["sleep", "5000"]
    securityContext:
      runAsUser: 1002

  - image: ubuntu
    name: sidecar
    command: ["sleep", "5000"]
```

Because container-level settings override Pod-level settings, the `web` container runs as UID `1002`.

Answer: 1002

Container-level `securityContext` overrides Pod-level `securityContext` for properties such as `runAsUser`.

***

## 4) With what user are processes in the `sidecar` container started?

The `sidecar` container has no container-level `securityContext`, so it inherits the Pod-level `runAsUser: 1001`.

Answer: 1001

***

## 5) Update the ubuntu-sleeper Pod to run as root and add the SYS\_TIME capability

To run as root and grant the `SYS_TIME` capability to the container:

1. Edit `ubuntu-sleeper.yaml`. You can either remove `runAsUser` so the container uses the default (root), or explicitly set it to `0`. Add a container-level `securityContext.capabilities.add` list that includes `SYS_TIME`. Example (remove Pod-level `runAsUser` to rely on the default root):

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: ubuntu-sleeper
spec:
  containers:
  - name: ubuntu
    image: ubuntu
    command: ["sleep", "4800"]
    imagePullPolicy: Always
    securityContext:
      capabilities:
        add:
          - SYS_TIME
    resources: {}
    terminationMessagePath: /dev/termination-log
    terminationMessagePolicy: File
    volumeMounts:
    - mountPath: /var/run/secrets/kubernetes.io/serviceaccount
      name: kube-api-access
      readOnly: true
  restartPolicy: Always
  serviceAccountName: default
  terminationGracePeriodSeconds: 30
```

2. Recreate the Pod:

```bash theme={null}
kubectl delete pod ubuntu-sleeper --force
kubectl apply -f ubuntu-sleeper.yaml
kubectl get pods
```

3. Validate capability and UID as needed. Checking effective capabilities often requires tools inside the image (e.g., `capsh`), or you can verify that operations requiring `SYS_TIME` succeed.

***

## 6) Add the NET\_ADMIN capability to the Pod

To add `NET_ADMIN`, include it in the container `capabilities.add` list alongside `SYS_TIME`. Example:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: ubuntu-sleeper
spec:
  containers:
  - name: ubuntu
    image: ubuntu
    command: ["sleep", "4800"]
    imagePullPolicy: Always
    securityContext:
      capabilities:
        add:
          - SYS_TIME
          - NET_ADMIN
    resources: {}
    terminationMessagePath: /dev/termination-log
    terminationMessagePolicy: File
    volumeMounts:
    - mountPath: /var/run/secrets/kubernetes.io/serviceaccount
      name: kube-api-access
      readOnly: true
  restartPolicy: Always
  serviceAccountName: default
  terminationGracePeriodSeconds: 30
```

Apply the change by recreating the Pod:

```bash theme={null}
kubectl delete pod ubuntu-sleeper --force
kubectl apply -f ubuntu-sleeper.yaml
kubectl get pods
```

***

## Quick answers summary

| Question | Result |
| - | - |
| 1) User running sleep in `ubuntu-sleeper` (default) | Root |
| 2) After editing Pod to `runAsUser: 1010` | `1010` |
| 3) `web` container in `multi-pod.yaml` | `1002` (container-level override) |
| 4) `sidecar` container in `multi-pod.yaml` | `1001` (inherits Pod-level) |
| 5) Run as root + add `SYS_TIME` | Add `SYS_TIME` under container `securityContext.capabilities.add` |
| 6) Add `NET_ADMIN` | Add `NET_ADMIN` to the same capabilities list |

***

## Validation tips and references

* Use `kubectl exec -it <pod> -- id -u` to see the numeric UID.
* To inspect capabilities inside a running container you may need utilities like `capsh` or run a small privileged debug container.
* For more details:
  * Kubernetes Pod Security Context: [https://kubernetes.io/docs/tasks/configure-pod-container/security-context/](https://kubernetes.io/docs/tasks/configure-pod-container/security-context/)
  * Kubernetes Containers Security Context: [https://kubernetes.io/docs/concepts/policy/pod-security-policy/](https://kubernetes.io/docs/concepts/policy/pod-security-policy/) (and related security docs)
  * Linux capabilities overview: [https://man7.org/linux/man-pages/man7/capabilities.7.html](https://man7.org/linux/man-pages/man7/capabilities.7.html)

That completes the lab solution for security contexts: determining the effective UID, using container-level overrides, and adding capabilities such as `SYS_TIME` and `NET_ADMIN`.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/7c215ca1-7d31-493a-b3d0-ef4fe39db467)
