# Deployments

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Deployments/page.md

> Overview of Kubernetes Deployments managing ReplicaSets and Pods, enabling declarative scaling, rolling updates, rollbacks, and pause resume via Deployment manifests and kubectl commands

In this lesson we cover Kubernetes Deployments — the higher-level API for running applications in production. Deployments manage ReplicaSets, which in turn manage Pods, and provide the following production-ready features:

* Multiple instances of a service for availability and load distribution.
* Declarative, seamless updates (rolling updates) so not all Pods are replaced at once.
* Easy rollbacks to previous revisions when a rollout fails.
* Pause/resume support to batch multiple changes (e.g., image update, scaling, resource adjustments) into a single rollout.

Kubernetes Deployments sit above ReplicaSets: a Deployment creates and manages a ReplicaSet, and that ReplicaSet manages Pods. Together they give you declarative updates, controlled rollouts, rollbacks, and pause/resume behavior.

![A stylized diagram of a Kubernetes Deployment and ReplicaSet showing a cloud with two container versions (v1 and v2) above and a ReplicaSet managing multiple pods below. Each pod displays a Python logo and there are icons representing deployment/rollout actions.](https://mintcdn.com/kodekloud-c4ac6d9a/-XczbL3T0rqckZCZ/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Deployments/kubernetes-deployment-replicaset-python-pods-rollout.jpg?fit=max\&auto=format\&n=-XczbL3T0rqckZCZ\&q=85\&s=11f9ec3ddb6b13f090d8a039fb1014a8)

Key configuration points for a Deployment manifest:

* `spec.replicas` — declares how many Pod replicas you want.
* `spec.selector.matchLabels` — must match the labels in `spec.template.metadata.labels`. This selector tells the Deployment which Pods belong to it and is required for apps/v1 Deployments.

Minimal Deployment manifest example:

```yaml theme={null}
apiVersion: apps/v1
kind: Deployment
metadata:
  name: myapp-deployment
  labels:
    app: myapp
    type: front-end
spec:
  replicas: 3
  selector:
    matchLabels:
      app: myapp
      type: front-end
  template:
    metadata:
      labels:
        app: myapp
        type: front-end
    spec:
      containers:
        - name: nginx-container
          image: nginx:latest
```

Create the Deployment:

```bash theme={null}
kubectl create -f deployment-definition.yml
# deployment "myapp-deployment" created
```

Verify the Deployment, its ReplicaSet, and Pods:

```bash theme={null}
kubectl get deployments
# NAME                READY   UP-TO-DATE   AVAILABLE   AGE
kubectl get replicasets
# NAME                          DESIRED   CURRENT   READY   AGE
kubectl get pods
# NAME                                     READY   STATUS    RESTARTS   AGE
# myapp-deployment-6795844b58-5rbj1        1/1     Running   0          2m
# myapp-deployment-6795844b58-h4w55        1/1     Running   0          2m
# myapp-deployment-6795844b58-lfjhw        1/1     Running   0          2m
```

Always ensure `spec.selector.matchLabels` matches the labels on `spec.template.metadata.labels`. If they don't match, the Deployment cannot correctly identify and manage its Pods.

To list all objects in the current namespace at once:

```bash theme={null}
kubectl get all
# Lists Deployments, ReplicaSets, Pods, Services, etc., for the namespace
```

Common Deployment operations and commands:

| Operation | Description | Example |
| - | - | - |
| Create | Create from a YAML file | `kubectl create -f deployment-definition.yml` |
| Update image (rolling update) | Update container image, triggers a rollout | `kubectl set image deployment/myapp-deployment nginx-container=nginx:1.21` |
| Check rollout status | Watch rollout progress | `kubectl rollout status deployment/myapp-deployment` |
| Rollback | Revert to previous revision | `kubectl rollout undo deployment/myapp-deployment` |
| Pause/resume rollout | Pause to batch changes, then resume | `kubectl rollout pause deployment/myapp-deployment`  `kubectl rollout resume deployment/myapp-deployment` |
| Scale | Change replica count | `kubectl scale deployment/myapp-deployment --replicas=5` |

For more details on strategies and rollout behavior, see the Kubernetes documentation on Deployments and rolling updates:

* [Kubernetes Deployments (concepts)](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
* [kubectl cheat sheet](https://kubernetes.io/docs/reference/kubectl/cheatsheet/)

We will next cover how to perform rolling updates (change the image in the Deployment), how to roll back to previous revisions, and how to pause/resume rollouts to group multiple changes together.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/5f6448e3-51e0-41c1-8abb-865cbdbc611d)
