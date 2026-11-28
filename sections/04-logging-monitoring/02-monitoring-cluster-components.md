# Monitoring Cluster Components

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Logging-Monitoring/Monitoring-Cluster-Components/page.md

> Guide to Kubernetes monitoring covering metrics to track, tools like Metrics Server and Prometheus, how metrics are produced, deploying Metrics Server, and querying live metrics with kubectl top

In this lesson we'll cover how to monitor a Kubernetes cluster: what to monitor, common monitoring solutions, how metrics are produced, and how to deploy and query live metrics with Metrics Server.

Why monitor Kubernetes?

* Detect node failures and resource exhaustion early
* Understand pod-level resource usage for troubleshooting and sizing
* Drive autoscaling decisions (HPA/VPA)
* Retain historical metrics when performing capacity planning or trend analysis

## What to monitor

| Level | Key metrics | Why it matters |
| - | - | - |
| Node | CPU, memory, disk, network, node health, number of nodes | Detect overloaded nodes, resource pressure, or hardware/network issues |
| Pod | Per-pod CPU and memory, number of pods, container restarts, pod status | Troubleshoot application performance and stability, support autoscaling |
| Cluster | API server latency, etcd health, control plane metrics | Ensure the control plane is healthy and responsive |
| Application logs | Error rates, request latency, traces | Root-cause analysis and business-level observability |

## Monitoring solutions overview

Kubernetes does not include a full-featured monitoring system out of the box. Common open-source and commercial solutions include:

* Metrics Server — lightweight metrics source used by `kubectl top` and autoscalers
* Prometheus — long-term time series storage, alerting and advanced querying
* EFK/ELK Stack — logging and log-based insights
* Commercial SaaS — Datadog, Dynatrace, etc.

![An infographic titled "Monitor" showing monitoring solutions (Metrics Server, Prometheus, Elastic Stack, Datadog, Dynatrace) as icons across the top. Below are three colored heatmap-style grids representing CPU, memory and disk metrics with small container/node icons.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Logging-Monitoring/Monitoring-Cluster-Components/monitor-heatmap-cpu-memory-disk.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=fae38004c9ef7ef57a63d896d4e436d4)

Note: older architectures may mention Heapster — it is deprecated and replaced by Metrics Server.

Heapster was one of the original projects that provided monitoring and analysis features for Kubernetes. You will still see many references to Heapster in older monitoring architectures, but Heapster is deprecated.

![A slide titled "Heapster vs Metrics Server" with two icons: Heapster on the left (marked with a pink "Deprecated" label) and Metrics Server on the right. The slide has a dark blue background.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Logging-Monitoring/Monitoring-Cluster-Components/heapster-deprecated-vs-metrics-server.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=7d899930b9815869d7104ce2cf5ec73b)

## Metrics Server — lightweight cluster metrics

Metrics Server is the modern, lightweight replacement for Heapster. It provides the Kubernetes Metrics API used by `kubectl top` and autoscalers (Horizontal Pod Autoscaler).

Key facts about Metrics Server:

* Typically one Metrics Server instance per cluster.
* Scrapes metrics from each node's kubelet Summary API (which surfaces cAdvisor stats).
* Aggregates metrics in memory and serves them via the Kubernetes metrics API.
* Does not persist metrics to disk or provide long-term historical storage — for that use Prometheus or another time-series store.

Metrics Server provides live metrics for `kubectl` and autoscalers, but it is not a long-term metrics store. Use Prometheus or a dedicated monitoring stack for historical metrics and advanced queries.

## How pod and node metrics are produced

* Each node runs a kubelet that manages pods and communicates with the control plane.
* The kubelet exposes node and container statistics (cAdvisor functionality) through the Summary API and other endpoints.
* Metrics Server polls the kubelet Summary API on each node to collect node- and pod-level metrics and exposes them via the Kubernetes Metrics API.

![A simple Kubernetes diagram showing a Metrics Server at the top and a cAdvisor/Kubelet component running on a node depicted as stacked colorful container tiles.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Logging-Monitoring/Monitoring-Cluster-Components/kubernetes-metrics-server-cadvisor-kubelet-node.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=72353676afc657056627a4c4c330accc)

## Deploying Metrics Server

Minikube:

```bash theme={null}
minikube addons enable metrics-server
```

Other environments:

1. Clone or download the Metrics Server repository:

```bash theme={null}
git clone https://github.com/kubernetes-sigs/metrics-server.git
```

2. Apply the upstream manifests (path may change; check the repo for the current location):

```bash theme={null}
kubectl apply -f metrics-server/deploy/1.8+/
```

Allow a short period for Metrics Server to start scraping node and pod metrics after deployment.

## Viewing live metrics

Use `kubectl top` to query live metrics from Metrics Server.

Commands:

| Scope | Command |
| - | - |
| Node metrics | `kubectl top nodes` |
| Pod metrics (current namespace) | `kubectl top pods` |
| Pods across all namespaces | `kubectl top pods --all-namespaces` |

Example:

```bash theme={null}
$ kubectl top nodes
NAME         CPU(cores)   CPU%   MEMORY(bytes)   MEMORY%
kubemaster   166m         8%     1337Mi          70%
kubenode1    36m          1%     1046Mi          55%
kubenode2    39m          1%     1048Mi          55%

$ kubectl top pods
NAME    CPU(cores)   CPU%   MEMORY(bytes)   MEMORY%
nginx   166m         8%     1337Mi          70%
redis   36m          1%     1046Mi          55%
```

Troubleshooting tips:

* If `kubectl top` shows no data, confirm Metrics Server pods are running and check their logs (`kubectl -n kube-system get pods` and `kubectl logs ...`).
* Ensure kubelet Summary API endpoints are reachable from the Metrics Server (network policies, firewalls, or RBAC can block access).
* Metrics Server does not store historical data—if you need historical metrics, integrate Prometheus or another TSDB.

## When to use Prometheus or a full monitoring stack

If you require:

* Long-term historical metrics and retention
* Advanced querying with PromQL or complex dashboards
* Alerting and recording rules
* Integration with Grafana or log/trace correlation

Then add Prometheus (and optionally a logging stack like EFK) to your observability architecture.

## Links and references

* Metrics Server repository: [https://github.com/kubernetes-sigs/metrics-server](https://github.com/kubernetes-sigs/metrics-server)
* Prometheus (Kubernetes monitoring): [https://learn.kodekloud.com/user/courses/prometheus-certified-associate-pca](https://learn.kodekloud.com/user/courses/prometheus-certified-associate-pca)
* EFK Stack: [https://learn.kodekloud.com/user/courses/efk-stack-enterprise-grade-logging-and-monitoring](https://learn.kodekloud.com/user/courses/efk-stack-enterprise-grade-logging-and-monitoring)
* Datadog: [https://www.datadoghq.com/](https://www.datadoghq.com/)
* Dynatrace: [https://www.dynatrace.com/](https://www.dynatrace.com/)
* Kubernetes concepts: [https://kubernetes.io/docs/concepts/](https://kubernetes.io/docs/concepts/)

Practice viewing cluster performance metrics and integrating a long-term solution like Prometheus when you need historical data and advanced analytics.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/67ee36bc-fea0-4136-a5a9-40754b32c5f7/lesson/1c1a7090-dfce-467f-8f82-4d7b6586e502)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/67ee36bc-fea0-4136-a5a9-40754b32c5f7/lesson/c67b6216-7c96-409b-a5e5-26768a94daa9)
