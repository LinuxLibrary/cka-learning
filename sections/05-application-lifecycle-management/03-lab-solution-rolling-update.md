# Lab Solution Rolling update

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Lab-Solution-Rolling-update/page.md

> Demonstrates Kubernetes Deployment update strategies comparing RollingUpdate and Recreate, using kubectl set image and observing traffic and downtime during updates

In this lesson we demonstrate how Kubernetes performs rolling updates and how to switch to a recreate-style update. We'll use the alias `k` for `kubectl` throughout (already configured in the environment). Key topics covered: inspecting Deployments, update strategies (`RollingUpdate` vs `Recreate`), updating images with `kubectl set image`, and observing behavior while traffic is served.

Make sure `k` is aliased to `kubectl` in your environment. This guide uses `k` for brevity.

Inspect your current aliases:

```bash theme={null}
controlplane ~ » alias
alias k='kubectl'
alias kubectl='k3s kubectl'
alias vi='vim'
```

Inspect the running pods and the Deployment:

```bash theme={null}
controlplane ~ ➜ k get pod
NAME                             READY   STATUS    RESTARTS   AGE
frontend-5c74c57d95-nkgjh        1/1     Running   0          48s
frontend-5c74c57d95-dkbbj        1/1     Running   0          48s
frontend-5c74c57d95-gk6xp        1/1     Running   0          48s
frontend-5c74c57d95-xpwbt        1/1     Running   0          48s

controlplane ~ ➜ k get deploy
NAME       READY   UP-TO-DATE   AVAILABLE   AGE
frontend   4/4     4            4           55s
```

The application is exposed through the KodeKloud portal. Initially the frontend pods serve version `v1` with a blue theme:

![A plain blue webpage with centered white text at the top saying "Hello from frontend-5c74c57d95-xpwbt!". Below it is smaller text reading "Application Version: v1".](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Lab-Solution-Rolling-update/blue-page-frontend-5c74c57d95-xpwbt-v1.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=d5a07a76787998e6fbff04d713f667d2)

Simulate continuous traffic with the provided `curl-test.sh` script. While the app is serving `v1` you will see output like:

```bash theme={null}
Hello, Application Version: v1 ; Color: blue OK
Hello, Application Version: v1 ; Color: blue OK
Hello, Application Version: v1 ; Color: blue OK
...
```

Inspect the `frontend` Deployment to see the image and update strategy:

```bash theme={null}
controlplane ~ » k describe deploy frontend
Name:                   frontend
Namespace:              default
CreationTimestamp:      Sat, 16 Apr 2022 20:35:48 +0000
Labels:                 <none>
Annotations:            deployment.kubernetes.io/revision: 1
Selector:               name=webapp
Replicas:               4 desired | 4 updated | 4 total | 4 available | 0 unavailable
StrategyType:           RollingUpdate
MinReadySeconds:        20
RollingUpdateStrategy:  25% max unavailable, 25% max surge
Pod Template:
  Labels:       name=webapp
  Containers:
    simple-webapp:
      Image:      kodekloud/webapp-color:v1
      Port:       8080/TCP
      Host Port:  0/TCP
      Environment: <none>
      Mounts:     <none>
  Volumes:      <none>
Conditions:
  Type           Status  Reason
  ----           ------  ------
  Available      True    MinimumReplicasAvailable
  Progressing    True    NewReplicaSetAvailable
OldReplicaSets: <none>
NewReplicaSet: frontend-5c74c57d95 (4/4 replicas created)
Events:
  Type    Reason              Age   From                   Message
  ----    ------              ---   ----                   -------
  Normal  ScalingReplicaSet   3m4s  deployment-controller   Scaled up replica set frontend-5c74c57d95 to 4
```

Key points from the Deployment:

* Container image: `kodekloud/webapp-color:v1`
* Update strategy: `RollingUpdate` with `25% maxUnavailable` and `25% maxSurge`
* With 4 replicas and `maxUnavailable: 25%`, at most 1 pod (25% of 4) may be taken down at a time during a rolling update.

## Perform a rolling update to `v2`

Update the Deployment's image (this updates the pod template and triggers a rolling update):

```bash theme={null}
controlplane ~ ➜ k set image deploy frontend simple-webapp=kodekloud/webapp-color:v2
deployment.apps/frontend image updated
```

As the Deployment updates, its revision increments and the controller gradually replaces old pods with new ones according to the `RollingUpdate` policy:

```bash theme={null}
controlplane ~ ➜ k describe deploy frontend
Name:                   frontend
Namespace:              default
Annotations:            deployment.kubernetes.io/revision: 2
Selector:               name=webapp
Replicas:               4 desired | 2 updated | 5 total | 3 available | 2 unavailable
StrategyType:           RollingUpdate
MinReadySeconds:        20
RollingUpdateStrategy:  25% max unavailable, 25% max surge
Pod Template:
  Labels:       name=webapp
  Containers:
    simple-webapp:
      Image:      kodekloud/webapp-color:v2
      Port:       8080/TCP
      Host Port:  0/TCP
Conditions:
  Available      True    MinimumReplicasAvailable
  Progressing    True    ReplicaSetUpdated
OldReplicaSets:  frontend-5c74c57d95 (3/3 replicas created)
NewReplicaSet:   frontend-d495f944b (2/2 replicas created)
Events:
  Normal  ScalingReplicaSet  5m47s  deployment-controller  Scaled up replica set frontend-5c74c57d95 to 4
  Normal  ScalingReplicaSet  6s     deployment-controller  Scaled up replica set frontend-d495f944b to 1
  Normal  ScalingReplicaSet  6s     deployment-controller  Scaled down replica set frontend-5c74c57d95 to 3
  Normal  ScalingReplicaSet  5s     deployment-controller  Scaled up replica set frontend-d495f944b to 2
```

While the rolling update is in progress, run `curl-test.sh` to observe live traffic handling. You will typically see interleaved responses from `v1` and `v2` (blue and green):

```bash theme={null}
Hello, Application Version: v1 ; Color: blue OK
Hello, Application Version: v2 ; Color: green OK
Hello, Application Version: v1 ; Color: blue OK
Hello, Application Version: v2 ; Color: green OK
Hello, Application Version: v2 ; Color: green OK
Hello, Application Version: v2 ; Color: green OK
...
```

This interleaving shows rolling updates replace pods gradually while the Service continues routing traffic.

## Switching the Deployment strategy to Recreate

If you change the Deployment `spec.strategy.type` from `RollingUpdate` to `Recreate`, Kubernetes will terminate all existing pods before creating new ones. Edit the Deployment (for example, `kubectl edit deployment frontend`) and set `type: Recreate`. Example fragment:

```yaml theme={null}
apiVersion: apps/v1
kind: Deployment
metadata:
  name: frontend
  namespace: default
spec:
  minReadySeconds: 20
  replicas: 4
  selector:
    matchLabels:
      name: webapp
  strategy:
    rollingUpdate:
      maxSurge: 25%
      maxUnavailable: 25%
    type: Recreate
  template:
    metadata:
      labels:
        name: webapp
    spec:
      containers:
      - image: kodekloud/webapp-color:v2
        imagePullPolicy: IfNotPresent
        name: simple-webapp
        ports:
        - containerPort: 8080
```

Verify the strategy is now `Recreate`:

```bash theme={null}
controlplane ~ ➜ k describe deploy frontend
Name:                   frontend
Namespace:              default
StrategyType:           Recreate
MinReadySeconds:        20
Pod Template:
  Labels:       name=webapp
  Containers:
    simple-webapp:
      Image:      kodekloud/webapp-color:v2
      Port:       8080/TCP
Conditions:
  Available      True    MinimumReplicasAvailable
  Progressing    True    NewReplicaSetAvailable
OldReplicaSets:  <none>
NewReplicaSet:   frontend-d495f944b (4/4 replicas created)
```

## Perform a recreate-style update to `v3`

Now update the image to `v3`. With `Recreate`, Kubernetes will terminate all older pods first and then create the new set:

```bash theme={null}
controlplane ~ ➜ k set image deploy frontend simple-webapp=kodekloud/webapp-color:v3
deployment.apps/frontend image updated
```

While the controller is terminating the old pods and before the new ones become ready, you may observe failed requests (e.g., HTTP 502 Bad Gateway from the ingress or load balancer) because no backend pods are available.

Example of a temporary ingress failure during the recreate transition:

```text theme={null}
502 Bad Gateway
nginx/1.21.1
```

When the new pods are ready, the curl test will show the app serving `v3` (red):

```bash theme={null}
Hello, Application Version: v3 ; Color: red OK
Hello, Application Version: v3 ; Color: red OK
Hello, Application Version: v3 ; Color: red OK
...
```

Recreate can cause downtime: all old pods are terminated before new pods are available. Avoid using `Recreate` if you require zero-downtime deployments, unless you have downstream buffering/load-balancing that can handle the outage.

## Comparison: RollingUpdate vs Recreate

| Strategy | Behavior | Pros | Cons |
| - | - | - | - |
| RollingUpdate (default) | Replaces pods incrementally, honoring `maxUnavailable` and `maxSurge` | Minimal downtime; continuous serving of traffic | Longer time to fully update all pods |
| Recreate | Terminates all existing pods first, then creates new ones | Simpler lifecycle; sometimes required for certain stateful or incompatible changes | Causes downtime while no pods are available |

## Useful commands reference

| Purpose | Command |
| - | - |
| Update Deployment image (triggers rollout) | `k set image deploy frontend simple-webapp=kodekloud/webapp-color:v2` |
| Inspect Deployment details and strategy | `k describe deploy frontend` |
| List pods | `k get pod` |
| Simulate traffic (example script) | `./curl-test.sh` |

## Summary

* RollingUpdate upgrades pods a few at a time, following `maxUnavailable` and `maxSurge`, to minimize downtime.
* With 4 replicas and `maxUnavailable: 25%`, only 1 pod can be unavailable at a time during a rolling update.
* Recreate terminates all old pods before creating new ones and can cause a service outage during the update.
* Use `kubectl set image` to change a Deployment's image and `kubectl describe deploy <name>` to inspect the current strategy and pod template.

## Further reading

* [Kubernetes Deployments](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
* [kubectl set image documentation](https://kubernetes.io/docs/reference/generated/kubectl/kubectl-commands#set)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/2ddcf79b-abb0-4aeb-ad0c-3d54c7b4fc64/lesson/a73aaa09-bd4b-42b2-94cb-313dbb941bd4)
