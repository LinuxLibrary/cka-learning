# Demo Cluster Upgrade

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Cluster-Maintenance/Demo-Cluster-Upgrade/page.md

> Demo walkthrough for upgrading a kubeadm Kubernetes cluster from v1.28 to v1.29, including package repository updates, kubeadm and kubelet upgrades, node drains, and best practices.

In this lesson we demonstrate upgrading a kubeadm-managed Kubernetes cluster from v1.28 → v1.29, following the official kubeadm upgrade guide: [https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/kubeadm-upgrade/](https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/kubeadm-upgrade/).

![A screenshot of the Kubernetes website documentation page describing how to upgrade kubeadm clusters, with a left navigation sidebar and links to specific version upgrade guides. The page shows headings and a short numbered upgrade workflow.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Cluster-Maintenance/Demo-Cluster-Upgrade/kubernetes-kubeadm-upgrade-guide-screenshot.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=ba0479ea523d0839cc4aa9e71612839f)

This walkthrough covers the core tasks and commands you will run during a minor-version upgrade. The process is consistent across minor upgrades (e.g., any 1.28 → 1.29 path), but always consult the kubeadm upgrade docs for version-specific notes.

## Pre-upgrade checks

1. Confirm cluster node health and current Kubernetes versions:

```bash theme={null}
kubectl get nodes
```

Example output:

```text theme={null}
NAME            STATUS   ROLES          AGE   VERSION
controlplane    Ready    control-plane  98m   v1.28.0
node01          Ready    <none>         98m   v1.28.0
```

2. Verify the OS/distribution on each node (some package steps differ by OS):

```bash theme={null}
cat /etc/*-release
```

This demo uses Ubuntu 20.04.6 (Debian-family), so Debian/Ubuntu instructions are shown below. If you run a different distribution, follow the distro-specific repository setup in the kubeadm docs.

![A screenshot of the Kubernetes documentation website showing a page titled "Changing the package repository." The page includes a highlighted note about deprecated legacy package repositories and a left-hand navigation menu.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Cluster-Maintenance/Demo-Cluster-Upgrade/kubernetes-docs-changing-package-repository-note.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=9b24d5cf09100c6325344f8fd195defc)

## Package repository update (pkgs.k8s.io)

The old Google-hosted repos (`apt.kubernetes.io` / `yum.kubernetes.io`) are deprecated. Kubernetes packages are now published at `pkgs.k8s.io` and you must point your package manager to the target minor-series repo (for example `v1.29`) and import the Release key before installing kubeadm, kubelet, and kubectl.

Kubernetes packages are now hosted at pkgs.k8s.io. Update your package repository entries and import the Release.key for the *target* minor series before upgrading `kubeadm`, `kubelet`, and `kubectl`.

On Debian/Ubuntu, perform these steps on every node (control-plane and workers). Replace `v1.29` with your target minor series if different.

```bash theme={null}
# On each node
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.29/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.29/deb/ /" | \
  sudo tee /etc/apt/sources.list.d/kubernetes.list

sudo apt update
```

Query available kubeadm versions to pick the exact patch release (choose the latest patch in the minor series, e.g., 1.29.3):

```bash theme={null}
sudo apt-cache madison kubeadm
```

Example output:

```text theme={null}
kubeadm | 1.29.3-1.1 | https://pkgs.k8s.io/core:/stable:/v1.29/deb  Packages
kubeadm | 1.29.2-1.1 | https://pkgs.k8s.io/core:/stable:/v1.29/deb  Packages
kubeadm | 1.29.1-1.1 | https://pkgs.k8s.io/core:/stable:/v1.29/deb  Packages
kubeadm | 1.29.0-1.1 | https://pkgs.k8s.io/core:/stable:/v1.29/deb  Packages
```

Save the exact package version string (e.g., `1.29.3-1.1`) — you will use it when installing `kubeadm`, `kubelet`, and `kubectl`.

## Upgrade sequence (high-level)

| Step | Description |
| - | - |
| 1 | Upgrade `kubeadm` on one control-plane node, run `kubeadm upgrade plan`, then `kubeadm upgrade apply`. |
| 2 | Upgrade `kubelet` and `kubectl` on the control-plane node (drain → install → restart → uncordon). |
| 3 | Repeat for each control-plane node. |
| 4 | Upgrade `kubeadm` on each worker, run `kubeadm upgrade node`, drain the worker, upgrade `kubelet`/`kubectl`, restart, then uncordon. |
| 5 | Repeat for all workers. |

Follow one node at a time to preserve control-plane availability and workload continuity.

## Upgrade kubeadm on a control-plane node

On a control-plane node, unhold kubeadm, install the exact kubeadm package, and hold it again:

```bash theme={null}
sudo apt-mark unhold kubeadm
sudo apt-get update
sudo apt-get install -y kubeadm='1.29.3-1.1'
sudo apt-mark hold kubeadm
```

Verify the installed kubeadm version:

```bash theme={null}
kubeadm version
```

Plan the upgrade to see recommended actions and components that require manual updates (note: kubelet is always manual):

```bash theme={null}
sudo kubeadm upgrade plan
```

The plan output shows:

* current cluster version (e.g., v1.28.0),
* local `kubeadm` version (e.g., v1.29.3),
* available target version(s),
* components to upgrade manually after `kubeadm` (kubelet, etc.).

### Apply the control-plane upgrade

From the same control-plane node:

```bash theme={null}
sudo kubeadm upgrade apply v1.29.3
```

What `kubeadm upgrade apply` does:

* backs up cluster control-plane config,
* updates control-plane static pods (kube-apiserver, kube-controller-manager, kube-scheduler),
* applies required addon changes (CoreDNS, kube-proxy, etc.) if applicable.

After `kubeadm upgrade apply` completes, the control plane components are upgraded but the kubelet is not. Nodes will still report their old version until you upgrade the kubelet and restart it on each node.

## Upgrade kubelet on the control-plane node

Before upgrading kubelet on a node, drain it so workloads are safely evicted (run from a machine with kubectl configured):

```bash theme={null}
# Replace controlplane with the actual node name
kubectl drain controlplane --ignore-daemonsets
```

On the drained control-plane node, unhold, install the exact `kubelet` and `kubectl` packages, then hold, reload systemd, and restart kubelet:

```bash theme={null}
sudo apt-mark unhold kubelet kubectl
sudo apt-get update
sudo apt-get install -y kubelet='1.29.3-1.1' kubectl='1.29.3-1.1'
sudo apt-mark hold kubelet kubectl

sudo systemctl daemon-reload
sudo systemctl restart kubelet
```

Check node version and scheduling state:

```bash theme={null}
kubectl get nodes
```

If the node was drained, it will show `SchedulingDisabled`. Re-enable scheduling:

```bash theme={null}
kubectl uncordon controlplane
```

Repeat the control-plane kubelet upgrade for each control-plane node one at a time. As an alternate documented step, after updating packages on a control-plane node you may run:

```bash theme={null}
sudo kubeadm upgrade node
```

to perform node-specific upgrade tasks.

![A screenshot of the Kubernetes website blog showing a post titled "What you need to know about the new package repositories?" with the site header and a left sidebar listing 2023 posts. The article text discusses migrating from Google-hosted package repositories and their deprecation timeline.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Cluster-Maintenance/Demo-Cluster-Upgrade/kubernetes-package-repositories-deprecation.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=aeef86c725e6224d9ca9166841a09e0b)

## Upgrade worker nodes

Perform worker upgrades one node at a time to minimize disruption.

1. On the worker node, update the package repo entry and install the chosen `kubeadm` version:

```bash theme={null}
sudo apt-mark unhold kubeadm
sudo apt-get update
sudo apt-get install -y kubeadm='1.29.3-1.1'
sudo apt-mark hold kubeadm
```

2. From a control-plane node (or any node with cluster-admin kubectl), run the node-level upgrade and then drain the worker:

```bash theme={null}
# Prepare the worker (node-level tasks)
sudo kubeadm upgrade node

# Drain the worker (replace node01 with the node name)
kubectl drain node01 --ignore-daemonsets
```

3. On the worker node, upgrade `kubelet` (and optionally `kubectl`), then restart kubelet:

```bash theme={null}
sudo apt-mark unhold kubelet kubectl
sudo apt-get update
sudo apt-get install -y kubelet='1.29.3-1.1' kubectl='1.29.3-1.1'
sudo apt-mark hold kubelet kubectl

sudo systemctl daemon-reload
sudo systemctl restart kubelet
```

4. Uncordon the worker node to resume scheduling:

```bash theme={null}
kubectl uncordon node01
```

Confirm the node reports the updated version:

```bash theme={null}
kubectl get nodes
```

Example final state after both control-plane and worker upgrades:

```text theme={null}
NAME           STATUS   ROLES          AGE   VERSION
controlplane   Ready    control-plane  125m  v1.29.3
node01         Ready    <none>         124m  v1.29.3
```

Repeat the worker-node steps for each worker until the entire cluster is upgraded.

## Final notes and best practices

* kubeadm upgrades control-plane static pods and in-cluster components, but the kubelet must be upgraded separately on every node.
* Always pick the latest patch release within your target minor series (for example, choose the latest `1.29.x`) and install that exact package string when using apt.
* Upgrade nodes one at a time to keep the control plane and workloads highly available.
* If using a CNI provider or other cluster add-ons, consult their documentation for any version-specific upgrade steps.
* Test the upgrade in a staging environment before applying to production.

## Links and references

* Kubeadm upgrade documentation: [https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/kubeadm-upgrade/](https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/kubeadm-upgrade/)
* Kubernetes package repositories: [https://pkgs.k8s.io/](https://pkgs.k8s.io/)
* Kubernetes concepts and node lifecycle: [https://kubernetes.io/docs/concepts/](https://kubernetes.io/docs/concepts/)

This completes the demo lesson for upgrading a kubeadm Kubernetes cluster from v1.28 to v1.29.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/51676566-4860-4564-ad8e-4723a266211e/lesson/5d09a224-27d0-4ebc-acb3-a508a27e63f7)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/51676566-4860-4564-ad8e-4723a266211e/lesson/24a8f203-0a44-463c-bd0f-9e1514a67468)
