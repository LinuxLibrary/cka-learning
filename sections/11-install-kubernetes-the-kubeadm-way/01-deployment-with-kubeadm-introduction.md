# Deployment With kubeadm Introduction

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Install-Kubernetes-the-kubeadm-way/Deployment-With-kubeadm-Introduction/page.md

> Guide to bootstrapping a production Kubernetes cluster using kubeadm, automating control plane setup, TLS and kubeconfig generation, runtime installation, network add-on, and worker joining.

This article explains how to use kubeadm to bootstrap a production-ready Kubernetes cluster. kubeadm is a tool that automates the installation and configuration of the core control-plane components—such as kube-apiserver, etcd, and the controller/scheduler—and configures kubelet on each node. It also generates certificates and kubeconfig files so components can communicate securely.

kubeadm streamlines what would otherwise be a tedious, error-prone manual process: installing each component on different hosts, generating and distributing certificates, and creating the required configuration files.

![A diagram titled "kubeadm" showing a Kubernetes master and two worker nodes. The master contains kube-apiserver, etcd, node-controller and replica-controller, while each worker runs kubelet and a container runtime.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Install-Kubernetes-the-kubeadm-way/Deployment-With-kubeadm-Introduction/kubeadm-master-workers-kubelet-apiserver.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=fb6a562ab6790e9ee7c1f0485b214ee6)

High-level kubeadm workflow

Below is a concise sequence of actions typically performed to create a multi-node Kubernetes cluster with kubeadm. After the list, you'll find example commands and a compact reference table.

1. Provision multiple machines or VMs that will form the cluster. One will be the control-plane (master) and the others will be worker nodes.
2. Choose the control-plane host and the worker nodes.
3. Install and configure a container runtime on every host. This guide uses containerd as an example.
4. Install kubeadm and kubelet on each host. Install kubectl on the control-plane node or an administrator workstation.
5. Initialize the control-plane using `kubeadm init`. This creates static pod manifests for control-plane components and etcd, generates certificates, and produces a `kubeadm join` command for workers.
6. Install a pod network add-on (for example, Calico — supports NetworkPolicies and Ingress controllers).
7. Join each worker node using the `kubeadm join` command produced during initialization.

Why kubeadm is useful

* It generates and manages TLS assets and kubeconfig files.
* It writes static pod manifests for control-plane components and etcd (when not using an external etcd).
* It applies best-practice defaults while allowing you to customize configuration.

Quick example commands

* Example: installing containerd (generic steps—consult your distribution documentation)

```bash theme={null}
# Install containerd (example for Debian/Ubuntu-based systems)
sudo apt-get update
sudo apt-get install -y containerd

# Generate a basic config and restart containerd
sudo mkdir -p /etc/containerd
containerd config default | sudo tee /etc/containerd/config.toml
sudo systemctl restart containerd
```

* Example: install kubeadm, kubelet, and kubectl (generic)

```bash theme={null}
# Add the Kubernetes apt repository and install packages
sudo apt-get update
sudo apt-get install -y kubelet kubeadm kubectl
sudo apt-mark hold kubelet kubeadm kubectl
```

* Example: initialize the control-plane (specify pod network CIDR as required by your CNI)

```bash theme={null}
# Initialize control-plane (example CIDR for many CNI providers)
sudo kubeadm init --pod-network-cidr=192.168.0.0/16
```

* After `kubeadm init`, set up `kubectl` for a non-root user:

```bash theme={null}
mkdir -p $HOME/.kube
sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config
```

* Example: join a worker node (the real command will be printed by `kubeadm init`; placeholders shown)

```bash theme={null}
sudo kubeadm join `control-plane-endpoint`:6443 --token `TOKEN` --discovery-token-ca-cert-hash sha256:`HASH`
```

Visual summary

![A slide-style diagram titled "Steps" showing a Kubernetes cluster setup across three columns (Master, Worker Node 1, Worker Node 2) with stacked components like containerd and kubeadm, an "Initialize" step, and a horizontal "POD Network" bar. Numbered steps 1–5 are listed down the left side.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Install-Kubernetes-the-kubeadm-way/Deployment-With-kubeadm-Introduction/kubernetes-cluster-master-worker-initialize.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=bf0cdec3754e086bf0bd24c3c72b4e57)

Before joining worker nodes, ensure the pod network provider is installed and configured per the provider’s documentation (for example, Calico). Once the pod network is active and workers have joined, you can deploy applications and an Ingress controller; see [Install a CNI Network Add-on with Ingress Support After kubeadm Init](05-install-cni-and-ingress-after-kubeadm-init.md).

Before using kubeadm, ensure node prerequisites are met: disable swap, load the `overlay` and `br_netfilter` kernel modules (`/etc/modules-load.d/k8s.conf` + `modprobe`), enable IPv4 IP forwarding (`net.ipv4.ip_forward = 1`) and bridged traffic sysctls (`/etc/sysctl.d/k8s.conf` + `sysctl --system`), confirm `cat /proc/sys/net/ipv4/ip_forward` returns `1`, and open any required ports between nodes. Consult your distribution and the pod-network provider for exact requirements; see [Demo Deployment With Kubeadm](03-demo-deployment-with-kubeadm.md) for the full prerequisite commands and fixes.

Summary table

| Step | Purpose | Example / Notes |
| - | - | - |
| Provision nodes | Create VMs or physical servers for control-plane and workers | Use cloud VMs or local virtualization |
| Install container runtime | Provide container runtime for kubelet | `containerd` is a common choice; see `containerd.io` |
| Install kubeadm & kubelet | Required for bootstrapping and node services | `kubeadm`, `kubelet`, `kubectl` packages |
| Initialize control-plane | Create control-plane static pods, TLS, and kubeconfigs | `sudo kubeadm init --pod-network-cidr=192.168.0.0/16` |
| Install pod network | Enables pod-to-pod networking, NetworkPolicies and Ingress traffic | Install Calico per vendor docs |
| Join workers | Add worker nodes to the cluster | Use the `kubeadm join` command printed by `kubeadm init` |

References and further reading

* kubeadm: [https://kubernetes.io/docs/reference/setup-tools/kubeadm/](https://kubernetes.io/docs/reference/setup-tools/kubeadm/)
* kube-apiserver: [https://kubernetes.io/docs/reference/command-line-tools-reference/kube-apiserver/](https://kubernetes.io/docs/reference/command-line-tools-reference/kube-apiserver/)
* etcd: [https://etcd.io/](https://etcd.io/)
* kubelet: [https://kubernetes.io/docs/reference/command-line-tools-reference/kubelet/](https://kubernetes.io/docs/reference/command-line-tools-reference/kubelet/)
* containerd: [https://containerd.io/](https://containerd.io/)
* Calico: [https://projectcalico.org/](https://projectcalico.org/)
* Calico: [https://docs.tigera.io/calico/latest/getting-started/kubernetes/quickstart](https://docs.tigera.io/calico/latest/getting-started/kubernetes/quickstart)
* Weave Net: [https://github.com/weaveworks/weave](https://github.com/weaveworks/weave)

A step-by-step demonstration follows that shows how to set up Kubernetes using the kubeadm tool.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/357c2670-c16c-49ac-aa27-8af52523afde/lesson/cde04544-388a-4feb-8b15-a2dd86ec414e)
