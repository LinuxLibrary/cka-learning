# Lab Solution Install a Kubernetes Cluster using kubeadm

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Install-Kubernetes-the-kubeadm-way/Lab-Solution-Install-a-Kubernetes-Cluster-using-kubeadm/page.md

> Guide to installing a Kubernetes cluster with kubeadm including package installation, control plane initialization, joining a worker node, and deploying Flannel pod network

This lab walks through installing a simple Kubernetes cluster with kubeadm: installing kubeadm/kubelet/kubectl on both nodes, initializing the control-plane, joining a worker node, and deploying the Flannel pod network. Follow the steps in order and run the commands on the node(s) indicated.

## Overview

* Install and pin kubeadm, kubelet, and kubectl (v1.26.0 used in this lab).
* Configure kernel networking and container runtime prerequisites.
* Initialize the control-plane with kubeadm.
* Join the worker node with the kubeadm join command.
* Deploy Flannel for pod networking and validate node readiness.

## Prerequisites (run on both control-plane and node01)

| Requirement | Notes / Commands |
| - | - |
| Privileges | Root or `sudo` access on both nodes. |
| Swap disabled | Temporarily: `sudo swapoff -a` Persistently: remove or comment swap lines in `/etc/fstab`. |
| Container runtime | A CRI-compatible runtime is required (e.g., `containerd` or Docker configured for CRI). kubeadm requires a working runtime before init. |
| Kernel networking | Enable bridge netfilter and IP forwarding (see step 1). |
| APT prerequisites | Add Kubernetes apt repository and GPG key (see step 2). |

Recommended references:

* Kubernetes docs: [https://kubernetes.io/docs/](https://kubernetes.io/docs/)
* Flannel releases: [https://github.com/flannel-io/flannel/releases](https://github.com/flannel-io/flannel/releases)

If your distribution is older (for example Ubuntu \< 22.04 or Debian \< 12), the `/etc/apt/keyrings` directory may not exist. Create it before attempting to download the GPG key (see step 2).

***

## 1) Configure kernel networking settings (both nodes)

Enable bridge netfilter and allow IPv4 forwarding. Run this on both control-plane and node01:

```bash theme={null}
sudo modprobe br_netfilter

cat <<EOF | sudo tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-ip6tables = 1
net.bridge.bridge-nf-call-iptables = 1
net.ipv4.ip_forward = 1
EOF

# Apply sysctl params without reboot
sudo sysctl --system
```

You should see output similar to:

```text theme={null}
* Applying /etc/sysctl.d/k8s.conf ...
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward = 1
```

Notes:

* Some sysctl keys may be reported as ignored depending on the environment; the key point is to enable the bridge netfilter and IP forwarding settings.

***

## 2) Add Kubernetes APT repository and install kubeadm, kubelet, kubectl (both nodes)

Update apt and install supporting packages, create `/etc/apt/keyrings` if necessary, add the Google Cloud GPG key, and add the Kubernetes apt source:

```bash theme={null}
sudo apt-get update
sudo apt-get install -y apt-transport-https ca-certificates curl

# Create keyrings dir if it doesn't exist (older distributions)
sudo mkdir -p /etc/apt/keyrings

# Download the GPG key
sudo curl -fsSLo /etc/apt/keyrings/kubernetes-archive-keyring.gpg \
  https://packages.cloud.google.com/apt/doc/apt-key.gpg

# Add the Kubernetes apt repository
echo "deb [signed-by=/etc/apt/keyrings/kubernetes-archive-keyring.gpg] https://apt.kubernetes.io/ kubernetes-xenial main" | \
  sudo tee /etc/apt/sources.list.d/kubernetes.list

# Update package lists
sudo apt-get update
```

Install and pin the required Kubernetes packages (the lab uses v1.26.0):

```bash theme={null}
sudo apt-get install -y kubelet=1.26.0-00 kubeadm=1.26.0-00 kubectl=1.26.0-00
sudo apt-mark hold kubelet kubeadm kubectl
```

Verify kubelet:

```bash theme={null}
kubelet --version
```

Expected:

```text theme={null}
Kubernetes v1.26.0
```

Notes and troubleshooting:

* You may see APT warnings about duplicate sources — this is non-fatal.
* Some environments include policy scripts that prevent services from starting during package install (e.g., `/usr/sbin/policy-rc.d returned 101`). kubeadm will still configure kubelet appropriately.

***

## 3) Verify kubectl behavior before init (control-plane)

Before the control-plane is initialized, `kubectl` will not be able to reach the API server:

```bash theme={null}
kubectl get nodes
```

Expected error (this is normal prior to `kubeadm init`):

```text theme={null}
error: the server doesn't have a resource type "nodes"
```

***

## 4) Initialize the control-plane with kubeadm (control-plane only)

1. Find the IP address of the interface you will advertise (example uses `eth0`):

```bash theme={null}
ip addr show eth0
```

Example excerpt:

```text theme={null}
inet 192.7.220.6/24 brd 192.7.220.255 scope global eth0
```

2. Initialize the control-plane. Set `--apiserver-advertise-address` to the control-plane IP and set `--pod-network-cidr` to the CIDR required by your CNI (Flannel uses `10.244.0.0/16` in this lab):

```bash theme={null}
sudo kubeadm init --apiserver-advertise-address=192.7.220.6 --pod-network-cidr=10.244.0.0/16
```

Note: Always match `--pod-network-cidr` to the pod network plugin you plan to install.

3. After `kubeadm init` completes, configure kubeconfig for your user:

As a regular user:

```bash theme={null}
mkdir -p $HOME/.kube
sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config
```

Or, if you prefer to stay root:

```bash theme={null}
export KUBECONFIG=/etc/kubernetes/admin.conf
```

4. Confirm the control-plane node is visible (it will initially be NotReady until the pod network is installed):

```bash theme={null}
kubectl get nodes
```

Example output shortly after init:

```text theme={null}
NAME           STATUS     ROLES           AGE   VERSION
controlplane   NotReady   control-plane   33s   v1.26.0
```

5. Save the `kubeadm join` command that `kubeadm init` prints. Example:

```bash theme={null}
kubeadm join 192.7.220.6:6443 --token 6cv4ox.ea6gvfim94c9igu \
  --discovery-token-ca-cert-hash sha256:eafde3643008264dbb45640c10ce6079c9a20ee28bc6732b2f404f46a8bff702
```

Important: join tokens expire by default. If the token is expired when you try to join a node, create a new one on the control-plane:

```bash theme={null}
kubeadm token create --print-join-command
```

***

## 5) Join node01 to the cluster (node01 only)

On node01, run the `kubeadm join` command copied from the control-plane output. Example:

```bash theme={null}
sudo kubeadm join 192.7.220.6:6443 --token 6cv4ox.ea6gvfim94c9igu \
  --discovery-token-ca-cert-hash sha256:eafde3643008264dbb45640c10ce6079c9a20ee28bc6732b2f404f46a8bff702
```

Expected output snippet:

```text theme={null}
[preflight] Running pre-flight checks
[preflight] Reading configuration from the cluster...
[kubelet-start] Writing kubelet configuration to file "/var/lib/kubelet/config.yaml"
[kubelet-start] Starting the kubelet
This node has joined the cluster:
* Certificate signing request was sent to apiserver and a response was received.
* The Kubelet was informed of the new secure connection details.
```

Then, on the control-plane, confirm the node joined:

```bash theme={null}
kubectl get nodes
```

***

## 6) Install Flannel pod network (control-plane)

Apply the Flannel manifest from the official Flannel releases. Run this on the control-plane where kubeconfig is configured:

```bash theme={null}
kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml
```

This creates the required DaemonSets and supporting resources. Wait a short time for pods to be created, then check all pods:

```bash theme={null}
kubectl get pods -A
```

Look for Flannel pods in the `kube-system` namespace in `Running` or `Completed` state. After the network is ready, nodes should transition to `Ready`:

```bash theme={null}
kubectl get nodes
```

Example final state:

```text theme={null}
NAME           STATUS   ROLES           AGE   VERSION
controlplane   Ready    control-plane   10m   v1.26.0
node01         Ready    <none>          5m    v1.26.0
```

***

## 7) Quick validation commands

* List nodes:

```bash theme={null}
kubectl get nodes -o wide
```

* List all pods across namespaces:

```bash theme={null}
kubectl get pods -A
```

* View kube-system resources (includes Flannel, kube-proxy, etc.):

```bash theme={null}
kubectl get pods -n kube-system
```

***

## Summary

* Enabled required kernel networking settings and applied sysctl configuration.
* Added Kubernetes APT repository and installed kubeadm, kubelet, and kubectl pinned at v1.26.0.
* Initialized the control-plane with `kubeadm init` and configured kubeconfig.
* Joined a worker node using the `kubeadm join` command.
* Deployed the Flannel CNI manifest and validated nodes became `Ready`.

Further reading and references:

* Kubernetes kubeadm: [https://kubernetes.io/docs/reference/setup-tools/kubeadm/](https://kubernetes.io/docs/reference/setup-tools/kubeadm/)
* Flannel GitHub: [https://github.com/flannel-io/flannel](https://github.com/flannel-io/flannel)
* Kubernetes networking: [https://kubernetes.io/docs/concepts/cluster-administration/networking/](https://kubernetes.io/docs/concepts/cluster-administration/networking/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/357c2670-c16c-49ac-aa27-8af52523afde/lesson/25b5216f-8a6f-4e43-ae75-0ea301b47f99)
