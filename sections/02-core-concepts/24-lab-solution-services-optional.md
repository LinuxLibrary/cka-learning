# Lab Solution Services optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Lab-Solution-Services-optional/page.md

> Walkthrough solution for a Kubernetes Services lab explaining how to inspect Services, interpret key fields, and create a NodePort Service to expose a Deployment

In this lesson we'll walk through the solution for the Services lab. You'll learn how to inspect Services, interpret their fields (Type, ClusterIP, TargetPort, Endpoints), and create a NodePort Service to expose a Deployment.

## Quick answers (at a glance)

| Question | Answer |
| -: | :- |
| How many Services in the current namespace? | `1` (the default `kubernetes` service) |
| What is the default Service type? | `ClusterIP` |
| What is the `targetPort` for the `kubernetes` Service? | `6443` |
| How many labels on the `kubernetes` Service? | `2` (`component=apiserver`, `provider=kubernetes`) |
| How many Endpoints attached to the `kubernetes` Service? | `1` (endpoint: `10.53.180.9:6443`) |
| Are there any Deployments in `default`? | `1` (`simple-webapp-deployment`) |
| What image does the Deployment use? | `kodekloud/simple-webapp:red` |
| Is the web UI reachable before creating a Service? | No — no Service exposes the Deployment yet |
| How to expose the app for browser access? | Create a `NodePort` Service (example uses `nodePort: 30080`) |

***

## Inspect Services

List Services in the current namespace:

```bash theme={null}
controlplane ~ ➜ kubectl get svc
NAME        TYPE        CLUSTER-IP    EXTERNAL-IP   PORT(S)    AGE
kubernetes  ClusterIP   10.43.0.1     <none>        443/TCP    10m
```

This environment contains only the default `kubernetes` Service. The `TYPE` column shows this is a `ClusterIP` Service.

### Examine Service details

Describe the Service to see detailed fields, including `TargetPort`, labels, and Endpoints:

```bash theme={null}
controlplane ~ ➜ kubectl describe svc kubernetes
Name:                     kubernetes
Namespace:                default
Labels:                   component=apiserver
                          provider=kubernetes
Annotations:              <none>
Selector:                 <none>
Type:                     ClusterIP
IP Family Policy:         SingleStack
IP Families:              IPv4
IP:                       10.43.0.1
IPs:                      10.43.0.1
Port:                     https  443/TCP
TargetPort:               6443/TCP
Endpoints:                10.53.180.9:6443
Session Affinity:         None
Events:                   <none>
```

From the `describe` output:

* TargetPort is `6443`.
* The Service has two labels:
  * `component=apiserver`
  * `provider=kubernetes`
* Endpoints shows `10.53.180.9:6443` — a single IP:port, so the Service currently has one endpoint.

### What are Endpoints?

When a Service routes traffic to Pods, Kubernetes matches the Service `selector` to Pod labels. The collection of Pod IPs and ports identified by that selector are called Endpoints. If the selector matches multiple Pods, Endpoints will list each `IP:port`. If no Pods match, Endpoints will be empty and the Service won't forward traffic.

The following diagram illustrates a Service selecting Pods (based on labels) and creating Endpoints for them.

![A blue hand-drawn diagram showing a top triangular node with arrows pointing down to four round nodes in a row. Each round node has a small inner circle and there are handwritten labels on the right reading "app: FE" and "app: FC."](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Lab-Solution-Services-optional/handdrawn-triangle-4-circles-fe-fc.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=89ccc14ba3c1e54f71f5ee6b9e5a62d5)

Example scenarios:

* If a Service selector is incorrect (matches no Pod labels), Endpoints will be empty and the Service will not forward traffic.
* If a Pod accidentally has labels that match an existing Service, that Pod will become an endpoint for that Service.

In this environment the `kubernetes` Service has a single endpoint.

***

## Check for Deployments

List Deployments in the `default` namespace:

```bash theme={null}
controlplane ~ ➜ kubectl get deploy
NAME                         READY   UP-TO-DATE   AVAILABLE   AGE
simple-webapp-deployment     0/4     4            0           15s
```

There is one Deployment: `simple-webapp-deployment`.

Describe the Deployment to see the Pod template and image used:

```bash theme={null}
controlplane ~ ➜ kubectl describe deploy simple-webapp-deployment
Name:                   simple-webapp-deployment
Namespace:              default
CreationTimestamp:      Fri, 15 Apr 2022 20:35:47 +0000
Labels:                 <none>
Annotations:            deployment.kubernetes.io/revision: 1
Selector:               name=simple-webapp
Replicas:               4 desired | 4 updated | 4 total | 4 available | 0 unavailable
StrategyType:           RollingUpdate
MinReadySeconds:        0
RollingUpdateStrategy:  25% max unavailable, 25% max surge
Pod Template:
  Labels:  name=simple-webapp
  Containers:
    simple-webapp:
      Image:        kodekloud/simple-webapp:red
      Port:         8080/TCP
      Host Port:    0/TCP
      Environment:  <none>
      Mounts:       <none>
  Volumes:        <none>
Conditions:
  Type           Status  Reason
  Available      True    MinimumReplicasAvailable
  Progressing    True    NewReplicaSetAvailable
OldReplicaSets:  <none>
NewReplicaSet:   simple-webapp-deployment-7b59598d59 (4/4 replicas created)
Events:
  Type    Reason             Age   From                  Message
  Normal  ScalingReplicaSet  63s   deployment-controller  Scaled up replica set simple-webapp-deployment-7b59598d59 to 4
```

The Deployment's container image is `kodekloud/simple-webapp:red`.

### Is the web UI reachable?

Not yet. Attempting to access the web app UI before creating a Service results in a "Bad Gateway" or connection failure because no Service is exposing the Pods.

***

## Create a Service to expose the web application

You can create a `NodePort` Service that exposes the Deployment's Pods so the UI is reachable from a node IP and port.

Example Service manifest:

```yaml theme={null}
---
apiVersion: v1
kind: Service
metadata:
  name: webapp-service
spec:
  type: NodePort
  ports:
    - targetPort: 8080
      port: 8080
      nodePort: 30080
  selector:
    name: simple-webapp
```

Apply the Service manifest:

```bash theme={null}
controlplane ~ ➜ ls
service-definition-1.yaml

controlplane ~ ➜ cat service-definition-1.yaml
---
apiVersion: v1
kind: Service
metadata:
  name: webapp-service
spec:
  type: NodePort
  ports:
    - targetPort: 8080
      port: 8080
      nodePort: 30080
  selector:
    name: simple-webapp

controlplane ~ ➜ kubectl create -f service-definition-1.yaml
service/webapp-service created
```

After creating the Service, the web application becomes reachable via the node IP and the configured NodePort, for example: `http://<node-ip>:30080`.

Tip: if you need to test from inside the cluster, you can curl the Service ClusterIP and port or use a pod to curl the `NodePort` from another node.

***

## Generate Service YAML imperatively (dry-run)

Use `kubectl` to generate manifests without creating resources by using `--dry-run=client -o yaml`. These commands print YAML you can edit and apply:

```bash theme={null}
kubectl create service clusterip redis --tcp=6379:6379 --dry-run=client -o yaml
kubectl create service nodeport nginx --tcp=80:80 --node-port=30080 --dry-run=client -o yaml
kubectl expose pod nginx --type=NodePort --port=80 --name=nginx-service --dry-run=client -o yaml
kubectl expose pod redis --port=6379 --name=redis-service --dry-run=client -o yaml
```

These are useful for quickly scaffolding Service manifests you can customize.

If you are unsure about the fields required in a Service manifest, consult the [Kubernetes Service documentation](https://kubernetes.io/docs/concepts/services-networking/service/) for examples of ClusterIP, NodePort, and LoadBalancer Services.

## Links and references

* [Kubernetes Services (official docs)](https://kubernetes.io/docs/concepts/services-networking/service/)
* [kubectl reference](https://kubernetes.io/docs/reference/kubectl/)
* [Kubernetes Concepts: Services, Load Balancing, and Networking](https://kubernetes.io/docs/concepts/services-networking/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/ca46fc81-bc60-48ad-9590-5ae15d90954b)
