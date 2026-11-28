# Imperative vs Declarative

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Imperative-vs-Declarative/page.md

> Comparison of imperative and declarative approaches for managing infrastructure and Kubernetes objects, highlighting workflows, kubectl commands, manifests, and when to use each

In this lesson we compare two common approaches for managing infrastructure and Kubernetes objects: the imperative style (telling the system how to perform actions step-by-step) and the declarative style (declaring the desired end state and letting the system converge to it). Both approaches are useful — knowing when to use each is key for efficient, auditable, and reproducible cluster operations.

Imagine you need to visit a friend's house.

* In the past you might hire a taxi and give the driver explicit turn-by-turn directions (turn right on Street A, left on Street C…). This is the imperative approach: you specify each step.
* Today, with a rideshare app you simply set the destination and let the system compute the route for you. This is declarative: you state the desired end state (arrive at Tom’s house) and let the controller handle the steps.

![An infographic comparing "Imperative" and "Declarative" navigation: the top panel shows a step-by-step route with numbered turn markers along Streets A–D, plus a walking person, taxi and house icons; the bottom panel shows a simplified declarative route pointing to the house.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Imperative-vs-Declarative/imperative-vs-declarative-navigation.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=d94cb5336f58c9224b5aadb5d847fb9f)

## What this means for infrastructure-as-code

* Imperative: you run commands that perform a sequence of actions (create VM → install nginx → configure → start). Good for quick changes or one-off tasks.
* Declarative: you describe the desired final state (a VM named `web-server` running `nginx:1.18` on port `8080` serving files from `/var/www/nginx`, pulling code from a Git repo). Automation tools reconcile the live state to that declared state.

Example (informal declarative description):

```yaml theme={null}
# Declarative description (example)
VM Name: web-server
Package: nginx:1.18
Port: 8080
Path: /var/www/nginx
Code: GIT Repo - X
```

Tools:

* Declarative-first tools: Terraform, Puppet (common for IaC and orchestration).
* Flexible tools: Ansible and Chef can be used imperatively or declaratively depending on how you author playbooks/recipes.

A properly implemented declarative controller applies only the minimal set of changes needed when the desired state is updated.

## Imperative vs Declarative in Kubernetes

Imperative workflows in Kubernetes are typically executed with `kubectl` commands that create, modify, or delete objects directly. These are fast and convenient for ad-hoc tasks (especially during time-limited lab or exam scenarios) but are ephemeral unless you capture them in source control.

Common imperative `kubectl` commands:

| Command | Purpose |
| -: | - |
| `kubectl run --image=nginx nginx` | Create a Pod (quick run) |
| `kubectl create deployment --image=nginx nginx` | Create a Deployment |
| `kubectl expose deployment nginx --port=80` | Create a Service to expose a Deployment |
| `kubectl edit deployment nginx` | Edit a live deployment resource in your editor |
| `kubectl scale deployment nginx --replicas=5` | Scale a deployment |
| `kubectl set image deployment nginx nginx=nginx:1.18` | Update images imperatively |
| `kubectl replace -f nginx.yaml` | Replace an object from a manifest file |
| `kubectl delete -f nginx.yaml` | Delete objects defined in a manifest |

Notes about the imperative approach:

* Fast for simple tasks and quick experimentation.
* Not ideal for complex configurations (multi-container pods, many env variables, advanced volumes).
* Commands are ephemeral (only in shell history) and harder to track across teams.

## Using object configuration files (manifests)

Storing object definitions in YAML manifests and applying them is a declarative workflow. Manifests are stored in source control, enabling auditability, code review, and repeatable deployments.

Example: a local manifest to create a Pod:

```yaml theme={null}
# nginx.yaml (local manifest)
apiVersion: v1
kind: Pod
metadata:
  name: myapp-pod
  labels:
    app: myapp
    type: front-end
spec:
  containers:
    - name: nginx-container
      image: nginx
```

Create the object from the manifest:

```bash theme={null}
kubectl create -f nginx.yaml
```

### Editing live objects with kubectl edit

`kubectl edit` opens the server-side resource in your configured editor. It shows the current, live representation of the object (including runtime `status` and other server-managed fields). Remember: edits made this way update the live object but do not automatically update your local manifest.

Example server-side view after `kubectl edit pod myapp-pod`:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: myapp-pod
  labels:
    app: myapp
    type: front-end
spec:
  containers:
    - name: nginx-container
      image: nginx:1.18
status:
  conditions:
    - lastProbeTime: null
      status: "True"
      type: Initialized
```

Changes made with `kubectl edit` modify the live object but are not recorded in your local manifest. If you later apply the original manifest (which still has the old values), those live edits can be overwritten. Always update your repository/manifests after making live edits you want to keep.

### Replace or apply via manifest

A safer, auditable pattern is to update the local manifest and then use either `kubectl replace -f nginx.yaml` or `kubectl apply -f nginx.yaml`. This ensures changes are recorded in source control and can be tracked or rolled back.

Declarative workflow with `kubectl apply`

* `kubectl apply` reads your local desired state, compares it to the server-side state, and performs the minimal changes necessary.
* If the resource doesn’t exist, `apply` will create it; if it does, `apply` will patch/update it.

Examples:

```bash theme={null}
# Apply a single file
kubectl apply -f nginx.yaml

# Apply all manifests in a directory
kubectl apply -f /path/to/config-files
```

If you change `image: nginx` → `image: nginx:1.18` in your local manifest and run `kubectl apply -f nginx.yaml`, the cluster updates to match the manifest, with `kubectl` handling existence checks and diffs.

Use YAML manifests and `kubectl apply` for repeatable, version-controlled, and team-friendly workflows. Use imperative commands for quick, ad-hoc tasks or during time-boxed exercises (e.g., practice labs or exam questions).

## Quick comparison

| Aspect | Imperative | Declarative |
| - | - | - |
| How you operate | Run commands that perform actions | Declare desired state in files |
| Best for | Quick tasks, one-off changes, exam shortcuts | Long-lived infrastructure, team workflows, CI/CD |
| Auditability | Low unless you capture commands | High (manifests in source control) |
| Tools / examples | `kubectl run`, `kubectl create`, `kubectl edit` | `kubectl apply`, Terraform, Puppet |
| Reconciliation | Manual | Controllers converge cluster state to desired state |

## Common exam tips

* For short, simple tasks (create a Pod or Deployment quickly), imperative commands like `kubectl run`, `kubectl create deployment`, and `kubectl expose` can save time.
* Use `kubectl edit` for quick live edits, but remember to update your local manifest or repository afterward.
* For complex or long-term work — multi-container pods, many env vars, config maps, secrets, volumes — author YAML manifests and use `kubectl apply -f` so changes are version-controlled and repeatable.
* Practice both workflows so you can pick the most efficient method under exam time pressure.

For more details, see the official Kubernetes documentation:

* [Manage Kubernetes Objects](https://kubernetes.io/docs/tasks/manage-kubernetes-objects/)
* [kubectl reference](https://kubernetes.io/docs/reference/kubectl/)

![A screenshot of a documentation webpage titled "Manage Kubernetes Objects" showing a left sidebar menu and a list of links about declarative and imperative management of Kubernetes API objects.](https://mintcdn.com/kodekloud-c4ac6d9a/-XczbL3T0rqckZCZ/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Imperative-vs-Declarative/manage-kubernetes-objects-docs.jpg?fit=max\&auto=format\&n=-XczbL3T0rqckZCZ\&q=85\&s=35e8c1f3102ce9a2afd1be712db799e5)

When practicing, try solving lab questions using imperative commands for quick tasks and manifests plus `kubectl apply` for longer-lived or more complex changes—this combination mirrors real-world workflows and helps you develop both speed and reproducibility.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/b369ac60-39bf-449d-953d-8e05448c8d7e)
