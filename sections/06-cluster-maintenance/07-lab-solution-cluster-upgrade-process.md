# Lab Solution Cluster Upgrade Process

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Cluster-Maintenance/Lab-Solution-Cluster-Upgrade-Process/page.md

> Guide for performing a rolling kubeadm upgrade from Kubernetes v1.19 to v1.20 while keeping workloads available on a two node control plane and worker lab cluster

This guide walks through a rolling upgrade of a kubeadm-managed Kubernetes cluster, keeping applications available during the upgrade. The lab environment has two VMs: a control-plane and a single worker (node01). You cannot provision new VMs, and users must not be impacted — so we upgrade nodes one at a time, moving workloads as needed.

Key terms: kubeadm upgrade, control-plane upgrade, kubelet upgrade, rolling upgrade, drain/cordon.

## Package repository note (pkgs.k8s.io)

The `-00` package versions and `apt.kubernetes.io/kubernetes-xenial` repository shown in this historical lab transcript come from the retired Google-hosted repo, which now returns `404 Not Found`. On current systems, configure the `pkgs.k8s.io` repo for the target minor series on every node before upgrading, and use the exact `-1.1`/`-2.1` version suffix reported by `apt-cache madison kubeadm`:

```bash theme={null}
sudo apt-get install -y apt-transport-https ca-certificates curl gpg
sudo mkdir -p -m 755 /etc/apt/keyrings
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.38/deb/Release.key \
  | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.38/deb/ /' \
  | sudo tee /etc/apt/sources.list.d/kubernetes.list
sudo apt-get update
sudo apt-cache madison kubeadm
```

The example above uses the current stable series (`v1.38`); replace it with your target minor series when upgrading to a different release, and see [Demo Cluster Upgrade](06-demo-cluster-upgrade.md) for the complete `pkgs.k8s.io` upgrade walkthrough.

## Inspect the cluster

Start by creating a short alias for `kubectl` and inspect nodes, node taints, and running workloads.

```bash theme={null}
root@controlplane:~# alias k=kubectl
root@controlplane:~# k get nodes
NAME           STATUS   ROLES    AGE   VERSION
controlplane   Ready    master   147m  v1.19.0
node01         Ready    <none>   146m  v1.19.0
```

Confirm whether either node is tainted (which would prevent scheduling):

```bash theme={null}
root@controlplane:~# k describe node controlplane | grep Taints
Taints:        <none>
root@controlplane:~# k describe node node01 | grep Taints
Taints:        <none>
```

Both nodes are schedulable, so workloads may run on either node (including the control-plane). List deployments and pods to see how workloads are distributed:

```bash theme={null}
root@controlplane:~# k get deploy
NAME    READY   UP-TO-DATE   AVAILABLE   AGE
blue    5/5     5            5           95s

root@controlplane:~# k get pods -o wide
NAME                               READY   STATUS    RESTARTS   AGE     IP          NODE
blue-746c87566d-r8h27              1/1     Running   0          6m42s   10.244.0.2  controlplane
blue-746c87566d-2c8rs              1/1     Running   0          6m42s   10.244.1.3  node01
# (other blue pods similarly spread across controlplane and node01)
```

Because the control-plane accepts workloads, we can safely perform a rolling upgrade: cordon and drain one node, upgrade it, bring it back online, then repeat the process for the other node.

## Choose an upgrade strategy

Constraints:

* No new VMs can be provisioned.
* End users must not be impacted.

Recommended strategy:

* Upgrade nodes one at a time.
* Drain each node so pods can migrate to the remaining node.
* Upgrade the control-plane first (kubeadm requires upgrading control-plane components before worker kubelets), then upgrade workers.

Note: If the control-plane is tainted and there is only a single worker, you may need extra capacity or a maintenance window. In this lab both nodes are schedulable, enabling a rolling upgrade.

## Determine available upgrades with kubeadm

Run `kubeadm upgrade plan` on the control-plane to see supported target versions:

```bash theme={null}
root@controlplane:~# kubeadm upgrade plan
[upgrade/config] Making sure the configuration is correct:
[upgrade/config] Reading configuration from the cluster...
[preflight] Running pre-flight checks.
[upgrade] Running cluster health checks
[upgrade] Fetching available versions to upgrade to
[upgrade/versions] Cluster version: v1.19.0
[upgrade/versions] kubeadm version: v1.19.0
I0417 19:52:57.728305  36310 version.go:252] remote version is much newer: v1.23.5; falling back to: stable-1.19
[upgrade/versions] Latest stable version: v1.19.16
[upgrade/versions] Latest version in the v1.19 series: v1.19.16

Components that must be upgraded manually after you have upgraded the control plane with 'kubeadm upgrade apply':
COMPONENT   CURRENT       AVAILABLE
kubelet     2 x v1.19.0   v1.19.16

You can now apply the upgrade by executing the following command:

    kubeadm upgrade apply v1.19.16

Note: Before you can perform this upgrade, you have to update kubeadm to v1.19.16.
```

This output shows the local `kubeadm` (v1.19.0) can upgrade the cluster within the v1.19 patch series. To move to a newer minor series (for example 1.20.x), first install the target minor version of the `kubeadm` binary, then run `kubeadm upgrade apply` to upgrade control-plane components.

Always upgrade the `kubeadm` binary to the target minor version before running `kubeadm upgrade apply`. kubeadm will refuse to apply upgrades to minor versions newer than the kubeadm binary itself.

## Select the target version and follow docs

For this lab we will upgrade from v1.19 to v1.20 (control-plane first, then worker). Follow the Kubernetes documentation for exact procedures and compatibility guidance:

* Upgrading kubeadm clusters: [https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/kubeadm-upgrade/](https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/kubeadm-upgrade/)

![A screenshot of the Kubernetes documentation page titled "Upgrading kubeadm clusters," showing upgrade instructions, version links, and a left navigation menu. A blue banner at the top notes the Dockershim removal for Kubernetes 1.24.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Cluster-Maintenance/Lab-Solution-Cluster-Upgrade-Process/kubernetes-upgrading-kubeadm-clusters-docs.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=820d7c1ee9e664e824b273aceb47dae3)

Identify your OS and available kubeadm packages (example shows Ubuntu 18.04). Pin package versions consistently across `kubeadm`, `kubelet`, and `kubectl` (e.g., `1.20.0-00` or `1.20.15-00` — be consistent).

```bash theme={null}
root@controlplane:~# cat /etc/*release*
DISTRIB_ID=Ubuntu
DISTRIB_RELEASE=18.04
DISTRIB_CODENAME=bionic
DISTRIB_DESCRIPTION="Ubuntu 18.04.5 LTS"
```

Search apt cache for available kubeadm packages:

```bash theme={null}
# on the control-plane
root@controlplane:~# apt update
root@controlplane:~# apt-cache madison kubeadm
kubeadm | 1.19.1-00 | http://apt.kubernetes.io kubernetes-xenial/main amd64 Packages
kubeadm | 1.19.0-00 | http://apt.kubernetes.io kubernetes-xenial/main amd64 Packages
kubeadm | 1.18.20-00 | http://apt.kubernetes.io kubernetes-xenial/main amd64 Packages
# ...
```

## Upgrade plan (high-level checklist)

| Phase | Primary actions | Example commands |
| - | - | - |
| Control-plane prep | Drain control-plane, upgrade `kubeadm`, run `kubeadm upgrade apply` | `kubectl drain controlplane --ignore-daemonsets` `apt-get install -y kubeadm=1.20.0-00` `kubeadm upgrade apply v1.20.0` |
| Control-plane finalise | Upgrade `kubelet` & `kubectl`, restart kubelet, uncordon | `apt-get install -y kubelet=1.20.0-00 kubectl=1.20.0-00` `systemctl restart kubelet` `kubectl uncordon controlplane` |
| Worker nodes | Drain each worker, upgrade `kubeadm` on worker, run `kubeadm upgrade node`, upgrade `kubelet` & `kubectl`, restart kubelet, uncordon | `kubectl drain node01 --ignore-daemonsets` `ssh node01` then `apt-get install -y kubeadm=1.20.0-00` `kubeadm upgrade node` |

## Upgrade the control-plane node (detailed)

1. Drain and cordon the control-plane (evict non-DaemonSet pods).
2. Upgrade `kubeadm` to the chosen `1.20.x-00` package.
3. Run `kubeadm upgrade apply v1.20.x`.
4. Upgrade `kubelet` and `kubectl`, restart kubelet.
5. Uncordon the control-plane.

Example sequence and trimmed outputs:

* Drain the control-plane (ignore DaemonSets like CNI and kube-proxy):

```bash theme={null}
root@controlplane:~# k drain controlplane --ignore-daemonsets
node/controlplane already cordoned
WARNING: ignoring DaemonSet-managed Pods: kube-system/kube-flannel-ds-9qqh4, kube-system/kube-proxy-vfd7p
evicting pod default/blue-746c87566d-r8h27
evicting pod kube-system/coredns-f9fd979d6-jzt89
evicting pod default/blue-746c87566d-2c8rs
evicting pod kube-system/coredns-f9fd979d6-w8s4v
pod/blue-746c87566d-2c8rs evicted
pod/blue-746c87566d-r8h27 evicted
pod/coredns-f9fd979d6-jzt89 evicted
pod/coredns-f9fd979d6-w8s4v evicted
node/controlplane evicted

root@controlplane:~# k get nodes
NAME           STATUS                     ROLES    AGE   VERSION
controlplane   Ready,SchedulingDisabled   master   153m  v1.19.0
node01         Ready                      <none>   152m  v1.19.0
```

* Upgrade the `kubeadm` binary (example installs `1.20.0-00`). Use `apt-mark` to manage holds where appropriate:

```bash theme={null}
# on controlplane
root@controlplane:~# apt-mark unhold kubeadm && \
> apt-get update && apt-get install -y kubeadm=1.20.0-00 && \
> apt-mark hold kubeadm
```

If your apt supports `--allow-change-held-packages`, use that in a single command.

* Verify version and run the plan, then apply the upgrade:

```bash theme={null}
root@controlplane:~# kubeadm version
kubeadm version: &version.Info{Major:"1", Minor:"20", GitVersion:"v1.20.0", ...}

root@controlplane:~# kubeadm upgrade plan
root@controlplane:~# sudo kubeadm upgrade apply v1.20.0
# follow prompts, confirm with "yes" if prompted
```

Success excerpt:

```bash theme={null}
[upgrade/successful] SUCCESS! Your cluster was upgraded to "v1.20.0". Enjoy!
[upgrade/kubelet] Now that your control plane is upgraded, please proceed with upgrading your kubelets if you haven't already done so.
```

* Upgrade `kubelet` and `kubectl` on the control-plane, restart kubelet, then uncordon:

```bash theme={null}
# replace 1.20.0-00 with your exact target patch package
root@controlplane:~# apt-mark unhold kubelet kubectl && \
> apt-get update && apt-get install -y kubelet=1.20.0-00 kubectl=1.20.0-00 && \
> apt-mark hold kubelet kubectl

root@controlplane:~# sudo systemctl daemon-reload
root@controlplane:~# sudo systemctl restart kubelet

root@controlplane:~# k uncordon controlplane
node/controlplane uncordoned

root@controlplane:~# k get nodes
NAME           STATUS   ROLES                 AGE   VERSION
controlplane   Ready    control-plane,master  161m  v1.20.0
node01         Ready    <none>                161m  v1.19.0
```

At this point the control-plane components and control-plane kubelet are at v1.20.0.

## Upgrade the worker node (node01)

Repeat the process on each worker, one node at a time.

High-level worker steps:

* Cordon and drain the worker from the control-plane: `kubectl drain node01 --ignore-daemonsets`.
* SSH to the worker and upgrade `kubeadm` to the target package.
* On the worker run `sudo kubeadm upgrade node` to update the node’s kubelet configuration.
* Upgrade `kubelet` and `kubectl` on the worker, restart kubelet.
* Exit worker SSH, then uncordon the worker from the control-plane.

Example control-plane drain and verification:

```bash theme={null}
root@controlplane:~# k drain node01 --ignore-daemonsets
node/node01 cordoned
WARNING: ignoring DaemonSet-managed Pods: kube-system/kube-flannel-ds-k7nwt, kube-system/kube-proxy-lhvrg
evicting pod kube-system/coredns-74ff55c5b-lb7p6
evicting pod default/blue-746c87566d-742dj
evicting pod default/blue-746c87566d-64ctq
# pods are evicted and rescheduled on controlplane
```

On node01 (worker) via SSH:

```bash theme={null}
# SSH to node01, then:
root@node01:~# apt-mark unhold kubeadm && \
> apt-get update && apt-get install -y kubeadm=1.20.0-00 && \
> apt-mark hold kubeadm

root@node01:~# sudo kubeadm upgrade node
# upgrade kubelet/kubectl:
root@node01:~# apt-mark unhold kubelet kubectl && \
> apt-get update && apt-get install -y kubelet=1.20.0-00 kubectl=1.20.0-00 && \
> apt-mark hold kubelet kubectl

root@node01:~# sudo systemctl daemon-reload
root@node01:~# sudo systemctl restart kubelet
root@node01:~# exit
logout
```

Back on the control-plane, uncordon node01 and verify both nodes are `Ready` on v1.20.0:

```bash theme={null}
root@controlplane:~# k get nodes
NAME               STATUS                     ROLES                    AGE   VERSION
controlplane       Ready                      control-plane,master     165m  v1.20.0
node01             Ready,SchedulingDisabled   <none>                   164m  v1.20.0

root@controlplane:~# k uncordon node01
node/node01 uncordoned

root@controlplane:~# k get nodes
NAME               STATUS   ROLES                    AGE   VERSION
controlplane       Ready    control-plane,master     165m  v1.20.0
node01             Ready    <none>                   165m  v1.20.0
```

Workloads are rescheduled automatically according to Deployment settings and Pod Disruption Budgets (PDBs), if present.

## Final notes and recommendations

Before upgrading control-plane and kubelets, confirm that addons (CNI plugin, CoreDNS, kube-proxy, etc.) are compatible with the target Kubernetes version. Always take etcd/cluster backups and test the upgrade path in a non-production environment first.

Best practices:

* Read the Kubernetes documentation: Upgrading kubeadm clusters — [https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/kubeadm-upgrade/](https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/kubeadm-upgrade/)
* Upgrade one node at a time and verify cluster health between steps: `kubectl get nodes`, `kubectl get cs`, `kubectl get pods -A`.
* Ensure package versions are consistent across `kubeadm`, `kubelet`, and `kubectl`.
* If control-plane nodes are tainted (unschedulable) or you have a single worker with strict availability needs, plan for additional capacity or schedule a maintenance window.

You have completed a rolling upgrade from v1.19.0 to v1.20.0 for both control-plane and worker node while keeping workloads available.

## References

* Kubernetes: Upgrading kubeadm clusters — [https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/kubeadm-upgrade/](https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/kubeadm-upgrade/)
* Kubernetes Concepts — [https://kubernetes.io/docs/concepts/](https://kubernetes.io/docs/concepts/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/51676566-4860-4564-ad8e-4723a266211e/lesson/5ef28fb1-90ae-46cb-a71e-1dd3acc0ff28)
