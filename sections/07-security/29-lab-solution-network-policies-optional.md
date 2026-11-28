# Lab Solution Network Policies optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Security/Lab-Solution-Network-Policies-optional/page.md

> Hands-on lab for Kubernetes NetworkPolicies that inspects cluster, analyzes payroll policy, then creates an internal-policy restricting internal pod egress to payroll and mysql

In this lab we practice Kubernetes NetworkPolicies. We'll inspect the cluster, identify existing NetworkPolicies, interpret their effect, run connectivity checks, and then create a policy that restricts egress from the `internal` pod so it can only reach the `payroll` and `mysql` pods.

Note: the examples below use the `k` alias for `kubectl`. If you don't have that alias, either set it (`alias k=kubectl`) or replace `k` with `kubectl` in the commands.

By default, pods allow all ingress and egress traffic. When a NetworkPolicy selects a pod for a particular policy type (`Ingress` or `Egress`), traffic in that direction becomes restricted: only the explicitly allowed traffic is permitted.

## 1) Inspect the cluster: pods and services

Start by listing pods in the `default` namespace:

```shell theme={null}
root@controlplane:~# k get pods
NAME       READY   STATUS    RESTARTS   AGE
external   1/1     Running   0          2m20s
internal   1/1     Running   0          2m19s
mysql      1/1     Running   0          2m19s
payroll    1/1     Running   0          2m19s
```

List services and their exposed ports:

```shell theme={null}
root@controlplane:~# k get service
NAME               TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)           AGE
db-service         ClusterIP   10.109.89.42    <none>        3306/TCP          2m42s
external-service   NodePort    10.108.170.44   <none>        8080:30080/TCP    2m42s
internal-service   NodePort    10.98.11.243    <none>        8080:30082/TCP    2m42s
kubernetes         ClusterIP   10.96.0.1       <none>        443/TCP           39m
payroll-service    NodePort    10.110.165.31   <none>        8080:30083/TCP    2m42s
```

Quick reference (services of interest):

| Service | Purpose | Port(s) |
| -: | - | - |
| `payroll-service` | Application `payroll` | `8080` (NodePort `30083`) |
| `internal-service` | Internal-facing app | `8080` (NodePort `30082`) |
| `external-service` | External-facing app | `8080` (NodePort `30080`) |
| `db-service` | MySQL (`mysql` pod) | `3306` |

## 2) Identify NetworkPolicies in the environment

List NetworkPolicies in the namespace:

```shell theme={null}
root@controlplane:~# k get networkpolicies
NAME            POD-SELECTOR   AGE
payroll-policy  name=payroll   3m25s
```

Describe the `payroll-policy` to see its rules:

```shell theme={null}
root@controlplane:~# k describe netpol payroll-policy
Name:        payroll-policy
Namespace:   default
Created on:  2022-04-18 20:35:54 +0000 UTC
Labels:      <none>
Annotations: <none>
Spec:
  PodSelector:     name=payroll
  Allowing ingress traffic:
    To Port: 8080/TCP
    From:
      PodSelector: name=internal
  Not affecting egress traffic
  Policy Types: Ingress
```

Interpretation:

* The policy selects the `payroll` pod (`name=payroll`).
* It allows ingress only to TCP port `8080` and only from pods labeled `name=internal`.
* There are no egress rules defined for `payroll`, so egress from the `payroll` pod is unrestricted.
* Because `Policy Types` includes only `Ingress`, ingress to the `payroll` pod is restricted to the defined sources; other ingress is denied.

## 3) What traffic is allowed / blocked by `payroll-policy`?

Summary:

| Direction | Allowed | Blocked |
| - | - | - |
| Ingress to `payroll` | From pods with label `name=internal` to `payroll:8080/TCP` | All other sources trying to reach `payroll:8080` |
| Egress from `payroll` | All destinations (unrestricted) | — |

So, for example:

* `internal` -> `payroll:8080` is allowed.
* `external` -> `payroll:8080` is blocked.
* `payroll` -> anywhere is allowed.

## 4) Connectivity verification (UI / application tests)

Using the apps' web UI or built-in connectivity tests:

* From the internal-facing application: connecting to `payroll:8080` succeeds (allowed).
* From the external-facing application: connecting to `payroll:8080` times out / fails (blocked).

Other interactions:

* `internal` -> `external:8080` succeeds (no policy prevents that).
* `internal` -> database (`mysql:3306`) currently succeeds (no egress policy yet).

These observed behaviors match the `payroll-policy`.

Caution: when you add `policyTypes: ["Ingress"]` or `["Egress"]` without specifying the corresponding rules, you will restrict that traffic direction. For example, adding `Ingress` without any ingress rules will deny all ingress to the selected pods.

## 5) Task: Create a policy to restrict egress from `internal`

Goal: create a NetworkPolicy named `internal-policy` that selects the `internal` pod and allows egress only to:

* `payroll` pod on TCP port `8080`
* `mysql` pod on TCP port `3306`

All other egress traffic should be denied.

Create a file named `internal-policy.yaml` with the following manifest:

```yaml theme={null}
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: internal-policy
  namespace: default
spec:
  podSelector:
    matchLabels:
      name: internal
  policyTypes:
  - Egress
  egress:
  - to:
    - podSelector:
        matchLabels:
          name: payroll
    ports:
    - protocol: TCP
      port: 8080
  - to:
    - podSelector:
        matchLabels:
          name: mysql
    ports:
    - protocol: TCP
      port: 3306
```

Manifest notes:

* `podSelector.matchLabels.name: internal` targets the `internal` pod(s).
* `policyTypes: ["Egress"]` restricts only egress; ingress behavior remains unchanged.
* The `egress` rules permit only the two specified destinations. When a pod is selected by a NetworkPolicy that defines `Egress`, all other egress traffic is denied unless another policy allows it.

## 6) Apply the policy and verify

Apply the manifest:

```shell theme={null}
root@controlplane:~# k create -f internal-policy.yaml
networkpolicy.networking.k8s.io/internal-policy created
```

Describe the new policy to confirm it was created correctly:

```shell theme={null}
root@controlplane:~# k describe netpol internal-policy
Name:         internal-policy
Namespace:    default
Created on:   2022-04-18 20:53:13 +0000 UTC
Labels:       <none>
Annotations:  <none>
Spec:
  PodSelector:    name=internal
  Not affecting ingress traffic
  Allowing egress traffic:
    To Port: 8080/TCP
    To:
      PodSelector: name=payroll
    -----------------------
    To Port: 3306/TCP
    To:
      PodSelector: name=mysql
  Policy Types: Egress
```

Verification checklist:

* The `internal` pod should now only be able to reach:
  * `payroll:8080` (TCP)
  * `mysql:3306` (TCP)
* Attempts from `internal` to reach any other service or external host should be blocked unless another NetworkPolicy explicitly allows them.
* The existing `payroll-policy` still restricts ingress to `payroll` (only from `internal`), so `payroll` behavior remains the same.

That's it — `internal-policy` is created and restricts egress from the `internal` pod to only the payroll and DB services.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/bc63e8eb-dddc-4b87-a4ef-b04ac9532504)
