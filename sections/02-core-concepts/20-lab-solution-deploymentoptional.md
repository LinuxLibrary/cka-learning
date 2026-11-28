# Lab Solution Deploymentoptional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Lab-Solution-Deploymentoptional/page.md

> Lab teaching Kubernetes Deployments, ReplicaSets, and Pods; inspecting resources, troubleshooting image pull failures, and creating deployments from manifests and kubectl

In this lab you will learn how Kubernetes Deployments create ReplicaSets and Pods, how to inspect cluster objects, how to troubleshoot an image-pull failure, and how to create Deployments both from a manifest and with `kubectl create`.

Prerequisites

* A Kubernetes cluster (e.g., kind, Minikube, or a hosted cluster) and `kubectl` configured to talk to it.
* Basic familiarity with `kubectl` commands.

Objectives

* Confirm cluster initial state (no resources in default namespace).
* Create a Deployment and observe the ReplicaSet and Pods it creates.
* Troubleshoot an `ImagePullBackOff` caused by an invalid image name.
* Fix a manifest and create a Deployment from a file.
* Create a Deployment with `kubectl create deployment`.

Quick reference links

* Kubernetes Deployments: [https://kubernetes.io/docs/concepts/workloads/controllers/deployment/](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
* kubectl cheat sheet: [https://kubernetes.io/docs/reference/kubectl/cheatsheet/](https://kubernetes.io/docs/reference/kubectl/cheatsheet/)

Initial state — check how many Pods, ReplicaSets, and Deployments exist

* Question: How many Pods exist on the system?

Run:

```bash theme={null}
kubectl get pods
```

Expected output (empty cluster / default namespace):

```text theme={null}
No resources found in default namespace.
```

* Question: How many ReplicaSets exist?

Run:

```bash theme={null}
kubectl get rs
```

Expected output:

```text theme={null}
No resources found in default namespace.
```

* Question: How many Deployments exist?

Run:

```bash theme={null}
kubectl get deployments
```

Expected output:

```text theme={null}
No resources found in default namespace.
```

This confirms the environment is clean: no Pods, ReplicaSets, or Deployments in the default namespace.

Create a Deployment (observe changes)

* After creating a Deployment (the exercise creates a Deployment named `frontend-deployment`), re-check Deployments, ReplicaSets, and Pods.

Run:

```bash theme={null}
kubectl get deployments
```

Example output shortly after creation (deployment still coming up):

```text theme={null}
NAME                  READY   UP-TO-DATE   AVAILABLE   AGE
frontend-deployment   0/4     4            0           10s
```

Check ReplicaSets:

```bash theme={null}
kubectl get rs
```

Example output (Deployment created a ReplicaSet):

```text theme={null}
NAME                             DESIRED   CURRENT   READY   AGE
frontend-deployment-7fd8cdb696   4         4         0       35s
```

Check Pods:

```bash theme={null}
kubectl get pods
```

Example output (pods exist but are not ready due to image pull problems):

```text theme={null}
NAME                                           READY   STATUS             RESTARTS   AGE
frontend-deployment-7fd8cdb696-stmbx           0/1     ImagePullBackOff   0          59s
frontend-deployment-7fd8cdb696-2z6wc           0/1     ErrImagePull       0          59s
frontend-deployment-7fd8cdb696-jgcbx           0/1     ErrImagePull       0          59s
frontend-deployment-7fd8cdb696-jbr44           0/1     ErrImagePull       0          59s
```

* Question: Out of the existing Pods, how many are ready?

Answer: 0 out of 4 pods are ready (see the `READY` column above).

Troubleshoot one Pod to find the image used

* Describe one of the Pods to see the container image and error reason:

```bash theme={null}
kubectl describe pod frontend-deployment-7fd8cdb696-stmbx
```

Relevant excerpt from the describe output:

```text theme={null}
Name:           frontend-deployment-7fd8cdb696-stmbx
Namespace:      default
Node:           controlplane/172.25.0.4
Start Time:     Fri, 15 Apr 2022 19:14:37 +0000
Labels:         name=busybox-pod
                pod-template-hash=7fd8cdb696

Status:         Pending
IP:             10.42.0.10
Controlled By:  ReplicaSet/frontend-deployment-7fd8cdb696

Containers:
  busybox-container:
    Container ID:
    Image:        busybox888
    Image ID:     <none>
    Command:
      sh
      -c
      echo Hello Kubernetes! && sleep 3600
    State:        Waiting
      Reason:     ErrImagePull
    Ready:        False
    Restart Count: 0
```

From this output we see the container image is `busybox888`. The container is in `ErrImagePull` / `ImagePullBackOff` because that image name does not exist (or cannot be pulled). That explains why none of the pods are ready.

When creating manifests, ensure `kind` values are correctly capitalized (for example, `kind: Deployment`). Also verify `apiVersion` is appropriate for the kind.

If you see `ErrImagePull` or `ImagePullBackOff`, confirm the image name and tag are correct and that the image is accessible from your cluster (e.g., public Docker Hub, private registry with proper credentials).

Fix the manifest and create the Deployment from a file

* The provided manifest `deployment-definition-1.yaml` should use a correct `apiVersion` and a properly capitalized `kind`. A corrected example manifest (that uses the same `busybox888` image as in the exercise) looks like:

```yaml theme={null}
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: deployment-1
spec:
  replicas: 2
  selector:
    matchLabels:
      name: busybox-pod
  template:
    metadata:
      labels:
        name: busybox-pod
    spec:
      containers:
      - name: busybox-container
        image: busybox888
        command:
        - sh
        - "-c"
        - echo Hello Kubernetes! && sleep 3600
```

After fixing the manifest, create the Deployment:

```bash theme={null}
kubectl create -f deployment-definition-1.yaml
```

If `kind` and `apiVersion` are correct, the resource will be created successfully. Use `kubectl get deploy` and `kubectl get pods` to confirm status and troubleshoot further if pods are not ready.

Create a new Deployment using `kubectl create deployment`

* Next task: create a Deployment named `httpd-frontend` with 3 replicas using the `httpd` image. Use `kubectl create deployment` with `--image` and `--replicas`.

Run:

```bash theme={null}
kubectl create deployment httpd-frontend --image=httpd:2.4-alpine --replicas=3
```

Expected confirmation:

```text theme={null}
deployment.apps/httpd-frontend created
```

Verify the Deployment and Pods reach the Ready state:

```bash theme={null}
kubectl get deploy
```

Example output shortly after creation (may initially show 0/3):

```text theme={null}
NAME                      READY   UP-TO-DATE   AVAILABLE   AGE
frontend-deployment       0/4     4            0           5m58s
deployment-1              0/2     2            0           96s
httpd-frontend            0/3     3            0           6s
```

Wait a few seconds and check again; the `httpd-frontend` Deployment should become ready once pods pull the image successfully and pass readiness checks:

```bash theme={null}
kubectl get deploy
```

Example final state after pods become Ready:

```text theme={null}
NAME                      READY   UP-TO-DATE   AVAILABLE   AGE
frontend-deployment       0/4     4            0           6m
deployment-1              0/2     2            0           2m
httpd-frontend            3/3     3            3           30s
```

This verifies the new `httpd-frontend` Deployment has 3 ready replicas.

Commands summary

| Task | Command / Notes |
| - | - |
| List Pods | `kubectl get pods` |
| List ReplicaSets | `kubectl get rs` |
| List Deployments | `kubectl get deployments` |
| Describe a Pod | `kubectl describe pod <pod-name>` |
| Create from file | `kubectl create -f deployment-definition-1.yaml` |
| Create deployment (imperative) | `kubectl create deployment httpd-frontend --image=httpd:2.4-alpine --replicas=3` |

Wrap-up

* A Deployment creates a ReplicaSet which in turn manages Pods.
* Use `kubectl get` and `kubectl describe` to inspect resource status and to identify `ErrImagePull` / `ImagePullBackOff` issues.
* Manifest errors (for example, wrong case in `kind`) lead to API errors when creating resources—ensure `apiVersion` and `kind` are correct.
* You practiced creating a Deployment from a manifest and with `kubectl create deployment`, and verified Pod readiness.

Further reading

* Kubernetes Deployments: [https://kubernetes.io/docs/concepts/workloads/controllers/deployment/](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
* Troubleshooting: [https://kubernetes.io/docs/tasks/debug-application-cluster/debug-application/](https://kubernetes.io/docs/tasks/debug-application-cluster/debug-application/)
* kubectl reference: [https://kubernetes.io/docs/reference/kubectl/overview/](https://kubernetes.io/docs/reference/kubectl/overview/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/bab0855f-cbd7-4a57-909b-a19dec777eba)
