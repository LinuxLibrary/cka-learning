# Lab Solution Logging Optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Logging-Monitoring/Lab-Solution-Logging-Optional/page.md

> Guide to inspecting and troubleshooting Kubernetes Pod application logs with kubectl, handling single and multi container Pods and identifying root causes from log output.

In this lab we walk through inspecting application logs for deployed Pods using `kubectl`. You will learn how to view logs for single-container Pods, handle Pods with multiple containers, and identify root causes for user-reported problems by reading log output.

## What you'll do

* Confirm Pods are running.
* View application logs using `kubectl logs`.
* Interpret log output to find the cause of reported issues.
* Handle multi-container Pods by specifying the container name.

***

## Scenario 1 — Inspect a single-container Pod

Steps:

1. Confirm the Pod is running:
   ```bash theme={null}
   kubectl get pods
   ```
2. Inspect the Pod logs:
   ```bash theme={null}
   kubectl logs <pod-name>
   ```

Example application log output:

```text theme={null}
[2022-04-16 19:55:55,919] INFO in event-simulator: USER4 is viewing page3
[2022-04-16 19:55:56,920] INFO in event-simulator: USER1 is viewing page3
[2022-04-16 19:55:57,921] INFO in event-simulator: USER2 is viewing page2
[2022-04-16 19:55:58,923] WARNING in event-simulator: USER5 Failed to Login as the account is locked due to MANY FAILED ATTEMPTS.
[2022-04-16 19:55:58,923] WARNING in event-simulator: USER7 Order failed as the item is OUT OF STOCK.
[2022-04-16 19:55:58,923] INFO in event-simulator: USER2 is viewing page2
[2022-04-16 19:55:59,925] INFO in event-simulator: USER3 logged out
[2022-04-16 19:56:00,926] INFO in event-simulator: USER2 is viewing page2
[2022-04-16 19:56:01,947] INFO in event-simulator: USER1 is viewing page2
[2022-04-16 19:56:02,949] INFO in event-simulator: USER4 logged in
[2022-04-16 19:56:03,950] WARNING in event-simulator: USER5 Failed to Login as the account is locked due to MANY FAILED ATTEMPTS.
[2022-04-16 19:56:03,950] INFO in event-simulator: USER3 logged out
[2022-04-16 19:56:04,950] INFO in event-simulator: USER1 logged out
[2022-04-16 19:56:05,951] INFO in event-simulator: USER2 logged out
[2022-04-16 19:56:06,952] WARNING in event-simulator: USER7 Order failed as the item is OUT OF STOCK.
[2022-04-16 19:56:06,953] INFO in event-simulator: USER2 is viewing page2
[2022-04-16 19:56:07,954] INFO in event-simulator: USER2 is viewing page2
[2022-04-16 19:56:08,955] WARNING in event-simulator: USER5 Failed to Login as the account is locked due to MANY FAILED ATTEMPTS.
[2022-04-16 19:56:08,955] INFO in event-simulator: USER4 logged in
[2022-04-16 19:56:09,957] INFO in event-simulator: USER4 logged out
[2022-04-16 19:56:10,958] INFO in event-simulator: USER2 is viewing page1
[2022-04-16 19:56:11,959] INFO in event-simulator: USER1 is viewing page3
[2022-04-16 19:56:12,961] INFO in event-simulator: USER3 logged in
[2022-04-16 19:56:13,961] WARNING in event-simulator: USER5 Failed to Login as the account is locked due to MANY FAILED ATTEMPTS.
[2022-04-16 19:56:13,962] INFO in event-simulator: USER3 is viewing page2
[2022-04-16 19:56:14,963] WARNING in event-simulator: USER7 Order failed as the item is OUT OF STOCK.
[2022-04-16 19:56:14,963] INFO in event-simulator: USER1 is viewing page3
[2022-04-16 19:56:15,965] INFO in event-simulator: USER3 logged out
[2022-04-16 19:56:16,966] INFO in event-simulator: USER1 logged out
[2022-04-16 19:56:17,967] INFO in event-simulator: USER2 is viewing page3
[2022-04-16 19:56:18,968] WARNING in event-simulator: USER5 Failed to Login as the account is locked due to MANY FAILED ATTEMPTS.
[2022-04-16 19:56:18,968] INFO in event-simulator: USER3 logged in
[2022-04-16 19:56:19,969] INFO in event-simulator: USER2 is viewing page1
```

Analysis and conclusion:

* The repeated WARNING entries for USER5 show repeated failed login attempts followed by an account lock.
* Root cause of the access problem reported by user5: the account is locked due to too many failed login attempts. Remediate by unlocking the account or resetting the user’s credentials.

***

## Scenario 2 — Pod with multiple containers (web app + DB)

When a Pod runs multiple containers (for example a web application container and a database container), `kubectl logs <pod-name>` requires a container name. If you omit the container name you’ll see an error.

Example commands and output:

```bash theme={null}
controlplane ~ ➜ kubectl get pods
NAME        READY   STATUS    RESTARTS   AGE
webapp-1    1/1     Running   0          110s
webapp-2    2/2     Running   0          9s

controlplane ~ ➜ kubectl logs webapp-2
error: a container name must be specified for pod webapp-2, choose one of: [simple-webapp db]
```

Because `webapp-2` has two containers, specify which container’s logs you want. To view the web application logs, pass the container name with `-c`:

```bash theme={null}
kubectl logs webapp-2 -c simple-webapp
```

Example web app log output (customer purchase scenario):

```text theme={null}
[2022-04-16 19:57:24,773] INFO in event-simulator: USER2 logged in
[2022-04-16 19:57:25,774] INFO in event-simulator: USER1 logged in
[2022-04-16 19:57:26,775] WARNING in event-simulator: USER5 Failed to Login as the account is locked due to MANY FAILED ATTEMPTS.
[2022-04-16 19:57:26,776] INFO in event-simulator: USER4 is viewing page1
[2022-04-16 19:57:27,777] INFO in event-simulator: USER1 is viewing page1
[2022-04-16 19:57:28,779] WARNING in event-simulator: USER30 Order failed as the item is OUT OF STOCK.
[2022-04-16 19:57:28,779] INFO in event-simulator: USER4 is viewing page3
[2022-04-16 19:57:29,780] INFO in event-simulator: USER1 logged in
[2022-04-16 19:57:30,781] INFO in event-simulator: USER3 logged in
[2022-04-16 19:57:31,783] WARNING in event-simulator: USER5 Failed to Login as the account is locked due to MANY FAILED ATTEMPTS.
[2022-04-16 19:57:31,783] INFO in event-simulator: USER2 logged in
[2022-04-16 19:57:32,784] INFO in event-simulator: USER3 logged out
[2022-04-16 19:57:33,785] INFO in event-simulator: USER4 logged in
[2022-04-16 19:57:34,786] INFO in event-simulator: USER3 is viewing page1
[2022-04-16 19:57:35,787] INFO in event-simulator: USER3 logged out
[2022-04-16 19:57:36,788] WARNING in event-simulator: USER5 Failed to Login as the account is locked due to MANY FAILED ATTEMPTS.
[2022-04-16 19:57:36,789] WARNING in event-simulator: USER30 Order failed as the item is OUT OF STOCK.
[2022-04-16 19:57:36,789] INFO in event-simulator: USER3 logged in
[2022-04-16 19:57:37,790] INFO in event-simulator: USER1 logged in
[2022-04-16 19:57:38,791] INFO in event-simulator: USER1 is viewing page1
[2022-04-16 19:57:39,792] INFO in event-simulator: USER4 is viewing page2
[2022-04-16 19:57:40,794] INFO in event-simulator: USER1 logged in
[2022-04-16 19:57:41,794] WARNING in event-simulator: USER5 Failed to Login as the account is locked due to MANY FAILED ATTEMPTS.
[2022-04-16 19:57:41,794] INFO in event-simulator: USER4 is viewing page1
[2022-04-16 19:57:42,796] INFO in event-simulator: USER1 logged out
[2022-04-16 19:57:43,797] INFO in event-simulator: USER1 is viewing page3
[2022-04-16 19:57:44,798] WARNING in event-simulator: USER30 Order failed as the item is OUT OF STOCK.
[2022-04-16 19:57:44,799] INFO in event-simulator: USER1 logged in
[2022-04-16 19:57:45,800] INFO in event-simulator: USER2 is viewing page1
[2022-04-16 19:57:46,801] WARNING in event-simulator: USER5 Failed to Login as the account is locked due to MANY FAILED ATTEMPTS.
[2022-04-16 19:57:46,802] INFO in event-simulator: USER4 logged out
[2022-04-16 19:57:47,803] INFO in event-simulator: USER3 logged out
[2022-04-16 19:57:48,804] INFO in event-simulator: USER1 is viewing page2
```

Analysis and conclusion:

* The web app logs show two separate warning patterns:
  * USER5 repeatedly failing to log in because the account is locked.
  * USER30 orders failing due to items being out of stock.
* If the user-reported problem is about making a purchase, the relevant root cause is USER30’s orders failing because the item is out of stock.

***

## Quick reference — common kubectl logs commands

| Use case | Command |
| - | - |
| List Pods | `kubectl get pods` |
| View logs for a single-container Pod | `kubectl logs <pod-name>` |
| View logs for a specific container in a multi-container Pod | `kubectl logs <pod-name> -c <container-name>` |
| Show container names for a Pod | `kubectl get pod <pod-name> -o jsonpath='{.spec.containers[*].name}'` |
| Describe Pod (to list containers and other details) | `kubectl describe pod <pod-name>` |

***

## Summary and best practices

* Always confirm Pod status (`kubectl get pods`) before inspecting logs.
* For multi-container Pods, specify the container name with `-c` to avoid ambiguous logs.
* Scan logs for repeated WARNING/ERROR entries and timestamps to correlate events with reported incidents.
* When troubleshooting user reports, filter logs for user identifiers or keywords (for example, `grep USER5` or `kubectl logs <pod> | grep "USER30"`).

Resources:

* [Kubernetes Logs Documentation](https://kubernetes.io/docs/concepts/cluster-administration/logging/)
* [kubectl reference](https://kubernetes.io/docs/reference/kubectl/)

If a Pod has multiple containers, use `kubectl logs <pod-name> -c <container-name>` to select which container’s logs to display. You can discover container names with `kubectl describe pod <pod-name>` or `kubectl get pod <pod-name> -o jsonpath='{.spec.containers[*].name}'`.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/67ee36bc-fea0-4136-a5a9-40754b32c5f7/lesson/79b156b3-a3a8-49ab-8fb6-aaf7f593c59f)
