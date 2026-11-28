# Configuring Scheduler Profiles

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Scheduling/Configuring-Scheduler-Profiles/page.md

> Explains Kubernetes scheduler profiles, scheduling pipeline, extension points and plugins, and how to configure multi profile kube scheduler to customize Pod placement

In this lesson you'll learn what scheduler profiles are, how they affect Pod placement, and how to customize scheduling behavior using the Kubernetes scheduling framework and multi-profile kube-scheduler.

## How the scheduler selects a Node (recap)

When a Pod is created the scheduler follows a multi-step process:

* The Pod enters the scheduling queue and is ordered by priority.
* The scheduler filters out Nodes that cannot meet the Pod's requirements.
* Remaining Nodes are scored according to configured scoring rules.
* The scheduler binds the Pod to the Node with the highest resulting score.

Example: a Pod requiring 10 CPU

* Only Nodes with at least 10 CPUs available will be considered.
* Pods are ordered in the scheduling queue by priority; higher priority Pods are processed first.

To give a Pod higher priority create a PriorityClass:

```yaml theme={null}
apiVersion: scheduling.k8s.io/v1
kind: PriorityClass
metadata:
  name: high-priority
value: 1000000
globalDefault: false
description: "High priority class for important pods."
```

Pod referencing that PriorityClass:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: simple-webapp-color
spec:
  priorityClassName: high-priority
  containers:
  - name: simple-webapp-color
    image: simple-webapp-color
    resources:
      requests:
        memory: "1Gi"
        cpu: "10"
```

## Scheduling pipeline: phases, extension points, and example plugins

The scheduling framework exposes multiple extension points where plugins can run. Below is a concise mapping of the common phases, their purpose, and example plugins:

| Phase / Pipeline Stage | Purpose | Example plugins / behavior |
| - | -: | - |
| Scheduling queue | Sort Pods waiting to be scheduled (ordering) | `PrioritySort` orders Pods by `PriorityClass` and priority value |
| Filter (feasibility) | Reject Nodes that cannot host the Pod | `NodeResourcesFit` (rejects Nodes lacking requested CPU/memory), `NodeName`, `NodeUnschedulable` |
| Score (preference) | Score feasible Nodes to express preference; does not reject | `NodeResourcesFit` (scores by leftover resources), `ImageLocality` (scores Nodes with the image cached) |
| Bind | Create the binding to place the Pod on a chosen Node | `DefaultBinder` binds the Pod to the selected Node |

Plugins may implement one or more extension points (for example, `NodeResourcesFit` participates in both Filter and Score).

### Notes on scoring vs filtering

* Filter plugins determine whether a Node is feasible (yes/no).
* Score plugins assign numeric scores to feasible Nodes to indicate preference; they never reject a Node.

## Scheduling queue and plugins lifecycle

The scheduling framework offers many extension points where plugins can be invoked:

* Queue sort (order Pods): `PrioritySort`
* preFilter, filter, postFilter
* preScore, score
* reserve, permit
* preBind, bind, postBind

A plugin may implement any subset of these hooks, and it can be configured independently per hook.

![A slide titled "Extension Points" showing scheduler stages—Scheduling Queue, Filtering, Scoring, and Binding—with example plugin hooks (prefilter/filter/postfilter, preScore/score/reserve, permit/preBind/bind/postBind). Under each stage are named plugins like PrioritySort, NodeResourcesFit, ImageLocality, and DefaultBinder.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Scheduling/Configuring-Scheduler-Profiles/scheduler-extension-points-plugins-hooks.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=cda4db767f1766190288be288f3254f8)

## Examples of Pod placement constraints

Pod pinned to a specific Node using `nodeName`:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: nginx
  labels:
    name: nginx
spec:
  nodeName: controlplane
  containers:
  - name: nginx
    image: nginx
```

Cordoning (marking a Node unschedulable) and inspecting Node status:

```bash theme={null}
# Mark a node unschedulable (cordon)
$ kubectl cordon controlplane

# Example output from `kubectl describe node` showing the node is unschedulable
$ kubectl describe node controlplane
Name:                   controlplane
Roles:                  control-plane
CreationTimestamp:      Thu, 06 Oct 2022 06:19:57 -0400
Taints:                 node.kubernetes.io/unschedulable:NoSchedule
Unschedulable:          true
Lease:
```

## Configuring custom behavior: scheduler binaries vs. scheduler profiles

Historically you might run multiple scheduler processes (each with its own binary and config) such as `default-scheduler`, `my-scheduler`, `my-scheduler-2`. This approach increases operational overhead and can introduce race conditions when multiple independent schedulers interact with the same cluster.

Since Kubernetes 1.18, kube-scheduler supports multiple scheduling profiles in a single process. Each profile behaves like an independent scheduler (it has its own `schedulerName`) but runs inside the same kube-scheduler process.

Comparison:

| Approach | Pros | Cons |
| - | - | - |
| Multiple scheduler binaries | Complete isolation per binary | Operational overhead, multiple processes, potential race conditions |
| Multi-profile single kube-scheduler | One process, multiple logical schedulers via profiles | Needs careful profile configuration to avoid overlap |

Minimal example using multiple profiles in one kube-scheduler configuration:

```yaml theme={null}
apiVersion: kubescheduler.config.k8s.io/v1
kind: KubeSchedulerConfiguration
profiles:
- schedulerName: my-scheduler-2
- schedulerName: my-scheduler-3
- schedulerName: my-scheduler-4
- schedulerName: default-scheduler
```

## Configuring plugins per profile

Under each `profile` you can enable or disable plugins for specific extension points. This allows different scheduling policies to coexist and be selected by Pods that set `spec.schedulerName`.

Example: enabling/disabling plugins per profile

```yaml theme={null}
apiVersion: kubescheduler.config.k8s.io/v1
kind: KubeSchedulerConfiguration
profiles:
- schedulerName: my-scheduler-2
  plugins:
    score:
      enabled:
      - name: MyCustomPluginA
      - name: MyCustomPluginB
      disabled:
      - name: TaintToleration

- schedulerName: my-scheduler-3
  plugins:
    preScore:
      disabled:
      - name: '*'
    score:
      disabled:
      - name: '*'

- schedulerName: my-scheduler-4
  # This profile can have its own plugin customizations
```

Notes on plugin names and patterns:

* Use exact plugin names or wildcard patterns (for example, `'*'`) to disable all plugins for an extension point.
* Each extension point under `plugins:` accepts `enabled:` and `disabled:` lists.

## How Pods select a profile

* A Pod is scheduled by the profile whose `schedulerName` matches the Pod's `spec.schedulerName`.
* If a Pod does not set `spec.schedulerName`, it is scheduled by the cluster's default scheduler profile (typically `default-scheduler`).

## Additional references

For the original design and rationale, see the [KEP 1451 (multi-scheduling profiles)](https://github.com/kubernetes/enhancements/blob/master/keps/sig-scheduling/1451-multi-scheduling-profiles/README.md) and the [Scheduling Framework documentation](https://kubernetes.io/docs/concepts/scheduling-eviction/scheduling-framework/) for details on extension points and plugin implementation.

## Summary

* The scheduler pipeline includes queue sorting, filtering, scoring, and binding, with several extension points between them.
* Plugins are the primary mechanism for customizing scheduling behavior and can be configured at multiple hooks.
* Multi-profile kube-scheduler (since Kubernetes 1.18) lets you run multiple logical schedulers (profiles) within a single kube-scheduler process; each profile can enable or disable plugins independently and is selected by Pods via `spec.schedulerName`.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/57fc8d59-a0cc-408b-b431-0547f576c6bd)
