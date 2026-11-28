# Pods

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Pods/page.md

> Explains Kubernetes pods, their role as the smallest deployable unit, single versus multi-container pods, shared networking and storage, lifecycle, scaling, and basic kubectl pod commands.

Before we dive into pods, make sure the following are already in place:

* Your application is built into Docker images.
* Those images are hosted in a registry (for example, [Docker Hub](https://hub.docker.com/)) so Kubernetes can pull them.
* You have a working Kubernetes cluster (single-node or multi-node).
* Cluster services are running.

Kubernetes schedules containers onto worker nodes, but it does not schedule raw containers directly. Instead, Kubernetes groups one or more containers into the smallest deployable unit called a pod.

What is a pod?

* A pod is a single instance of an application (or a logical group of tightly coupled containers).
* It is the smallest deployable object in Kubernetes.

Here’s the simplest scenario: a single-node Kubernetes cluster running one instance of an application in a single container, packaged inside a pod.

![A simple diagram of a Kubernetes cluster showing a user (icon) pointing to a Pod inside a Node. The Pod is depicted as a container (with a Python logo) within the Kubernetes Cluster boundary.](https://mintcdn.com/kodekloud-c4ac6d9a/-XczbL3T0rqckZCZ/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Pods/kubernetes-cluster-user-pointing-pod-python.jpg?fit=max\&auto=format\&n=-XczbL3T0rqckZCZ\&q=85\&s=b9f3f57399f1a92cf5b32884b5f97998)

Scaling is done by creating or deleting pods — not by adding containers to an existing pod. When user load grows, you create additional pods running the same application image. Kubernetes may place new pods on the same node or schedule them to other nodes to balance capacity.

![A schematic of a Kubernetes cluster with two nodes hosting multiple pods (shown as cards with container/Python icons). Above the cluster are user icons with arrows pointing down, indicating traffic or requests to the pods.](https://mintcdn.com/kodekloud-c4ac6d9a/-XczbL3T0rqckZCZ/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Pods/kubernetes-cluster-two-nodes-pods-requests.jpg?fit=max\&auto=format\&n=-XczbL3T0rqckZCZ\&q=85\&s=f041b5fed41e8d2695e967919488b486)

Key takeaway:

* Most pods run a single main application container.
* To scale up, create more pods; to scale down, delete pods.

When do you use multiple containers in a pod?
Although less common, pods can contain multiple containers. Multi-container pods are valuable when you need helper or sidecar containers that must share the same lifecycle, network namespace, and storage as the main application container. Typical use cases include logging, monitoring agents, data fetchers, or file processors that must run alongside each app instance.

When containers share a pod:

* They are created and terminated together.
* They share the same network namespace (can reach each other on `localhost`).
* They can mount and share the same persistent volumes.

![A slide titled "Multi-Container Pods" showing a Kubernetes node containing a pod with two side-by-side containers connected by a shared network. A callout labels them as "Helper Containers."](https://mintcdn.com/kodekloud-c4ac6d9a/-XczbL3T0rqckZCZ/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Pods/multi-container-pods-helper-containers.jpg?fit=max\&auto=format\&n=-XczbL3T0rqckZCZ\&q=85\&s=6844feb698b4e5c8fa96b3c973ec46e2)

Multi-container pods (sidecars) solve problems where multiple tightly coupled processes need to share storage, network, and lifecycle. They are useful but relatively uncommon — most pods run a single main container.

Pod characteristics at a glance:

| Characteristic | Description | Example / Note |
| - | -: | - |
| Deployable unit | Smallest object you create to run containers | Pods encapsulate one or more containers |
| Network | Containers share a network namespace | Communicate over `localhost` between containers in the same pod |
| Storage | Containers in a pod can mount the same volumes | Useful for sidecars that write/read the same files |
| Lifecycle | Containers are co-scheduled and restarted together | Pod-level restart semantics determine behavior |

If this still feels abstract, compare with plain Docker on a single host. Initially you might run only the application container:

```bash theme={null}
docker run --name app1 python-app
docker run --name app2 python-app
```

As the design evolves you may need helper containers paired with each app instance. With Docker on a host you would manually start helpers and link them to their respective app containers:

```bash theme={null}
# application instances
docker run --name app1 python-app
docker run --name app2 python-app
docker run --name app3 python-app
docker run --name app4 python-app

# helper instances, manually linked to the corresponding app
docker run --name helper1 --link app1:app helper-image
docker run --name helper2 --link app2:app helper-image
docker run --name helper3 --link app3:app helper-image
docker run --name helper4 --link app4:app helper-image
```

You would also need to manage shared volumes and keep helper lifecycles in sync with the application containers. Kubernetes pods simplify this by declaring all co-located containers in a single pod spec. Kubernetes creates them together, assigns a shared network namespace, mounts volumes, and enforces a single lifecycle.

A conceptual mapping for per-instance helpers:

```text theme={null}
App      | Helper    | Volume
-------------------------------
Python1  | App1      | Vol1
Python2  | App2      | Vol2
Python3  | App3      | Vol3
```

Even if your app uses a single container now, designing around pods makes future changes and scaling simpler. This lesson focuses primarily on single-container pods.

Deploying a pod with kubectl
You can create a simple pod directly from the command line with `kubectl run`. Depending on kubectl and cluster versions and flags, `kubectl run` may create different resource types (pod vs. deployment). To request a plain pod, set `--restart=Never`:

```bash theme={null}
kubectl run nginx --image=nginx --restart=Never
```

This tells Kubernetes to create a pod that runs the official NGINX image. Kubernetes will pull the image from Docker Hub or another configured registry if needed.

To list pods:

```bash theme={null}
kubectl get pods
```

Example session showing a pod starting and running:

```bash theme={null}
$ kubectl run nginx --image=nginx --restart=Never

$ kubectl get pods
NAME    READY   STATUS              RESTARTS   AGE
nginx   0/1     ContainerCreating   0          3s

nginx   1/1     Running             0          8s
```

Note: In newer versions of kubectl, `kubectl run` may create different resource types depending on flags. To explicitly create pods, use `kubectl run --restart=Never`, use `kubectl create` with the appropriate subcommand, or apply a declarative YAML manifest with `kubectl apply -f pod.yaml`.

What we did not cover

* We did not expose the NGINX server externally. The pod is accessible inside the cluster (or from the node depending on your cluster networking and tools such as port forwarding).
* Networking and Services that expose pods to end users will be covered in a separate lesson.

Try it

* Create a few pods with different images to observe scheduling and pod lifecycle.
* Experiment with a simple multi-container pod spec (sidecar) and observe how containers share `localhost` and volumes.
* Convert imperative `kubectl run` commands into declarative YAML manifests (`pod.yaml`) and apply them with `kubectl apply -f pod.yaml`.

Links and references

* [Kubernetes: Pods - Concepts](https://kubernetes.io/docs/concepts/workloads/pods/)
* [Kubernetes Documentation](https://kubernetes.io/docs/)
* [Docker Hub](https://hub.docker.com/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/8d6465cf-909a-4b9c-b8a9-170bf83639ea)
