# Lab Solution ReplicaSets optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Lab-Solution-ReplicaSets-optional/page.md

> Guide to troubleshooting Kubernetes ReplicaSets, checking pods, fixing image and selector errors, creating and updating ReplicaSets, and demonstrating scaling and recovery.

This guide walks through the ReplicaSet lab solution step by step. Each numbered task mirrors the lab questions and includes the commands, outputs, diagnosis, and fixes. Use this as a reference for troubleshooting ReplicaSets, image pull errors, label/selector mismatches, and scaling.

## 1) How many pods exist on the system?

Run:

```bash theme={null}
kubectl get pods
```

Output:

```text theme={null}
No resources found in default namespace.
```

Answer: 0 pods.

## 2) How many ReplicaSets exist on the system?

Run:

```bash theme={null}
kubectl get replicaset
```

Output:

```text theme={null}
No resources found in default namespace.
```

Answer: 0 ReplicaSets.

Later, a ReplicaSet is created. Re-check:

```bash theme={null}
kubectl get replicaset
```

Output:

```text theme={null}
NAME               DESIRED   CURRENT   READY   AGE
new-replica-set    4         4         0       9s
```

Describe the ReplicaSet to inspect the pod template and image:

```bash theme={null}
kubectl describe replicaset new-replica-set
```

Key excerpt from the describe output:

```text theme={null}
Name:           new-replica-set
Namespace:      default
Selector:       name=busybox-pod
Replicas:       4 current / 4 desired
Pods Status:    0 Running / 4 Waiting / 0 Succeeded / 0 Failed
Pod Template:
  Labels:       name=busybox-pod
  Containers:
    busybox-container:
      Image:      busybox777
      Command:
        sh
        -c
        echo Hello Kubernetes! && sleep 3600
Events:
  Normal   SuccessfulCreate  <timestamp>  replicaset-controller  Created pod: new-replica-set-7r2aw
  Normal   SuccessfulCreate  <timestamp>  replicaset-controller  Created pod: new-replica-set-wkzjh
  Normal   SuccessfulCreate  <timestamp>  replicaset-controller  Created pod: new-replica-set-tn2mp
  Normal   SuccessfulCreate  <timestamp>  replicaset-controller  Created pod: new-replica-set-vpkh8
```

Question: What image is used to create the pods in the new ReplicaSet?

Answer: `busybox777`.

## 3) How many pods are Ready in the new ReplicaSet?

From the describe/get output above:

* READY is 0
* Pod Status shows 0 Running / 4 Waiting

Answer: 0 pods are Ready.

Why are the pods not Ready?

Inspect one of the pods:

```bash theme={null}
kubectl describe pod new-replica-set-7r2aw
```

Relevant excerpt showing the error:

```text theme={null}
State:          Waiting
  Reason:       ImagePullBackOff
  Ready:        False
  Restart Count: 0
Events:
  Normal   Scheduled  2m23s  default-scheduler   Successfully assigned default/new-replica-set-7r2aw to controlplane
  Normal   Pulling    46s (x4 over 2m23s) kubelet  Pulling image "busybox777"
  Warning  Failed     46s (x4 over 2m22s) kubelet  Failed to pull image "busybox777": rpc error: code = Unknown desc = failed to pull and unpack image "docker.io/library/busybox777:latest": failed to resolve reference "docker.io/library/busybox777:latest": pull access denied, repository does not exist or may require authorization
  Warning  Failed     46s (x4 over 2m22s) kubelet  Error: ErrImagePull
  Warning  Failed     34s (x6 over 2m21s) kubelet  Error: ImagePullBackOff
  Normal   BackOff    23s (x7 over 2m21s) kubelet  Back-off pulling image "busybox777"
```

Cause: The image `busybox777` does not exist (or is private), so kubelet cannot pull it and containers fail to start with ImagePullBackOff.

## 4) Delete any one of the pods in the ReplicaSet and observe what happens

Delete a pod managed by the ReplicaSet:

```bash theme={null}
kubectl delete pod new-replica-set-wkzjh
```

Then check pods:

```bash theme={null}
kubectl get pods
```

Example output after delete:

```text theme={null}
NAME                         READY   STATUS         RESTARTS   AGE
new-replica-set-hcmbw        0/1     ErrImagePull   0          17s
new-replica-set-vpkh8        0/1     ErrImagePull   0          3m26s
new-replica-set-7r2aw        0/1     ErrImagePull   0          3m26s
new-replica-set-tn2mp        0/1     ErrImagePull   0          3m26s
```

Explanation: ReplicaSet enforces the desired replica count. When you delete a pod that the ReplicaSet manages, the controller creates a replacement pod to maintain the desired number of replicas.

ReplicaSet ensures that a specified number of pod replicas are running at any given time. Deleting a pod managed by a ReplicaSet causes the ReplicaSet controller to automatically create a replacement pod.

## 5) Create a ReplicaSet using the definition file at /root (fix issues if any)

List files:

```bash theme={null}
ls /root
# replicaset-definition-1.yaml   replicaset-definition-2.yaml   sample.yaml
```

Try to create the first ReplicaSet:

```bash theme={null}
kubectl create -f /root/replicaset-definition-1.yaml
```

Error:

```text theme={null}
error: unable to recognize "/root/replicaset-definition-1.yaml": no matches for kind "ReplicaSet" in version "v1"
```

Inspect the YAML:

```yaml theme={null}
apiVersion: v1
kind: ReplicaSet
metadata:
  name: replicaset-1
spec:
  replicas: 2
  selector:
    matchLabels:
      tier: frontend
  template:
    metadata:
      labels:
        tier: frontend
    spec:
      containers:
      - name: nginx
        image: nginx
```

Problem: `apiVersion: v1` is incorrect for ReplicaSet. ReplicaSet belongs to `apps/v1`.

Find correct API version:

```bash theme={null}
kubectl explain replicaset
```

Fix the YAML to:

```yaml theme={null}
apiVersion: apps/v1
kind: ReplicaSet
metadata:
  name: replicaset-1
spec:
  replicas: 2
  selector:
    matchLabels:
      tier: frontend
  template:
    metadata:
      labels:
        tier: frontend
    spec:
      containers:
      - name: nginx
        image: nginx
```

Create the corrected ReplicaSet:

```bash theme={null}
kubectl create -f /root/replicaset-definition-1.yaml
```

Output:

```text theme={null}
replicaset.apps/replicaset-1 created
```

SEO tip: ReplicaSets are part of the apps API group — use `apiVersion: apps/v1` for compatibility with modern Kubernetes versions.

## 6) Fix the issue in the second file and create the ReplicaSet

Attempt to create:

```bash theme={null}
kubectl create -f replicaset-definition-2.yaml
```

Error:

```text theme={null}
The ReplicaSet "replicaset-2" is invalid: spec.template.metadata.labels: Invalid value: map[string]string{"tier":"nginx"}: `selector` does not match template `labels`
```

Inspect the YAML:

```yaml theme={null}
apiVersion: apps/v1
kind: ReplicaSet
metadata:
  name: replicaset-2
spec:
  replicas: 2
  selector:
    matchLabels:
      tier: frontend
  template:
    metadata:
      labels:
        tier: nginx
    spec:
      containers:
      - name: nginx
        image: nginx
```

Problem: The ReplicaSet `selector` (tier: frontend) does not match the pod `template` labels (tier: nginx). ReplicaSet requires the selector to match the template labels exactly so it can manage the pods it creates.

Fix: Make the labels match the selector. For example, change the template label to `frontend`:

```yaml theme={null}
template:
  metadata:
    labels:
      tier: frontend
```

After fixing the mismatch, create the ReplicaSet:

```bash theme={null}
kubectl create -f replicaset-definition-2.yaml
```

Output:

```text theme={null}
replicaset.apps/replicaset-2 created
```

Verify ReplicaSets:

```bash theme={null}
kubectl get rs
```

Example output:

```text theme={null}
NAME               DESIRED   CURRENT   READY   AGE
new-replica-set    4         4         0       10m
replicaset-1       2         2         2       3m4s
replicaset-2       2         2         2       22s
```

Tip: Always ensure `spec.selector.matchLabels` matches `spec.template.metadata.labels`. Kubernetes will reject ReplicaSets where the selector does not cover the template labels.

## 7) Delete the two newly created ReplicaSets

Delete both ReplicaSets:

```bash theme={null}
kubectl delete rs replicaset-1
kubectl delete rs replicaset-2
```

Or delete both in one command:

```bash theme={null}
kubectl delete rs replicaset-1 replicaset-2
```

Output example:

```text theme={null}
replicaset.apps "replicaset-1" deleted
replicaset.apps "replicaset-2" deleted
```

## 8) Fix the original ReplicaSet to use the correct busybox image

We still have `new-replica-set` whose pods are failing because of the wrong image name (`busybox777`). Edit the ReplicaSet to correct the image:

```bash theme={null}
kubectl edit rs new-replica-set
```

In the editor, locate the container image and change:

```yaml theme={null}
image: busybox
```

Save and exit. This updates the ReplicaSet's pod template to refer to the correct image.

Important: Updating the ReplicaSet template does not retroactively replace existing pods. The ReplicaSet will continue reporting the current pods until they are recreated based on the new template.

Two ways to apply the updated template to running pods:

* Delete the pods managed by the ReplicaSet; the ReplicaSet controller will create replacements using the updated template.
* Delete and re-create the ReplicaSet (not recommended for live workloads).

Delete the old pods:

```bash theme={null}
kubectl delete pod new-replica-set-vpkh8 new-replica-set-tn2mp new-replica-set-7r2aw new-replica-set-hcmbw
```

Watch pods come up:

```bash theme={null}
kubectl get pods --watch
```

Expected new pod list eventually becomes:

```text theme={null}
NAME                             READY   STATUS    RESTARTS   AGE
new-replica-set-f5gth            1/1     Running   0          18s
new-replica-set-nsbgx            1/1     Running   0          18s
new-replica-set-8z7z5            1/1     Running   0          18s
new-replica-set-whhll            1/1     Running   0          18s
```

Check ReplicaSet status:

```bash theme={null}
kubectl get rs
```

Output:

```text theme={null}
NAME              DESIRED   CURRENT   READY   AGE
new-replica-set   4         4         4       15m
```

## 9) Scale the ReplicaSet up to 5 pods

Scale using kubectl:

```bash theme={null}
kubectl scale rs new-replica-set --replicas=5
```

Output:

```text theme={null}
replicaset.apps/new-replica-set scaled
```

Verify pods:

```bash theme={null}
kubectl get pods
```

You should see an additional pod:

```text theme={null}
NAME                             READY   STATUS    RESTARTS   AGE
new-replica-set-f5gth            1/1     Running   0          55s
new-replica-set-nsbgx            1/1     Running   0          55s
new-replica-set-8z7z5            1/1     Running   0          55s
new-replica-set-whhll            1/1     Running   0          55s
new-replica-set-mwpnz            1/1     Running   0          4s
```

Alternative: Edit the ReplicaSet and update `spec.replicas` manually:

```bash theme={null}
kubectl edit rs new-replica-set
# change spec.replicas: 4 -> 5
```

## 10) Scale the ReplicaSet down to 2 pods (edit method)

Edit the ReplicaSet:

```bash theme={null}
kubectl edit rs new-replica-set
```

Change:

```yaml theme={null}
spec:
  replicas: 2
```

Save and exit. The ReplicaSet controller will terminate excess pods until only two replicas remain.

Confirm:

```bash theme={null}
kubectl get rs
kubectl get pods
```

You should see the ReplicaSet reflected with `DESIRED` 2 and the pod list reduced accordingly.

***

References and further reading:

* [Kubernetes ReplicaSet documentation](https://kubernetes.io/docs/concepts/workloads/controllers/replicaset/)
* [kubectl reference](https://kubernetes.io/docs/reference/generated/kubectl/kubectl-commands)

That's it for this lab.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/b2fda7e9-2e8f-4532-8cc6-11a9d7d93ebd)
