# Lab Solution Service Networking optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Networking/Lab-Solution-Service-Networking-optional/page.md

> Hands-on lab to inspect Kubernetes cluster networking, finding node network, Pod CIDR, Service ClusterIP range, kube-proxy count and mode, and deployment method

This lab inspects cluster networking to answer a set of practical questions about node IP ranges, Pod CIDR, Service ClusterIP range, and kube-proxy configuration. Each section shows the commands to run, sample output, and a short explanation of how the answer was derived.

***

## Question 1 — What network range are the nodes in the cluster part of?

1. List nodes and include their internal IPs:

```bash theme={null}
kubectl get nodes -o wide
```

Sample output (trimmed):

```console theme={null}
NAME           STATUS   ROLES           AGE   VERSION   INTERNAL-IP    EXTERNAL-IP   OS-IMAGE
controlplane   Ready    control-plane   52m   v1.26.0   192.6.10.10    <none>        Ubuntu 20.04.5 LTS
node01         Ready    <none>          51m   v1.26.0   192.6.10.3     <none>        Ubuntu 20.04.5 LTS
```

2. On a node, inspect its network interfaces to confirm which interface holds the Internal IP:

```bash theme={null}
ip addr
```

Relevant line (trimmed):

```console theme={null}
inet 192.6.10.10/24 brd 192.6.10.255 scope global eth0
```

Explanation: The node IP is `192.6.10.10` with a `/24` netmask, which indicates the node network is `192.6.10.0/24`. A `/24` provides host addresses from `192.6.10.1` through `192.6.10.254`.

Answer: 192.6.10.0/24

***

## Question 2 — What is the range of IP addresses configured for Pods on this cluster?

Weave Net (the CNI in this cluster) defines the Pod IP allocation range. Inspect the Weave Net pod logs to find the `ipalloc-range`:

```bash theme={null}
kubectl get pods -n kube-system
kubectl logs weave-net-rbx4p -n kube-system
```

Relevant log lines (trimmed):

```console theme={null}
INFO:  Command line options: ... ipalloc-range:10.244.0.0/16 ...
INFO:  adding entry 10.244.0.0/16 to weaver-no-masq-local of 0
INFO:  added entry 10.244.0.0/16 to weaver-no-masq-local of 0
```

Explanation: The logs show Weave Net is configured to allocate Pod IPs from `10.244.0.0/16`.

Answer: 10.244.0.0/16

***

## Question 3 — What is the IP range configured for the services within the cluster?

The API server exposes a flag that sets the Service ClusterIP range. Inspect the kube-apiserver manifest (commonly under `/etc/kubernetes/manifests` on the control plane) and look for `--service-cluster-ip-range`:

Example snippet from the manifest:

```yaml theme={null}
containers:
  - command:
    - kube-apiserver
    ...
    - --service-cluster-ip-range=10.96.0.0/12
    ...
    image: registry.k8s.io/kube-apiserver:v1.26.0
```

Answer: 10.96.0.0/12

***

## Question 4 — How many kube-proxy pods are deployed in this cluster?

List pods in the `kube-system` namespace:

```bash theme={null}
kubectl get pods -n kube-system
```

Example output (trimmed):

```console theme={null}
NAME                      READY   STATUS    RESTARTS   AGE
kube-proxy-125qk          1/1     Running   0          55m
kube-proxy-l8gms          1/1     Running   0          55m
```

Explanation: Two `kube-proxy` pods are running.

Answer: 2

***

## Question 5 — What type of proxy is kube-proxy configured to use?

Check the kube-proxy startup logs to see which proxier it selects:

```bash theme={null}
kubectl logs kube-proxy-125qk -n kube-system
```

Relevant log lines:

```console theme={null}
I0503 04:01:01.695677    1 node.go:163] Successfully retrieved node IP: 192.6.10.10
I0503 04:01:01.695829    1 server_others.go:535] "Using iptables proxy"
I0503 04:01:01.800897    1 server_others.go:176] "Using iptables Proxier"
```

Explanation: The kube-proxy logs explicitly state it is using the `iptables` proxier.

Answer: iptables

***

## Question 6 — How does the Kubernetes cluster ensure that the kube-proxy pod runs on all nodes?

Inspect controllers across namespaces to find how kube-proxy is deployed:

```bash theme={null}
kubectl get all --all-namespaces
```

Relevant trimmed section:

```console theme={null}
NAMESPACE     NAME                                     DESIRED   CURRENT   READY   UP-TO-DATE   AVAILABLE   NODE SELECTOR
kube-system   daemonset.apps/kube-proxy                2         2         2       2            2           kubernetes.io/os=linux
kube-system   daemonset.apps/weave-net                 2         2         2       2            2           <none>
```

Explanation: kube-proxy is deployed as a DaemonSet. A DaemonSet ensures that a copy of the pod runs on every node that matches its node selector and tolerations, which is why kube-proxy is present on each node.

Answer: kube-proxy is deployed as a DaemonSet.

***

Quick summary:

* Node network: 192.6.10.0/24
* Pod CIDR (Weave Net): 10.244.0.0/16
* Service ClusterIP range: 10.96.0.0/12
* kube-proxy pods: 2
* kube-proxy mode: iptables
* kube-proxy deployed via: DaemonSet

## Summary table

| Resource | Range / Value | How to find it |
| - | - | - |
| Node network | 192.6.10.0/24 | `kubectl get nodes -o wide` + `ip addr` on node |
| Pod CIDR (CNI) | 10.244.0.0/16 | Weave Net logs: `kubectl logs <weave-pod> -n kube-system` |
| Service ClusterIP range | 10.96.0.0/12 | kube-apiserver manifest (`--service-cluster-ip-range`) |
| kube-proxy pods | 2 | `kubectl get pods -n kube-system` |
| kube-proxy proxier | iptables | kube-proxy logs: `kubectl logs <kube-proxy-pod> -n kube-system` |
| kube-proxy deployment | DaemonSet | `kubectl get daemonset -n kube-system` or `kubectl get all --all-namespaces` |

## Links and references

* Kubernetes docs — Networking: [https://kubernetes.io/docs/concepts/cluster-administration/networking/](https://kubernetes.io/docs/concepts/cluster-administration/networking/)
* kube-proxy documentation: [https://kubernetes.io/docs/concepts/services-networking/service/#proxy-mode](https://kubernetes.io/docs/concepts/services-networking/service/#proxy-mode)
* Weave Net: [https://www.weave.works/docs/net/latest/overview/](https://www.weave.works/docs/net/latest/overview/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/af6f5867-b78e-4b4b-804c-ab49d9662008)
