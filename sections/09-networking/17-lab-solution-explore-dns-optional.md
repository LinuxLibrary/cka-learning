# Lab Solution Explore DNS optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Networking/Lab-Solution-Explore-DNS-optional/page.md

> Explains how to inspect CoreDNS in a Kubernetes cluster, identify pods and service, find the DNS ClusterIP, and locate the Corefile ConfigMap inside CoreDNS pods.

In this lesson we'll examine how DNS is implemented in a Kubernetes cluster by inspecting CoreDNS pods, services, and configuration. Follow the steps below to identify the DNS solution, count pods, locate the service IP, and find where CoreDNS reads its configuration.

## Prerequisite: set an alias for kubectl

Run this on the control plane node to make subsequent commands shorter:

```bash theme={null}
root@controlplane:~# alias k=kubectl
```

## 1) Identify the DNS solution implemented in this cluster

List the pods in the `kube-system` namespace to see DNS-related components:

```bash theme={null}
root@controlplane:~# k get pods -n kube-system
NAME                                      READY   STATUS    RESTARTS   AGE
coredns-74ff55c5b-9lxcv                   1/1     Running   0          14m
coredns-74ff55c5b-kgtwz                   1/1     Running   0          14m
etcd-controlplane                         1/1     Running   0          14m
kube-apiserver-controlplane               1/1     Running   0          14m
kube-controller-manager-controlplane      1/1     Running   0          14m
kube-flannel-ds-ztb5d                     1/1     Running   0          14m
kube-proxy-wq2p9                          1/1     Running   0          14m
kube-scheduler-controlplane               1/1     Running   0          14m
```

Answer: The cluster uses CoreDNS as its DNS solution (pods named `coredns-*`).

## 2) How many DNS server pods are deployed?

From the pod list above we see two CoreDNS pods:

* `coredns-74ff55c5b-9lxcv`
* `coredns-74ff55c5b-kgtwz`

Answer: 2 CoreDNS pods are deployed.

## 3) What is the name of the service created for accessing CoreDNS?

List services in the `kube-system` namespace to find the DNS service:

```bash theme={null}
root@controlplane:~# k get svc -n kube-system
NAME       TYPE        CLUSTER-IP    EXTERNAL-IP   PORT(S)                 AGE
kube-dns   ClusterIP   10.96.0.10    <none>        53/UDP,53/TCP,9153/TCP  16m
```

Answer: The service name is `kube-dns`.

## 4) What is the IP of the CoreDNS server that pods should use to resolve services?

From the `kube-dns` Service output above, the ClusterIP is `10.96.0.10`. This ClusterIP is the DNS server address that pods use (typically configured in `/etc/resolv.conf`) to resolve Kubernetes service names and other DNS queries.

Answer: `10.96.0.10`

## 5) Where is the CoreDNS configuration file located inside the CoreDNS pod?

Inspect the CoreDNS pod description to view mounts and arguments that reveal where the Corefile comes from:

```bash theme={null}
root@controlplane:~# k describe pod coredns-74ff55c5b-9lxcv -n kube-system
...
Mounts:
  /etc/coredns from config-volume (ro)
  /var/run/secrets/kubernetes.io/serviceaccount from coredns-token-xxxx (ro)
...
Volumes:
  config-volume:
    Type:        ConfigMap (a volume populated by a ConfigMap)
    Name:        coredns
    Optional:    false
  coredns-token-xxxx:
    Type:        Secret (a volume populated by a Secret)
    SecretName:  coredns-token-xxxx
    Optional:    false
...
Args:
  -conf
  /etc/coredns/Corefile
```

Answers:

* The CoreDNS configuration file path inside the pod is `/etc/coredns/Corefile`.
* That Corefile is provided via a `ConfigMap` named `coredns`, mounted into the pod as the `config-volume`.

You can inspect the CoreDNS ConfigMap to view the active Corefile:

```bash theme={null}
k get configmap coredns -n kube-system -o yaml
```

Look for the `Corefile` key in the ConfigMap data to see configuration and DNS forwarding rules.

## Quick Reference

| Item | Value / Command |
| - | - |
| DNS solution | CoreDNS |
| CoreDNS pods | 2 (`coredns-74ff55c5b-9lxcv`, `coredns-74ff55c5b-kgtwz`) |
| Service name | `kube-dns` |
| Service ClusterIP | `10.96.0.10` |
| CoreDNS config file inside pod | `/etc/coredns/Corefile` |
| ConfigMap providing Corefile | `coredns` (mounted as `config-volume`) |

## Further reading

* CoreDNS official docs: [https://coredns.io](https://coredns.io)
* Kubernetes DNS concepts: [https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/](https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/)

That concludes this lab—now you know how to identify CoreDNS components, find the DNS service IP, and locate the Corefile configuration used by the DNS pods.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/57bcd734-dacc-4c1d-80a2-ea0ba7dea323)
