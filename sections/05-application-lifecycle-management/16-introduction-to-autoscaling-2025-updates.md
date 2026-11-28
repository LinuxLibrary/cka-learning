# Introduction to Autoscaling 2025 Updates

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Introduction-to-Autoscaling-2025-Updates/page.md

> Exam-focused overview of Kubernetes autoscaling covering HPA, VPA, Cluster Autoscaler, and manual versus automated scaling for CKA preparation

This section provides a concise, exam-focused overview of autoscaling in Kubernetes with updates relevant through 2025.

From the Certified Kubernetes Administrator (CKA) exam perspective, we'll concentrate on Horizontal Pod Autoscaling (HPA) and Vertical Pod Autoscaling (VPA). Autoscaling is a broad topic — for deeper coverage see the dedicated KodeKloud course on [Kubernetes Autoscaling](https://learn.kodekloud.com/user/courses/kubernetes-autoscaling). For the CKA, prioritize understanding HPA behavior and the Cluster Autoscaler; VPA should be understood conceptually.

Before diving into Kubernetes specifics, let's review what "scaling" means.

What is scaling?

* Vertical scaling (scale up/down): increase or decrease the CPU, memory, or other resources of a single machine.
* Horizontal scaling (scale out/in): add or remove additional machines or instances to distribute load.

![A diagram illustrating vertical vs. horizontal scaling: vertical scaling increases CPU/memory within a single server, while horizontal scaling adds more server instances to handle more users.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Introduction-to-Autoscaling-2025-Updates/vertical-vs-horizontal-scaling-diagram.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=5e623053284360ec62cfa53dcee26a55)

In short:

* Vertical scaling: change resources of an existing machine (CPU/memory).
* Horizontal scaling: add or remove machines/instances to share load.

How this maps to Kubernetes
Kubernetes supports scaling at two levels:

* Workloads — the application units (pods) you run.
* Cluster infrastructure — the nodes that make up the cluster.

![A stylized infrastructure diagram showing user icons at the top, rows of small container boxes distributed across several grouped columns, and a large "Orchestration" bar at the bottom. The graphic is labeled "Scaling Cluster Infra" on the left and "Scaling Workloads" on the right.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Introduction-to-Autoscaling-2025-Updates/scaling-cluster-workloads-orchestration-diagram.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=74e5797856da24ca78d8ba2caed1bf1d)

Mapping horizontal vs vertical to these areas:

* Cluster infrastructure
  * Horizontal: add or remove nodes.
  * Vertical: resize existing nodes (increase CPU/memory).
* Workloads
  * Horizontal: increase/decrease number of pods (replicas).
  * Vertical: change pod `requests`/`limits` (CPU/memory) for existing pods.

Manual vs Automated scaling
There are two main approaches: manual operations and automated controllers.

Manual approaches

* Cluster (horizontal): provision nodes and join them to the cluster (e.g., `kubeadm join` or cloud provider tooling).
* Cluster (vertical): replace or resize node VMs and drain/migrate workloads — often disruptive.
* Workload (horizontal): scale a Deployment/ReplicaSet/StatefulSet with `kubectl scale`.
* Workload (vertical): update pod `resources` in manifests or `kubectl edit` the Deployment (pods will restart to pick up changes).

Example manual commands:

```bash theme={null}
# Add a node to a kubeadm cluster (example)
kubeadm join <control-plane-endpoint> --token <token> --discovery-token-ca-cert-hash sha256:<hash>

# Scale a Deployment to 5 replicas
kubectl scale deployment my-deployment --replicas=5

# Edit a Deployment's resource requests/limits (opens your editor)
kubectl edit deployment my-deployment
```

Automated approaches

* Cluster (horizontal): Cluster Autoscaler — automatically adds or removes nodes based on pending pods and node utilization (typically integrates with cloud provider APIs).
* Workload (horizontal): Horizontal Pod Autoscaler (HPA) — adjusts pod replicas using metrics such as CPU, memory, or custom/external metrics.
* Workload (vertical): Vertical Pod Autoscaler (VPA) — recommends or applies updated resource `requests` and may evict pods to apply new values.

Autoscaler summary

| Autoscaler | Scope | Typical use case | Docs |
| - | - | - | - |
| Cluster Autoscaler | Cluster (horizontal) | Add/remove nodes when there are unschedulable pods or low utilization | [https://github.com/kubernetes/autoscaler/tree/master/cluster-autoscaler](https://github.com/kubernetes/autoscaler/tree/master/cluster-autoscaler) |
| Horizontal Pod Autoscaler (HPA) | Workload (horizontal) | Scale replicas based on CPU/memory/custom metrics | [https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/) |
| Vertical Pod Autoscaler (VPA) | Workload (vertical) | Recommend or apply resource `requests`; may evict pods to change resources | [https://github.com/kubernetes/autoscaler/tree/master/vertical-pod-autoscaler](https://github.com/kubernetes/autoscaler/tree/master/vertical-pod-autoscaler) |

For CKA-level understanding: prioritize how HPA adjusts the number of pods using metrics and how the Cluster Autoscaler adds/removes nodes. Know VPA conceptually (it changes pod resource requests and may evict pods), but deep VPA configuration is typically out of scope for basic exam requirements.

Key takeaways

* Vertical = change resource size; Horizontal = change instance count.
* Kubernetes supports scaling both workloads (pods) and cluster infrastructure (nodes).
* Manual scaling is simple but operationally heavy; automated controllers (Cluster Autoscaler, HPA, VPA) provide dynamic scaling based on metrics and scheduling needs.
* For exam prep: focus on HPA behavior and Cluster Autoscaler integration with cloud providers; understand VPA conceptually.

Further reading and references

* [Kubernetes Horizontal Pod Autoscaler documentation](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/)
* [Cluster Autoscaler on GitHub](https://github.com/kubernetes/autoscaler/tree/master/cluster-autoscaler)
* [Vertical Pod Autoscaler on GitHub](https://github.com/kubernetes/autoscaler/tree/master/vertical-pod-autoscaler)
* [Certified Kubernetes Administrator (CKA) course — KodeKloud](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/2ddcf79b-abb0-4aeb-ad0c-3d54c7b4fc64/lesson/17d4aa01-4f21-434e-90e0-9aa2a876d9eb)
