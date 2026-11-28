# In place Resize of Pods 2025 Updates

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/In-place-Resize-of-Pods-2025-Updates/page.md

> Explanation of Kubernetes in-place Pod resizing enabling CPU and memory updates without recreating Pods, how to configure it, and its feature gate and practical limitations.

In this lesson we cover Kubernetes' in-place resizing of Pod resources — what it is, how it differs from the default behavior, how to enable and use it, and its current limitations. Understanding in-place resizing is useful before diving into higher-level tools such as the [Vertical Pod Autoscaler](https://learn.kodekloud.com/user/courses/kubernetes-autoscaling).

## Default behavior: delete-and-recreate

By default, changing resource requests or limits in a Deployment's Pod template causes Kubernetes to terminate the existing Pod and create a new one with the updated resources. This can be disruptive for stateful or long-running workloads.

Example Deployment manifest with explicit resource requests and limits:

```yaml theme={null}
apiVersion: apps/v1
kind: Deployment
metadata:
  name: my-app
spec:
  replicas: 1
  selector:
    matchLabels:
      app: my-app
  template:
    metadata:
      labels:
        app: my-app
    spec:
      containers:
      - name: my-app
        image: nginx
        resources:
          requests:
            cpu: "250m"
            memory: "256Mi"
          limits:
            cpu: "1"
            memory: "512Mi"
```

Any change to `resources.requests` or `resources.limits` in the Pod template will normally trigger a Pod replacement (delete + recreate).

## In-place resizing: what it does

In-place resizing allows certain resource fields on running containers to be changed without deleting the Pod. When supported and enabled, kubelet applies the change on the running container (or restarts only the container if required by policy) instead of recreating the entire Pod.

To control this behavior the Pod spec gains a `resizePolicy` field (when in-place scaling is available). The `resizePolicy` can be used to indicate whether changes to a specific resource require restarting the container.

Example: allow CPU changes without a container restart, but require restarts for memory changes:

```yaml theme={null}
apiVersion: apps/v1
kind: Deployment
metadata:
  name: my-app
spec:
  replicas: 1
  selector:
    matchLabels:
      app: my-app
  template:
    metadata:
      labels:
        app: my-app
    spec:
      containers:
      - name: my-app
        image: nginx
        resizePolicy:
        - resourceName: cpu
          restartPolicy: NotRequired
        - resourceName: memory
          restartPolicy: RestartContainer
        resources:
          requests:
            cpu: "250m"
            memory: "256Mi"
          limits:
            cpu: "500m"
            memory: "512Mi"
```

In the example above, CPU updates can be applied in-place (`NotRequired`) while memory updates will restart the container (`RestartContainer`).

## Enabling the feature

In-place pod vertical scaling is gated by the `InPlacePodVerticalScaling` feature gate in many Kubernetes releases. You must enable it on control-plane components (e.g., kube-apiserver) and on kubelet processes where applicable.

Example startup flag:

```bash theme={null}
# Example: enable on components via their --feature-gates flag
--feature-gates=InPlacePodVerticalScaling=true
```

Enable the `InPlacePodVerticalScaling` feature gate on both control-plane components (kube-apiserver) and kubelet processes where applicable. Exact steps depend on how your cluster is provisioned (kubeadm, managed control plane, kind, minikube, etc.).

## Updating the Pod template (example)

Once the feature gate is enabled and the `resizePolicy` allows it, patching the Deployment's Pod template can request a resource change that kubelet attempts to apply in-place.

Example patch to increase the CPU request:

```bash theme={null}
kubectl patch deployment my-app --patch '{
  "spec": {
    "template": {
      "spec": {
        "containers": [
          {
            "name": "my-app",
            "resources": {
              "requests": { "cpu": "1" }
            }
          }
        ]
      }
    }
  }
}'
```

If in-place resizing is permitted by policy and node conditions, the container's CPU can be increased without deleting the Pod. Memory changes may trigger a container restart depending on the configured `restartPolicy` and whether the new limit is feasible relative to current usage.

## How in-place resizing behaves in practice

* Only CPU and memory are supported for in-place updates.
* Pod QoS class is not changed by in-place updates (QoS remains the same).
* You cannot remove or unset previously set resource requests/limits via in-place updates.
* A requested decrease in memory that would set the limit below current usage cannot be applied until usage falls below the requested limit; the resize may remain pending.
* Init containers and ephemeral containers are not supported by the in-place resizing mechanism.

For the latest behavior and default settings in your Kubernetes version, consult the official release notes and documentation:

* [Kubernetes release notes](https://kubernetes.io/releases/)
* [Kubernetes documentation](https://kubernetes.io/docs/)

## Limitations and considerations

| Limitation | Details |
| - | - |
| Supported resources | Only `cpu` and `memory` can be resized in-place. |
| QoS class | Pod QoS class cannot be changed via in-place updates. |
| Init/ephemeral containers | Init containers and ephemeral containers are not supported. |
| Removing resources | You cannot remove previously set requests or limits with an in-place update. |
| Decreasing memory | Memory limits cannot be lowered below current usage; decreases will remain pending until feasible. |

![A dark-themed slide titled "Limitations" that lists five container resizing constraints. The points note that only CPU and memory can be changed, Pod QoS class can’t change, init/ephemeral containers can’t be resized, resource requests/limits can’t be removed once set, and memory limits can’t be lowered below current usage.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/In-place-Resize-of-Pods-2025-Updates/container-resizing-limitations.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=6ff98212e02ac3a19d8d731fd31696c2)

Important: As of current upstream support, Windows Pods are not supported for in-place resizing. Also verify whether your cluster (especially managed control planes) exposes the `InPlacePodVerticalScaling` feature gate or provides an alternative configuration mechanism.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/2ddcf79b-abb0-4aeb-ad0c-3d54c7b4fc64/lesson/d5e5b8f0-c3e0-4e88-ae16-800d6bba187f)
