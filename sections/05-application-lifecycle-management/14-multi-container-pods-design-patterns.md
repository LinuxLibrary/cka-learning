# Multi Container Pods Design Patterns

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Multi-Container-Pods-Design-Patterns/page.md

> Overview of Kubernetes multi-container Pod design patterns including co-located containers, initContainers, and sidecars, their behaviors, use cases, and example manifests.

In this lesson we examine the common multi-container Pod design patterns in Kubernetes, when to use each, and how they behave. Understanding these patterns helps you design resilient, observable, and maintainable workloads.

Key patterns covered:

* Co-located containers (multiple concurrent containers in a Pod)
* `initContainers` (sequential startup tasks)
* Sidecar containers (long-running helpers that share a Pod)

Each pattern addresses a distinct operational need. Below you'll find concise explanations, example Pod manifests, and a comparison table to help you choose the right pattern.

## Co-located containers

Co-located containers are multiple containers defined together in the Pod's `containers` array. They run concurrently for the lifetime of the Pod. Kubernetes does not guarantee a strict startup ordering between containers listed under `containers`; they are created and started, but ordering is non-deterministic. If a container terminates, Pod-level `restartPolicy` determines whether the container (and therefore the Pod) is restarted.

When to use:

* Two or more processes must run together in the same Pod and ordering is not important.
* Processes communicate via `localhost` or share volumes for fast IPC.

Example Pod manifest (two co-located containers):

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: simple-webapp
  labels:
    app: simple-webapp
spec:
  containers:
    - name: web-app
      image: web-app
      ports:
        - containerPort: 8080
    - name: main-app
      image: main-app
```

## initContainers

`initContainers` are defined in the Pod spec under a separate `initContainers` field. Init containers run sequentially and each must exit successfully before Kubernetes starts any of the regular containers in `containers`. They are restarted on failure according to the Pod's `restartPolicy`. Use init containers for deterministic initialization work such as database readiness checks, schema migrations, or provisioning files.

When to use:

* You need a guaranteed startup order for setup tasks.
* Tasks must complete before the main application begins.

Example with two init containers that run in order before the main app:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: simple-webapp
  labels:
    app: simple-webapp
spec:
  initContainers:
    - name: db-checker
      image: busybox
      command: ["sh", "-c", "/scripts/wait-for-db-to-start.sh"]
    - name: api-checker
      image: busybox
      command: ["sh", "-c", "/scripts/wait-for-another-api.sh"]
  containers:
    - name: web-app
      image: web-app
      ports:
        - containerPort: 8080
```

## Sidecar containers

A sidecar is an auxiliary container that runs alongside one or more main application containers in the same Pod. Sidecars are regular entries under the `containers` array, so they run concurrently with the app and typically remain active for the Pod’s lifetime. Typical sidecar use cases are logging, metrics/telemetry, proxying, and caching.

Important characteristics:

* Sidecars run concurrently with application containers (no guaranteed ordering).
* Use coordination techniques (readiness probes, shared volumes, or explicit init containers) if you need deterministic sequencing between sidecare and app.
* Sidecars share the same network namespace and can access the app via `localhost`.

A simple sidecar example (Filebeat forwarding container logs). Note that `restartPolicy` is a Pod-level field (default `Always` for Pods created by controllers):

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: simple-webapp
  labels:
    app: simple-webapp
spec:
  restartPolicy: Always
  containers:
    - name: web-app
      image: web-app
      ports:
        - containerPort: 8080
    - name: log-shipper
      image: docker.elastic.co/beats/filebeat:7.10.0
      command: ["filebeat", "-e", "-c", "/etc/filebeat/filebeat.yml"]
      # filebeat would be configured to read container logs and forward them
```

Init containers provide deterministic startup order: they run in the order listed and must finish successfully before `containers` start. Containers under `containers` (including sidecars) run concurrently and do not have guaranteed startup ordering.

![An infographic titled "Design Patterns" showing three container layouts. From left to right it shows "Co-located Containers", "Regular Init Containers", and "Sidecar Containers" represented by colored circles with gear icons to illustrate their relationships.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Multi-Container-Pods-Design-Patterns/design-patterns-colocated-init-sidecar.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=602a1aaaeb9f6021bdd9396f59431dee)

## Real-world logging example

A common production use of sidecars is a log collector such as Filebeat running as a sidecar. The sidecar can:

* Start alongside your app to capture initialization logs,
* Forward logs to a backend such as Elasticsearch,
* Continue running to capture termination logs if the application crashes.

This helps ensure diagnostics are captured for debugging and observability workflows.

![A simple logging pipeline diagram: an app running in a pod uses a sidecar Filebeat to forward logs into Elasticsearch. Kibana then reads those logs from Elasticsearch and displays them to the user.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Multi-Container-Pods-Design-Patterns/logging-pipeline-pod-filebeat-elasticsearch-kibana.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=f579e430a1a59b29336422a475f2b4ae)

## Comparison at a glance

| Pattern | Where defined | Startup behavior | Typical uses |
| - | - | - | - |
| Co-located containers | `containers` | Concurrent, ordering not guaranteed | Multiple processes that run together and communicate locally |
| Init containers | `initContainers` | Sequential; each must complete before `containers` start | Initialization tasks: DB checks, migrations, provisioning |
| Sidecars | `containers` | Concurrent, long-running helper | Logging, metrics, proxies, adapters, telemetry |

Examples and best practices

* If ordering matters for startup, prefer `initContainers` or implement coordination (readiness probes, shared files, in-Pod health checks).
* Keep sidecars lightweight and focused (single responsibility).
* Use shared volumes for log or config exchange between containers.
* Prefer higher-level controllers (Deployments, StatefulSets) to manage Pod lifecycle in production.

Links and references

* [Kubernetes Pods](https://kubernetes.io/docs/concepts/workloads/pods/)
* [Init Containers](https://kubernetes.io/docs/concepts/workloads/pods/init-containers/)
* [Sidecar Pattern — Istio / Service Mesh docs and general patterns](https://istio.io/latest/docs/concepts/what-is-istio/)
* [Filebeat](https://www.elastic.co/beats/filebeat)
* [Elasticsearch](https://www.elastic.co/elasticsearch)
* [Kibana](https://www.elastic.co/kibana)

## Summary

* Use co-located containers when processes must run together but ordering is unimportant.
* Use `initContainers` for deterministic, sequential setup tasks that must finish before the main app starts.
* Use sidecars for long-lived helpers (logging, proxies, telemetry). Because sidecars run concurrently, coordinate startup and shutdown explicitly when ordering matters.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/2ddcf79b-abb0-4aeb-ad0c-3d54c7b4fc64/lesson/124e45eb-9659-48a2-90b6-f0ad66a5fd90)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/2ddcf79b-abb0-4aeb-ad0c-3d54c7b4fc64/lesson/2544dd45-d85b-44c7-9c49-06673ab37b19)
