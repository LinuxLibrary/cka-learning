# DNS in kubernetes

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Networking/DNS-in-kubernetes/page.md

> Explains how in-cluster DNS CoreDNS resolves Kubernetes services and pods, naming conventions, service DNS formats, optional pod records, and resolution examples.

In this lesson we'll explain how DNS works inside a Kubernetes cluster, how names are assigned to cluster objects, and how pods and services resolve each other using DNS.

If you're new to DNS, make sure you understand:

* What DNS does and how name resolution works.
* Common DNS tools: `host`, `nslookup`, and `dig`.
* Common record types, such as A and CNAME.
* Domain name hierarchy basics.

![A presentation slide titled "Prerequisites" on a dark blue background showing four rounded white bars listing DNS, Host/NS lookup (dig utility), Record Types – A/CNAME, and Domain Name Hierarchy. The slide includes a small copyright credit to KodeKloud in the corner.](https://mintcdn.com/kodekloud-c4ac6d9a/pXrdl7vTZCGrBGHr/images/Certified-Kubernetes-Administrator-CKA/Networking/DNS-in-kubernetes/prerequisites-dns-dig-records-domain-hierarchy.jpg?fit=max\&auto=format\&n=pXrdl7vTZCGrBGHr\&q=85\&s=3148c669f561788add9df1f305ceeb53)

Overview

* Kubernetes typically deploys an in-cluster DNS server (CoreDNS) to provide name resolution for pods and services.
* This lesson focuses on the naming conventions used by Kubernetes objects, how service records are created, optional pod records, and common ways one pod reaches another.
* We assume a working 3-node cluster (each node has an externally managed hostname and IP). External DNS management for nodes is outside the scope of this lesson.

![A simple network diagram showing a DNS server connected to three Kubernetes nodes (node1.kubecluster.org, node2.kubecluster.org, node3.kubecluster.org) with IPs 192.168.1.11, .12, and .13. Each node is depicted as a stylized device containing colorful geometric icons.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/DNS-in-kubernetes/dns-kubernetes-nodes-node1-node2-node3.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=f0594dbd0fe3a1b94ca8f726e2e6c36c)

Assumptions

* Cluster networking is functional (pods and services receive IPs and routing works).
* CoreDNS is running inside the cluster (most installers enable this by default).
* We focus on in-cluster DNS behavior (pods ↔ services ↔ pods).

Service DNS resolution (step-by-step)

1. Deploy two pods (for example):
   * test pod: IP `10.244.1.5`
   * web pod: IP `10.244.2.5`
     These IPs indicate they may be on different nodes, but DNS behavior is unaffected by node placement.

2. Create a ClusterIP Service (example name: `web-service`). Kubernetes assigns a ClusterIP (e.g., `10.107.37.188`). CoreDNS creates A records mapping the service name to that ClusterIP.

3. Any pod in the cluster can reach the service by its DNS name. Examples below assume the service and client are in the same namespace (for example, `default`) or different namespaces.

Examples: resolving a service from a pod

```bash theme={null}
# from a pod in the same namespace as the service
$ curl http://web-service
Welcome to NGINX!
```

```bash theme={null}
# from a pod in the 'default' namespace, addressing a service named 'web-service' in the 'apps' namespace
$ curl http://web-service.apps
Welcome to NGINX!
```

DNS naming hierarchy for services

Kubernetes builds DNS names using namespace and domain hierarchy. The canonical form is:

`service-name.namespace.svc.cluster.local`

Common variations you can use depending on the resolver search path:

* `web-service` (short name — works within the same namespace)
* `web-service.apps` (service + namespace)
* `web-service.apps.svc` (service + namespace + svc)
* `web-service.apps.svc.cluster.local` (fully qualified)

Examples:

```bash theme={null}
$ curl http://web-service.apps
Welcome to NGINX!

$ curl http://web-service.apps.svc
Welcome to NGINX!

$ curl http://web-service.apps.svc.cluster.local
Welcome to NGINX!
```

DNS name forms: quick reference table

| Name form | When to use | Resolves to |
| - | - | - |
| `web-service` | Client pod in same namespace as service | Service ClusterIP |
| `web-service.apps` | Client in different namespace; short form | Service ClusterIP |
| `web-service.apps.svc` | More explicit; includes `svc` subdomain | Service ClusterIP |
| `web-service.apps.svc.cluster.local` | Fully qualified, always unambiguous | Service ClusterIP |

Pods get a DNS resolver configuration that includes search paths like `namespace.svc.cluster.local`, `svc.cluster.local`, and `cluster.local`. These search suffixes allow you to use short names (e.g., `web-service` or `web-service.apps`) instead of the fully qualified domain name.

![A stylized Kubernetes diagram showing Kube DNS resolving names: a table lists hostnames, namespaces, types and IPs (e.g., web-service → 10.107.37.188, pod 10.244.2.5). It illustrates how cluster.local name resolution maps a service in the "apps" namespace to a pod IP with icons and a simple flowchart.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/DNS-in-kubernetes/kube-dns-service-pod-resolution.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=1a15b3950fa1b1dacc930839fab141a1)

Pod DNS records

* By default, CoreDNS (or kube-dns) creates DNS A records for Services. Pod DNS records are not created in many default CoreDNS configurations.
* Pod records can be enabled in CoreDNS; when enabled, pod names are derived from the pod IP address (dots replaced by dashes), placed under the `pod` subdomain, and retain the pod's namespace and cluster domain.

Example (when pod records are enabled):

```bash theme={null}
# Access a pod directly by its generated hostname (dots -> dashes):
$ curl http://10-244-2-5.apps.pod.cluster.local
Welcome to NGINX!
```

Important considerations

| Topic | Notes |
| - | - |
| Default behavior | Service A records exist by default; pod records usually disabled to reduce DNS load. |
| Cluster domain | Default is `cluster.local`; it can be changed during cluster creation. |
| Use cases for pod records | Direct pod addressing can be useful for debugging but is not a replacement for Services or DNS-based service discovery. |

Enabling pod DNS records increases the number of DNS entries and can add load to the DNS server. Only enable pod records when you have a clear need (for example, debugging or specific legacy workflows).

Summary

* CoreDNS creates Service A records by default so services are reachable by name inside the cluster.
* Short names work within the same namespace; otherwise use `service.namespace`, `service.namespace.svc`, or the full `service.namespace.svc.cluster.local`.
* Pod DNS records are optional. When enabled, pod hostnames are constructed from the pod IP address (dots replaced with dashes) and are placed under the `pod` subdomain.
* The default cluster domain is `cluster.local`, but it can be modified at cluster creation.

Further reading and references

* Kubernetes DNS concepts: [https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/](https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/)
* CoreDNS documentation: [https://coredns.io/](https://coredns.io/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/bb8dbd25-0589-45c9-b911-a0d8405e1d6a)
