# Lab Solution Install a Kubernetes Cluster using kubeadm

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Install-Kubernetes-the-kubeadm-way/Lab-Solution-Install-a-Kubernetes-Cluster-using-kubeadm/page.md

> Guide to installing a Kubernetes cluster with kubeadm including package installation, control plane initialization, joining a worker node, and deploying Calico pod network

This lab walks through installing a simple Kubernetes cluster with kubeadm: installing kubeadm/kubelet/kubectl on both nodes, initializing the control-plane, joining a worker node, and deploying the Calico pod network (which supports NetworkPolicies and Ingress controllers). Follow the steps in order and run the commands on the node(s) indicated.

## Overview

* Install and pin kubeadm, kubelet, and kubectl (v1.38.0 used in this lab).
* Configure kernel networking and container runtime prerequisites.
* Initialize the control-plane with kubeadm.
* Join the worker node with the kubeadm join command.
* Deploy Calico for pod networking and validate node readiness.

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
* Calico quickstart: [https://docs.tigera.io/calico/latest/getting-started/kubernetes/quickstart](https://docs.tigera.io/calico/latest/getting-started/kubernetes/quickstart)
* NGINX Ingress Controller deployment: [https://kubernetes.github.io/ingress-nginx/deploy/](https://kubernetes.github.io/ingress-nginx/deploy/)

If your distribution is older (for example Ubuntu \< 22.04 or Debian \< 12), the `/etc/apt/keyrings` directory may not exist. Create it before attempting to download the GPG key (see step 2).

***

## 1) Configure kernel networking settings (both nodes)

Load the `overlay` and `br_netfilter` modules first (at boot and right now), then enable bridge netfilter and IPv4 forwarding. Run this on both control-plane and node01:

```bash theme={null}
# Load modules now and persist them across reboots
cat <<EOF | sudo tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF

sudo modprobe overlay
sudo modprobe br_netfilter

cat <<EOF | sudo tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-ip6tables = 1
net.bridge.bridge-nf-call-iptables = 1
net.ipv4.ip_forward = 1
EOF

# Apply sysctl params without reboot
sudo sysctl --system

# Verify IPv4 forwarding is actually enabled
sysctl net.ipv4.ip_forward
cat /proc/sys/net/ipv4/ip_forward
```

You should see output similar to:

```text theme={null}
* Applying /etc/sysctl.d/k8s.conf ...
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward = 1
net.ipv4.ip_forward = 1
1
```

Fixes if `/proc/sys/net/ipv4/ip_forward` is still `0`:

* Set it immediately with `sudo sysctl -w net.ipv4.ip_forward=1` (or `echo 1 | sudo tee /proc/sys/net/ipv4/ip_forward`).
* Make sure `br_netfilter` is loaded (`lsmod | grep br_netfilter`; `sudo modprobe br_netfilter`) before running `sudo sysctl --system`, otherwise `net.bridge.bridge-nf-call-*` cannot be applied.
* Check for a later sysctl file overriding the value (`grep -R net.ipv4.ip_forward /etc/sysctl.conf /etc/sysctl.d /usr/lib/sysctl.d`). `sysctl --system` applies files in lexical order so the last file wins; remove/comment an overriding `= 0` entry or add `/etc/sysctl.d/99-kubernetes-cri.conf` with `net.ipv4.ip_forward = 1` and re-run `sudo sysctl --system`.
* Reboot a node and re-check `sysctl net.ipv4.ip_forward` to confirm the setting persists.

Notes:

* Some sysctl keys may be reported as ignored depending on the environment; the key point is to load `br_netfilter` and confirm IPv4 forwarding equals `1` before running `kubeadm init`.

***

## 2) Add Kubernetes APT repository and install kubeadm, kubelet, kubectl (both nodes)

The legacy Google-hosted repository (`https://apt.kubernetes.io` with `kubernetes-xenial` and the key at `https://packages.cloud.google.com/apt/doc/apt-key.gpg`) has been retired and returns `404 Not Found` on `apt-get update`. Use the community repository at `pkgs.k8s.io` with the `Release.key` for the target minor series (`v1.38` in this lab):

```bash theme={null}
sudo apt-get update
sudo apt-get install -y apt-transport-https ca-certificates curl gpg

# Create keyrings dir if it doesn't exist
sudo mkdir -p -m 755 /etc/apt/keyrings

# Import the Kubernetes Release key for the v1.38 minor series
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.38/deb/Release.key \
  | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

# Add the Kubernetes apt repository (overwrites any old apt.kubernetes.io entry)
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.38/deb/ /' \
  | sudo tee /etc/apt/sources.list.d/kubernetes.list

# Remove the obsolete keyring if it was downloaded from the old repo
sudo rm -f /etc/apt/keyrings/kubernetes-archive-keyring.gpg

# Update package lists
sudo apt-get update
```

Install and pin the required Kubernetes packages (the lab uses v1.38.0). Package versions in `pkgs.k8s.io` use suffixes such as `-1.1`/`-2.1` instead of the old `-00`, so check `apt-cache madison` for the exact available string:

```bash theme={null}
sudo apt-cache madison kubeadm
sudo apt-get install -y kubelet=1.38.0-1.1 kubeadm=1.38.0-1.1 kubectl=1.38.0-1.1
sudo apt-mark hold kubelet kubeadm kubectl
```

Verify kubelet:

```bash theme={null}
kubelet --version
```

Expected:

```text theme={null}
Kubernetes v1.38.0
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

2. Initialize the control-plane. Set `--apiserver-advertise-address` to the control-plane IP and set `--pod-network-cidr` to the CIDR required by your CNI (Calico uses `192.168.0.0/16` in this lab):

```bash theme={null}
sudo kubeadm init --apiserver-advertise-address=192.7.220.6 --pod-network-cidr=192.168.0.0/16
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
controlplane   NotReady   control-plane   33s   v1.38.0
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

## 6) Install Calico pod network (control-plane)

Install the Calico operator and its default Installation custom resource (CIDR `192.168.0.0/16`, matching `kubeadm init` above). Run this on the control-plane where kubeconfig is configured:

```bash theme={null}
kubectl create -f https://raw.githubusercontent.com/projectcalico/calico/v3.33.1/manifests/tigera-operator.yaml
curl https://raw.githubusercontent.com/projectcalico/calico/v3.33.1/manifests/custom-resources.yaml -O
kubectl apply -f custom-resources.yaml
```

If you used a different `--pod-network-cidr`, edit `cidr` in `custom-resources.yaml` before applying. For the single-manifest alternative (without the operator), use `https://raw.githubusercontent.com/projectcalico/calico/v3.33.1/manifests/calico.yaml` and set `CALICO_IPV4POOL_CIDR` to your CIDR.

This creates the `calico-system` namespace, RBAC, the Tigera operator and Calico DaemonSet/Deployment. Wait a short time for pods to be created, then check all pods:

```bash theme={null}
kubectl get pods -A
kubectl get pods -n calico-system
kubectl get ippools.crd.projectcalico.org
```

Look for `calico-node-*` and `calico-kube-controllers-*` pods in `Running` state. After the network is ready, nodes should transition to `Ready`:

```bash theme={null}
kubectl get nodes
```

Example final state:

```text theme={null}
NAME           STATUS   ROLES           AGE   VERSION
controlplane   Ready    control-plane   10m   v1.38.0
node01         Ready    <none>          5m    v1.38.0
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

* View kube-system and Calico resources (includes Calico, kube-proxy, etc.):

```bash theme={null}
kubectl get pods -n kube-system
kubectl get pods -n calico-system
```

***

## Summary

* Enabled required kernel networking settings and applied sysctl configuration.
* Added Kubernetes APT repository and installed kubeadm, kubelet, and kubectl pinned at v1.38.0.
* Initialized the control-plane with `kubeadm init` and configured kubeconfig.
* Joined a worker node using the `kubeadm join` command.
* Deployed the Calico CNI and validated nodes became `Ready`.

For complete installation notes on Calico plus the NGINX Ingress Controller, Ingress resources, TLS, NetworkPolicies and troubleshooting, see [Install a CNI Network Add-on with Ingress Support After kubeadm Init](05-install-cni-and-ingress-after-kubeadm-init.md).

Further reading and references:

* Kubernetes kubeadm: [https://kubernetes.io/docs/reference/setup-tools/kubeadm/](https://kubernetes.io/docs/reference/setup-tools/kubeadm/)
* Calico GitHub: [https://github.com/projectcalico/calico](https://github.com/projectcalico/calico)
* Kubernetes networking: [https://kubernetes.io/docs/concepts/cluster-administration/networking/](https://kubernetes.io/docs/concepts/cluster-administration/networking/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/357c2670-c16c-49ac-aa27-8af52523afde/lesson/25b5216f-8a6f-4e43-ae75-0ea301b47f99)
