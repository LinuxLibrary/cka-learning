# A Quick Reminder

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/A-Quick-Reminder/page.md

> Reminder to follow the course's curated labs and exercises first to build foundational skills, avoid setup pitfalls, then create custom local environments after completing core lessons.

This is a quick reminder about staying focused on the curated labs and lessons provided in this course. It can be tempting to spin up your own local environment immediately, but we strongly recommend completing the provided materials first. The lab environment and exercises are designed to give you a consistent, hands-on path that builds core skills and avoids common setup pitfalls.

![A bearded man in a black shirt sits in a chair in a home office with a plant and bookshelf behind him. A white infinity-shaped graphic with a film camera and computer monitor icon is overlaid in the top right.](https://mintcdn.com/kodekloud-c4ac6d9a/-XczbL3T0rqckZCZ/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/A-Quick-Reminder/bearded-man-home-office-infinity-overlay.jpg?fit=max\&auto=format\&n=-XczbL3T0rqckZCZ\&q=85\&s=5e1224550c56107a69b67fb4792eb1cf)

By following the labs as presented, you reduce distractions and interruptions, and you can follow a clear learning progression from foundational concepts to practical exercises. This approach helps you retain key concepts and prepares you for more advanced, self-directed setups later.

For best results, follow the labs exactly as shown until the instructor provides guidance on creating your own local setup.

Below is an example of what you might see when listing Docker images on a machine used in the labs. This output illustrates the typical images students will encounter during exercises:

```bash theme={null}
$ docker images
REPOSITORY                         TAG                 SIZE
redis                              latest              105MB
ubuntu                             latest              72.7MB
mysql                              latest              556MB
nginx                              alpine              22.6MB
alpine                             latest              5.61MB
nginx                              latest              133MB
postgres                           latest              314MB
kodekloud/simple-webapp-mysql      latest              96.6MB
kodekloud/simple-webapp            latest              84.8MB
```

We will provide step-by-step instructions and resources for creating a local environment at the appropriate stage in the course, so you can practice independently once you have the necessary foundational knowledge.

| When to use the provided labs | When to build your own local setup |
| - | - |
| During early lessons to learn consistent workflows and avoid setup issues | After completing core labs and when you need custom tooling or advanced experimentation |
| Follow instructor guidance and supplied images/commands | Use local Docker, Kubernetes, or VM configurations tailored to your needs |
| Ideal for certification prep and timed exercises | Ideal for portfolio projects, performance tuning, or integrating additional services |

If you want to explore related documentation while following the labs, these official resources are helpful:

* [Kubernetes Basics](https://kubernetes.io/docs/concepts/overview/what-is-kubernetes/)
* [Docker Documentation](https://docs.docker.com/)
* [KodeKloud Learning Platform](https://kodekloud.com/)

A simple example of starting an image in a lab context:

```bash theme={null}
$ docker run redis
```

For now, keep your focus on the lessons and exercises included in the course so you can build the foundational knowledge and skills required for more advanced setups.

Thank you for choosing KodeKloud — we look forward to guiding you through the materials.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/bf543b96-3493-4ced-bcbe-57adf72cf10c)
