# Core Concepts Section Introduction

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Core-Concepts-Section-Introduction/page.md

> Overview of core Kubernetes concepts covering cluster architecture, API primitives like Pods and Deployments, and Services with basic networking and kubectl usage.

Welcome. In this lesson we cover the core Kubernetes concepts you need to understand how applications run on a cluster. We'll follow a clear sequence so you can build from high-level architecture down to the API objects you use every day.

* First — cluster architecture: nodes, control plane components, and how they interact.
* Next — API primitives: Pods, ReplicaSets, and Deployments (what they represent and when to use each).
* Finally — Services and network primitives: exposing workloads, service types, and basic networking patterns.

If you've already completed the [Kubernetes for the Absolute Beginners (hands-on)](https://learn.kodekloud.com/user/courses/kubernetes-for-the-absolute-beginners-hands-on-tutorial) or the [Certified Kubernetes Application Developer (CKAD)](https://learn.kodekloud.com/user/courses/certified-kubernetes-application-developer-ckad) course, you can selectively skip sections and focus on the practice tests and hands-on labs.

![A presentation slide titled "Core Concept" lists three numbered items: 01 Cluster Architecture, 02 API Primitives, and 03 Services and Other Network Primitives. A presenter stands on the right side speaking to the camera.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Core-Concepts-Section-Introduction/core-concept-cluster-api-services-presenter.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=e5d404007bd55ad2a897b82424af7420)

Suggested approach: follow the sequence — architecture → API primitives → networking — so you understand why objects exist before learning how to use them. Keep `kubectl` access to a test cluster ready for the hands-on exercises.

Learning objectives

* Describe the high-level components of a Kubernetes cluster (control plane, nodes, etcd, kubelet, kube-proxy).
* Explain Pods, ReplicaSets, and Deployments and the lifecycle differences among them.
* Configure Services to expose workloads and understand service types (ClusterIP, NodePort, LoadBalancer).
* Apply basic `kubectl` commands to inspect resources and troubleshoot common issues.

What this lesson covers (outline)

1. Cluster architecture — control plane and worker node responsibilities.
2. API primitives — Pod anatomy, ReplicaSet scaling, Deployment rollouts and rollbacks.
3. Services & networking — service discovery, basic network policies, and common exposure patterns.

Quick reference table

| Topic | Key concepts | Example / Command |
| - | - | - |
| Cluster architecture | Control plane components, worker nodes, etcd, kubelet | `kubectl get nodes` |
| Pods | Smallest deployable unit, container spec, init containers | `kubectl describe pod <pod-name>` |
| ReplicaSet | Ensures a specified number of pod replicas | `kubectl scale replicaset <name> --replicas=3` |
| Deployment | Declarative updates, rollouts, rollbacks | `kubectl rollout status deployment/<name>` |
| Services | `ClusterIP`, `NodePort`, `LoadBalancer`, DNS | `kubectl expose deployment <name> --port=80 --target-port=8080` |

Recommended prerequisites

* Basic familiarity with containers and Docker.
* `kubectl` configured to target a Kubernetes cluster (minikube, kind, or a cloud cluster).
* Command-line access to perform `kubectl` operations.

Further reading and references

* [Kubernetes Documentation](https://kubernetes.io/docs/)
* [kubectl cheat sheet](https://kubernetes.io/docs/reference/kubectl/cheatsheet/)
* [Kubernetes Concepts: Pods, Services, Controllers](https://kubernetes.io/docs/concepts/)

Hands-on tip: never run commands against a production cluster unless you understand the object being changed. Use namespaces and test clusters for practice.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/65970cff-abc2-4773-889b-68c532a4afda)
