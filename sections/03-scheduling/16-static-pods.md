# Static Pods

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Scheduling/Static-Pods/page.md

> Explains Kubernetes static pods, how the kubelet manages local manifest lifecycles, configuring manifest paths, inspecting mirror pods, and contrasts static pods with DaemonSets.

In this lesson we explain static pods in Kubernetes: what they are, how the kubelet manages them, how to configure the manifest directory, and how static pods differ from DaemonSets.

## What are static pods?

A static pod is a regular Pod manifest file placed on a node in a directory that the kubelet watches. The kubelet periodically reads that directory, creates the pods described by the manifests with the local container runtime, and ensures they remain running even when the Kubernetes control plane is absent.

Key behaviors:

* Adding a manifest file results in the kubelet creating the Pod on the node.
* Modifying the manifest causes the kubelet to recreate the Pod so the changes take effect.
* Removing the manifest makes the kubelet delete the corresponding Pod.

Because the kubelet operates directly at the Pod level, static pods are limited to Pod objects only. You cannot run higher-level controllers (ReplicaSets, Deployments, Services) solely by placing their manifests in the static-pod directory — those rely on control-plane components (API server, controllers, scheduler, etcd).

## How the kubelet works without a control plane

Normally the kubelet communicates with the kube-apiserver to learn which pods to run (those scheduled by the control plane). However, the kubelet can manage pods independently if provided with local manifest files. This is why static pods are useful for bootstrapping or running essential components when the control plane is not available.

## Manifest lifecycle (at a glance)

| Action on manifest file | kubelet behavior |
| - | - |
| Add file | Creates Pod on the node |
| Modify file | Recreates Pod to apply changes |
| Remove file | Deletes the Pod from the node |

## Configure where kubelet reads static pod manifests

You can configure the static pod manifest path either via a kubelet CLI flag or in the kubelet configuration file.

| Method | How to set | Example |
| - | - | - |
| CLI flag | Set `--pod-manifest-path` in the kubelet systemd unit | `bash ExecStart=/usr/local/bin/kubelet \ --container-runtime=remote \ --container-runtime-endpoint=unix:///var/run/containerd/containerd.sock \ --kubeconfig=/var/lib/kubelet/kubeconfig \ --network-plugin=cni \ --register-node=true \ --pod-manifest-path=/etc/kubernetes/manifests \ --v=2` |
| Config file | Set `staticPodPath` in a `KubeletConfiguration` YAML file | `yaml kind: KubeletConfiguration apiVersion: kubelet.config.k8s.io/v1beta1 staticPodPath: /etc/kubernetes/manifests` |

Clusters created with kubeadm typically use the configuration-file approach. To inspect how kubelet is configured on an existing node, check the systemd unit (for example `systemctl cat kubelet` or `cat /etc/systemd/system/kubelet.service.d/10-kubeadm.conf`). If the unit references `--config`, open that file and look for the `staticPodPath` setting.

## Inspecting static pods locally

Static pods are created by the kubelet through the container runtime, so you can inspect their containers with the runtime tooling.

Example output using Docker:

```bash theme={null}
$ docker ps
CONTAINER ID   IMAGE                 COMMAND                  CREATED         STATUS         PORTS   NAMES
8e5d4c4db7b6   busybox               "sh -c 'echo Hello K...'" 20 seconds ago  Up 20 seconds          k8s_myapp-container_myapp-pod-host01_default_48e37fb432f2e06350e76786bd0bac66_0
f6737e1149cb   k8s.gcr.io/pause:3.1  "/pause"                 24 seconds ago  Up 23 seconds          k8s_POD_myapp-pod-host01_default_48e37fb432f2e06350e76786bd0bac66_0
```

If the node uses `containerd` (or another CRI runtime), use CRI tools such as `crictl ps` or `ctr -n k8s.io containers ls` to list containers created for static pods.

## Static pods in a clustered node: mirror pods

When a kubelet running in a cluster creates a static pod, it also registers a read-only "mirror" Pod object in the kube-apiserver. This mirror allows cluster-wide visibility via `kubectl` but is not editable via the API — any changes must be made to the manifest file on the node.

Example:

```bash theme={null}
$ kubectl get pods -n kube-system
NAME                 READY   STATUS              RESTARTS   AGE
static-web-node01    0/1     ContainerCreating   0          29s
```

Note: The mirror pod name usually includes the node name appended (e.g., `static-web-node01`).

## Using static pods for control-plane components

Static pods are commonly used to run the control-plane components (API server, controller-manager, scheduler, etcd) on control-plane nodes because they do not depend on the API server being available. Tools like kubeadm deploy control-plane manifests into the kubelet static pod directory so kubelet will start and manage them directly.

Typical manifests found on a control-plane node:

```text theme={null}
/etc/kubernetes/manifests/apiserver.yaml
/etc/kubernetes/manifests/controller-manager.yaml
/etc/kubernetes/manifests/etcd.yaml
```

This is precisely how kubeadm boots the control plane: it places component manifests in the kubelet static pod directory so kubelet acts as the local manager.

## Static pods vs DaemonSets

Static pods and DaemonSets can both result in pods running on nodes, but they differ significantly in management, scope, and intended use.

![A slide titled "Static Pods vs DaemonSets" showing a three-row comparison table. It lists that Static Pods are created by the kubelet, used for control-plane components, and not scheduled by the kube-scheduler, while DaemonSets are managed by the DaemonSet controller, used for monitoring/logging agents, and scheduled by the default scheduler using NodeAffinity.](https://mintcdn.com/kodekloud-c4ac6d9a/pXrdl7vTZCGrBGHr/images/Certified-Kubernetes-Administrator-CKA/Scheduling/Static-Pods/static-pods-vs-daemonsets-comparison.jpg?fit=max\&auto=format\&n=pXrdl7vTZCGrBGHr\&q=85\&s=afb09538dec4d42a82961a136d168492)

Summary comparison:

| Aspect | Static Pods | DaemonSets |
| - | - | - |
| Created by | kubelet reading local manifests | DaemonSet controller via kube-apiserver |
| Use cases | Control-plane components, node-local critical pods | Cluster-wide agents (monitoring, logging, networking) |
| Scheduling | Not scheduled by kube-scheduler; created locally by kubelet | Managed declaratively; controller ensures pods on matching nodes (can use `nodeSelector`/NodeAffinity) |
| Management | Edit manifests on the node (imperative) | Declarative via `kubectl` and API objects |

* Static Pods: Created directly by kubelet; typically used for bootstrapping and running control-plane components. Managed by editing the manifest files on the node.
* DaemonSets: Managed by the DaemonSet controller and kube-apiserver; used for running replicas of an agent across nodes and managed declaratively.

That covers static pods: how the kubelet uses them to run pods without a control plane, how to configure and inspect them, and how they compare to DaemonSets.

## Links and references

* [kubeadm — Kubernetes setup tool](https://kubernetes.io/docs/reference/setup-tools/kubeadm/)
* [Kubelet configuration reference](https://kubernetes.io/docs/reference/config-api/kubelet-config.v1beta1/)
* [Kubernetes Pods — conceptual overview](https://kubernetes.io/docs/concepts/workloads/pods/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/d79e79e4-5561-47aa-8bf3-de3dfb96b8e1)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/c10cee47-7e3e-45ff-a283-9261360cdd4b)
