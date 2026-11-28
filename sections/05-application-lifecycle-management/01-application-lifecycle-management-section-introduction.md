# Application Lifecycle Management Section Introduction

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Application-Lifecycle-Management-Section-Introduction/page.md

> Overview of Kubernetes application lifecycle management covering rolling updates, configuration with ConfigMaps and Secrets, scaling strategies including HPA, and self‑healing via probes and Deployments

In this section we cover application lifecycle management for Kubernetes workloads. You’ll learn how to safely evolve running applications, configure them, scale them to meet demand, and use Kubernetes primitives to keep them healthy.

We cover four core areas:

* Rolling updates and rollbacks (how to change a live application without downtime)
* Configuring applications (using secrets and configuration primitives)
* Scaling applications (manual and automated scaling strategies)
* Self‑healing applications (probes, ReplicaSets, and Deployments)

![A presentation slide titled "Application Lifecycle Management" with a vertical list of four numbered items: Rolling Updates and Rollbacks in Deployments, Configuring Applications, Scale Applications, and Self‑Healing Applications. The left side has a dark blue panel with the title and the right side is mostly white with the numbered points.](https://mintcdn.com/kodekloud-c4ac6d9a/gJFNfF5mIbzp1GWe/images/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Application-Lifecycle-Management-Section-Introduction/application-lifecycle-management-slide.jpg?fit=max\&auto=format\&n=gJFNfF5mIbzp1GWe\&q=85\&s=4c5ecbceac28c67233609e378dfe9082)

If you’ve already completed a Kubernetes application-focused course (for example the Certified Kubernetes Application Developer), several concepts below will feel familiar — in particular rolling updates, `ConfigMap`/`Secret` usage, and basic scaling. If so, you may prefer to focus on the hands‑on exercises in this lesson.

If you already understand rolling updates and rollbacks, configuration methods (like `ConfigMap` and `Secret`), scaling strategies, and basic self‑healing primitives (`readiness`/`liveness` probes, `ReplicaSet`, `Deployment`), consider prioritizing the exercises in this lesson to practice real-world scenarios quickly.

Summary of topics and where to find the relevant Kubernetes primitives and commands:

| Topic | Key Kubernetes primitives / objects | Quick example |
| - | -: | - |
| Rolling updates & rollbacks | `Deployment`, `ReplicaSet` | Update an image: `kubectl set image deployment/my-app my-app=nginx:1.19` — rollback: `kubectl rollout undo deployment/my-app` |
| Configuring applications | `ConfigMap`, `Secret`, environment variables, volume mounts | Mount a `ConfigMap` or inject env: use `envFrom: - configMapRef: name: my-config` |
| Scaling applications | `Deployment` replicas, `HorizontalPodAutoscaler` (HPA) | Scale manually: `kubectl scale deployment my-app --replicas=5` — create HPA: `kubectl autoscale deployment my-app --min=2 --max=10 --cpu-percent=70` |
| Self‑healing applications | `readinessProbe`, `livenessProbe`, `ReplicaSet` | Example probe snippet: `readinessProbe: { httpGet: { path: /healthz, port: 8080 }, initialDelaySeconds: 5 }` |

Links and references

* [Certified Kubernetes Application Developer course](https://learn.kodekloud.com/user/courses/certified-kubernetes-application-developer-ckad)
* [Kubernetes Concepts — Deployments](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
* [Kubernetes — ConfigMaps](https://kubernetes.io/docs/concepts/configuration/configmap/)
* [Kubernetes — Secrets](https://kubernetes.io/docs/concepts/configuration/secret/)
* [Kubernetes — Horizontal Pod Autoscaler](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/)
* [Kubernetes — Pod Lifecycle: Probes](https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/2ddcf79b-abb0-4aeb-ad0c-3d54c7b4fc64/lesson/3da2782f-0972-4c8e-8454-f5a40fe0bfd4)
