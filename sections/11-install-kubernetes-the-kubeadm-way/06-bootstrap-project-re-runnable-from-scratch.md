# Bootstrap Project Committed and Re-runnable from Scratch

> Runbook for a version-controlled, idempotent kubeadm bootstrap: every prerequisite, install, CNI and Ingress step is committed in this repository so a cluster can be rebuilt from a clean host with a single command.

## Objective and definition of done

"Bootstrap project committed and re-runnable from scratch" means:

* All bootstrap logic lives in git — no untracked one-off commands or manually edited host state that cannot be reproduced.
* Package versions, pod CIDR and add-on versions are pinned and configurable through environment variables.
* Re-running the bootstrap on an already-configured host is safe (idempotent): existing cluster state is detected and skipped, while add-on manifests are applied declaratively.
* A clean rebuild is a two-step operation: `reset` (remove local cluster/CNI state) followed by `all`.
* The end state is a `Ready` cluster with IPv4 forwarding enabled, Calico CNI, and an NGINX Ingress Controller ready for cloud `LoadBalancer`/TLS exposure.

## What is committed

| Path | Purpose |
| - | - |
| `scripts/bootstrap-kubeadm.sh` | Idempotent bootstrap script (`prereqs`, `init`, `cni`, `ingress`, `verify`, `reset`, `all`) |
| `03-demo-deployment-with-kubeadm.md` | IPv4 forwarding fixes, containerd/cgroup setup, kubeadm flow |
| `04-lab-solution-install-a-kubernetes-cluster-using-kubeadm.md` | `pkgs.k8s.io` repository setup and version pinning |
| `05-install-cni-and-ingress-after-kubeadm-init.md` | Calico operator/manifest, ingress-nginx, cloud LoadBalancer/DNS/cert-manager TLS |
| `README.md` | Section index linking all notes |

## Prerequisites

* Fresh Ubuntu 22.04 / 24.04 host (or Vagrant/cloud VMs) with `sudo` access and internet reachability to `pkgs.k8s.io` and `github.com`.
* Set the hostname and make it resolvable before `kubeadm init` so the node registers as `controlplane` (or your chosen name). `/etc/hosts` entries must start with an IP address:

```bash theme={null}
sudo hostnamectl set-hostname controlplane
echo "$(hostname -I | awk '{print $1}') controlplane" | sudo tee -a /etc/hosts
getent hosts controlplane
```

* Open required ports between nodes (6443, 10250, 2379/2380 for HA, 30000–32767 for NodePort or 80/443 via LoadBalancer).
* Clone the repository on every node that will be bootstrapped:

```bash theme={null}
git clone https://github.com/LinuxLibrary/cka-learning.git
cd cka-learning
```

## Bootstrap from scratch (single control-plane node)

The defaults are Kubernetes `v1.38` (`1.38.0-1.1`), Calico `v3.33.1`, ingress-nginx `controller-v1.15.1`, pod CIDR `192.168.0.0/16`, and `INGRESS_MODE=baremetal`:

```bash theme={null}
sudo ./scripts/bootstrap-kubeadm.sh all
```

To override defaults, pass environment variables (use the same `POD_CIDR` for Calico and kubeadm; it must not overlap the node network or the Service CIDR `10.96.0.0/12`):

```bash theme={null}
sudo K8S_MINOR=v1.38 K8S_VERSION=1.38.0-1.1 \
  APISERVER_ADVERTISE_ADDRESS=192.168.56.11 \
  POD_CIDR=192.168.0.0/16 \
  INGRESS_MODE=cloud \
  ./scripts/bootstrap-kubeadm.sh all
```

For a cloud cluster, `INGRESS_MODE=cloud` applies the `provider/cloud/deploy.yaml` manifest so the controller Service becomes `type: LoadBalancer` (requires a Cloud Controller Manager; see [section 6 of the CNI/Ingress guide](05-install-cni-and-ingress-after-kubeadm-init.md#6-exposing-ingress-on-a-cloud-provider-aws-example)).

`all` runs in order:

1. `prereqs` — disable swap persistently, load `overlay`/`br_netfilter` via `/etc/modules-load.d/k8s.conf`, write `/etc/sysctl.d/k8s.conf`, apply IPv4 forwarding fixes and verify `/proc/sys/net/ipv4/ip_forward = 1`, install containerd with `SystemdCgroup = true`, configure `pkgs.k8s.io` and install/pin `kubelet`, `kubeadm`, `kubectl`.
2. `init` — run `kubeadm init --apiserver-advertise-address ... --pod-network-cidr ...` and set up kubeconfig; prints the worker join command.
3. `cni` — install CRDs (`operator-crds.yaml`), the Tigera operator (`tigera-operator.yaml`), and `calico.yaml` (the `calico-node` DaemonSet and `calico-kube-controllers` Deployment in `kube-system`). No `Installation` CR or `custom-resources.yaml` is created, so the operator stays idle and does not deploy Typha, APIServer, Goldmane, Whisker, or a second `calico-node`. `cni` fails fast if an `Installation` CR already exists (delete it first). `CALICO_IPV4POOL_CIDR` is set explicitly to `$POD_CIDR`, and the script waits for CRDs, the `tigera-operator` rollout, and the `calico-node` / `calico-kube-controllers` rollouts.
4. `ingress` — remove the `NoSchedule` taint on the local control-plane node (lab convenience so ingress-nginx and its admission Jobs can schedule even before workers join), apply the `ingress-nginx` deploy manifest for `baremetal` (NodePort) or `cloud` (LoadBalancer), and wait for the controller rollout. If you later want a tainted control plane again, run `kubectl taint nodes <NODE> node-role.kubernetes.io/control-plane:NoSchedule`.
5. `verify` — print IP forwarding, nodes, all pods, Calico IPPool and Ingress Service.

### Join worker nodes

Run `prereqs` on each worker, then join with the command printed by `init` (or generate a fresh one on the control-plane):

```bash theme={null}
# On each worker
sudo ./scripts/bootstrap-kubeadm.sh prereqs
sudo kubeadm token create --print-join-command   # on the control-plane
sudo kubeadm join <CONTROL_PLANE_IP>:6443 --token <TOKEN> --discovery-token-ca-cert-hash sha256:<HASH>
```

Then confirm `calico-node-*` appears on each worker and every node is `Ready`: `sudo ./scripts/bootstrap-kubeadm.sh verify`.

## Re-runnable design (idempotency)

| Step | First run | Subsequent runs |
| - | - | - |
| Swap / modules / sysctl | Comments swap entries, writes config files, loads modules | Rewrites the same files, `modprobe` is a no-op, verifies `ip_forward = 1` |
| containerd | Generates `config.toml` with `SystemdCgroup = true` | Leaves existing CRI-enabled config untouched; fixes `SystemdCgroup = false` if present |
| APT repo / packages | Removes legacy keyring, installs pinned packages and holds them | Re-applies the pinned repo/packages; no duplicate sources |
| `kubeadm init` | Initializes control-plane and writes `/etc/kubernetes/admin.conf` | Skipped when `/etc/kubernetes/admin.conf` exists |
| Calico / ingress-nginx | Creates Calico/operator CRDs, Tigera operator, `calico-node`, `calico-kube-controllers` (`kube-system`), ingress-nginx | `kubectl apply` updates declaratively; rollout status waits for readiness |

Because versions are pinned in environment variables, upgrading means changing `K8S_MINOR`/`K8S_VERSION` (and add-on versions), committing the change, and re-running `all` on each node — or following the rolling upgrade notes in `sections/06-cluster-maintenance/`.

## Rebuild from scratch on the same host

```bash theme={null}
sudo ./scripts/bootstrap-kubeadm.sh reset
sudo ./scripts/bootstrap-kubeadm.sh all
```

`reset` runs `kubeadm reset -f`, removes `/etc/cni/net.d` and `/var/lib/cni/networks`, flushes iptables/ipvs rules, and restarts containerd. Host prerequisites (swap, kernel modules, sysctl, packages) remain configured, so `all` skips re-installing what is already correct. For a completely clean VM, destroy and reprovision the VM, clone the repo, and run `all` once.

## Verification checklist

```bash theme={null}
cat /proc/sys/net/ipv4/ip_forward                      # 1
kubectl get nodes -o wide                              # all Ready
kubectl get pods -A                                    # kube-system (calico-node, calico-kube-controllers), ingress-nginx Running
kubectl get ippools.crd.projectcalico.org              # CIDR matches POD_CIDR
kubectl -n ingress-nginx get svc ingress-nginx-controller
```

* Baremetal: note `80:<HTTP_NODEPORT>/TCP`, then `curl -i -H "Host: <YOUR_DOMAIN>" http://<NODE_IP>:<HTTP_NODEPORT>/wear`.
* Cloud: wait for `EXTERNAL-IP`, point DNS at it, open 80/443 on the LB security group, and configure cert-manager TLS per [section 6 of the CNI/Ingress guide](05-install-cni-and-ingress-after-kubeadm-init.md#6-exposing-ingress-on-a-cloud-provider-aws-example).
* A `200 OK` from a backend confirms traffic flows end to end over Calico.

## Commit and push the bootstrap project

Keep the script and notes together in git so the project can be re-cloned and re-run on any fresh host:

```bash theme={null}
git status --short
git add scripts/bootstrap-kubeadm.sh README.md sections/11-install-kubernetes-the-kubeadm-way/
git commit -m "Add idempotent kubeadm bootstrap script and runbook"
git push origin main
```

Tag known-good bootstrap releases (for example `git tag v1.38.0 && git push origin v1.38.0`) so a rebuild can check out an exact, tested version of the script.

## Troubleshooting

| Symptom | Check / Fix |
| - | - |
| `apt-get update` 404 on `apt.kubernetes.io` | Switch to `pkgs.k8s.io` (the script removes the legacy repo/keyring automatically). |
| `/proc/sys/net/ipv4/ip_forward` is `0` | The script loads `br_netfilter`, comments out conflicting `/etc/sysctl.conf` entries, writes `99-kubernetes-cri.conf`, and fails loudly if still not `1`. |
| `calico-node` not Ready / pods `ContainerCreating` | Verify IPPool CIDR (`kubectl get ippools.crd.projectcalico.org`) equals `POD_CIDR` / `--pod-network-cidr` and `ip_forward = 1` on every node. Check `kubectl -n kube-system describe pod -l k8s-app=calico-node`. |
| `ingress-nginx` pods Pending (`untolerated taint(s)`) | Control-plane node has `NoSchedule` and no workers have joined. `ingress` removes the taint on the local node automatically; you can also join workers or run `sudo ./scripts/bootstrap-kubeadm.sh ingress`. |
| `An operator Installation CR exists and conflicts with calico.yaml` | `calico.yaml` runs `calico-node` in `kube-system`, which conflicts with an operator-managed `Installation` in `calico-system`. Delete `APIServer`/`Goldmane`/`Whisker` CRs and then `installation.operator.tigera.io default` (while the operator is running so it removes finalizers), then re-run `cni`. |
| `EXTERNAL-IP` stuck `<pending>` | Install the Cloud Controller Manager with `--cloud-provider=external` and provider IAM permissions. |
| NodePort works inside VPC but not from the internet | Use the LB's public IP/DNS (not a private `172.31.x.x` IP) and allow TCP 80/443 on the security group. |

## References

* [Demo Deployment With Kubeadm](03-demo-deployment-with-kubeadm.md)
* [Lab Solution Install a Kubernetes Cluster using kubeadm](04-lab-solution-install-a-kubernetes-cluster-using-kubeadm.md)
* [Install a CNI Network Add-on with Ingress Support After kubeadm Init](05-install-cni-and-ingress-after-kubeadm-init.md)
* Kubernetes installing kubeadm: [https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/install-kubeadm/](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/install-kubeadm/)
* Kubernetes package repositories: [https://pkgs.k8s.io/](https://pkgs.k8s.io/)
