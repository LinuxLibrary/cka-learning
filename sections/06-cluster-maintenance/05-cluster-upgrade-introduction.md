# Cluster Upgrade Introduction

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Cluster-Maintenance/Cluster-Upgrade-Introduction/page.md

> Guide to safely upgrading kubeadm Kubernetes clusters, covering control plane and node upgrade steps, version skew rules, rolling node strategies, and backup and preflight checks.

In this lesson you’ll learn the recommended process for upgrading a Kubernetes cluster (focusing on kubeadm-managed clusters). We’ll concentrate on the core control-plane components (kube-apiserver, kube-controller-manager, kube-scheduler) and node components (kubelet, kube-proxy). For production upgrades you should also consider external dependencies (etcd, CoreDNS) — see the References section.

Why upgrade carefully?

* Kubernetes supports only the most recent three minor releases. Plan upgrades so your cluster never falls outside the supported window.
* Kubernetes components can run different versions during rolling upgrades, but they must follow the supported version skew policy.

Is it mandatory that all components share the same version?
No. Control-plane and node components can run different minor versions as long as they respect Kubernetes’ supported version skew rules.

Version skew rules (summary)

| Component | Allowed versions relative to kube-apiserver |
| - | - |
| kube-apiserver | Central reference — should be the highest version in the control plane. |
| kube-controller-manager, kube-scheduler | Up to 1 minor version behind the API server (x or x-1). |
| kubelet, kube-proxy | Up to 2 minor versions behind the API server (x, x-1, or x-2). |
| kubectl | More flexible; ideally within ±1 minor version of the API server. |

Example:

* If the API server is `v1.10`:
  * controller-manager and scheduler: `v1.10` or `v1.9`
  * kubelet and kube-proxy: `v1.10`, `v1.9`, or `v1.8`
  * No component should be `v1.11` (a higher version than the API server)

This permissible skew enables live, rolling upgrades: components can be upgraded one at a time.

When should you upgrade?

| Topic | Guidance |
| - | - |
| Supported releases | Kubernetes supports the latest three minor releases. For example, if `v1.12` is latest, supported are `v1.12`, `v1.11`, `v1.10`. |
| Upgrade cadence | Upgrade before your cluster falls outside the supported three-release window. |
| Approach | Upgrade one minor version at a time (e.g., `1.10 → 1.11 → 1.12`). |

How do you upgrade?
Upgrade steps depend on how the cluster was provisioned:

* Managed Kubernetes (cloud provider): provider typically performs or automates upgrades via UI/API.
* kubeadm-managed clusters: use `kubeadm` to plan and apply control-plane upgrades, then upgrade node packages.
* Custom/manual installs: you must upgrade each component manually.

This article focuses on kubeadm-managed clusters.

kubeadm basic commands

```bash theme={null}
$ kubeadm upgrade plan
$ kubeadm upgrade apply <version>
```

High-level upgrade flow
You have a production cluster running version `1.10` and want to reach `1.13`. The major phases are:

1. Upgrade control plane (masters)
   * Upgrade kubeadm to the target minor version on the machine where you run the upgrade.
   * Run `kubeadm upgrade apply` to update API server, controller-manager, scheduler and cluster manifests.
   * Control-plane components are briefly restarted. During this window:
     * Existing workloads on worker nodes continue serving users.
     * Management operations (new API changes, scheduling, and controller actions) are unavailable until control plane recovers.
   * After control-plane upgrade, node kubelets may still report older versions until you upgrade them.

2. Upgrade worker nodes
   * Strategies:
     * Upgrade all workers at once (downtime risk).
     * Rolling upgrade: drain, upgrade, uncordon each node sequentially (minimal downtime).
     * Blue/green: add new-version nodes, migrate workloads, remove old nodes.

Example diagram for strategy 3 (add new nodes, migrate workloads):

![A slide titled "Strategy - 3" showing five stylized smartphone mockups (labeled v1.10 and v1.11) across the bottom, with three central phones sending upward arrows to a cluster of user icons, illustrating users receiving updates.](https://mintcdn.com/kodekloud-c4ac6d9a/-XczbL3T0rqckZCZ/images/Certified-Kubernetes-Administrator-CKA/Cluster-Maintenance/Cluster-Upgrade-Introduction/strategy-3-phones-updates-users.jpg?fit=max\&auto=format\&n=-XczbL3T0rqckZCZ\&q=85\&s=d84114f35a42a759479711387c0838ad)

Using kubeadm to upgrade (example: 1.11 -> 1.13)

1. Check available upgrades and preflight checks:

```bash theme={null}
$ kubeadm upgrade plan
```

Sample (trimmed) output:

```text theme={null}
[preflight] Running pre-flight checks.
[upgrade] Making sure the cluster is healthy
[upgrade/config] Making sure the configuration is correct
[upgrade] Fetching available versions to upgrade to
[upgrade/versions] Cluster version: v1.11.8
[upgrade/versions] kubeadm version: v1.11.3
[upgrade/versions] Latest stable version: v1.13.4
[upgrade/versions] Latest version in the v1.11 series: v1.11.8

Components that must be upgraded manually after you have
upgraded the control plane with 'kubeadm upgrade apply':
COMPONENT   CURRENT        AVAILABLE
Kubelet     3 x v1.11.3    v1.13.4

Upgrade to the latest stable version:

COMPONENT            CURRENT     AVAILABLE
API Server           v1.11.8     v1.13.4
Controller Manager   v1.11.8     v1.13.4
Scheduler            v1.11.8     v1.13.4
Kube Proxy           v1.11.8     v1.13.4
CoreDNS              1.1.3       1.1.3
Etcd                 3.2.18      N/A

You can now apply the upgrade by executing the following command:

kubeadm upgrade apply v1.13.4

Note: Before you can perform this upgrade, you have to update kubeadm to v1.13.4.
```

Always upgrade the `kubeadm` CLI binary first to the target minor version for each step (for example, upgrade `kubeadm` to `v1.12.x` before running `kubeadm upgrade apply v1.12.x`). After upgrading `kubeadm`, upgrade the control plane, then upgrade `kubelet` and `kube-proxy` on each node.

Important considerations (before you start)

Back up your cluster state (etcd backup) and read the release notes for each minor release you’ll cross. Some upgrades require manual steps for third-party components (e.g., etcd or CNI changes). Failing to back up or to follow release notes can cause irrecoverable outages.

Example: upgrading the control plane from 1.11 → 1.12

> Repository note: the `=1.12.0-00` package strings below are from the retired `apt.kubernetes.io` / `kubernetes-xenial` repo (now `404 Not Found`). On current systems use `pkgs.k8s.io` with the target minor-series `Release.key` (for example `https://pkgs.k8s.io/core:/stable:/v1.38/deb/Release.key`), the `deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.38/deb/ /` source, and the exact version from `apt-cache madison kubeadm` (such as `1.38.0-1.1`). See [Demo Cluster Upgrade](06-demo-cluster-upgrade.md).

1. Update `kubeadm` on the host used to perform the upgrade (usually a control-plane host):

```bash theme={null}
$ apt-get update
$ apt-get install -y kubeadm=1.12.0-00
```

2. Apply the control-plane upgrade:

```bash theme={null}
$ kubeadm upgrade apply v1.12.0
...
[upgrade/successful] SUCCESS! Your cluster was upgraded to "v1.12.0".
[upgrade/kubelet] Now that your control plane is upgraded, please proceed with upgrading your kubelets if you haven't already done so.
```

3. Verify node versions (note: `kubectl get nodes` shows the kubelet versions reported by nodes):

```bash theme={null}
$ kubectl get nodes
NAME       STATUS   ROLES    AGE   VERSION
master     Ready    master   1d    v1.11.3
node-1     Ready    <none>   1d    v1.11.3
node-2     Ready    <none>   1d    v1.11.3
```

Upgrading kubelet on a control-plane host (if kubelet runs there)
kubeadm often installs `kubelet` on masters to host static pods for control-plane components. If kubelet is present, upgrade and restart it:

```bash theme={null}
$ apt-get install -y kubelet=1.12.0-00
$ systemctl restart kubelet
```

After restarting kubelet, you should see the updated kubelet version reported:

```bash theme={null}
$ kubectl get nodes
NAME       STATUS    ROLES     AGE   VERSION
master     Ready     master    1d    v1.12.0
node-1     Ready     <none>    1d    v1.11.3
node-2     Ready     <none>    1d    v1.11.3
```

Upgrading worker nodes — rolling, one node at a time
A safe pattern for zero- or minimal-downtime upgrades:

1. Drain the node:

```bash theme={null}
$ kubectl drain node-1
```

This evicts pods while respecting PodDisruptionBudgets and prevents new pods from being scheduled.

2. On the drained node, update `kubeadm` and `kubelet` packages:

```bash theme={null}
$ apt-get update
$ apt-get install -y kubeadm=1.12.0-00
$ apt-get install -y kubelet=1.12.0-00
```

3. Update the node’s kubelet configuration to match the control plane:

```bash theme={null}
$ kubeadm upgrade node config --kubelet-version v1.12.0
```

4. Restart kubelet:

```bash theme={null}
$ systemctl restart kubelet
```

5. Make the node schedulable again:

```bash theme={null}
$ kubectl uncordon node-1
```

Notes:

* Draining marks the node unschedulable; uncordoning marks it schedulable again. Pods will be scheduled according to cluster demand and scheduler decisions.
* Repeat drain → upgrade → uncordon for each worker node sequentially.

Per-node example sequence:

```bash theme={null}
$ kubectl drain node-1
...upgrade node-1...
$ kubectl uncordon node-1

$ kubectl drain node-2
...upgrade node-2...
$ kubectl uncordon node-2

$ kubectl drain node-3
...upgrade node-3...
$ kubectl uncordon node-3
```

Notes on kube-proxy and DaemonSets

* If `kube-proxy` is deployed as a DaemonSet with image tags or manifests managed by cluster-level manifests, kubeadm may update the DaemonSet image during control-plane upgrades; verify after upgrade.
* In other deployments, you may need to update kube-proxy manually.

Repeat minor-version upgrades
After all nodes reach `v1.12`, if you plan to progress to `v1.13` repeat:

* Upgrade `kubeadm` on control-plane host(s) to `v1.13`.
* Run `kubeadm upgrade apply v1.13.x` to update the control plane.
* Upgrade `kubelet` packages on each node (one at a time) and adjust `kube-proxy` if required.

Quick checklist before each minor-step upgrade

| Step | Action |
| - | - |
| 1 | Read release notes for each intermediate minor version. |
| 2 | Backup etcd (or cluster state). |
| 3 | Upgrade `kubeadm` on the machine where you will run the upgrade. |
| 4 | Run `kubeadm upgrade plan` and confirm versions. |
| 5 | Run `kubeadm upgrade apply <target>` to upgrade control plane. |
| 6 | Upgrade `kubelet` and `kube-proxy` on nodes (drain/uncordon for rolling upgrades). |
| 7 | Validate cluster and workloads. |

Summary

* Upgrade one minor version at a time (e.g., `1.10 → 1.11 → 1.12`).
* Upgrade `kubeadm` first on the host where you run the upgrade, then run `kubeadm upgrade apply` for the control plane.
* `kubeadm` upgrades control plane components and manifests; it does not upgrade the `kubelet` binary on nodes — upgrade kubelet packages on each node and restart kubelet.
* Use `kubectl drain` and `kubectl uncordon` to perform rolling upgrades on worker nodes with minimal disruption.
* Always back up cluster state and read release notes for intermediate releases.

Links and References

* [Kubernetes Release Notes](https://kubernetes.io/docs/home/#releases)
* [kubeadm upgrade documentation](https://kubernetes.io/docs/reference/setup-tools/kubeadm/kubeadm-upgrade/)
* [Kubernetes Version Skew Policy](https://kubernetes.io/docs/setup/release/version-skew-policy/)
* [etcd backup and restore](https://etcd.io/docs/v3.4/op-guide/snapshot/)

That’s it for this lesson. A practice lab is available where you can follow these steps to upgrade a live kubeadm cluster while keeping user workloads running.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/51676566-4860-4564-ad8e-4723a266211e/lesson/4075373a-e6ee-4cf1-bef9-0a5d2c31068e)
