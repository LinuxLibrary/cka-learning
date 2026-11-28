# Lab Solution Secrets Optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Lab-Solution-Secrets-Optional/page.md

> Step-by-step Kubernetes Secrets lab showing creating, inspecting, and injecting Secrets into a Pod to securely provide database credentials and remediation tips

This article walks through the Kubernetes Secrets lab step-by-step, explains the commands used, and shows how to inject a Secret into a Pod so an application can access database credentials securely. Follow the sequence below to reproduce the lab and understand the root cause and remediation.

## Questions 1–4: Inspecting the default namespace Secrets

Question 1 — How many Secrets exist in the `default` namespace?\
Run:

```bash theme={null}
kubectl get secrets
```

Example output:

```text theme={null}
NAME                       TYPE                                  DATA   AGE
default-token-cr4sr        kubernetes.io/service-account-token   3      7m50s
```

There is only one Secret in the `default` namespace: the service-account token.

Question 2 — What data keys are defined in the default token Secret?\
Describe the Secret:

```bash theme={null}
kubectl describe secret default-token-cr4sr
```

Example (truncated):

```text theme={null}
Name:         default-token-cr4sr
Namespace:    default
Type:         kubernetes.io/service-account-token

Data
====
ca.crt:     570 bytes
namespace:  7 bytes
token:      eyJhbGciOiJSUzI1NiIsImtpZCI6ImpEYmFt...
```

Data entries present:

* `ca.crt`
* `namespace`
* `token`

Question 3 — What is the type of the default token Secret?\
From the output above, the Secret type is:

```text theme={null}
kubernetes.io/service-account-token
```

Question 4 — Which of the following is NOT a Secret data key defined in the default token?\
Any key other than `ca.crt`, `namespace`, or `token` (for example `DB_Host`, `DB_User`, or `DB_Password`) is not present in the default token.

***

## Deploying and inspecting the sample application

This lab uses a simple application composed of:

* a `webapp` Pod (the client-facing app)
* a `mysql` Pod (the database)

First, inspect the cluster to list deployments, pods, services, and secrets:

```bash theme={null}
kubectl get deploy
kubectl get pods
kubectl get svc
kubectl get secret
```

Example output:

```text theme={null}
kubectl get deploy
No resources found in default namespace.

kubectl get pods
NAME         READY   STATUS    RESTARTS   AGE
webapp-pod   1/1     Running   0          26s
mysql        1/1     Running   0          26s

kubectl get svc
NAME            TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)           AGE
kubernetes      ClusterIP   10.43.0.1      <none>        443/TCP           10m
webapp-service  NodePort    10.43.73.93    <none>        8080:30080/TCP    40s
sql01           ClusterIP   10.43.128.20   <none>        3306/TCP          40s

kubectl get secret
NAME                 TYPE                                  DATA   AGE
default-token-cr4sr  kubernetes.io/service-account-token   3      10m
```

### Observed failure in the web application

The `webapp` initially fails because it cannot connect to MySQL. The app reports missing DB environment variables:

```text theme={null}
FAILED

Failed connecting to the MySQL database.

Environment Variables: DB_Host=Not Set; DB_Database=Not Set; DB_User=Not Set; DB_Password=Not Set; 2003: Can't connect to MySQL server on 'localhost:3306' (111 Connection refused)

From webapp-pod!
```

Root cause: the Secret containing database credentials has not been created or injected into the `webapp` Pod.

***

## Create a Secret with database credentials

We create a generic Secret named `db-secret` containing the required keys. Secret keys are case-sensitive and will be injected into the Pod environment exactly as named.

Create the Secret:

```bash theme={null}
kubectl create secret generic db-secret \
  --from-literal=DB_Host=sql01 \
  --from-literal=DB_User=root \
  --from-literal=DB_Password=password123
```

Verify creation:

```bash theme={null}
kubectl get secret
kubectl describe secret db-secret
```

Example output:

```text theme={null}
kubectl get secret
NAME                    TYPE                                  DATA   AGE
default-token-cr4sr     kubernetes.io/service-account-token   3      12m
db-secret               Opaque                                3      6s

kubectl describe secret db-secret
Name:         db-secret
Namespace:    default
Type:         Opaque

Data
====
DB_Password:  11 bytes
DB_User:      4 bytes
DB_Host:      5 bytes
```

Tip: you can also create Secrets from files with `--from-file` or provide base64-encoded values in a manifest.

***

## Consume the Secret in a Pod

A common pattern is to map all keys in a Secret into container environment variables using `envFrom` with `secretRef`. The Kubernetes docs provide an example Secret manifest and a Pod manifest that consumes it:

Example Secret (manifest form):

```yaml theme={null}
apiVersion: v1
kind: Secret
metadata:
  name: mysecret
type: Opaque
data:
  USER_NAME: YWRtaW4=
  PASSWORD: MWYyZDFiMmU2N2Rm
```

Example Pod that reads all keys as environment variables:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: secret-test-pod
spec:
  containers:
  - name: test-container
    image: k8s.gcr.io/busybox
    command: [ "/bin/sh", "-c", "env" ]
    envFrom:
    - secretRef:
        name: mysecret
  restartPolicy: Never
```

For this lab, use `envFrom` with `db-secret` so `DB_Host`, `DB_User`, and `DB_Password` become environment variables inside the `webapp` container.

Add the following snippet into the `containers:` block of the `webapp-pod` manifest:

```yaml theme={null}
envFrom:
- secretRef:
    name: db-secret
```

If you edit the live Pod using `kubectl edit pod webapp-pod`, `kubectl` will open a temporary file. After saving edits, the Pod must be replaced for the new environment variables to take effect (editing a running Pod does not update its containers in-place).

Replace the Pod (example):

```bash theme={null}
# Open an editor:
kubectl edit pod webapp-pod

# Or if you have a saved manifest file:
kubectl replace --force -f /tmp/kubectl-edit-123695794.yaml
```

Example output when replacing the Pod:

```text theme={null}
pod "webapp-pod" deleted
pod/webapp-pod replaced
```

Verify the Pod now references the Secret:

```bash theme={null}
kubectl describe pod webapp-pod
```

Relevant excerpt:

```text theme={null}
Containers:
  webapp:
    ...
    Environment Variables from:
      db-secret    Secret  Optional: false
    Environment:   <none>
```

Restarting the Pod with the Secret injected should allow the application to connect to the MySQL database. After the Pod is running, check the application UI or logs to confirm the successful connection. Note: this sample app uses environment variables only for demonstration—do not log secrets or display them in production.

Avoid printing or logging secret values. Secrets injected into environment variables or mounted as files can be exposed through logs, process listings, or debugging output. Treat them like sensitive credentials.

***

## Quick reference: common kubectl commands used in this lab

| Command | Purpose |
| -: | - |
| `kubectl get secrets` | List Secrets in the current namespace |
| `kubectl describe secret <name>` | Show metadata and data keys for a Secret |
| `kubectl create secret generic <name> --from-literal=KEY=VALUE` | Create an Opaque Secret with literal key/value pairs |
| `kubectl edit pod <pod-name>` | Edit the live Pod manifest (changes require Pod recreation to take effect) |
| `kubectl replace --force -f <file>` | Force replace a resource (useful to recreate Pods after edits) |
| `kubectl describe pod <pod-name>` | Describe a Pod and confirm resources such as envFrom secretRefs |

***

## Security considerations

![A screenshot of the Kubernetes documentation page titled "Secrets," explaining what a Secret is and showing a caution box about secrets being stored unencrypted by default and how to secure them. The page includes side navigation menus with related topics.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Lab-Solution-Secrets-Optional/kubernetes-secrets-unencrypted-warning.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=845a2d0b697ef199aa2b9c7ea633ea20)

Secrets are stored in etcd. By default they may be unencrypted at rest unless you enable encryption at rest for the API server. For production clusters, enable encryption, use RBAC to restrict access, and consider external secret stores (for example: HashiCorp Vault, AWS Secrets Manager, or cloud provider secrets solutions).

Additional reading: how Pods use Secrets and alternatives (volumes, imagePullSecrets, external stores):

![A screenshot of a Kubernetes documentation page titled "Uses for Secrets" and "Alternatives to Secrets," showing explanatory text and bullet points about how Pods use Secrets. The page includes a left navigation menu and a right-hand table of contents.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Lab-Solution-Secrets-Optional/kubernetes-secrets-uses-alternatives-pods-doc.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=10dec9d9a23d0126fe986131d56d5552)

This page explains multiple consumption methods (environment variables, projected volumes, `imagePullSecrets`) and discusses alternatives for secret management.

***

## Summary

* The `default` namespace initially contained a single Secret: the service-account token (with `ca.crt`, `namespace`, and `token` keys).
* The `webapp` failed because DB-related environment variables were not set.
* Created an Opaque Secret `db-secret` with keys `DB_Host`, `DB_User`, and `DB_Password`.
* Injected the Secret into `webapp` via `envFrom` → `secretRef`, recreated the Pod, and confirmed the app could connect to MySQL.
* In production, ensure Secrets are encrypted at rest, access is limited via RBAC, and consider external secret stores for improved security.

## Links and references

* Kubernetes Secrets docs: [https://kubernetes.io/docs/concepts/configuration/secret/](https://kubernetes.io/docs/concepts/configuration/secret/)
* Kubernetes Pods and containers: [https://kubernetes.io/docs/concepts/workloads/pods/](https://kubernetes.io/docs/concepts/workloads/pods/)
* External secret stores and best practices: see cloud provider or Vault documentation.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/2ddcf79b-abb0-4aeb-ad0c-3d54c7b4fc64/lesson/09e9ebdc-31ca-4fce-ad34-18faf698728d)
