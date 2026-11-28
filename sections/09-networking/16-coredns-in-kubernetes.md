# CoreDNS in Kubernetes

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Networking/CoreDNS-in-Kubernetes/page.md

> Explains how CoreDNS provides in-cluster DNS in Kubernetes, how Pods are configured to use it, Corefile settings, dashed IP hostnames, and forwarding to upstream resolvers.

In this lesson we'll examine how Kubernetes implements DNS inside a cluster so Pods and Services can resolve each other by name.

Why not manage /etc/hosts?

* You might think a simple approach is to add entries to each Pod's `/etc/hosts`:
  * On the first Pod: `web` -> `10.244.2.5`
  * On the second Pod: `web` -> `10.244.1.5`

But with thousands of Pods being created and terminated, manual `/etc/hosts` updates are impractical. Kubernetes centralizes name resolution using a DNS server and configures each Pod's `/etc/resolv.conf` to point at that DNS server IP.

Example (illustrative):

```bash theme={null}
# /etc/hosts (example)
web       10.244.2.5
test      10.244.1.5

# /etc/resolv.conf (example)
nameserver 10.96.0.10
```

Every time a new Service or (optionally) a Pod appears, the DNS server gets the appropriate record and new Pods are written to use the cluster DNS server. Kubernetes creates DNS records for Services by name; Pod records are optional and, if enabled, use a dashed-IP format derived from the Pod IP (see "Dashed IP hostname format for Pods" below).

Dashed IP hostname format for Pods

* When Pod-based records are enabled, CoreDNS can create hostnames by converting a Pod IP like `10.244.2.5` into `10-244-2-5`. This behavior is controlled by the `pods` setting of the `kubernetes` plugin and is disabled by default.

CoreDNS runs inside the cluster

* Kubernetes deploys DNS servers as Pods in the `kube-system` namespace. CoreDNS is the default DNS implementation since Kubernetes 1.12 (previously kube-dns).
* CoreDNS is typically deployed as a Deployment backed by a ReplicaSet, giving multiple CoreDNS Pods for redundancy.

![A diagram titled "CoreDNS" showing two DNS pods (or containers) inside a ReplicaSet, which itself is contained within a Deployment.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/CoreDNS-in-Kubernetes/coredns-deployment-replicaset-dns-pods-diagram.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=304aa784151a64ffb631e8ff393b3aec)

Each CoreDNS Pod runs the CoreDNS binary and reads a Corefile (commonly mounted at `/etc/coredns/Corefile`) that defines how DNS queries are handled. The Corefile configures plugins for logging/health, Kubernetes integration, forwarding to upstream servers, metrics, caching, and reload behavior.

Example Corefile (common layout; modern CoreDNS tends to use `forward` for upstreams):

```text theme={null}
# /etc/coredns/Corefile
.:53 {
  errors
  health

  kubernetes cluster.local in-addr.arpa ip6.arpa {
    pods insecure
    upstream
    fallthrough in-addr.arpa ip6.arpa
  }

  prometheus :9153

  forward . /etc/resolv.conf

  cache 30

  reload
}
```

Corefile: key directives explained

* `.:53` — listen on port 53 for all zones.
* `errors` / `health` — logging and health endpoints.
* `kubernetes cluster.local in-addr.arpa ip6.arpa { ... }` — integrates CoreDNS with the Kubernetes API; `cluster.local` is the cluster domain.
  * `pods insecure` — enables creating dashed-IP hostnames for Pods (optional and disabled by default).
  * `upstream` / `forward` — forward queries CoreDNS cannot resolve (e.g., external names) to the upstream nameservers listed in the CoreDNS Pod’s `/etc/resolv.conf`.
  * `fallthrough in-addr.arpa ip6.arpa` — allow reverse lookup fallthrough for PTR queries.
* `prometheus :9153` — expose metrics.
* `forward . /etc/resolv.conf` — forward unresolved queries to node-configured nameservers.
* `cache 30` — cache TTL in seconds.
* `reload` — automatically reload when the ConfigMap changes.

The Corefile used by CoreDNS in Kubernetes is typically provided via a ConfigMap mounted into the CoreDNS Pods. To change CoreDNS behavior (for example, enabling `pods`), you edit the CoreDNS ConfigMap in the `kube-system` namespace and CoreDNS will reload the configuration.

How Pods are configured to use CoreDNS

* Kubernetes exposes CoreDNS through a Service (commonly named `kube-dns`) with a stable ClusterIP (often `10.96.0.10` in many cluster setups). That ClusterIP becomes the `nameserver` entry in each Pod's `/etc/resolv.conf`.
* The kubelet is responsible for generating the Pod `/etc/resolv.conf`. It reads cluster-level settings (often `clusterDNS` and `clusterDomain`) and writes:
  * the DNS server IP (ClusterIP of the DNS Service), and
  * the `search` domains used for short-name resolution.

Typical search domains in a Pod:

* `default.svc.cluster.local`
* `svc.cluster.local`
* `cluster.local`

These search domains allow short names such as:

* `web-service`
* `web-service.default`
* `web-service.default.svc`

All of the above resolve to `web-service.default.svc.cluster.local` (the Service FQDN). Pod names usually require the full FQDN unless `pods` (dashed IP hostnames) is enabled in CoreDNS.

Quick reference: who does what?

| Component | Role | Where it lives |
| - | - | - |
| CoreDNS | Provides cluster DNS, watches Kubernetes API, serves records for Services (and optionally Pods) | `kube-system` Deployment/ReplicaSet (Pods) |
| kube-dns Service | Stable ClusterIP used as the cluster DNS server | `kube-system` Service |
| kubelet | Writes `/etc/resolv.conf` inside each Pod (sets nameserver & search domains) | Node kubelet process |
| CoreDNS ConfigMap | Stores the Corefile that CoreDNS reads and reloads | `kube-system` ConfigMap |

Search behavior and resolution order

* Short service names are resolved by successively appending search domains.
* If a name can't be resolved by CoreDNS, it will forward the query to the upstream nameservers (as configured by `forward`/`upstream`), typically those set on the node and visible inside the CoreDNS Pod’s `/etc/resolv.conf`.

Summary

* CoreDNS runs in-cluster and is exposed via a Service (`kube-dns` by default).
* CoreDNS watches the Kubernetes API and creates DNS records for Services; Pod records are optional and use a dashed-IP format if enabled.
* The kubelet configures each Pod's `/etc/resolv.conf` to use the cluster DNS Service IP and populates `search` domains to enable short Service names.
* Unresolved queries are forwarded to upstream nameservers configured on the node.

Further reading and references

* [Kubernetes DNS documentation](https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/)
* [CoreDNS documentation](https://coredns.io/manual/toc/)
* [Kubernetes kubelet DNS configuration](https://kubernetes.io/docs/tasks/administer-cluster/dns-debugging-resolution/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/5f8cda46-3313-460b-a4ee-88446d7f4977)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/1c67d45f-7917-427e-83b2-9677c1d80b8e)
