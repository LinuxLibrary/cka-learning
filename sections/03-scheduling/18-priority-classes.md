# Priority Classes

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Scheduling/Priority-Classes/page.md

> Explains Kubernetes PriorityClass objects for assigning pod priorities, scheduling order, and preemption behavior, including creation, fields like value and globalDefault, and best practices.

Kubernetes schedules Pods according to their priority. Critical system components, important databases, or other business-critical services should run ahead of lower-priority workloads such as background jobs. PriorityClasses let you assign integer priority values to workloads so the scheduler prefers higher-priority Pods and, when necessary, evicts lower-priority Pods to make room.

PriorityClass objects are cluster-scoped (non-namespaced) and can be referenced by Pods in any namespace.

Priorities use a signed 32-bit integer range: from -2,147,483,648 to 2,147,483,647. Larger numbers indicate higher priority. Kubernetes system and control-plane classes typically use very large values (for example, around 2,000,000,000) so they outrank application-level priorities.

![A presentation slide titled "Priorities" showing four rows — Kubernetes Components, Databases, Critical Apps, and Jobs — mapped across three phone-like columns with colored dots. To the right a diagram groups "System" and "Apps" and displays priority numbers (2,000,000,000; 1,000,000,000; -2,147,483,648).](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Scheduling/Priority-Classes/priorities-kubernetes-databases-critical-apps-jobs.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=c089833a8c3a61d83184b884a393e15b)

Why use PriorityClasses

* Ensure mission-critical Pods are scheduled ahead of less-important workloads.
* Control eviction behavior during resource contention via `preemptionPolicy`.
* Provide a cluster-wide, reusable priority model by defining PriorityClass objects once and referencing them from any namespace.

Quick: list existing PriorityClasses

```bash theme={null}
$ kubectl get priorityclass
NAME                      VALUE       GLOBAL-DEFAULT   AGE     PREEMPTIONPOLICY
system-cluster-critical   2000000000  false            7m33s   PreemptLowerPriority
system-node-critical      2000001000  false            7m33s   PreemptLowerPriority
```

PriorityClass: key fields

| Field | Purpose | Example / Notes |
| - | - | - |
| `apiVersion` | API group/version for PriorityClass | `scheduling.k8s.io/v1` |
| `kind` | Resource kind | `PriorityClass` |
| `metadata.name` | Name used by Pods (`priorityClassName`) | `high-priority` |
| `value` | Integer priority used by the scheduler | `1000000000` |
| `description` | Optional human-readable description | `"Priority class for mission critical pods"` |
| `globalDefault` | If `true`, this class is the default when a Pod omits `priorityClassName` (only one allowed in the cluster) | `true` |
| `preemptionPolicy` | Controls whether Pods of this class may preempt lower-priority Pods. Valid values: `PreemptLowerPriority` (default) or `Never` | `PreemptLowerPriority` |

Creating and using a PriorityClass

* PriorityClasses are created with `apiVersion: scheduling.k8s.io/v1` and `kind: PriorityClass`.
* The `value` field is the integer priority used by the scheduler.
* `description` is optional and helps document intent.
* `globalDefault` (optional boolean) makes a single PriorityClass the default for Pods that do not specify `priorityClassName`. Only one PriorityClass may have `globalDefault: true`.

Example: define a PriorityClass and a Pod that uses it

```yaml theme={null}
apiVersion: scheduling.k8s.io/v1
kind: PriorityClass
metadata:
  name: high-priority
value: 1000000000
description: "Priority class for mission critical pods"
globalDefault: true
---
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
  priorityClassName: high-priority
```

Note: If a Pod omits `priorityClassName` and no PriorityClass is marked `globalDefault: true`, the Pod receives a default numeric priority of `0`.

Only one PriorityClass may have `globalDefault: true`. If multiple classes set `globalDefault: true`, the creation/update will be rejected.

How pod priority and preemption work

* The scheduler orders pending Pods by priority and tries to schedule higher-priority Pods first.
* If a pending higher-priority Pod cannot be scheduled because of insufficient resources, the scheduler consults the pending Pod’s `preemptionPolicy`.
  * `PreemptLowerPriority` (default): the scheduler may evict lower-priority Pods to free resources.
  * `Never`: Pods of this PriorityClass will not evict running Pods; they stay in the scheduling queue until resources become available.
* Preemption only occurs if evicting one or more lower-priority Pods would make scheduling the pending Pod feasible. The scheduler attempts to minimize eviction cost.

Visualizing scheduling order:

* Given limited resources, a Pod with priority 7 will be scheduled before a Pod with priority 5. If necessary and allowed, lower-priority Pods may be evicted to accommodate the higher-priority Pod.

![A presentation slide titled "Effect of Pod Priority" showing three phone-shaped nodes on the right running "Critical Apps" with orange priority badges labeled 7. A long "Jobs" lane on the left shows lower-priority green pods labeled 5.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Scheduling/Priority-Classes/pod-priority-critical-apps-jobs.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=f48ef9da337151dc4d4ba0b7cb2ccc6e)

Examples: preemption policy behavior

Default (explicit) — allows preemption:

```yaml theme={null}
apiVersion: scheduling.k8s.io/v1
kind: PriorityClass
metadata:
  name: high-priority
value: 1000000000
description: "Priority class for mission critical pods"
preemptionPolicy: PreemptLowerPriority
```

Non-preempting PriorityClass — never evicts others:

```yaml theme={null}
apiVersion: scheduling.k8s.io/v1
kind: PriorityClass
metadata:
  name: high-priority-nonpreempt
value: 1000000000
description: "Non-preempting priority class"
preemptionPolicy: Never
```

Important considerations

* Use high numeric priorities sparingly and document their intent — overly aggressive priorities can lead to frequent evictions and cluster instability.
* Reserve extremely large values for Kubernetes system components to avoid conflicts with application priorities.
* Monitor eviction events (`kubectl get events`, metrics, and logs) to understand how priority and preemption affect your workloads.

Further reading and references

* Kubernetes scheduling concepts: [https://kubernetes.io/docs/concepts/scheduling-eviction/](https://kubernetes.io/docs/concepts/scheduling-eviction/)
* Priority and Preemption (API reference): [https://kubernetes.io/docs/reference/generated/kubernetes-api/v1.27/#priorityclass-v1-scheduling-k8s-io](https://kubernetes.io/docs/reference/generated/kubernetes-api/v1.27/#priorityclass-v1-scheduling-k8s-io)

That's it for this lesson.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/d2a37ba9-458c-4f68-843e-28a83a851176)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/f5299818-5c75-429b-b751-154cefa82109)
