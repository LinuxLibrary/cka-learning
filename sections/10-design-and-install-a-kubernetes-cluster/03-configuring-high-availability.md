# Configuring High Availability

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Design-and-Install-a-Kubernetes-Cluster/Configuring-High-Availability/page.md

> Guide to designing and configuring a highly available Kubernetes control plane, covering API servers, controller and scheduler leader election, etcd topologies, load balancing, and best practices.

Kubernetes clusters must be resilient not only at the application level (ReplicaSets, Deployments, Services) but also at the control-plane level. If the master node (control plane) becomes unavailable, worker nodes will continue to run existing Pods, but cluster-level actions that require the control plane—such as recreating failed Pods, scheduling new Pods, or modifying cluster state—will stop working. To avoid this single point of failure, production clusters should run multiple master nodes in a high-availability (HA) configuration.

This guide explains how HA works for control-plane components (kube-apiserver, controller-manager, scheduler, and etcd), the common etcd deployment topologies, and best practices to design a resilient control plane.

## What happens when the master fails?

* Running Pods on worker nodes continue to serve traffic as long as those nodes and containers are healthy.
* Cluster-level operations that require control-plane coordination (for example, a ReplicaSet creating replacement Pods) require the kube-apiserver, controller-manager, and scheduler. If the master is down, no new Pods will be scheduled or recreated.
* External management via `kubectl` or API clients is not possible if the kube-apiserver is unreachable.

For these reasons, a highly available control plane is essential in production.

## Master node components — recap

A Kubernetes master node hosts the control-plane components:

* kube-apiserver (API server)
* kube-controller-manager (controller-manager)
* kube-scheduler (scheduler)
* etcd (cluster datastore)

In a multi-master HA setup, those components run on multiple master nodes. How they operate across nodes differs by component type.

## Component behavior in HA

| Component | HA Mode | Description |
| -: | :-: | :- |
| kube-apiserver | Active-active | Stateless; multiple instances can serve requests concurrently. Use a load balancer in front of them. |
| controller-manager | Active-standby (leader election) | Runs multiple instances but only the leader performs control-loop actions. |
| kube-scheduler | Active-standby (leader election) | Same leader-election pattern as controller-manager to ensure single active scheduler. |
| etcd | Clustered (consensus-based) | Distributed key-value store. Achieves consistency via quorum — run an odd number of members (3,5,...) for resilience. |

### kube-apiserver — active-active

The API server is stateless and can run in an active-active configuration. Clients (kubectl, controllers, other components) should talk to a single virtual endpoint — typically a load balancer — instead of individual master IPs.

Example endpoints you might see:

```text theme={null}
https://master1:6443
https://master2:6443
https://load-balancer:6443
```

Recommended setup: put an L4/L7 load balancer (for example, NGINX or HAProxy) in front of all kube-apiserver instances, and point clients to the load balancer endpoint.

* NGINX: [https://nginx.org/](https://nginx.org/)
* HAProxy: [https://www.haproxy.org/](https://www.haproxy.org/)

### controller-manager and kube-scheduler — leader election (active-standby)

Both controller-manager and scheduler run control loops that reconcile cluster state. To avoid duplicate actions, they use leader election:

* Multiple instances run, but only the leader performs active work.
* Leader election is enabled by default (`--leader-elect=true`).
* Leader election uses a Lease object (or previously Endpoints) in the API to coordinate leadership.

Example default leader-election options (controller-manager):

```bash theme={null}
# Example invocation (options shown with defaults)
kube-controller-manager --leader-elect=true \
  --leader-elect-lease-duration=15s \
  --leader-elect-renew-deadline=10s \
  --leader-elect-retry-period=2s
```

* `--leader-elect` (default: true) enables the mechanism.
* `--leader-elect-lease-duration` sets the total lease length.
* `--leader-elect-renew-deadline` defines how long the leader will try to renew before giving up.
* `--leader-elect-retry-period` sets retry frequency for contenders.

The scheduler uses the same leader-election pattern and flags.

## etcd topologies

etcd is the persistent data store for Kubernetes. There are two common topologies for running etcd in Kubernetes clusters:

1. Stacked control-plane topology — etcd runs on the same machines as the control-plane components (API server, controller-manager, scheduler).
2. External etcd topology — etcd runs on a separate set of dedicated nodes.

Stacked topology is easier to provision and requires fewer servers, but it couples etcd and control-plane availability: losing a control-plane node may also remove an etcd member. External etcd isolates the datastore on separate hosts and reduces the blast radius at the cost of additional complexity and servers.

![A slide titled "Stacked Topology" showing two Kubernetes master nodes side-by-side, each containing etcd, API Server, Controller-Manager, and Scheduler. A short pros/cons list on the right notes it's easier to set up/manage and uses fewer servers, but has higher risk during failures.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Design-and-Install-a-Kubernetes-Cluster/Configuring-High-Availability/stacked-topology-kubernetes-masters-etcd.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=3ed484a46a2a67f235b03e1fd61d2a0b)

Remember: the API server is the only control-plane component that talks directly to etcd. The kube-apiserver must be configured with the addresses of the etcd cluster members so it can read/write cluster state. API servers typically list multiple etcd endpoints to tolerate node failures.

Example systemd ExecStart snippet for kube-apiserver with multiple etcd servers:

```ini theme={null}
# /etc/systemd/system/kube-apiserver.service
[Service]
ExecStart=/usr/local/bin/kube-apiserver \
  --advertise-address=${INTERNAL_IP} \
  --allow-privileged=true \
  --apiserver-count=3 \
  --etcd-cafile=/var/lib/kubernetes/ca.pem \
  --etcd-certfile=/var/lib/kubernetes/kubernetes.pem \
  --etcd-keyfile=/var/lib/kubernetes/kubernetes-key.pem \
  --etcd-servers=https://10.240.0.10:2379,https://10.240.0.11:2379
```

Best practices for etcd in Kubernetes:

* Run an odd number of etcd members (3 or 5) to maintain quorum during failures.
* Keep etcd isolated on a dedicated network when possible.
* Automate and test regular etcd backups and restores.

## Choosing a topology: stacked vs external

| Factor | Stacked Control Plane | External etcd |
| - | - | - |
| Complexity | Lower — fewer servers to manage | Higher — needs separate machines and network config |
| Isolation | Lower — control-plane and datastore fail together | Higher — datastore survives control-plane node failures |
| Resource requirements | Fewer servers | More servers |
| Recommended for | Small clusters, test environments | Production clusters, larger deployments |

## Putting it all together — multi-master HA design

* Run multiple master nodes, each hosting a kube-apiserver.
* Put a load balancer in front of the kube-apiserver instances and point clients to the load balancer endpoint.
* Run multiple controller-manager and scheduler instances but rely on leader election to ensure a single active leader for each.
* Deploy etcd as either stacked or external based on your operational needs; ensure an odd member count and backups.

For more details and production deployment guidance, see:

* Kubernetes Control Plane: [https://kubernetes.io/docs/concepts/overview/components/#control-plane](https://kubernetes.io/docs/concepts/overview/components/#control-plane)
* etcd documentation: [https://etcd.io/docs/](https://etcd.io/docs/)
* Kubernetes HA setup recommendations: [https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/high-availability/](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/high-availability/)

Next steps: Explore how etcd consensus works in more detail and recommended numbers of etcd members for different cluster sizes and failure domains.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/245617d7-2c45-44bc-84f8-5209c0e816d0/lesson/47648a31-286d-4ff6-8f66-c3525220c7d4)
