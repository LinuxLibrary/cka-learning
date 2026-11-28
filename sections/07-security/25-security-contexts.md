# Security Contexts

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Security/Security-Contexts/page.md

> Explains Kubernetes securityContext settings for Pods and containers, covering runAsUser runAsGroup fsGroup capabilities best practices and troubleshooting to enforce least privilege.

When you run a Docker container, you can set security-related options such as the UID the process runs as or Linux capabilities to add/remove. Kubernetes provides equivalent controls via the `securityContext` field. Containers run inside Pods, and security settings can be defined either at the Pod level or at the container level. Pod-level settings apply to all containers in the Pod; container-level settings override Pod-level values for the same fields.

![A dark slide titled "Kubernetes Security" showing a circular diagram with user icons and two labeled buttons/boxes both reading "MAC\_ADMIN" (one orange, one blue).](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Security/Security-Contexts/kubernetes-security-mac-admin.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=56614078f65d9019b52f997000bd886a)

Container-level `securityContext` values take precedence over Pod-level values for the same fields.

Below are concise, practical examples and a quick reference for common `securityContext` fields.

## Quick field reference

| Field | Applies to | What it does | Example |
| - | -: | - | - |
| `runAsUser` | Pod or container | Sets the UID the process runs as (numeric) | `runAsUser: 1000` |
| `runAsGroup` | Pod or container | Sets the GID for the process (numeric) | `runAsGroup: 3000` |
| `fsGroup` | Pod | Sets GID for mounted volumes, used for file ownership | `fsGroup: 2000` |
| `runAsNonRoot` | Pod or container | Ensures container process is not run as UID 0 | `runAsNonRoot: true` |
| `capabilities` | Container | Add or drop Linux capabilities (e.g., `NET_ADMIN`) | `capabilities:\n  add: [ "NET_ADMIN" ]` |

For full details, see the Kubernetes docs on security contexts: [https://kubernetes.io/docs/tasks/configure-pod-container/security-context/](https://kubernetes.io/docs/tasks/configure-pod-container/security-context/)

## Examples

1. Pod-level `securityContext` (applies to all containers in the Pod)

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: secctx-pod
spec:
  # Pod-level securityContext applies to all containers unless overridden
  securityContext:
    runAsUser: 1000
    runAsGroup: 3000
    fsGroup: 2000
  containers:
  - name: ubuntu
    image: ubuntu:20.04
    command: ["sleep", "3600"]
```

2. Container-level `securityContext` (overrides Pod-level `runAsUser`)

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: secctx-container-override
spec:
  securityContext:
    runAsUser: 1000
    runAsGroup: 3000
  containers:
  - name: ubuntu
    image: ubuntu:20.04
    command: ["sleep", "3600"]
    # This container-level securityContext overrides the Pod-level runAsUser
    securityContext:
      runAsUser: 2000
      runAsNonRoot: true
```

3. Adding Linux capabilities to a container

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: secctx-capabilities
spec:
  containers:
  - name: net-tools
    image: alpine:3.18
    command: ["sleep", "3600"]
    securityContext:
      capabilities:
        add: ["NET_ADMIN", "SYS_TIME"]
        drop: ["MKNOD"]
```

## Best practices

* Always use numeric UIDs/GIDs for `runAsUser`, `runAsGroup`, and `fsGroup` in manifests.
* Prefer `runAsNonRoot: true` whenever your application is compatible — this prevents accidental UID 0 execution.
* Apply the least-privilege principle: only add capabilities that your workload truly requires and explicitly drop capabilities you do not need.
* Capabilities are applied per container; set them at the container level to avoid granting unnecessary privileges to other containers in the same Pod.
* Enforce cluster-wide security posture using PodSecurity admission, Gatekeeper, or another policy controller—these provide consistent rules across your cluster. See Pod Security Standards: [https://kubernetes.io/docs/concepts/security/pod-security-standards/](https://kubernetes.io/docs/concepts/security/pod-security-standards/)

`runAsNonRoot: true` will fail pod creation if the container image has no declared non-root user and the process would run as UID 0. Ensure your image defines a non-root user or set `runAsUser` explicitly.

## Viewing and troubleshooting

* Inspect the resolved security context of a running Pod (full manifest):

```bash theme={null}
kubectl get pod secctx-pod -o yaml
```

* See a human-readable summary and events:

```bash theme={null}
kubectl describe pod secctx-pod
```

* If a Pod fails to start due to security validation, check the Pod events and admission controller logs (if configured).

You can practice viewing and adjusting security contexts in a local cluster (e.g., kind, minikube) or a sandboxed cloud cluster. That's it for now.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/64d6108a-af51-49d4-9019-c5641a145195)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/dc4ab297-ee13-4ee9-ba36-c70608f4b3ed)
