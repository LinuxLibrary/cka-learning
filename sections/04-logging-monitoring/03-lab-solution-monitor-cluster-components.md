# Lab Solution Monitor Cluster Components

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Logging-Monitoring/Lab-Solution-Monitor-Cluster-Components/page.md

> Guide to deploy Metrics Server in a Kubernetes lab and use kubectl top to monitor node and pod CPU and memory usage

In this lesson you'll learn how to monitor Kubernetes cluster components using the Kubernetes Metrics Server. We'll:

* Inspect running pods.
* Deploy a lab-ready Metrics Server instance from the provided repository.
* Use `kubectl top` to view node and pod resource consumption and answer a few basic monitoring questions.

Prerequisites: a working kubeconfig and cluster access where you can create cluster-scoped resources.

## 1. Inspect the currently deployed pods

Start by listing the pods to confirm the workloads we will monitor:

```bash theme={null}
root@controlplane:~# kubectl get pods
NAME       READY   STATUS    RESTARTS   AGE
elephant   1/1     Running   0          27s
lion       1/1     Running   0          27s
rabbit     1/1     Running   0          27s
```

We need the Metrics Server to collect and expose CPU and memory metrics for nodes and pods so that `kubectl top` can display them.

Do not use the lab-provided manifests as-is in production. These manifests include modifications tailored to the lab environment. Always consult the [official Metrics Server documentation](https://github.com/kubernetes-sigs/metrics-server) and adapt configuration for production deployments.

Always refer to the Metrics Server project for up-to-date guidance and production deployment options.

![A dark‑mode GitHub repository page for a "kubernetes-metrics-server" project showing a list of YAML files (metrics-server, auth-reader, etc.) and a README. The right side shows repo metadata like stars, forks, releases and contributor avatars.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Logging-Monitoring/Lab-Solution-Monitor-Cluster-Components/kubernetes-metrics-server-github-repo.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=dff7d0c9e591983028c9ee59db003021)

## 2. Clone the lab repository and create the resources

Clone the prepared repository (contains manifests adjusted for the lab) and apply all manifests in the directory:

```bash theme={null}
root@controlplane:~# git clone https://github.com/kodekloudhub/kubernetes-metrics-server.git
Cloning into 'kubernetes-metrics-server'...
remote: Enumerating objects: 24, done.
remote: Counting objects: 100% (12/12), done.
remote: Compressing objects: 100% (12/12), done.
remote: Total 24 (delta 4), reused 0 (delta 0), pack-reused 12
Unpacking objects: 100% (24/24), done.
root@controlplane:~# cd kubernetes-metrics-server
root@controlplane:~/kubernetes-metrics-server# kubectl create -f .
namespace/metrics-server created
serviceaccount/metrics-server created
clusterrole.rbac.authorization.k8s.io/system:metrics-server created
clusterrolebinding.rbac.authorization.k8s.io/system:metrics-server created
service/metrics-server created
deployment.apps/metrics-server created
```

After creating the Metrics Server objects it can take a short while for the server to start scraping metrics and for metrics to become available. Give it a minute or two and retry the `kubectl top` commands if they initially return errors.

## 3. Verify metrics with kubectl top

When the Metrics Server is ready, use the following commands to inspect node and pod resource usage.

Example output for nodes:

```bash theme={null}
root@controlplane:~/kubernetes-metrics-server# kubectl top nodes
NAME          CPU(cores)   CPU%   MEMORY(bytes)   MEMORY%
controlplane  470m         1%     1252Mi          0%
node01        57m          0%     349Mi           0%
```

Example output for pods:

```bash theme={null}
root@controlplane:~/kubernetes-metrics-server# kubectl top pods
NAME      CPU(cores)   MEMORY(bytes)
elephant  20m          32Mi
lion      1m           18Mi
rabbit    131m         252Mi
```

## 4. Answering the lab questions

Use the `kubectl top` outputs above to determine which node and pod consume the most/least resources.

| Question | Answer | Notes |
| -: | :-: | :- |
| Which node consumes the most CPU? | `controlplane` (470m) | The controlplane node is running control-plane components which increase CPU usage. |
| Which node consumes the most memory? | `controlplane` (1252Mi) | Higher memory usage corresponds to control-plane processes on that node. |
| Which pod consumes the most memory? | `rabbit` (252Mi) | `rabbit` shows the largest memory footprint among pods. |
| Which pod consumes the least CPU? | `lion` (1m) | `lion` reports the smallest CPU usage in the sample output. |

## 5. Additional references

* Kubernetes Metrics Server (project): [https://github.com/kubernetes-sigs/metrics-server](https://github.com/kubernetes-sigs/metrics-server)
* kubectl top documentation: [https://kubernetes.io/docs/reference/generated/kubectl/kubectl-commands#top](https://kubernetes.io/docs/reference/generated/kubectl/kubectl-commands#top)

This covers deploying the Metrics Server for the lab and using `kubectl top nodes` and `kubectl top pods` to identify basic resource consumption.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/67ee36bc-fea0-4136-a5a9-40754b32c5f7/lesson/fed0f5f1-ef91-46e0-9999-c3c1a6d11bce)
