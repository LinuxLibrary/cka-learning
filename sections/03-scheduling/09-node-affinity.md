# Node Affinity

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Scheduling/Node-Affinity/page.md

> Explains Kubernetes node affinity, showing operators, required and preferred scheduling rules, examples, weights, and best practices for controlling which nodes Pods are scheduled onto.

In this lesson we'll cover Kubernetes node affinity — a flexible way to control which nodes a Pod can be scheduled onto. Node affinity builds on the simple `nodeSelector` mechanism and adds more expressive operators, logical combinations, and scheduling preferences so you can describe placement rules that match your cluster topology and workload requirements.

![A dark-themed diagram titled "PODs to Nodes" showing three server/device illustrations — a larger one on the left labeled "Large" and two smaller ones to the right. Each device has an icon and label beneath it: Node 1, Node 2, and Node 3.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Scheduling/Node-Affinity/pods-to-nodes-three-devices.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=0f061fa616f4209daac073c83360b2b6)

Why node affinity? Suppose you have a large data-processing Pod that must run on a large node (node01). The simplest way to express this is with a `nodeSelector`, but `nodeSelector` only supports exact-match semantics and cannot express logical operators (OR/NOT), existence checks, or weighted preferences.

Example: nodeSelector (exact-match only)

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: myapp-pod
spec:
  containers:
    - name: data-processor
      image: data-processor
  nodeSelector:
    size: Large
```

Node affinity offers equivalent placement rules, plus many additional capabilities. You can express match operators such as `In`, `NotIn`, `Exists`, `DoesNotExist`, `Gt`, and `Lt`. You can also mark rules as required or preferred.

Equivalent required node affinity example:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: myapp-pod
spec:
  containers:
    - name: data-processor
      image: data-processor
  affinity:
    nodeAffinity:
      requiredDuringSchedulingIgnoredDuringExecution:
        nodeSelectorTerms:
          - matchExpressions:
              - key: size
                operator: In
                values:
                  - Large
```

What the fields mean:

* `affinity.nodeAffinity` holds node placement rules.
* `requiredDuringSchedulingIgnoredDuringExecution` encodes scheduling and execution behavior (see below).
* `nodeSelectorTerms` is an array of terms; each term is a conjunction of `matchExpressions`. Multiple terms act like OR between terms.
* Each `matchExpression` contains a `key`, an `operator` (for example `In`, `NotIn`, `Exists`), and optionally `values`.

Examples for common match patterns:

* Match multiple acceptable sizes (OR via `values`):

```yaml theme={null}
matchExpressions:
  - key: size
    operator: In
    values:
      - Large
      - Medium
```

* Exclude a particular label value:

```yaml theme={null}
matchExpressions:
  - key: size
    operator: NotIn
    values:
      - Small
```

* Require label presence regardless of value:

```yaml theme={null}
matchExpressions:
  - key: size
    operator: Exists
```

Operators at a glance

| Operator | Meaning | Example |
| - | - | - |
| `In` | Value must be one of the listed values | `key: size`, `operator: In`, `values: [Large, Medium]` |
| `NotIn` | Value must not be any of the listed values | `key: env`, `operator: NotIn`, `values: [dev]` |
| `Exists` | Label key must exist (no `values` required) | `key: gpu`, `operator: Exists` |
| `DoesNotExist` | Label key must not exist | `key: debug`, `operator: DoesNotExist` |
| `Gt` / `Lt` | Numeric comparison of label value (stored as string) | `key: cpu`, `operator: Gt`, `values: ["4"]` |

For the complete operator semantics and examples, see the Kubernetes docs: [https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/#node-affinity](https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/#node-affinity)

Affinity behavior types
The long property names encode behavior for two phases of a Pod’s lifecycle: during scheduling and during execution.

Available (and planned) node-affinity types:

| Affinity type | Scheduling behavior | Execution-time behavior | Use case |
| - | - | - | - |
| `requiredDuringSchedulingIgnoredDuringExecution` | Pod must match at scheduling; scheduler will not place it otherwise | If labels change at runtime so the node no longer matches, Pod is not evicted | Use when placement is mandatory only at schedule time |
| `preferredDuringSchedulingIgnoredDuringExecution` | Scheduler will prefer matching nodes but may place Pod elsewhere | Changes at runtime do not cause eviction | Use for best-effort placement with weights |
| `requiredDuringSchedulingRequiredDuringExecution` (planned) | Pod must match at scheduling | If node later stops matching, enforcement could evict the Pod (not generally available) | Planned — use with caution if/when supported |

`preferredDuringSchedulingIgnoredDuringExecution` entries accept a `weight` (1–100) and a `preference` (a `nodeSelectorTerm`). The scheduler attempts to maximize the sum of weights when selecting a node.

`requiredDuringSchedulingRequiredDuringExecution` is a planned mode that would enforce affinity at runtime and could evict running Pods if node labels change. Do not rely on this behavior in production unless it is available and you understand eviction consequences.

Preferred affinity example (weights)
A preference entry pairs a `weight` with a `preference` (a `nodeSelectorTerm`). The scheduler scores nodes and tries to maximize total weight.

```yaml theme={null}
affinity:
  nodeAffinity:
    preferredDuringSchedulingIgnoredDuringExecution:
      - weight: 50
        preference:
          matchExpressions:
            - key: size
              operator: In
              values:
                - Large
```

Best practices and guidance

* Use `nodeSelector` when you need a simple exact-match requirement (it's compact and clear).
* Use `nodeAffinity` when you need complex logic: multiple values, logical combinations, existence checks, numeric comparisons, or scheduling preferences.
* Choose `required...` when the Pod absolutely must be placed on certain nodes; use `preferred...` for soft preferences so workloads remain schedulable even if preferred nodes are busy.
* Remember that `IgnoredDuringExecution` means label changes after scheduling won't evict the Pod.

Quick comparison

| Feature | `nodeSelector` | `nodeAffinity` | `podAffinity` / `podAntiAffinity` |
| - | - | - | - |
| Exact-match labels | Yes | Yes | No (matches pods) |
| Logical operators (In/NotIn/Exists) | No | Yes | Yes (relative to pods) |
| Weighted preferences | No | Yes (`preferred...`) | Yes (pod affinity supports weights) |
| Complexity | Simple | More expressive | For colocating/anti-colocating pods |

Summary

* Node affinity provides richer placement controls than `nodeSelector`.
* Use `In`, `NotIn`, `Exists`, `Gt`, `Lt`, etc., to express complex rules.
* Decide between `required...` and `preferred...` based on whether constraints are mandatory or best-effort.
* Test affinity rules in a staging cluster to ensure correct scheduling and to understand any interactions with node label changes.

Links and references

* Kubernetes Node Affinity documentation: [https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/#node-affinity](https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/#node-affinity)
* Kubernetes Scheduling and Eviction concepts: [https://kubernetes.io/docs/concepts/scheduling-eviction/](https://kubernetes.io/docs/concepts/scheduling-eviction/)
* Pod affinity and anti-affinity: [https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/#affinity-and-anti-affinity](https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/#affinity-and-anti-affinity)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/19826c73-c55c-4eba-b5b2-81df0f2850b7)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/7231d50c-f8fb-44c4-9935-fb84ffb4c347)
