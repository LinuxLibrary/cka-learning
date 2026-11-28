# Scheduling Section Introduction

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Scheduling/Scheduling-Section-Introduction/page.md

> Overview of Kubernetes scheduling concepts and hands-on techniques to control Pod placement across clusters.

This lesson dives into Kubernetes scheduling: how the scheduler decides which node runs a Pod and the options you have to influence that decision. We'll move beyond basic scheduler installation and configuration to explore hands-on techniques for controlling Pod placement across a cluster.

You will practice common scheduling patterns and configuration points that production clusters use to guarantee reliability, performance, and operational clarity.

Topics covered (in sequence)

* Manual scheduling — assign a Pod to a specific node using `spec.nodeName` or `nodeSelector`.
* DaemonSets — ensure one Pod runs on each node (or a subset) for cluster-wide services.
* Labels and selectors — how controllers and Pods use labels to influence placement.
* Resource requests and limits — how CPU and memory `requests` affect scheduling decisions and bin-packing.
* Multiple schedulers — run and configure more than one scheduler and assign Pods to alternate schedulers.
* Scheduler events — view and interpret events emitted when scheduling succeeds or fails.

Below is a concise overview of each topic and why it matters.

| Topic | Why it matters | Example / Resource |
| - | -: | - |
| Manual scheduling | Force a Pod onto a particular node for troubleshooting or special hardware | Use `spec.nodeName` or `nodeSelector` in the Pod manifest |
| DaemonSets | Run one instance of a Pod per node (or per labeled subset) for logging, monitoring, or networking | `kubectl create daemonset` or see the `DaemonSet` API |
| Labels & selectors | Decouple controllers from nodes and enable flexible placement policies | Use `metadata.labels` and `spec.selector` in controllers |
| Resource requests & limits | Ensure the scheduler places Pods where resources exist and avoid overcommit | `resources.requests` / `resources.limits` in Pod spec |
| Multiple schedulers | Support custom scheduling policies or multi-tenancy by assigning Pods to named schedulers | Use `spec.schedulerName` and run an alternate scheduler process |
| Scheduler events | Debug scheduling failures and watch the scheduling lifecycle | `kubectl describe pod` and `kubectl get events` |

Before you start the exercises, make sure you have a working kubeconfig and cluster access. Familiarity with Pod manifests, `kubectl` basics, and labels/selectors will help you move through the tasks faster.

Recommended reading:

* [Kubernetes Scheduling Overview](https://kubernetes.io/docs/concepts/scheduling-eviction/)
* [DaemonSet](https://kubernetes.io/docs/concepts/workloads/controllers/daemonset/)

We'll proceed through hands-on tasks that reinforce each concept with example manifests and `kubectl` commands. Follow the sequence above so each exercise builds on prior topics. Let's get started — enjoy the exercises.

![A presentation slide titled "Scheduling" with a dark blue left panel and two teal markers on the white area listing "05 Multiple Schedulers" and "06 Scheduler Events." The slide also shows a small "© Copyright KodeKloud" at the bottom left.](https://mintcdn.com/kodekloud-c4ac6d9a/pXrdl7vTZCGrBGHr/images/Certified-Kubernetes-Administrator-CKA/Scheduling/Scheduling-Section-Introduction/scheduling-slide-multiple-schedulers-events.jpg?fit=max\&auto=format\&n=pXrdl7vTZCGrBGHr\&q=85\&s=ff19223647ada3a29329383930d503b9)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/5e3dfca7-9f2f-41ea-bc35-0be1e71da107)
