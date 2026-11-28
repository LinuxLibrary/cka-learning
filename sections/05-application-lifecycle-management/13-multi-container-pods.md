# Multi Container Pods

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Multi-Container-Pods/page.md

> Describes Kubernetes multi-container Pods, when to use them, shared lifecycle network and storage, sidecar ambassador patterns, and YAML examples.

In this lesson we cover Kubernetes multi-container Pods: what they are, when to use them, how containers inside a Pod interact, and a few practical YAML examples.

![A presentation slide titled "Kubernetes Multi-Container Pods" with a dark blue curved design on the right and a white overlapping-square logo. The left side is mostly white with the slide title centered.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Multi-Container-Pods/kubernetes-multi-container-pods-slide.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=6367c4b825fb2612d93f285ee43a1dbc)

Overview

Splitting a large monolithic application into smaller, focused components (often called microservices) enables independent development, deployment, and scaling of application parts. This decoupling reduces risk and speeds up development cycles.

![The image shows the word "Monolith" above a large circle filled with overlapping colorful bubbles containing gear icons, representing bundled application components. A small database icon below is connected to the monolith, indicating a single data store.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Multi-Container-Pods/monolith-bundled-components-gears-single-database.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=71d1fe24e3bad9d1039a5031a9d47a40)

Microservices let teams scale and evolve individual services without changing the entire application.

![A dark presentation slide titled "Microservices" with rows of colorful circular icons—each containing white gear symbols—arranged in columns. The icons use gradient colors (blue, green, purple, orange) against a navy background.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Multi-Container-Pods/microservices-gradient-gear-icons-slide.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=b8114028a8a7b3a19ae919e7f622d3ae)

When to use multi-container Pods

There are cases where multiple processes need to run side-by-side and closely cooperate (for example, an app server plus a logging agent, proxy, or helper process). You may want these processes to:

* Be maintained and deployed independently (different images, separate build pipelines).
* Still run together so they scale, start, and stop as a unit.
* Share network and storage resources without extra services or cross-Pod networking.

Multi-container Pods are the Kubernetes primitive for this pattern. They are commonly used for sidecars (logging, proxying, metrics), ambassadors, or adapter containers.

Key Pod-level sharing properties

![A slide titled "Multi-Container PODs" showing a diagram of a Pod card with two vertically connected containers (gear icons) and labels. To the left are three buttons labeled "LIFECYCLE", "NETWORK", and "STORAGE."](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Multi-Container-Pods/multi-container-pods-diagram.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=72d3fb42050164bf0b8e998e70847996)

| Shared aspect | What it means | Practical example |
| - | - | - |
| Lifecycle | Containers in a Pod are created and terminated together; Pod-level restartPolicy governs restarts. | If one container needs to be replaced, the Pod is updated or recreated. |
| Network | All containers share the same network namespace and IP; they can reach each other with `localhost` and container ports. | `web-app` listening on port `8080` is reachable from `sidecar` at `localhost:8080`. |
| Storage | Volumes declared on the Pod are mounted into each container that needs them. | Share logs or configuration files via a `emptyDir` or persistent volume. |

Important note about ports and resources

Containers share the Pod IP and network namespace. Avoid binding multiple containers to the same port on the same Pod IP (port collisions will prevent containers from starting). Also define CPU/memory `resources` and `limits` per container to prevent resource contention inside the Pod.

Pod YAML examples

Below are concise example Pod specs to illustrate single- and multi-container configurations.

Single-container Pod (for comparison)

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: simple-webapp
  labels:
    name: simple-webapp
spec:
  containers:
  - name: web-app
    image: web-app
    ports:
    - containerPort: 8080
```

This Pod runs a single `web-app` container exposing port 8080.

Multi-container Pod (two containers in the same Pod)

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: simple-webapp
  labels:
    name: simple-webapp
spec:
  containers:
  - name: web-app
    image: web-app
    ports:
    - containerPort: 8080
  - name: main-app
    image: main-app
```

In this example the Pod runs `web-app` and `main-app` together. Because they share the Pod network namespace, `main-app` can reach `web-app` at `localhost:8080`. Use Pod-level volumes when you need file sharing between containers.

Best practices and common patterns

* Sidecar pattern: run helpers like log shippers, proxies, or agents alongside the main app.
* Ambassador/adapter: run a container that translates or proxies requests between the main app and external services.
* Resource limits: always set `resources.requests` and `resources.limits` for each container to avoid noisy-neighbor issues.
* Health and readiness probes: configure individual `livenessProbe` and `readinessProbe` for each container to ensure proper Pod health signals.

Remember: containers inside the same Pod share the Pod's network namespace. If `web-app` listens on port 8080, `main-app` can reach it at `localhost:8080`. Use Pod-level volumes to share files between containers, and configure resource requests/limits and probes per container for reliable operation.

Links and references

* [Kubernetes Pods](https://kubernetes.io/docs/concepts/workloads/pods/) — official documentation on Pods and container sharing
* [Patterns: Sidecar, Ambassador, Adapter](https://kubernetes.io/blog/2015/06/the-distributed-system-toolkit-patterns/) — common multi-container Pod patterns
* [Kubernetes Networking Concepts](https://kubernetes.io/docs/concepts/cluster-administration/networking/) — understanding Pod networking and namespaces

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/2ddcf79b-abb0-4aeb-ad0c-3d54c7b4fc64/lesson/837b612e-ec6e-4bdc-ace5-cf259aa87da9)
