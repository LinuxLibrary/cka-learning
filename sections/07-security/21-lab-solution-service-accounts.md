# Lab Solution Service Accounts

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Security/Lab-Solution-Service-Accounts/page.md

> Guide to diagnosing and fixing Kubernetes ServiceAccount RBAC issues by creating a dedicated ServiceAccount, granting pod-read permissions, testing with a token, and updating the Deployment to auto-mount credentials.

In this lab we inspect ServiceAccounts and resolve a permission issue so a dashboard application can query the Kubernetes API. Follow the numbered steps below to diagnose the problem, create a dedicated ServiceAccount with the required RBAC, validate access with a token, and update the Deployment so pods automatically mount the correct credentials.

Quick reference — common commands used in this exercise:

| Purpose | Command |
| - | - |
| List ServiceAccounts in `default` | `kubectl get serviceaccounts -n default` |
| Describe a ServiceAccount | `kubectl describe serviceaccount default -n default` |
| List Deployments | `kubectl get deployments -n default` |
| Describe a Deployment | `kubectl describe deployment web-dashboard -n default` |
| List pods by label | `kubectl get pods -n default -l name=web-dashboard` |
| Describe a pod | `kubectl describe pod <pod-name> -n default` |
| Create a ServiceAccount | `kubectl create serviceaccount dashboard-sa -n default` |
| Create a projected token for a SA | `kubectl create token dashboard-sa -n default` |
| Export a deployment YAML | `kubectl get deployment web-dashboard -n default -o yaml > dashboard.yaml` |
| Apply an updated manifest | `kubectl apply -f dashboard.yaml` |

For additional context on RBAC and ServiceAccounts see:

* [Kubernetes Service Accounts](https://kubernetes.io/docs/tasks/configure-pod-container/configure-service-account/)
* [Kubernetes RBAC](https://kubernetes.io/docs/reference/access-authn-authz/rbac/)

***

## 1) How many ServiceAccounts exist in the `default` namespace?

Run:

```bash theme={null}
kubectl get serviceaccounts -n default
```

Example output:

```console theme={null}
NAME      SECRETS   AGE
default   1         10d
dev       1         2d
```

Interpretation: There are two ServiceAccounts in the `default` namespace: `default` and `dev`.

***

## 2) What is the secret token used by the `default` ServiceAccount?

Describe the `default` ServiceAccount:

```bash theme={null}
kubectl describe serviceaccount default -n default
```

Look under `Tokens:` in the output. In this environment the `Tokens:` field shows `None`, which indicates there is no separate legacy Secret object listed for that ServiceAccount. Modern Kubernetes clusters use projected service account tokens (mounted into pods by the kubelet) instead of Secret-based tokens, so you may see a projected token volume instead of a Secrets entry.

***

## 3) Inspect the dashboard Deployment — what image is used?

List deployments and inspect the dashboard deployment:

```bash theme={null}
kubectl get deployments -n default
kubectl describe deployment web-dashboard -n default
```

Relevant portion (trimmed from the `describe` output):

```console theme={null}
Pod Template:
  Labels: name=web-dashboard
  Containers:
    web-dashboard:
      Image: gcr.io/kodekloud/customimage/my-kubernetes-dashboard
      Port:  8080/TCP
      Environment:
        PYTHONUNBUFFERED: 1
```

Conclusion: The `web-dashboard` Deployment uses the image `gcr.io/kodekloud/customimage/my-kubernetes-dashboard`.

***

## 4) The dashboard UI shows a permission error when trying to list pods

The dashboard UI reports:

```bash theme={null}
pods is forbidden: User "system:serviceaccount:default:default" cannot list resource "pods" in API group "" in the namespace "default"
```

This indicates the dashboard app is authenticating as the `default` ServiceAccount in the `default` namespace, which lacks permission to list pods.

To confirm which account the pod uses, inspect the Deployment or Pod spec and check `serviceAccount` / `serviceAccountName`. The error message `system:serviceaccount:default:default` makes it clear the application is running as the `default` ServiceAccount.

***

## 5) Inspect the dashboard Pod — where are service account credentials mounted?

Identify the dashboard pod:

```bash theme={null}
kubectl get pods -n default -l name=web-dashboard
```

Describe the pod (use the actual pod name returned above):

```bash theme={null}
kubectl describe pod <web-dashboard-pod-name> -n default
```

Look for these fields in the `describe` output:

* `Service Account: default` (near the top)
* Under Containers → Mounts: a mount like `/var/run/secrets/kubernetes.io/serviceaccount`
* Under Volumes: a projected volume such as `kube-api-access-xxxxx` with details like `TokenExpirationSeconds`, `ConfigMapName: kube-root-ca.crt`, and `DownwardAPI`.

Example (trimmed):

```console theme={null}
Service Account:  default

Containers:
  web-dashboard:
    Mounts:
      /var/run/secrets/kubernetes.io/serviceaccount from kube-api-access-xxxxx (ro)

Volumes:
  kube-api-access-xxxxx:
    Type: Projected
    TokenExpirationSeconds: 3607
    ConfigMapName: kube-root-ca.crt
    DownwardAPI: true
```

Key point: ServiceAccount credentials are mounted inside the pod at `/var/run/secrets/kubernetes.io/serviceaccount` via a projected volume.

***

## 6) Create a new ServiceAccount for the dashboard with the appropriate access

Instead of using the cluster `default` ServiceAccount, create a dedicated ServiceAccount that will be granted the exact permissions the dashboard needs.

Create the ServiceAccount:

```bash theme={null}
kubectl create serviceaccount dashboard-sa -n default
```

In this environment the RBAC manifests already exist under `/var/rbac/` and define a Role and RoleBinding that grant `dashboard-sa` permission to read pods:

```bash theme={null}
cd /var/rbac
ls
# Output:
# dashboard-sa-role-binding.yaml  pod-reader-role.yaml
```

Apply these manifests if required (in many lab environments they may already be present). The Role should allow reading pods and the RoleBinding should bind the Role to `dashboard-sa`.

***

## 7) Create a token for `dashboard-sa` and use it in the UI

To validate the new ServiceAccount's permissions, generate a token you can paste into the dashboard login:

```bash theme={null}
kubectl create token dashboard-sa -n default
```

Example output (token truncated):

```console theme={null}
eyJhbGciOiJSUzI1NiIsImtpZCI6InU5b0pKRmthaThHcTBjZ01LRkda... (truncated)
```

Copy the token and paste it into the Kubernetes Dashboard token field, then click "Load Dashboard". If the Role/RoleBinding are correct, the dashboard will be able to list pods and other permitted resources.

![A screenshot of a "My Kubernetes Dashboard" web interface. It shows a token input and "Load Dashboard" button above a table listing one running pod (web-dashboard...) with its container count, service account, and IP.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Security/Lab-Solution-Service-Accounts/kubernetes-dashboard-token-pod-table.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=170e5d0d7ff62dd9b32ac6f562421b97)

***

## 8) Automate token mounting by updating the Deployment to use `dashboard-sa`

Manually pasting a token into the UI is useful for testing, but for production you should configure the Deployment so pods run as the `dashboard-sa` ServiceAccount. When `serviceAccountName` is set in the pod template, Kubernetes mounts the projected ServiceAccount token into the pod automatically.

Export the current Deployment YAML:

```bash theme={null}
kubectl get deployment web-dashboard -n default -o yaml > dashboard.yaml
```

Edit `dashboard.yaml` and under the pod template set `serviceAccountName` in the correct location:

```yaml theme={null}
spec:
  template:
    spec:
      serviceAccountName: dashboard-sa
```

Important: `serviceAccountName` must be nested under `spec.template.spec`, not at the top-level `spec`.

Apply the updated manifest:

```bash theme={null}
kubectl apply -f dashboard.yaml
```

Note: If the original Deployment was created with `kubectl create` rather than `kubectl apply`, applying an edited manifest may show a warning — this is expected and safe for this lab.

***

## 9) Verify pods now use `dashboard-sa` and have credentials mounted

Check the updated Deployment and pods:

```bash theme={null}
kubectl get deployment web-dashboard -n default
kubectl get pods -n default -l name=web-dashboard
kubectl describe pod <web-dashboard-pod-name> -n default
```

Confirm the following in the `describe pod` output:

* `Service Account: dashboard-sa`
* A volume mount at `/var/run/secrets/kubernetes.io/serviceaccount`
* The dashboard no longer requires manually pasted tokens — the projected token is mounted automatically and the dashboard can query the API according to the RBAC permissions granted to `dashboard-sa`.

Using `serviceAccountName` in the pod spec mounts the ServiceAccount token automatically into the pod at `/var/run/secrets/kubernetes.io/serviceaccount`. Ensure the associated Role and RoleBinding grant only the permissions the application needs (principle of least privilege).

***

Summary

* We identified that the dashboard was running with the `default` ServiceAccount and lacked permission to list pods.
* We created `dashboard-sa` and ensured it had a Role and RoleBinding granting pod read permissions.
* We validated access by creating a token and logging into the dashboard.
* We updated the Deployment to use `dashboard-sa`, so pods automatically receive the projected token and operate with the intended RBAC permissions.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/4712a5cc-72d4-45f6-be96-5e37102de2d2)
