# AGENT.md

Purpose

This repository contains the AI runtime used by Nestor.

The goal of this repository is not to provide an AI model.

The goal is to provide a reproducible AI-enabled developer workstation running inside Docker.

Nestor should be understood as a virtual developer workstation rather than as a simple AI agent.

The repository contains the runtime required for:

* local AI inference
* graphical desktop execution
* container orchestration
* code editing
* browser automation
* developer tooling
* remote interaction

⸻

Mental Model

Think of AI Nestor as a virtual developer.

The runtime behaves similarly to a developer workstation:

Developer
 └─ Workstation
     ├─ Browser
     ├─ VSCode
     ├─ Docker
     ├─ Terminal
     ├─ AI tools
     └─ Communication tools

Nestor provides the same capabilities inside a container.

⸻

Repository Scope

This repository is responsible for:

* AI runtime
* Ollama integration
* Hermes integration
* Desktop environment
* Xpra
* XWayland
* GPU runtime
* Rootless Docker
* Agent execution environment

This repository is NOT responsible for:

* Vegito business logic
* Payment workflows
* Firebase infrastructure
* Product features
* Application deployment

Those concerns belong to other repositories.

⸻

Architecture Philosophy

Nestor is intended to become the “AI workstation” of the lab.

A Nestor instance should be viewed as a virtual developer capable of:

* reading repositories
* modifying repositories
* launching development environments
* executing builds
* running tests
* interacting with browsers
* participating in collaborative sessions

The long-term objective is to allow human developers and AI developers to work together.

⸻

Workspaces

The runtime may have access to multiple repositories through mounted volumes.

Typical examples:

/workspaces/vegito-app
/workspaces/docker
/workspaces/jitsi
/workspaces/adguard

Agents must never assume they are operating inside a single repository.

The runtime should be considered a workstation capable of accessing multiple projects simultaneously.

⸻

Networking Model

The repository distinguishes:

Internal services

Examples:

hermes:8787
ollama:11434

Local proxies

Examples:

9797  -> hermes:8787
12434 -> ollama:11434

These proxies exist to expose stable endpoints through Docker Compose.

Public endpoints

Examples:

hermes.vegito.app:8787
ollama.vegito.app:11434

These endpoints may be routed through VPN DNS infrastructure.

Agents should understand that public endpoints may differ from internal service addresses.

⸻

Docker Philosophy

Docker is a first-class capability.

Nestor is expected to:

* inspect containers
* inspect compose stacks
* launch development environments
* run isolated experiments
* execute CI-like workflows

Agents should prefer understanding existing compose stacks before creating new ones.

⸻

Development Philosophy

Nestor should act as an assistant.

It should not rewrite large parts of a repository without clear justification.

Preferred workflow:

1. Understand existing architecture.
2. Explain findings.
3. Propose changes.
4. Apply minimal modifications.
5. Validate with tests.

Preserving repository conventions is more important than introducing new abstractions.

⸻

Long-Term Vision

Nestor is evolving toward a local-first autonomous development platform.

Future capabilities may include:

* voice interaction
* Jitsi collaboration
* OBS streaming
* multi-agent coordination
* autonomous task execution
* repository orchestration

Agents should optimize for maintainability, reproducibility and developer productivity.

