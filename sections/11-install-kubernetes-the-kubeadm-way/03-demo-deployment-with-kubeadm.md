# Demo Deployment With Kubeadm

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Install-Kubernetes-the-kubeadm-way/Demo-Deployment-With-Kubeadm/page.md

> Guide to bootstrapping a single control plane Kubernetes cluster with kubeadm using containerd and Calico including installation, initialization, worker joins, and validation

This guide demonstrates how to bootstrap a single-control-plane Kubernetes cluster with kubeadm. The example environment uses three Vagrant virtual machines:

| Node | Hostname | Interface | IP address |
| - | - | - | - |
| Control plane | kubemaster | enp0s8 | `192.168.56.11` |
| Worker node 1 | kube-node-1 | enp0s8 | `192.168.56.21` |
| Worker node 2 | kube-node-2 | enp0s8 | `192.168.56.22` |

We use the `enp0s8` interface for inter-node cluster traffic. Example condensed outputs for the `enp0s8` interface (shown here for reference):

```bash theme={null}
# On the master
vagrant@kubemaster:~$ ip addr show enp0s8
3: enp0s8: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc fq_codel state UP group default qlen 1000
    link/ether 08:00:27:d9:69:94 brd ff:ff:ff:ff:ff:ff
    inet 192.168.56.11/24 brd 192.168.56.255 scope global enp0s8
       valid_lft forever preferred_lft forever
```

```bash theme={null}
# On node-1
vagrant@kubenode01:~$ ip addr show enp0s8
3: enp0s8: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 ...
    inet 192.168.56.21/24 brd 192.168.56.255 scope global enp0s8
```

```bash theme={null}
# On node-2
vagrant@kubenode02:~$ ip addr show enp0s8
3: enp0s8: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 ...
    inet 192.168.56.22/24 brd 192.168.56.255 scope global enp0s8
```

Before you begin, consult the official kubeadm documentation and choose a Kubernetes version (the examples below use v1.38):

* [Installing kubeadm](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/install-kubeadm/)

![A screenshot of the Kubernetes documentation page for "Installing kubeadm," showing the left navigation menu and the main content with prerequisites and version links. The top banner advertises KubeCon + CloudNativeCon 2024.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Install-Kubernetes-the-kubeadm-way/Demo-Deployment-With-Kubeadm/kubernetes-installing-kubeadm-docs-screenshot.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=153d16fe5a397baa78c8ef13c9fe6b7a)

* [Creating a cluster with kubeadm](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/create-cluster-kubeadm/) (for single control plane; see the HA guide below for multi-control-plane)
  * [Creating Highly Available Clusters with kubeadm](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/high-availability/)

![A screenshot of the Kubernetes documentation webpage titled "Creating a cluster with kubeadm," showing navigation links on the left and detailed instructions in the main content area. A blue header promotes KubeCon + CloudNativeCon 2024 at the top.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Install-Kubernetes-the-kubeadm-way/Demo-Deployment-With-Kubeadm/kubernetes-creating-cluster-kubeadm-docs.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=2e0ed5f3801fe9dc16c713f394654c00)

High-level flow:

1. Load kernel modules and enable IPv4 IP forwarding on all nodes.
2. Install kubeadm, kubelet, and kubectl on all nodes.
3. Install and configure a container runtime (containerd in this demo).
4. Ensure cgroup driver alignment between kubelet and container runtime.
5. Initialize the control plane on the master with kubeadm.
6. Install a Pod network (CNI) — Calico in this example (supports NetworkPolicies and Ingress controllers).
7. Join worker nodes to the cluster.
8. Validate cluster and run a test pod.

Step-by-step instructions with commands:

## Prerequisites: enable IPv4 IP forwarding and bridge netfilter (all nodes)

kubeadm and every CNI plugin require IPv4 packet forwarding (`net.ipv4.ip_forward = 1`) and bridged traffic visibility to iptables (`net.bridge.bridge-nf-call-iptables = 1`). On many Ubuntu/Vagrant images `br_netfilter` is not loaded at boot, so the `net.bridge.bridge-nf-call-*` sysctl keys do not exist when `sysctl --system` runs and are silently ignored — leaving `/proc/sys/net/ipv4/ip_forward` at `0`. Load the modules **before** applying sysctl, then verify the live kernel value.

1. Load required kernel modules now and at boot:

```bash theme={null}
cat <<EOF | sudo tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF

sudo modprobe overlay
sudo modprobe br_netfilter
lsmod | grep br_netfilter
```

2. Configure the required sysctl values (only after `br_netfilter` is loaded):

```bash theme={null}
cat <<EOF | sudo tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward = 1
EOF

sudo sysctl --system
```

3. Verify IPv4 forwarding is enabled (both commands must return `1`):

```bash theme={null}
sysctl net.ipv4.ip_forward
cat /proc/sys/net/ipv4/ip_forward
# Expected: net.ipv4.ip_forward = 1  and  1
```

4. Fixes if `/proc/sys/net/ipv4/ip_forward` is still `0`:

* Enable it in the running kernel immediately: `sudo sysctl -w net.ipv4.ip_forward=1` (equivalently `echo 1 | sudo tee /proc/sys/net/ipv4/ip_forward`).
* Look for a later sysctl file overriding the setting. `sysctl --system` reads `/etc/sysctl.d/*.conf`, `/usr/local/lib/sysctl.d/*.conf`, `/usr/lib/sysctl.d/*.conf`, `/lib/sysctl.d/*.conf` and `/etc/sysctl.conf` in lexical order, so the last match wins. Check `grep -R net.ipv4.ip_forward /etc/sysctl.conf /etc/sysctl.d /usr/lib/sysctl.d` for `= 0`, then remove/comment that line or add a later override such as `/etc/sysctl.d/99-kubernetes-cri.conf` and re-run `sudo sysctl --system`.
* If you see `sysctl: cannot stat /proc/sys/net/bridge/bridge-nf-call-iptables`, the `br_netfilter` module is not loaded: run `sudo modprobe br_netfilter` and keep both modules in `/etc/modules-load.d/k8s.conf` so they load after reboot.
* Confirm persistence by rebooting a node (`sudo reboot`) and re-checking `sysctl net.ipv4.ip_forward` and `cat /proc/sys/net/ipv4/ip_forward`.

With IP forwarding disabled, kubeadm preflight/CNI setup fails, pods can stay `NotReady` or `ContainerCreating`, and Service, Ingress and pod-to-pod traffic across nodes will not work even when the CNI DaemonSet is `Running`.

## 1) Install kubeadm, kubelet and kubectl on all nodes

Run the following on all three machines (control plane + both workers). This example targets Kubernetes v1.38:

```bash theme={null}
# Prepare system and install prerequisites
sudo apt-get update
sudo apt-get install -y apt-transport-https ca-certificates curl gnupg

# Create keyrings dir
sudo mkdir -p -m 755 /etc/apt/keyrings

# Add Kubernetes signing key (v1.38)
curl -fsS https://pkgs.k8s.io/core:/stable:/v1.38/deb/Release.key \
  | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

# Add Kubernetes apt repository
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.38/deb/ /' \
  | sudo tee /etc/apt/sources.list.d/kubernetes.list

# Update and install kubelet, kubeadm, kubectl
sudo apt-get update
sudo apt-get install -y kubelet kubeadm kubectl

# Lock packages to prevent unintended upgrades
sudo apt-mark hold kubelet kubeadm kubectl

# Enable kubelet
sudo systemctl enable --now kubelet
```

kubeadm requires swap to be disabled. Disable swap immediately and make the change persistent by removing or commenting out swap entries in `/etc/fstab` before running `kubeadm init` or `kubeadm join`.

```bash theme={null}
# Disable swap now
sudo swapoff -a

# Make persistent (example)
sudo sed -i.bak '/ swap / s/^/#/' /etc/fstab
```

## 2) Install and configure a container runtime (containerd)

Kubernetes needs a CRI-compatible container runtime. This demo uses containerd.

* Container runtime docs: [Container runtimes](https://kubernetes.io/docs/setup/production-environment/container-runtimes/)

![A screenshot of the Kubernetes documentation page titled "Container Runtimes," showing the main article text and links, a left-hand navigation menu, and a blue KubeCon banner across the top.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Install-Kubernetes-the-kubeadm-way/Demo-Deployment-With-Kubeadm/kubernetes-container-runtimes-docs-kubecon-banner.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=f5bbc7f9eacd47ea5adaf3642c72e4fe)

Install and enable containerd (the required kernel modules and IPv4 forwarding sysctl values are configured in the prerequisites section above):

```bash theme={null}
# Install containerd
sudo apt-get update
sudo apt-get install -y containerd

# Enable containerd
sudo systemctl enable --now containerd

# Confirm IP forwarding is still enabled before proceeding
cat /proc/sys/net/ipv4/ip_forward
```

## 3) Ensure cgroup driver alignment

For modern Debian/Ubuntu systems using systemd, kubelet and containerd should both use the systemd cgroup driver. Check the init system and configure containerd accordingly.

* Cgroup driver considerations: [Cgroup driver considerations](https://kubernetes.io/docs/setup/production-environment/container-runtimes/#cgroup-driver-considerations)

![A screenshot of the Kubernetes documentation site showing a page about cgroup drivers, with the site navigation on the left and content describing cgroupfs and systemd drivers on the right. The Kubernetes logo and header are visible at the top.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Install-Kubernetes-the-kubeadm-way/Demo-Deployment-With-Kubeadm/kubernetes-cgroup-drivers-docs-screenshot.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=7beda0c80e328cbf0cf9fd28c6914522)

Verify the init system:

```bash theme={null}
ps -p 1 -o comm=
# Expected: systemd
```

Generate containerd config and enable systemd cgroups:

```bash theme={null}
sudo mkdir -p /etc/containerd
containerd config default \
  | sed 's/SystemdCgroup = false/SystemdCgroup = true/' \
  | sudo tee /etc/containerd/config.toml

sudo systemctl restart containerd

# Confirm setting
sudo grep -i SystemdCgroup -n /etc/containerd/config.toml
# Expected match: SystemdCgroup = true
```

## 4) Initialize the control plane with kubeadm

On the master node, run kubeadm init. Choose the API server advertise address (the master IP on the cluster network) and a pod network CIDR that matches your chosen CNI (Calico defaults to `192.168.0.0/16`).

Example:

```bash theme={null}
sudo kubeadm init \
  --apiserver-advertise-address 192.168.56.11 \
  --pod-network-cidr "192.168.0.0/16" \
  --upload-certs
```

kubeadm will perform preflight checks, fetch images, create certificates and static pod manifests, and print next steps including:

* How to configure your local kubeconfig.
* The `kubeadm join` command for worker nodes (with token and discovery hash).
* (If `--upload-certs` was used) a certificate key for sharing control-plane certs.

After init completes, configure local kubeconfig:

```bash theme={null}
mkdir -p $HOME/.kube
sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config

# Verify the control plane node appears (NotReady until CNI is installed)
kubectl get nodes
```

Example important excerpt printed by kubeadm (condensed):

```text theme={null}
Your Kubernetes control-plane has initialized successfully!

To start using your cluster, run as a regular user:
  mkdir -p $HOME/.kube
  sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
  sudo chown $(id -u):$(id -g) $HOME/.kube/config

You should now deploy a pod network to the cluster. Then join worker nodes with the command printed below.

Example kubeadm join command:
kubeadm join 192.168.56.11:6443 --token <token> \
    --discovery-token-ca-cert-hash sha256:<hash>
```

## 5) Install a Pod network (CNI) — Calico example

Calico provides pod-to-pod routing across nodes, enforces Kubernetes NetworkPolicies, and works with Ingress controllers such as NGINX Ingress. Its default pod CIDR is `192.168.0.0/16`, matching the `--pod-network-cidr` used in `kubeadm init` above.

Install the Tigera operator and the Calico Installation custom resource:

```bash theme={null}
kubectl create -f https://raw.githubusercontent.com/projectcalico/calico/v3.33.1/manifests/tigera-operator.yaml
curl https://raw.githubusercontent.com/projectcalico/calico/v3.33.1/manifests/custom-resources.yaml -O
kubectl apply -f custom-resources.yaml
```

If you used a different `--pod-network-cidr`, edit `cidr` in `custom-resources.yaml` to match before applying. Alternatively, apply the single Calico manifest (`https://raw.githubusercontent.com/projectcalico/calico/v3.33.1/manifests/calico.yaml`) and set `CALICO_IPV4POOL_CIDR` to your CIDR.

Verify CNI and system pods, and wait for nodes to become Ready:

```bash theme={null}
kubectl get pods -n calico-system
kubectl get ippools.crd.projectcalico.org
kubectl get pods -n kube-system
kubectl get nodes
```

Expected result (example):

```text theme={null}
kubemaster   Ready    control-plane   18m   v1.38.0
kube-node-1  Ready    <none>          3m    v1.38.0
kube-node-2  Ready    <none>          2m    v1.38.0
```

For complete notes on installing Calico, deploying the NGINX Ingress Controller, creating Ingress resources, TLS, NetworkPolicies and troubleshooting, see [Install a CNI Network Add-on with Ingress Support After kubeadm Init](05-install-cni-and-ingress-after-kubeadm-init.md).

## 6) Join worker nodes to the cluster

On each worker node, run the `kubeadm join` command that was printed by `kubeadm init`. If you lost it, you can create a new token or retrieve join info from the master:

```bash theme={null}
# Example join (run on worker nodes)
sudo kubeadm join 192.168.56.11:6443 --token <token> \
  --discovery-token-ca-cert-hash sha256:<hash>
```

If you need to create a new token on the master:

```bash theme={null}
# Create a new token and display join command
kubeadm token create --print-join-command
```

After joining, verify on the master:

```bash theme={null}
kubectl get nodes
kubectl get pods -n calico-system
```

You should see `calico-node-*` pods scheduled on every worker node:

```text theme={null}
# Example
# NAME                                       READY   STATUS    RESTARTS   AGE
# calico-node-xxxxx                          1/1     Running   0          3m
# calico-node-yyyyy                          1/1     Running   0          2m
```

## 7) Test the cluster by running a simple Pod

Run an example Pod to confirm workload scheduling and networking:

```bash theme={null}
kubectl run web --image=nginx --restart=Never
kubectl get pod web
# If troubleshooting:
kubectl describe pod web
kubectl logs pod/web
```

The pod should reach the `Running` state if networking and node readiness are correct.

## Quick reference table: common commands

| Action | Command |
| - | - |
| Load kernel modules | `sudo modprobe overlay && sudo modprobe br_netfilter` (persist in `/etc/modules-load.d/k8s.conf`) |
| Enable IPv4 forwarding now | `sudo sysctl -w net.ipv4.ip_forward=1` (verify `cat /proc/sys/net/ipv4/ip_forward`) |
| Disable swap | `sudo swapoff -a` |
| Install kubeadm/kubelet/kubectl | See install block above |
| Configure containerd for systemd cgroups | `containerd config default \| sed 's/SystemdCgroup = false/SystemdCgroup = true/' \| sudo tee /etc/containerd/config.toml` |
| Initialize control plane | `sudo kubeadm init --apiserver-advertise-address <MASTER_IP> --pod-network-cidr "<CIDR>" --upload-certs` |
| Apply Calico CNI | `kubectl create -f .../tigera-operator.yaml` then `kubectl apply -f custom-resources.yaml` |
| Create join command | `kubeadm token create --print-join-command` |

Tips:

* If you plan to migrate from a single-control-plane to an HA setup later, pass `--control-plane-endpoint` to `kubeadm init` to reference a stable virtual IP or load balancer.
* For K8s >= 1.22 kubeadm defaults to systemd cgroup driver; ensure your container runtime is configured accordingly (e.g., containerd with `SystemdCgroup = true`).
* If kubeadm cannot find your CRI socket, use `--cri-socket` (e.g., `unix:///var/run/containerd/containerd.sock`) to point explicitly to the runtime.

This completes the kubeadm bootstrap flow: you now have a single-control-plane Kubernetes cluster with two worker nodes running Calico as the CNI, ready for an Ingress controller. For production or HA setups, consult the kubeadm HA guide and the Kubernetes official docs linked above.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/357c2670-c16c-49ac-aa27-8af52523afde/lesson/60b2bfa0-42de-428e-b2d7-e5124f65b0da)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/357c2670-c16c-49ac-aa27-8af52523afde/lesson/a4f095ef-ca2b-4cf9-9c6d-9c6739c3ca6e)
