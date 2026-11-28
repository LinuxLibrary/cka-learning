# etcd in Kubernetes

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/etcd-in-Kubernetes/page.md

> Explains etcd's role as Kubernetes primary datastore, deployment options, inspection with etcdctl, and importance of high availability, security, and backups.

In the previous lesson we covered the fundamentals of etcd. In this lesson you'll learn etcd's role inside a Kubernetes cluster, how it's deployed, how to inspect the data it stores, and why high-availability and backups are critical.

etcd is the primary datastore for Kubernetes. It stores the cluster's desired and current state — nodes, Pods, ReplicaSets, Deployments, ConfigMaps, Secrets, ServiceAccounts, RBAC objects (Roles and RoleBindings), and more. When you run `kubectl get ...`, the apiserver reads that information from etcd. Changes to the cluster (creating a Pod, updating a ConfigMap, adding a Node) are only considered complete once the apiserver persists the change to etcd.

![A stylized infographic of a Kubernetes control plane showing a "Master" and an "etcd cluster" on the left, a central list of managed resources (Nodes, Pods, Configs, Secrets, Accounts, Roles, Bindings, Others), and two colorful container ships on the right representing workloads.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/etcd-in-Kubernetes/kubernetes-control-plane-master-etcd-ships.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=660e466eb952ce5a24096a8e2354457b)

etcd is the single source of truth for Kubernetes cluster state. Plan for encryption, secure access, and regular backups — losing or corrupting etcd can render a cluster unrecoverable.

## How Kubernetes uses etcd

* The kube-apiserver reads and writes cluster state to etcd (default client port 2379).
* All Kubernetes resources are stored under the `/registry` root key in etcd.
* Writes must be acknowledged by etcd for operations to be considered complete. This makes etcd critical to cluster consistency.

## Common deployment patterns

There are two common approaches for deploying etcd for a Kubernetes control plane:

| Method | Description | Typical use |
| - | - | - |
| Manual (from scratch) | Install etcd binaries on control-plane nodes, configure systemd services and TLS, and form an etcd cluster with explicit peer configuration. | Production clusters where you manage every detail of etcd configuration and placement. |
| kubeadm-managed | kubeadm generates and runs etcd as a static Pod in the `kube-system` namespace (etcd manifests live on the control-plane node). | Test labs, quick clusters, and many kubeadm-managed setups that want a simpler bootstrap process. |

Practice test environments for this course use kubeadm, but understanding both manual and kubeadm-managed deployments is important.

## Deploying etcd from scratch (manual installation)

A manual installation typically involves:

1. Downloading an etcd release and extracting the binaries.
2. Installing `etcd` and `etcdctl` on control-plane nodes.
3. Creating TLS certificates for client and peer communication.
4. Configuring a systemd unit to run etcd with appropriate flags (advertised URLs, data directory, initial cluster configuration, etc.).

Example of fetching a release tarball:

```bash theme={null}
wget -q --https-only "https://github.com/etcd-io/etcd/releases/download/v3.5.10/etcd-v3.5.10-linux-amd64.tar.gz"
```

Important manual deployment notes:

* The `--advertise-client-urls` option sets the endpoint the apiserver and other clients should use (default port 2379).
* Peer communication between etcd members commonly uses port 2380.
* TLS is strongly recommended for both client and peer traffic; creating and deploying certificates is a necessary step.

## Deploying etcd with kubeadm

When you initialize a cluster with kubeadm, it typically places an etcd pod manifest on the control-plane node so etcd runs as a static pod in `kube-system`. You can inspect the namespace to find the etcd Pod:

```bash theme={null}
kubectl get pods -n kube-system
```

Example (trimmed):

```text theme={null}
NAMESPACE       NAME                                   READY   STATUS    RESTARTS   AGE
kube-system     coredns-78fcdf6894-prwvl               1/1     Running   0          1h
kube-system     etcd-master                            1/1     Running   0          1h
kube-system     kube-apiserver-master                  1/1     Running   0          1h
kube-system     kube-controller-manager-master         1/1     Running   0          1h
kube-system     kube-scheduler-master                  1/1     Running   0          1h
kube-system     weave-net-924k8                        2/2     Running   1          1h
```

kubeadm-managed etcd still requires you to secure and back up the data; kubeadm bootstraps etcd but does not replace ongoing operational responsibilities.

## Exploring etcd data with etcdctl

To explore the etcd keyspace from a kubeadm-managed cluster, execute `etcdctl` inside the etcd Pod. Use `--` after `kubectl exec` to pass the command into the container:

```bash theme={null}
kubectl exec -n kube-system etcd-master -- etcdctl get "" --prefix --keys-only
```

Notes:

* If your `etcdctl` requires API selection or TLS settings, prepend `ETCDCTL_API=3` and add `--endpoints`, `--cacert`, `--cert`, and `--key` flags as needed.
* Kubernetes stores resources under `/registry`. Example partial output:

```text theme={null}
/registry/apiregistration.k8s.io/apiservices/v1.
/registry/apiregistration.k8s.io/apiservices/v1.apps
/registry/apiregistration.k8s.io/apiservices/v1.authentication.k8s.io
/registry/apiregistration.k8s.io/apiservices/v1.authorization.k8s.io
/registry/apiregistration.k8s.io/apiservices/v1.autoscaling
/registry/apiregistration.k8s.io/apiservices/v1.batch
/registry/apiregistration.k8s.io/apiservices/v1.networking.k8s.io
/registry/apiregistration.k8s.io/apiservices/v1.rbac.authorization.k8s.io
/registry/apiregistration.k8s.io/apiservices/v1.storage.k8s.io
/registry/apiregistration.k8s.io/apiservices/v1beta1.admissionregistration.k8s.io
```

Use careful, read-only exploration when inspecting active clusters — avoid deleting or modifying keys unless you fully understand the consequences.

## High-availability etcd clusters

For production, run etcd as a clustered HA service across multiple control-plane nodes so the cluster can tolerate node failures. Key points:

* Each etcd member must know about other members to form a quorum. This is typically configured with `--initial-cluster` (or equivalent).
* Peer URLs (default port 2380) are used for server-to-server communication. Client URLs (default port 2379) are used by the apiserver and other clients.
* Use secure TLS for both peer and client traffic, and require certificate authentication where possible.

A representative systemd ExecStart for a manual installation:

```bash theme={null}
[Service]
ExecStart=/usr/local/bin/etcd \
  --name ${ETCD_NAME} \
  --cert-file=/etc/etcd/kubernetes.pem \
  --key-file=/etc/etcd/kubernetes-key.pem \
  --peer-cert-file=/etc/etcd/kubernetes.pem \
  --peer-key-file=/etc/etcd/kubernetes-key.pem \
  --trusted-ca-file=/etc/etcd/ca.pem \
  --peer-trusted-ca-file=/etc/etcd/ca.pem \
  --peer-client-cert-auth \
  --client-cert-auth \
  --initial-advertise-peer-urls https://${INTERNAL_IP}:2380 \
  --listen-peer-urls https://${INTERNAL_IP}:2380 \
  --listen-client-urls https://${INTERNAL_IP}:2379,https://127.0.0.1:2379 \
  --advertise-client-urls https://${INTERNAL_IP}:2379 \
  --initial-cluster-token etcd-cluster-0 \
  --initial-cluster controller-0=https://${CONTROLLER0_IP}:2380,controller-1=https://${CONTROLLER1_IP}:2380 \
  --initial-cluster-state new \
  --data-dir=/var/lib/etcd
```

The `--initial-cluster` entry lists each member name with its peer URL so members can discover and join the cluster.

In production, ensure regular etcd backups, off-cluster snapshots, and a tested restore process. Loss of etcd data can result in permanent cluster data loss.

## Key takeaways

* etcd is the canonical datastore for Kubernetes cluster state and must be secured and backed up.
* kubeadm typically runs etcd as a pod for ease of bootstrap; manual deployments give you full control.
* For HA, run multiple etcd members, configure peer URLs and certificates, and ensure quorum is maintained.
* Use `etcdctl` carefully to inspect keys (cluster data lives under `/registry`) and always use TLS/authentication in production.

Further reading and references:

* [etcd documentation](https://etcd.io/docs/)
* [Kubernetes: Persisting Kubernetes cluster state](https://kubernetes.io/docs/tasks/administer-cluster/securing-a-cluster/#persisting-cluster-state)
* [kubeadm documentation](https://kubernetes.io/docs/reference/setup-tools/kubeadm/)

That's it for this lesson.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/a3ab7ad6-62ac-4205-86a5-e977443679e8)
