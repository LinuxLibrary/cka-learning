# Lab Solution OS Upgrades optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Cluster-Maintenance/Lab-Solution-OS-Upgrades-optional/page.md

> Guide to Kubernetes node maintenance covering kubectl drain, cordon, handling DaemonSet and unmanaged pods, redeploying workloads under controllers, and best practices for safe upgrades.

This lesson demonstrates common cluster maintenance tasks: inspecting cluster state, taking a node out of service for maintenance, diagnosing and resolving drain failures, and marking a node unschedulable without disrupting critical workloads. Follow the steps in order — they build on one another.

## 1) Inspect the cluster

First, set a short alias for `kubectl` and inspect nodes, deployments, and pods. Use the wide pod view to see which node each pod is running on.

```bash theme={null}
root@controlplane:~# alias k=kubectl
root@controlplane:~# k get nodes
NAME         STATUS   ROLES                 AGE   VERSION
controlplane Ready    control-plane,master  12m   v1.20.0
node01       Ready    <none>                12m   v1.20.0
```

```bash theme={null}
root@controlplane:~# k get deploy
NAME  READY  UP-TO-DATE  AVAILABLE  AGE
blue  3/3    3           3          7s
```

```bash theme={null}
root@controlplane:~# k get pods -o wide
NAME                           READY  STATUS    RESTARTS  AGE   IP           NODE        NOMINATED NODE  READINESS GATES
blue-746c87566d-bn5gc          1/1    Running   0         27s   10.244.1.3   node01      <none>           <none>
blue-746c87566d-t2tgs          1/1    Running   0         27s   10.244.1.4   node01      <none>           <none>
blue-746c87566d-vq7pq          1/1    Running   0         27s   10.244.1.2   node01      <none>           <none>
```

Observation: all application pods for the `blue` deployment are scheduled on `node01`. This is important to note before attempting maintenance.

## 2) Take node01 out of service for maintenance

To prepare a node for maintenance, use `kubectl drain`. `drain` performs two key actions: it cordons the node (marks it unschedulable) and evicts controller-managed pods so workloads can be recreated on other nodes.

Attempt to drain `node01`:

```bash theme={null}
root@controlplane:~# k drain node01
node/node01 cordoned
error: unable to drain node "node01", aborting command...
There are pending nodes to be drained:
  node01
error: cannot delete DaemonSet-managed Pods (use --ignore-daemonsets to ignore): kube-system/kube-flannel-ds-4k7hj, kube-system/kube-proxy-5hcwr
```

DaemonSet-managed pods (for example, Flannel or kube-proxy) are not evicted by default. Add `--ignore-daemonsets` to continue the drain and skip node-local DaemonSet pods.

```bash theme={null}
root@controlplane:~# k drain node01 --ignore-daemonsets
node/node01 already cordoned
WARNING: ignoring DaemonSet-managed Pods: kube-system/kube-flannel-ds-4k7hj, kube-system/kube-proxy-5hcwr
evicting pod default/blue-746c87566d-vq7pq
evicting pod default/blue-746c87566d-bn5gc
evicting pod default/blue-746c87566d-t2tgs
pod/blue-746c87566d-vq7pq evicted
pod/blue-746c87566d-bn5gc evicted
pod/blue-746c87566d-t2tgs evicted
node/node01 evicted
```

After successful eviction, confirm the pods have been recreated on a different node:

```bash theme={null}
root@controlplane:~# k get pods -o wide
NAME                           READY  STATUS    RESTARTS  AGE    IP           NODE         NOMINATED NODE  READINESS GATES
blue-746c87566d-mp45f          1/1    Running   0         63s   10.244.0.5   controlplane <none>           <none>
blue-746c87566d-mpkt8          1/1    Running   0         63s   10.244.0.6   controlplane <none>           <none>
blue-746c87566d-vdx2b          1/1    Running   0         63s   10.244.0.4   controlplane <none>           <none>
```

Now the `blue` pods are running on the `controlplane` node.

During a drain, controller-managed pods (Deployments, ReplicaSets, StatefulSets, Jobs, etc.) are evicted safely because their controllers will recreate them on other nodes. DaemonSet pods are node-local and skipped by default.

Check node status — a drained node is cordoned (`SchedulingDisabled`). To allow scheduling again, use `kubectl uncordon node01`:

```bash theme={null}
root@controlplane:~# k uncordon node01
node/node01 uncordoned
root@controlplane:~# k get nodes
NAME         STATUS   ROLES                 AGE   VERSION
controlplane Ready    control-plane,master  23m   v1.20.0
node01       Ready    <none>                22m   v1.20.0
```

Note: pods evicted during a drain do not automatically return to their original node after it is uncordoned. They are recreated where the scheduler placed them at creation time (in this example, on `controlplane`).

To confirm why `controlplane` accepted the relocated pods, inspect its description — here it has no taints that would prevent normal workloads:

```bash theme={null}
root@controlplane:~# k describe node controlplane
Annotations:
  flannel.alpha.coreos.com/backend-data: {"VNI":1,"VtepMAC":"1e:4c:dc:69:ad:e5"}
  flannel.alpha.coreos.com/backend-type: vxlan
  flannel.alpha.coreos.com/kube-subnet-manager: true
  flannel.alpha.coreos.com/public-ip: 10.42.115.9
  kubeadm.alpha.kubernetes.io/cri-socket: /var/run/dockershim.sock
  node.alpha.kubernetes.io/ttl: 0
  volumes.kubernetes.io/controller-managed-attach-detach: true
CreationTimestamp:   Sun, 17 Apr 2022 19:02:46 +0000
Taints:              <none>
Unschedulable:       false
Conditions:
  Type                 Status  LastHeartbeatTime                 LastTransitionTime               Reason    Message
  NetworkUnavailable   False   Sun, 17 Apr 2022 19:03:13 +0000  Sun, 17 Apr 2022 19:03:13 +0000  FlannelIsUp    Flannel is running on this node
  MemoryPressure       False   Sun, 17 Apr 2022 19:18:23 +0000  Sun, 17 Apr 2022 19:02:36 +0000  KubeletHasSufficientMemory   kubelet has sufficient memory available
  DiskPressure         False   Sun, 17 Apr 2022 19:18:23 +0000  Sun, 17 Apr 2022 19:02:36 +0000  KubeletHasNoDiskPressure     kubelet has no disk pressure
  PIDPressure          False   Sun, 17 Apr 2022 19:18:23 +0000  Sun, 17 Apr 2022 19:02:36 +0000  KubeletHasSufficientPID      kubelet has sufficient PID available
  Ready                True    Sun, 17 Apr 2022 19:18:23 +0000  Sun, 17 Apr 2022 19:03:16 +0000  KubeletReady   kubelet is posting ready status
Addresses:
  InternalIP:  10.42.115.9
  Hostname:    controlplane
Capacity:
  cpu:                         36
  ephemeral-storage:           507944172Ki
  memory:                      214587292Ki
  pods:                        110
```

Because `controlplane` has no taints, it accepted the relocated application pods.

## 3) Next maintenance window — drain fails due to an unmanaged pod

On a subsequent attempt to drain `node01`, you may see a different error:

```bash theme={null}
root@controlplane:~# k drain node01 --ignore-daemonsets
node/node01 cordoned
error: unable to drain node "node01", aborting command...
There are pending nodes to be drained:
  node01
error: cannot delete Pods not managed by ReplicationController, ReplicaSet, Job, DaemonSet or StatefulSet (use --force to override): default/hr-app
```

Inspect pods to find the unmanaged Pod:

```bash theme={null}
root@controlplane:~# k get pods -o wide
NAME                           READY  STATUS    RESTARTS  AGE     IP           NODE        NOMINATED NODE  READINESS GATES
blue-746c87566d-mp45f          1/1    Running   0         5m34s   10.244.0.5   controlplane  <none>         <none>
blue-746c87566d-mpkt8          1/1    Running   0         5m34s   10.244.0.6   controlplane  <none>         <none>
blue-746c87566d-vdx2b          1/1    Running   0         5m34s   10.244.0.4   controlplane  <none>         <none>
hr-app                         1/1    Running   0         78s     10.244.1.5   node01        <none>         <none>
```

The `hr-app` pod is a plain Pod (not managed by a controller). `kubectl drain` will not delete such pods by default because deleting them would permanently remove that Pod and any local state.

Using `--force` with `kubectl drain` deletes pods that are not managed by controllers. This can permanently remove local data or cause downtime. Use `--force` only after confirming the impact.

If you proceed with a forced drain, the unmanaged pod will be deleted and will not be recreated elsewhere:

```bash theme={null}
root@controlplane:~# kubectl drain node01 --ignore-daemonsets --force
node/node01 already cordoned
WARNING: deleting Pods not managed by ReplicationController, ReplicaSet, Job, DaemonSet or StatefulSet: default/hr-app; ignoring DaemonSet-managed Pods: kube-system/kube-flannel-ds-4k7hj, kube-system/kube-proxy-5hcwr
evicting pod default/hr-app
pod/hr-app evicted
node/node01 evicted
```

Because `hr-app` is critical, deleting it was not acceptable in this scenario. The recommended solution is to run critical workloads under controllers so they can be safely evicted and recreated elsewhere.

## 4) Redeploy hr-app as a Deployment and protect the node

Redeploy `hr-app` as a Deployment so it becomes controller-managed and can be relocated safely during drains:

```bash theme={null}
root@controlplane:~# k get deploy
NAME     READY  UP-TO-DATE  AVAILABLE  AGE
blue     3/3    3           3          9m36s
hr-app   1/1    1           1          17s
```

Verify pods — `hr-app` is now a controller-managed pod running on `node01`:

```bash theme={null}
root@controlplane:~# k get pods -o wide
NAME                                 READY  STATUS    RESTARTS  AGE    IP           NODE         NOMINATED NODE  READINESS GATES
blue-746c87566d-mp45f                1/1    Running   0         8m29s  10.244.0.5   controlplane <none>           <none>
blue-746c87566d-mpkt8                1/1    Running   0         8m29s  10.244.0.6   controlplane <none>           <none>
blue-746c87566d-vdx2b                1/1    Running   0         8m29s  10.244.0.4   controlplane <none>           <none>
hr-app-76d475c57d-9vmts             1/1    Running   0         24s    10.244.1.6   node01       <none>           <none>
```

If you want to prevent any new pods from being scheduled on `node01` (for example, to reserve it for the running critical `hr-app` instance), use `kubectl cordon` to mark the node unschedulable while leaving existing pods running:

```bash theme={null}
root@controlplane:~# k get nodes
NAME           STATUS   ROLES                AGE     VERSION
controlplane   Ready    control-plane,master 23m     v1.20.0
node01         Ready    <none>               22m     v1.20.0
root@controlplane:~# k cordon node01
node/node01 cordoned
```

Cordon ensures new pods are not scheduled on `node01`, while the existing `hr-app` pod continues to run.

***

Commands & flags quick reference:

| Command | Purpose |
| - | - |
| `kubectl drain <node>` | Cordons the node and evicts controller-managed pods to prepare for maintenance. |
| `kubectl drain <node> --ignore-daemonsets` | Skip eviction of DaemonSet-managed pods (node-local components). |
| `kubectl drain <node> --force` | Force deletion of pods not managed by controllers (use with caution). |
| `kubectl cordon <node>` | Mark a node as unschedulable; existing pods remain running. |
| `kubectl uncordon <node>` | Make a cordoned node schedulable again. |

Summary / best practices:

* Use `kubectl drain` to prepare a node for maintenance; it cordons and evicts controller-managed workloads.
* Add `--ignore-daemonsets` to skip node-local DaemonSet pods.
* If unmanaged pods block a drain, do not use `--force` lightly — forced deletion permanently removes those pods and any local state.
* Run critical workloads under controllers (Deployments, ReplicaSets, StatefulSets) so they can be safely rescheduled.
* Use `kubectl cordon` when you want to prevent new scheduling on a node without evicting the running workloads.

Links and references:

* [Kubernetes: kubectl drain docs](https://kubernetes.io/docs/reference/generated/kubectl/kubectl-commands#drain)
* [Kubernetes: Managing nodes](https://kubernetes.io/docs/concepts/architecture/nodes/)
* [Kubernetes: DaemonSet](https://kubernetes.io/docs/concepts/workloads/controllers/daemonset/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/51676566-4860-4564-ad8e-4723a266211e/lesson/764793fa-8f4d-4f2d-9521-4e94840f0a79)
