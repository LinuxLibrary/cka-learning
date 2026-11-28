# 2025 Updates Lab Solution Validating and Mutating Admission Controllers

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Scheduling/2025-Updates-Lab-Solution-Validating-and-Mutating-Admission-Controllers/page.md

> Hands-on lab demonstrating Kubernetes mutating and validating admission controllers, including webhook deployment, TLS secret creation, webhook configuration, invocation order, and testing Pod admission behaviors.

This lesson walks through a hands-on lab for Kubernetes mutating and validating admission controllers. It explains the concepts, shows the invocation order, and guides you through deploying a demo webhook server, creating TLS secrets, applying webhook configuration, and testing Pod admission behavior with three example manifests.

1. Which combination is correct for mutating vs validating admission controllers?

* `NamespaceAutoProvision` is a mutating admission controller — it alters cluster state by automatically creating namespaces.
* `NamespaceExists` (or `namespace-exists`) is a validating admission controller — it enforces checks to accept or reject requests based on namespace existence.

Therefore, the correct pairing is: NamespaceAutoProvision = mutating, NamespaceExists = validating.

2. What is the invocation order for admission controllers?

* Mutating webhooks run first; once they mutate the object, validating webhooks run against the (potentially mutated) object.

Mutating webhooks can modify requests (for example, set secure defaults). Those modifications are then evaluated by validating webhooks, which may accept or reject the request.

***

## Lab steps (overview)

* Create the `webhook-demo` namespace
* Create a TLS Secret for the webhook server
* Deploy the webhook Deployment and Service
* Apply the MutatingWebhookConfiguration
* Test three Pod manifests to observe mutation, override behavior, and validation rejection

***

### Create the namespace

Create the `webhook-demo` namespace:

```bash theme={null}
kubectl create ns webhook-demo
```

Verify it exists:

```bash theme={null}
kubectl get ns
```

Example output:

```text theme={null}
NAME              STATUS  AGE
default           Active  37m
kube-node-lease   Active  37m
kube-public       Active  37m
kube-system       Active  37m
webhook-demo      Active  3s
```

***

### Create the TLS Secret for the webhook server

A TLS certificate and key were generated beforehand at `/root/keys/webhook-server-tls.crt` and `/root/keys/webhook-server-tls.key`. Create a TLS secret in the `webhook-demo` namespace:

```bash theme={null}
kubectl -n webhook-demo create secret tls webhook-server-tls \
  --cert "/root/keys/webhook-server-tls.crt" \
  --key "/root/keys/webhook-server-tls.key"
```

Expected output:

```text theme={null}
secret/webhook-server-tls created
```

***

### Deploy the webhook server and Service

Apply the Deployment and Service manifests:

```bash theme={null}
kubectl apply -f webhook-deployment.yaml
kubectl apply -f webhook-service.yaml
```

Example output:

```text theme={null}
deployment.apps/webhook-server created
service/webhook-server created
```

Files in the working directory (context):

```text theme={null}
keys
pod-with-defaults.yaml
pod-with-conflict.yaml
pod-with-override.yaml
webhook-configuration.yaml
webhook-deployment.yaml
webhook-service.yaml
```

***

### Inspect and apply the MutatingWebhookConfiguration

The provided `webhook-configuration.yaml` targets `CREATE` operations on `pods`. Key excerpt:

```yaml theme={null}
webhooks:
  - name: webhook-server.webhook-demo.svc
    clientConfig:
      service:
        name: webhook-server
        namespace: webhook-demo
        path: "/mutate"
      caBundle: LS0tLS1CRUdJTiBDRVJUSUZJQ0FURS0tLS0tCk1JSUR...
    rules:
      - operations: [ "CREATE" ]
        apiGroups: [""]
        apiVersions: ["v1"]
        resources: ["pods"]
```

Apply the webhook configuration:

```bash theme={null}
kubectl apply -f webhook-configuration.yaml
```

When applying, you may see deprecation warnings if an older API version is used.

Warning: `admissionregistration.k8s.io/v1beta1` MutatingWebhookConfiguration is deprecated in v1.16+ and removed in v1.22+. Use `admissionregistration.k8s.io/v1` where possible.

Example output when applying:

```text theme={null}
mutatingwebhookconfiguration.admissionregistration.k8s.io/demo-webhook created
```

***

## What the demo mutating webhook does

The demo mutating webhook implements simple, common behavior around Pod security:

* If a Pod has no `securityContext` set, the webhook mutates the Pod to set:
  * `runAsNonRoot: true`
  * `runAsUser: 1234`
* If a Pod explicitly sets `runAsNonRoot: false`, the webhook respects that explicit decision and does not override it.
* A validating admission controller (deployed in the lab) enforces consistency and will reject Pods with conflicting settings (for example, `runAsNonRoot: true` while `runAsUser: 0`).

***

## Tests

Below are the three test cases you can apply to verify mutation, override behavior, and validation.

| Test | Manifest | Expected behavior |
| - | - | - |
| Test 1 — Apply defaults | `pod-with-defaults.yaml` | Mutating webhook injects `runAsNonRoot: true` and `runAsUser: 1234`. |
| Test 2 — Explicit override | `pod-with-override.yaml` | Explicit `runAsNonRoot: false` prevents mutation; Pod runs as allowed (root). |
| Test 3 — Conflicting settings | `pod-with-conflict.yaml` | Validating webhook (or API server) rejects the Pod due to conflict (`runAsNonRoot: true` vs `runAsUser: 0`). |

***

### Test 1 — Pod with no security context (defaults applied by the mutating webhook)

pod-with-defaults.yaml:

```yaml theme={null}
# pod-with-defaults.yaml
# A pod with no securityContext specified.
# Without the webhook, it would run as user root (0). The webhook mutates it
# to run as the non-root user with uid 1234.
apiVersion: v1
kind: Pod
metadata:
  name: pod-with-defaults
  labels:
    app: pod-with-defaults
spec:
  restartPolicy: OnFailure
  containers:
    - name: busybox
      image: busybox
      command: ["sh", "-c", "echo I am running as user $(id -u)"]
```

Apply it:

```bash theme={null}
kubectl apply -f pod-with-defaults.yaml
```

Inspect the Pod to see the mutated security context:

```bash theme={null}
kubectl get pod pod-with-defaults -o yaml
```

You should find the webhook-applied defaults under the Pod (or container) securityContext:

```yaml theme={null}
securityContext:
  runAsNonRoot: true
  runAsUser: 1234
```

***

### Test 2 — Pod with an explicit override allowing root

pod-with-override.yaml:

```yaml theme={null}
# pod-with-override.yaml
# A pod with a securityContext explicitly allowing it to run as root.
# The explicit setting prevents the webhook from applying more secure defaults.
apiVersion: v1
kind: Pod
metadata:
  name: pod-with-override
  labels:
    app: pod-with-override
spec:
  restartPolicy: OnFailure
  securityContext:
    runAsNonRoot: false
  containers:
    - name: busybox
      image: busybox
      command: ["sh", "-c", "echo I am running as user $(id -u)"]
```

Apply it:

```bash theme={null}
kubectl apply -f pod-with-override.yaml
```

The Pod will be created, and the mutating webhook will not override the explicit `runAsNonRoot: false` setting.

***

### Test 3 — Pod with conflicting security context (should be rejected)

pod-with-conflict.yaml:

```yaml theme={null}
# pod-with-conflict.yaml
apiVersion: v1
kind: Pod
metadata:
  name: pod-with-conflict
  labels:
    app: pod-with-conflict
spec:
  restartPolicy: OnFailure
  securityContext:
    runAsNonRoot: true
  containers:
    - name: busybox
      image: busybox
      securityContext:
        runAsUser: 0
      command: ["sh", "-c", "echo I am running as user $(id -u)"]
```

Apply it:

```bash theme={null}
kubectl apply -f pod-with-conflict.yaml
```

Expected result:

* The API server or validating admission controller rejects the Pod because `runAsNonRoot: true` conflicts with `runAsUser: 0`.

Example rejection message:

```text theme={null}
Error from server: error when creating "pod-with-conflict.yaml": admission webhook "..." denied the request: runAsNonRoot: true conflicts with runAsUser: 0
```

***

## Summary

* Mutating webhooks run before validating webhooks.
* Mutating webhooks are suitable to set secure defaults (for example, `runAsNonRoot: true` and `runAsUser: 1234`).
* Explicit Pod-level settings (e.g., `runAsNonRoot: false`) prevent the mutating webhook from overriding an explicit decision.
* Validating admission controllers ensure configuration consistency and will reject conflicting security settings (e.g., `runAsNonRoot: true` with `runAsUser: 0`).

## Links and References

* [Kubernetes Admission Controllers](https://kubernetes.io/docs/reference/access-authn-authz/admission-controllers/)
* [MutatingWebhookConfiguration API](https://kubernetes.io/docs/reference/generated/kubernetes-api/v1.27/#mutatingwebhookconfiguration-v1-admissionregistration-k8s-io)
* [ValidatingWebhookConfiguration API](https://kubernetes.io/docs/reference/generated/kubernetes-api/v1.27/#validatingwebhookconfiguration-v1-admissionregistration-k8s-io)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/4e981330-0036-4e90-b32d-379759ea3910)
