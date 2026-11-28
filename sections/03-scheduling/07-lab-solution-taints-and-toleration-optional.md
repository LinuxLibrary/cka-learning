# Lab Solution Taints and Toleration Optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Scheduling/Lab-Solution-Taints-and-Toleration-Optional/page.md

> Explains Kubernetes taints and tolerations with a hands on lab adding taints, creating tolerating pods, and removing master taint to control pod scheduling.

This lab demonstrates how Kubernetes taints and tolerations control pod scheduling. You'll inspect nodes, add a taint, attempt to schedule pods, add a toleration to a pod manifest so it can be scheduled onto a tainted node, and finally remove a taint from the control plane.

Prerequisites:

* kubectl configured to communicate with the cluster
* A two-node cluster (control plane + worker)

***

## 1) Count the nodes in the cluster

Run:

```bash theme={null}
root@controlplane:~# kubectl get nodes
NAME           STATUS   ROLES                    AGE   VERSION
controlplane   Ready    control-plane,master     17m   v1.20.0
node01         Ready    <none>                   16m   v1.20.0
```

Answer: 2 nodes — `controlplane` and `node01`.

***

## 2) Check if node01 has any taints

Describe the node:

```bash theme={null}
root@controlplane:~# kubectl describe node node01
Name:               node01
Roles:              <none>
Labels:
  beta.kubernetes.io/arch=amd64
  beta.kubernetes.io/os=linux
  kubernetes.io/arch=amd64
  kubernetes.io/hostname=node01
  kubernetes.io/os=linux
Annotations:
  flannel.alpha.coreos.com/backend-data: {"VNI":1,"VtepMAC":"8e:62:74:26:35:47"}
  flannel.alpha.coreos.com/backend-type: vxlan
  flannel.alpha.coreos.com/kube-subnet-manager: true
  flannel.alpha.coreos.com/public-ip: 10.58.27.11
CreationTimestamp:  Fri, 15 Apr 2022 22:57:19 +0000
Taints:             <none>
Unschedulable:      false
...
```

Conclusion: node01 currently has no taints (`Taints: <none>`).

***

## 3) Add a taint to node01

Taint node01 with key `spray`, value `mortein`, effect `NoSchedule`:

```bash theme={null}
kubectl taint nodes node01 spray=mortein:NoSchedule
```

Example session:

```bash theme={null}
root@controlplane:~# kubectl taint node node01 spray=mortein:NoSchedule
node/node01 tainted
```

Verify the taint:

```bash theme={null}
root@controlplane:~# kubectl describe node node01
Name:               node01
Roles:              <none>
...
Taints:             spray=mortein:NoSchedule
Unschedulable:      false
...
```

***

## 4) Create a pod (`mosquito`) and observe scheduling failure

Create the pod:

```bash theme={null}
root@controlplane:~# kubectl run mosquito --image=nginx
pod/mosquito created
```

Describe the pod to see scheduling status:

```bash theme={null}
root@controlplane:~# kubectl describe pod mosquito
Name:           mosquito
Namespace:      default
Priority:       0
Node:           <none>
Labels:         run=mosquito
Status:         Pending
Containers:
  mosquito:
    Image:      nginx
    ...
Conditions:
  Type           Status
  PodScheduled   False
Events:
  Type     Reason           Age    From               Message
  ----     ------           ----   ----               -------
  Warning  FailedScheduling  45s    default-scheduler  0/2 nodes are available: 1 node(s) had taint {node-role.kubernetes.io/master:NoSchedule}, that the pod didn't tolerate, 1 node(s) had taint {spray=mortein:NoSchedule}, that the pod didn't tolerate.
```

The pod remains in Pending because it doesn't tolerate the taints on either node:

* The control plane has the built-in `node-role.kubernetes.io/master:NoSchedule` taint.
* `node01` now has `spray=mortein:NoSchedule`.

A taint prevents pods from being scheduled onto a node unless the pod includes a matching toleration in its pod spec. Tolerations do not grant scheduling; they only allow the scheduler to consider the node.

***

## 5) Create a pod (`bee`) that tolerates `spray=mortein:NoSchedule`

You cannot add a toleration via the simple `kubectl run` flags, so generate a base YAML and edit it:

```bash theme={null}
root@controlplane:~# kubectl run bee --image=nginx --dry-run=client -o yaml > bee.yaml
```

The generated YAML:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: bee
  labels:
    run: bee
spec:
  containers:
  - name: bee
    image: nginx
  dnsPolicy: ClusterFirst
  restartPolicy: Always
```

Refer to the Kubernetes docs for toleration syntax: [https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/](https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/)

![A screenshot of a Kubernetes website search results page for the query "taints tolerations," showing links like "Taints and Tolerations | Kubernetes" and other related docs. A blue banner at the top notes the Dockershim removal for Kubernetes 1.24.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Scheduling/Lab-Solution-Taints-and-Toleration-Optional/kubernetes-taints-tolerations-search.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=7af53a3a2ee6abfcf524e2e2314c504d)

Example toleration formats:

```yaml theme={null}
# matches key/value/effect by equality
tolerations:
- key: "key1"
  operator: "Equal"
  value: "value1"
  effect: "NoSchedule"

# matches only key & effect (value not required)
tolerations:
- key: "key1"
  operator: "Exists"
  effect: "NoSchedule"
```

Add the toleration to `bee.yaml` so it tolerates `spray=mortein:NoSchedule`:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: bee
  labels:
    run: bee
spec:
  containers:
  - name: bee
    image: nginx
  dnsPolicy: ClusterFirst
  restartPolicy: Always
  tolerations:
  - key: "spray"
    operator: "Equal"
    value: "mortein"
    effect: "NoSchedule"
```

Apply the manifest:

```bash theme={null}
root@controlplane:~# kubectl apply -f bee.yaml
pod/bee created
```

Check pod placement:

```bash theme={null}
root@controlplane:~# kubectl get pods -o wide
NAME       READY   STATUS    RESTARTS   AGE     IP           NODE
bee        1/1     Running   0          30s     10.244.1.2   node01
mosquito   0/1     Pending   0          3m40s   <none>       <none>
```

Result: `bee` is scheduled to `node01` because it tolerates the `spray=mortein:NoSchedule` taint. `mosquito` remains Pending.

***

## 6) Inspect control plane taints and remove the master taint

Check taints on the control plane:

```bash theme={null}
root@controlplane:~# kubectl describe node controlplane
Name:               controlplane
Roles:              control-plane,master
...
Taints:             node-role.kubernetes.io/master:NoSchedule
Unschedulable:      false
...
```

Warning: In production clusters, removing the control plane/master taint allows regular pods to be scheduled on control plane nodes. This is generally discouraged unless you understand the operational implications.

Removing the control plane/master taint may result in workloads running on control plane components. Only untaint control plane nodes if you intend to schedule workloads there (e.g., in single-node or small test clusters).

Remove the master taint (note the trailing `-` to delete the taint):

```bash theme={null}
root@controlplane:~# kubectl taint node controlplane node-role.kubernetes.io/master:NoSchedule-
node/controlplane untainted
```

After this, the scheduler can place pods on the control plane node.

***

## 7) Verify pods are scheduled

```bash theme={null}
root@controlplane:~# kubectl get pods -o wide
NAME       READY   STATUS    RESTARTS   AGE     IP           NODE
bee        1/1     Running   0          2m37s   10.244.1.2   node01
mosquito   1/1     Running   0          6m22s   10.244.0.4   controlplane
```

Now `mosquito` runs on `controlplane` (because the master taint was removed), and `bee` stays on `node01` (because it tolerates the `spray=mortein:NoSchedule` taint).

***

## Quick reference: common taint/toleration commands

| Action | Command | Notes |
| - | - | - |
| List nodes | `kubectl get nodes` | |
| Describe node | `kubectl describe node <node-name>` | Look for `Taints:` in the output |
| Add taint | `kubectl taint nodes <node-name> key=value:NoSchedule` | e.g. `kubectl taint node node01 spray=mortein:NoSchedule` |
| Remove taint | `kubectl taint nodes <node-name> key=value:NoSchedule-` | The trailing `-` removes the matching taint |
| Create pod manifest | `kubectl run name --image=nginx --dry-run=client -o yaml > pod.yaml` | Edit `pod.yaml` to add `tolerations:` |
| Example taint shown in output | `{node-role.kubernetes.io/master:NoSchedule}` | When inspecting `kubectl describe node` |

***

## Summary

* Taints repel pods from nodes unless pods include matching tolerations.
* Tolerations are specified in the pod spec (YAML) and must match the taint key/value/effect (depending on operator) to allow scheduling.
* Use `kubectl taint` to add and remove taints; append a trailing `-` to remove a taint.
* Be cautious when removing control plane taints — running workloads on control plane nodes is typically not recommended for production clusters.

Further reading:

* Kubernetes: Taints and Tolerations — [https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/](https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/985a27a1-3f05-4d9c-b8d1-30635dc4b4eb)
