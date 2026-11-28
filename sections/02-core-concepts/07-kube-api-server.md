# Kube API Server

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Kube-API-Server/page.md

> Overview of the Kubernetes kube-apiserver, its role in control plane operations, authentication, authorization, admission, etcd persistence, configuration flags, and operational troubleshooting

In this lesson we cover the kube-apiserver — the central API endpoint and primary management component of a Kubernetes control plane. All clients (for example `kubectl`, controllers, and kubelets) communicate with the cluster by talking to the kube-apiserver. The API server authenticates and validates requests, persists cluster state in `etcd`, and returns responses to clients.

Key concepts: kube-apiserver, Kubernetes control plane, etcd, authentication, authorization, admission controllers, TLS.

## How the API server fits in the control plane

High-level request lifecycle:

1. A client (e.g., `kubectl`) sends a request to the kube-apiserver.
2. The kube-apiserver authenticates and authorizes the request, validates it, and reads or writes API objects in `etcd`.
3. The kube-apiserver responds to the client with the requested information or the result of the mutation.

Example: listing nodes

```bash theme={null}
$ kubectl get nodes
NAME       STATUS    ROLES     AGE     VERSION
master     Ready     master    20m     v1.11.3
node01     Ready     <none>    20m     v1.11.3
```

## Creating a Pod — step-by-step (high-level)

1. A client (for example `kubectl` or a program calling the REST API) submits a Pod creation request to the kube-apiserver.
2. The kube-apiserver authenticates and validates the request and creates a Pod object in `etcd`. At this point, the Pod has no Node assigned.
3. The scheduler watches the API server, detects the new Pod without a Node, selects a Node, and updates the Pod object (via the API server) by setting `spec.nodeName`.
4. The kube-apiserver updates `etcd` with the assigned Node.
5. The appropriate kubelet observes the Pod spec (via the API server) and creates the Pod on the Node by talking to the container runtime.
6. The kubelet updates the Pod `status` back to the API server, and the kube-apiserver persists the status into `etcd`.

This same client → kube-apiserver → etcd → controller/scheduler/kubelet → kube-apiserver → etcd pattern is used for most control-plane changes.

## Calling the API directly

You can bypass `kubectl` and POST directly to the API (for example when scripting):

```bash theme={null}
$ curl -k -H "Content-Type: application/json" -X POST \
  https://127.0.0.1:6443/api/v1/namespaces/default/pods \
  -d @pod.json
Pod created!
```

When interacting with the API directly you must handle authentication (client certificates, tokens, or other supported methods) and use HTTPS to secure communication.

Most kube-apiserver flags reference certificate files (CA, server cert/key, client certs) used to secure control-plane communication. Understanding SSL/TLS certificates and how they secure control-plane communication is important when configuring these flags.

Do not access `etcd` directly from external tools or custom components unless absolutely necessary. Direct access bypasses API-server admission and authorization checks and can lead to inconsistent or insecure cluster state. Prefer the kube-apiserver as the single source of truth.

## Important operational points

* The kube-apiserver is the only control-plane component that should talk directly to `etcd` in a typical setup. Other components (scheduler, controller-manager, kubelets, etc.) read and update state by calling the kube-apiserver.
* kube-apiserver flags control authentication, authorization, admission controllers, TLS certificates, feature gates, and more. These options determine how cluster components find and secure each other.
* When debugging control-plane connectivity or authentication, first inspect the kube-apiserver flags, logs, and certificate configuration.

## Common kube-apiserver flags (summary)

| Flag | Purpose | Example / Notes |
| - | - | - |
| `--etcd-servers` | Points kube-apiserver to etcd endpoints | `--etcd-servers=https://127.0.0.1:2379` |
| `--client-ca-file` | CA used to validate client certificates | `--client-ca-file=/var/lib/kubernetes/ca.pem` |
| `--kubelet-certificate-authority` | CA for kubelet TLS verification | `--kubelet-certificate-authority=/var/lib/kubernetes/ca.pem` |
| `--kubelet-client-certificate` / `--kubelet-client-key` | Certs used by API server to authenticate to kubelets | `--kubelet-client-certificate=/var/lib/kubernetes/kubernetes.pem` |
| `--authorization-mode` | Controls authorization plugins (e.g., `Node`, `RBAC`) | `--authorization-mode=Node,RBAC` |
| `--enable-admission-plugins` | List of admission controllers to enable | `--enable-admission-plugins=NamespaceLifecycle,ResourceQuota,...` |
| `--service-cluster-ip-range` | CIDR used for ClusterIP services | `--service-cluster-ip-range=10.32.0.0/24` |

Always verify which flags are supported in the Kubernetes version you run; some flags are deprecated or changed across releases. See [Kubernetes documentation](https://kubernetes.io/docs/) for version-specific details.

## Obtaining the kube-apiserver binary

* If you bootstrap with `kubeadm`, you usually don't need to manage the binary manually.
* For "hard way" or custom installs, download the binary from Kubernetes releases. Replace `vX.Y.Z` with the version you need:

```bash theme={null}
$ wget https://storage.googleapis.com/kubernetes-release/release/vX.Y.Z/bin/linux/amd64/kube-apiserver
```

## Example systemd unit (kube-apiserver.service)

Below is an example `systemd` unit (the `ExecStart` with common flags) — if you use a different method (for example `kubeadm`), the API server might be run as a static pod manifest instead.

```ini theme={null}
[Unit]
Description=Kubernetes API Server
Documentation=https://kubernetes.io/docs

[Service]
ExecStart=/usr/local/bin/kube-apiserver \
  --advertise-address=${INTERNAL_IP} \
  --allow-privileged=true \
  --apiserver-count=3 \
  --authorization-mode=Node,RBAC \
  --bind-address=0.0.0.0 \
  --client-ca-file=/var/lib/kubernetes/ca.pem \
  --enable-admission-plugins=Initializers,NamespaceLifecycle,NodeRestriction,LimitRanger,ServiceAccount,DefaultStorageClass,ResourceQuota \
  --enable-swagger-ui=true \
  --etcd-cafile=/var/lib/kubernetes/ca.pem \
  --etcd-certfile=/var/lib/kubernetes/kubernetes.pem \
  --etcd-keyfile=/var/lib/kubernetes/kubernetes-key.pem \
  --etcd-servers=https://127.0.0.1:2379 \
  --event-ttl=1h \
  --experimental-encryption-provider-config=/var/lib/kubernetes/encryption-config.yaml \
  --kubelet-certificate-authority=/var/lib/kubernetes/ca.pem \
  --kubelet-client-certificate=/var/lib/kubernetes/kubernetes.pem \
  --kubelet-client-key=/var/lib/kubernetes/kubernetes-key.pem \
  --kubelet-https=true \
  --runtime-config=api/all \
  --service-account-key-file=/var/lib/kubernetes/service-account.pem \
  --service-cluster-ip-range=10.32.0.0/24 \
  --service-node-port-range=30000-32767 \
  --v=2
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
```

Note: Some flags in this example (for example `--apiserver-count`, `--enable-swagger-ui`, and certain `runtime-config` values) may be deprecated in newer Kubernetes releases. Always consult official docs for your version.

## How to view runtime kube-apiserver options

How you inspect kube-apiserver depends on how Kubernetes was installed:

| Installation type | Where to check |
| - | - |
| `kubeadm` (static pod) | `/etc/kubernetes/manifests/kube-apiserver.yaml` on control-plane node |
| systemd-managed | systemd unit file, e.g. `/etc/systemd/system/kube-apiserver.service` |
| Any | Inspect running process: `ps aux \| grep kube-apiserver` |

Examples:

* List system pods to find the api-server pod on a `kubeadm` cluster:

```bash theme={null}
$ kubectl get pods -n kube-system
NAMESPACE       NAME                                   READY   STATUS    RESTARTS   AGE
kube-system     coredns-78fcdf6894-hwrg9              1/1     Running   0          16m
kube-system     coredns-78fcdf6894-rzhjr              1/1     Running   0          16m
kube-system     etcd-master                           1/1     Running   0          15m
kube-system     kube-apiserver-master                 1/1     Running   0          15m
kube-system     kube-controller-manager-master        1/1     Running   0          15m
kube-system     kube-proxy-lzt6f                      1/1     Running   0          16m
kube-system     kube-proxy-zm5qd                      1/1     Running   0          16m
kube-system     kube-scheduler-master                 1/1     Running   0          15m
kube-system     weave-net-29z42                       2/2     Running   1          16m
kube-system     weave-net-snmdl                       2/2     Running   1          16m
```

* To inspect the static pod manifest:

```bash theme={null}
$ sudo cat /etc/kubernetes/manifests/kube-apiserver.yaml
```

* For systemd-managed API server:

```bash theme={null}
$ sudo cat /etc/systemd/system/kube-apiserver.service
```

* To inspect the running process and flags:

```bash theme={null}
$ ps aux | grep kube-apiserver
```

## Summary

* kube-apiserver is the central API endpoint for a Kubernetes cluster; it handles authentication, validation, authorization, admission control, and persistence of cluster state in `etcd`.
* All cluster components and clients use the kube-apiserver to read and mutate state; treat it as the single entry point for control-plane interactions.
* When deploying or troubleshooting the control plane, inspect the kube-apiserver flags, certificate configuration, and logs to understand authentication, connectivity, and authorization behavior.

## Links and references

* [Kubernetes Documentation](https://kubernetes.io/docs/)
* [kubeadm documentation](https://kubernetes.io/docs/reference/setup-tools/kubeadm/)
* [etcd documentation](https://etcd.io/docs/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/3c985954-dc27-4664-817d-bb2606967352)
