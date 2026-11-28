# Whats Next

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Mock-Exams/Whats-Next/page.md

> Overview and instructions for KodeKloud’s Ultimate CKA Mock Exam Series, showing lab setup, multi cluster workflow, example tasks, commands, and exam time management tips.

Hello everyone — Vijay Palani from KodeKloud here. Welcome to the Ultimate CKA Mock Exam Series.

Before we begin, a quick note on prerequisites. If you're seeing this lesson, I expect you've already completed the core Certified Kubernetes Administrator (CKA) course including the included mock exams and lightning labs. If not, complete the CKA course first and then return to this mock exam series for the best results.

![A webpage for a "CKA Certification Course — Certified Kubernetes Administrator" on KodeKloud, showing the course title, description and ratings on the left. On the right is a rounded video thumbnail overlay featuring a man speaking.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Mock-Exams/Whats-Next/cka-certification-kodekloud-video-thumbnail.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=3c52e2c2e19456a8999015a108c244f6)

If you need the course, you can find it here: [Certified Kubernetes Administrator (CKA) — KodeKloud](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator).

This mock exam series is built to simulate the real CKA experience: realistic tasks, time pressure, and multiple clusters to practice on. Each mock test is intentionally challenging to improve your hands-on skills and exam readiness.

![A screenshot of an online course page titled "Certified Kubernetes Administrator – Mock Exam Series" showing a sidebar list of CKA mock exams and lesson content. On the right is a large portrait/video thumbnail of a man.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Mock-Exams/Whats-Next/cka-mock-exam-sidebar-thumbnail-man.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=a406a0df291f28f3dd07d4b4c8f59088)

Exam domains and approximate weightage

| Domain | Approx. Weight |
| - | - |
| Architecture, Installation & Maintenance | 25% |
| Workload Scheduling | 15% |
| Services & Networking | 20% |
| Storage | 10% |
| Troubleshooting | 30% |

![A man is speaking directly to the camera in a dimly lit room. To his right is a colorful donut chart graphic labeled "Troubleshooting 30%".](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Mock-Exams/Whats-Next/man-speaking-camera-donut-troubleshooting-30.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=cd8c16f8b1eec23763c3ca71e8381312)

Each mock respects these weightages so your practice is aligned with the real CKA focus. The lab environment uses multiple Kubernetes clusters (four in total). Some clusters are dedicated to specific knowledge areas to mirror the official exam layout.

![A close-up of a man speaking to the camera with a presentation slide on the right titled "Exam Cluster" listing four numbered Kubernetes cluster setups. The background includes a blurred plant and a neutral wall.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Mock-Exams/Whats-Next/man-speaking-exam-cluster-kubernetes.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=c0e3e4804046fb1cd475312a5742ed90)

By default you will start on the student node (a client shell). From there you can:

* Use `kubectl` to change contexts between clusters.
* SSH to control-plane or worker nodes when an individual task requires node-level access.

The student node is a client shell where you start. To access control-plane or worker nodes directly, use SSH as directed by individual tasks.

All right — that was a quick introduction to the Ultimate CKA Mock Exam Series.

![A split-screen shows a KodeKloud exam page on the left displaying a 95% score and completed question list, while the right side shows a webcam-style video of a man speaking.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Mock-Exams/Whats-Next/kodekloud-exam-95-webcam-man.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=c6c078e08078929e87a282925942f7c0)

Let's jump into a lab example: CKA Mock Exam 1.

Loading the lab

* Click the lab to start. Typical load time is \~30 seconds, but sometimes it may take 1–2 minutes.
* Once loaded, the question list appears (usually \~20 questions for this lab).

Example workflow for question 1
The first task in this example requires you to work in `cluster3` and decode a Secret named `beta-sec-cka14-arch` located in the `beta-ns-cka14-arch` namespace. Follow these steps:

1. Confirm which clusters are configured.
2. Switch context to `cluster3`.
3. Verify nodes in the selected cluster.
4. Inspect the Secret, decode the base64 value, and save the decoded secret to a file on the student node such as `/opt/beta-sec-cka14-arch`.

Commands to use

List configured clusters:

```bash theme={null}
kubectl config get-clusters
```

Example output (student node):

```text theme={null}
NAME
cluster3
cluster4
cluster1
cluster2
```

Switch to `cluster3`:

```bash theme={null}
kubectl config use-context cluster3
```

Confirm the nodes in the selected cluster:

```bash theme={null}
kubectl get nodes
```

Example output (when on `cluster1` context):

```text theme={null}
NAME                        STATUS   ROLES           AGE   VERSION
cluster1-controlplane       Ready    control-plane   17m   v1.24.0
cluster1-node01             Ready    <none>          16m   v1.24.0
cluster1-node02             Ready    <none>          16m   v1.24.0
```

Note: When you switch to `cluster3` you might see a single-node control plane (for example, `cluster3-controlplane`). Always set the correct context per question — many tasks will explicitly tell you which cluster to use.

Inspecting and decoding the Secret
First, list namespaces to confirm the target namespace exists:

```bash theme={null}
kubectl get ns
```

Example output:

```text theme={null}
NAME                   STATUS   AGE
default                Active   19m
kube-system            Active   19m
kube-public            Active   19m
kube-node-lease        Active   19m
beta-ns-cka14-arch     Active   2m12s
```

List Secrets in the namespace:

```bash theme={null}
kubectl get secrets -n beta-ns-cka14-arch
```

Example output:

```text theme={null}
NAME                     TYPE    DATA   AGE
beta-sec-cka14-arch      Opaque  1      2m19s
```

Retrieve the Secret YAML to view the base64-encoded value:

```bash theme={null}
kubectl get secret beta-sec-cka14-arch -n beta-ns-cka14-arch -o yaml
```

Example YAML (truncated):

```yaml theme={null}
apiVersion: v1
data:
  secret: VGhpcyBpcyB0aGUgc2VjcmV0IQo=
kind: Secret
metadata:
  name: beta-sec-cka14-arch
  namespace: beta-ns-cka14-arch
type: Opaque
```

Decode the base64 string and verify the value:

```bash theme={null}
echo 'VGhpcyBpcyB0aGUgc2VjcmV0IQo=' | base64 -d
```

Example output:

```text theme={null}
This is the secret!
```

Save the decoded value to a file on the student node:

```bash theme={null}
echo 'VGhpcyBpcyB0aGUgc2VjcmV0IQo=' | base64 -d > /opt/beta-sec-cka14-arch
```

That completes the task for question 1.

Navigating between questions and time management

* The exam interface allows scrolling between questions. Use the question list to jump back and forth.
* Each question belongs to one domain (architecture, scheduling, networking, storage, troubleshooting).
* Troubleshooting usually forms the largest share of questions (\~30%).
* Complete the exam within the allotted time. If time expires, the exam is automatically submitted and validated.
* You can manually click End Exam to finish early and trigger validation.

Manage your time carefully. If the timer hits zero the exam will be auto-submitted and validated immediately.

Working across clusters and nodes
Many questions require setting the correct `kubectl` context or using `--context` on commands. Others require SSH to control-plane or worker nodes for node-level changes.

Example — create a service account with limited permissions on `cluster1`:

```bash theme={null}
kubectl --context cluster1 create serviceaccount student -n kube-system
kubectl --context cluster1 create clusterrole student --verb=get,list,watch --resource=pods
kubectl --context cluster1 create clusterrolebinding student --clusterrole=student --serviceaccount=kube-system:student
kubectl --context cluster1 auth can-i get pods --as=system:serviceaccount:kube-system:student
```

Example output:

```text theme={null}
yes
```

Final tips

* Read each task carefully to confirm which cluster and namespace to use.
* Use `kubectl --context <context>` when working across clusters to avoid accidental changes.
* Practice common troubleshooting patterns: logs, events, describing pods, and node-level checks.
* Familiarize yourself with file locations on the student node (e.g., `/opt`) when tasks require saving outputs.

Good luck — keep practicing with these mock exams to build speed and confidence for the real CKA exam.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/d33baa6d-ccd3-410b-a20c-5d5b9c7a2114/lesson/dca9c12d-8a8b-4691-8d07-950c62a2043a)
