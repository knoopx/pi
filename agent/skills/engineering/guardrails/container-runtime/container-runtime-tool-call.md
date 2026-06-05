---
name: container-runtime-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Blocks docker/docker-compose commands in `bash` and names Podman as the container runtime. Use when guarding container tool usage."
keywords: [docker, podman, docker-compose, guardrails, hook, tool_call]
category: Guardrails
subcategory: Container
related:
  - nix-tool-call
---
Guards `bash` commands that invoke a container runtime (`docker` or `docker-compose`); on a hit the call is blocked with a correction naming Podman as the container runtime to use instead.
