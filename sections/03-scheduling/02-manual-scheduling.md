# Manual Scheduling

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Scheduling/Manual-Scheduling/page.md

> Explains how to manually schedule Kubernetes Pods by setting nodeName during creation or creating a Binding, covering use cases, commands, RBAC and best practices.

This lesson explains how to manually schedule a Pod onto a specific node in Kubernetes. Use cases include clusters without a scheduler, situations where you don't want to rely on the built-in scheduler, or when you need exact control over which node runs a Pod.

## How the scheduler works (under the hood)

Every Pod has a `nodeName` field. By default, the `nodeName` field is not set in the Pod manifest you create. The Kubernetes scheduler watches for Pods that do not have `nodeName` set, selects a suitable node, and binds the Pod to that node. The scheduler's bind operation creates a `Binding` object (v1 Binding) for the Pod, which results in the Pod’s `nodeName` being set and the Pod being scheduled onto the chosen node.

There are two manual ways to schedule a Pod:

* Set `nodeName` in the Pod manifest at creation time (simplest).
* Create a `Binding` for an already-created Pod (mimics what the scheduler does).

## Option 1 — Set nodeName in the Pod manifest (creation time)

This is the simplest manual scheduling approach: specify the node you want the Pod to run on when creating the Pod.

Example Pod manifest that pins the Pod to `node02`:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: nginx
  labels:
    name: nginx
spec:
  containers:
  - name: nginx
    image: nginx
    ports:
    - containerPort: 8080
  nodeName: node02
```

Apply it:

```bash theme={null}
kubectl apply -f pod.yaml
```

If the target node exists and the Pod can be scheduled there, the Pod transitions from `Pending` to `Running`:

```bash theme={null}
$ kubectl get pods
NAME    READY   STATUS    RESTARTS   AGE
nginx   0/1     Pending   0          3s

$ kubectl get pods -o wide
NAME    READY   STATUS    RESTARTS   AGE   IP          NODE
nginx   1/1     Running   0          9s   10.40.0.4   node02
```

Important details:

* `nodeName` can only be set at Pod creation time. It is effectively immutable and cannot be modified on an existing Pod.
* Use this method when you know exactly which node should host the Pod and you can control the manifest used to create the Pod.

## Option 2 — Create a Binding for an existing Pod

If a Pod was created without `nodeName`, you can bind it to a node by creating a `Binding` object and POSTing it to the Pod's `binding` subresource. This is exactly what the scheduler does when it schedules a Pod.

Example `Binding` JSON that binds the Pod `nginx` in the `default` namespace to `node02`:

```json theme={null}
{
  "apiVersion": "v1",
  "kind": "Binding",
  "metadata": {
    "name": "nginx"
  },
  "target": {
    "apiVersion": "v1",
    "kind": "Node",
    "name": "node02"
  }
}
```

POST the binding to the API at the path:
`/api/v1/namespaces/<namespace>/pods/<pod>/binding`

One convenient way to do this locally is with `kubectl proxy` and `curl`:

```bash theme={null}
# Start kubectl proxy (runs in foreground unless backgrounded)
kubectl proxy &

# Post the binding JSON to bind the pod to node02
curl -X POST \
  -H "Content-Type: application/json" \
  --data-binary @binding.json \
  http://127.0.0.1:8001/api/v1/namespaces/default/pods/nginx/binding
```

(Replace `default`, `nginx`, and `node02` with your namespace, Pod name, and node name as needed.)

Manually creating a Binding requires RBAC permission to create the `binding` subresource for the Pod. In many clusters, this capability is limited to controller accounts (for example, the scheduler); regular users may not have permission by default.

## Behavior when no scheduler is present

If there is no scheduler watching for unscheduled Pods, Pods without a `nodeName` remain in `Pending` state until they are:

* manually bound (via `nodeName` on creation or a `Binding`), or
* handled by a scheduler that is later started/installed.

## Quick comparison (at-a-glance)

| Method | When to use | Notes |
| - | - | - |
| Set `nodeName` in Pod manifest | You control Pod creation and want direct placement | `nodeName` is immutable after creation |
| Create a `Binding` object | Pod already exists without `nodeName` | Requires POST to `namespaces/<ns>/pods/<pod>/binding` and proper RBAC |

## Best practices and tips

* Prefer higher-level primitives (Deployments, DaemonSets, StatefulSets) along with node selectors, node affinity, or taints/tolerations for scheduler-driven placement. Manual scheduling is useful in labs, debugging, or very specific control scenarios.
* For reproducible automation, generate manifests (with `nodeName`) or control who can create `Binding` objects via RBAC.
* When scripting binds via the API, use `kubectl proxy` for local testing or interact directly with the API server using a properly-configured client certificate/token.

## Summary

Manual scheduling in Kubernetes is achieved by either:

1. Setting `nodeName` in the Pod manifest at creation time, or
2. Creating and POSTing a `Binding` object for an already-created Pod.

Both approaches bypass (or mimic) the scheduler's bind operation. Choose the one that fits your workflow, and ensure the actor performing the binding has the necessary RBAC permissions.

## Links and references

* [Kubernetes Scheduler Overview](https://kubernetes.io/docs/concepts/scheduling-eviction/kube-scheduler/)
* [Pods — Assigning Pods to Nodes](https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/)
* [API Reference — Binding](https://kubernetes.io/docs/reference/generated/kubernetes-api/v1.26/#binding-v1-core)
* [kubectl proxy documentation](https://kubernetes.io/docs/tasks/access-application-cluster/access-cluster/#enabling-unauthenticated-access-to-the-kubernetes-api)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/bfeaac1b-93ca-4b4e-b32a-224ad6395b02)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/a34b845d-9e93-480c-b2fa-bad9114f4338)
