# Managing Application Logs

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Logging-Monitoring/Managing-Application-Logs/page.md

> Describes container logging best practices, using Docker and kubectl to view and tail logs, handling multi container Pods, and deploying log collectors for aggregation and analysis

In this lesson we cover how containerized applications emit logs, how container runtimes capture those logs, and how to view them in Kubernetes using standard tooling. You’ll learn the basic commands for local Docker workflows and the equivalent kubectl patterns for Kubernetes, plus how to handle multi-container Pods.

![A presentation slide titled "Application Logs" with a dark blue curved panel on the right showing an icon of a rolled-up log or list and a clock. The left side is mostly white with the title text centered.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Logging-Monitoring/Managing-Application-Logs/application-logs-slide-blue-log-clock.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=a1550307a9d3345db94b36306bdb46bc)

Docker: logging to stdout/stderr

* Containerized applications should write logs to standard output (`stdout`) and standard error (`stderr`). Container runtimes capture these streams and expose them via CLI tools.
* Example: run a sample container that prints simulated web-server events to stdout:

```shell theme={null}
$ docker run kodekloud/event-simulator
2018-10-06 15:57:15,937 - root - INFO - USER1 logged in
2018-10-06 15:57:16,943 - root - INFO - USER2 logged out
2018-10-06 15:57:17,944 - root - INFO - USER2 is viewing page2
2018-10-06 15:57:18,951 - root - INFO - USER3 is viewing page3
2018-10-06 15:57:19,954 - root - INFO - USER4 is viewing page1
2018-10-06 15:57:20,955 - root - INFO - USER2 logged out
2018-10-06 15:57:21,956 - root - INFO - USER1 logged in
2018-10-06 15:57:22,957 - root - INFO - USER3 is viewing page2
2018-10-06 15:57:23,959 - root - INFO - USER1 logged out
2018-10-06 15:57:24,959 - root - INFO - USER2 is viewing page2
2018-10-06 15:57:25,961 - root - INFO - USER1 logged in
2018-10-06 15:57:26,965 - root - INFO - USER4 is viewing page3
2018-10-06 15:57:27,965 - root - INFO - USER4 is viewing page3
2018-10-06 15:57:28,967 - root - INFO - USER2 is viewing page1
2018-10-06 15:57:29,967 - root - INFO - USER3 logged out
2018-10-06 15:57:30,972 - root - INFO - USER1 is viewing page2
2018-10-06 15:57:31,972 - root - INFO - USER4 logged out
2018-10-06 15:57:32,973 - root - INFO - USER1 logged in
2018-10-06 15:57:33,974 - root - INFO - USER1 is viewing page3
```

* If you start the container in detached/background mode (`-d`), logs won’t appear on the terminal. Use `docker logs` to view or tail logs:

```shell theme={null}
$ docker run -d kodekloud/event-simulator
# docker prints a container ID; then stream logs:
$ docker logs -f <container-id-or-name>
```

Kubernetes: kubectl logs

* Kubernetes relies on the same best practice: write logs to `stdout`/`stderr`. The kubelet (via the container runtime) captures those streams and exposes them using `kubectl logs`.
* To test the same image in Kubernetes, create a Pod and stream its logs.

Create the Pod:

```shell theme={null}
$ kubectl create -f event-simulator.yaml
```

Stream logs from the Pod:

```shell theme={null}
$ kubectl logs -f event-simulator-pod
2018-10-06 15:57:15,937 - root - INFO - USER1 logged in
2018-10-06 15:57:16,943 - root - INFO - USER2 logged out
2018-10-06 15:57:17,944 - root - INFO - USER2 is viewing page2
2018-10-06 15:57:18,951 - root - INFO - USER3 is viewing page3
2018-10-06 15:57:19,954 - root - INFO - USER4 is viewing page1
2018-10-06 15:57:20,955 - root - INFO - USER2 logged out
2018-10-06 15:57:21,956 - root - INFO - USER1 logged in
2018-10-06 15:57:22,957 - root - INFO - USER3 is viewing page2
2018-10-06 15:57:23,959 - root - INFO - USER1 logged out
2018-10-06 15:57:24,959 - root - INFO - USER2 is viewing page2
2018-10-06 15:57:25,961 - root - INFO - USER1 logged in
2018-10-06 15:57:26,965 - root - INFO - USER4 is viewing page3
2018-10-06 15:57:27,965 - root - INFO - USER4 is viewing page3
2018-10-06 15:57:28,967 - root - INFO - USER2 is viewing page1
2018-10-06 15:57:29,967 - root - INFO - USER3 logged out
2018-10-06 15:57:30,972 - root - INFO - USER1 is viewing page2
2018-10-06 15:57:31,972 - root - INFO - USER4 logged out
2018-10-06 15:57:32,973 - root - INFO - USER1 logged in
2018-10-06 15:57:33,974 - root - INFO - USER1 is viewing page3
```

Pod manifest example

* A minimal Pod manifest that runs the `event-simulator` image:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: event-simulator-pod
spec:
  containers:
    - name: event-simulator
      image: kodekloud/event-simulator
```

Multi-container Pods

* Pods can host multiple containers. When more than one container exists, `kubectl logs` needs the specific container name.
* Use the `-c` / `--container` flag to indicate which container to fetch logs from:

```shell theme={null}
$ kubectl logs -f event-simulator-pod -c event-simulator
```

* If you omit the container name in a multi-container Pod, kubectl returns an error and asks you to specify which container’s logs you want.

Example multi-container Pod manifest:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: event-simulator-pod
spec:
  containers:
    - name: event-simulator
      image: kodekloud/event-simulator
    - name: image-processor
      image: some-image-processor
```

Best practice: Applications running in containers should write logs to stdout/stderr. This makes them compatible with the container runtime and Kubernetes log collection tools.

Quick reference — common commands

| Purpose | Command / Example |
| - | - |
| Run a container interactively and see logs | `docker run kodekloud/event-simulator` |
| Run container in background (detached) | `docker run -d kodekloud/event-simulator` |
| Stream logs from a Docker container | `docker logs -f <container-id-or-name>` |
| Create a Pod from a manifest | `kubectl create -f event-simulator.yaml` |
| Stream logs from a single-container Pod | `kubectl logs -f event-simulator-pod` |
| Stream logs from a specific container in a Pod | `kubectl logs -f event-simulator-pod -c event-simulator` |

Wrap-up

* For development and basic troubleshooting, `docker logs` and `kubectl logs` are often sufficient to inspect application output.
* In production environments, teams typically deploy cluster-wide log collectors and aggregators (for example Fluentd / Fluent Bit forwarding to Elasticsearch + Kibana, or hosted SaaS log platforms) to collect, index, and retain logs centrally for search, alerting, and long-term analysis.
* Next steps: explore structured logging in your application (JSON logs), sidecar log processors, and Fluentd/Fluent Bit integrations to ship logs to central storage.

Links and references

* [Kubernetes Documentation — Logging](https://kubernetes.io/docs/concepts/cluster-administration/logging/)
* [Fluentd](https://www.fluentd.org/)
* [Fluent Bit](https://fluentbit.io)
* [Elasticsearch](https://www.elastic.co/elasticsearch/)
* [Kibana](https://www.elastic.co/kibana/)

Practice working with logs using the provided exercises to reinforce viewing, tailing, and targeting container logs in multi-container Pods.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/67ee36bc-fea0-4136-a5a9-40754b32c5f7/lesson/a9083f82-dcfd-472f-8d1c-49527e417fb2)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/67ee36bc-fea0-4136-a5a9-40754b32c5f7/lesson/40e77683-d320-440c-a6ec-15bd65179dce)
