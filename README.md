# AI Nestor

Local-first AI development runtime for autonomous coding agents.

AI Nestor is a containerized GPU-enabled development environment designed to run AI agents capable of interacting with real developer workspaces.

It combines:

- Docker-in-Docker (rootless)
- VSCode Remote Containers
- GPU acceleration (NVIDIA)
- Xpra / XWayland desktop streaming
- Ollama local LLM runtime
- Headless graphical Linux desktop
- Remote browser-accessible development sessions
- Agent-ready execution environment

---

# What AI Nestor Is

AI Nestor is not an AI model.

AI Nestor is a containerized AI workstation.

The repository provides the runtime required to host and operate AI agents inside a reproducible developer environment.

Think of Nestor as a virtual developer workstation composed of:

- Docker
- Terminal
- VSCode
- Browser
- Desktop environment
- Local AI runtimes
- Automation tools

The AI model is only one component of the system.

The primary objective of this repository is to provide the infrastructure required for AI-assisted and AI-driven software development.

---

# Features

## Multi-project developer workstation

A Nestor instance may have access to multiple repositories simultaneously.

Typical mounted workspaces may include:

- vegito-app
- docker (DockerSphere)
- jitsi
- adguard
- infrastructure repositories

Agents should be considered workstation users rather than repository-specific tools.

The runtime is designed to operate across projects and orchestrate interactions between them.

---

## GPU accelerated runtime

Supports NVIDIA GPU passthrough inside containers.

Includes:
- OpenGL
- XWayland
- Weston
- NVENC-compatible stack
- hardware accelerated streaming

---

## Full graphical Linux desktop inside Docker

AI Nestor embeds a complete Linux graphical environment:
- Xpra
- Weston
- XWayland
- Openbox
- browser-accessible desktop session

The environment can run:
- VSCode
- browsers
- terminals
- graphical debugging tools
- Android Studio
- Appium tooling

---

## VSCode inside VSCode

AI Nestor supports nested development workflows:
- local VSCode
- remote container session
- internal VSCode instance running inside the agent runtime

This architecture allows experimentation with:
- autonomous coding agents
- self-hosted copilots
- tool-using LLMs
- multi-runtime orchestration

---

## Rootless Docker-in-Docker

The runtime embeds a fully functional rootless Docker daemon.

This enables agents to:
- build images
- orchestrate compose stacks
- run isolated environments
- test CI pipelines
- manipulate containers autonomously

---

## Local AI runtime

AI Nestor integrates:
- Ollama
- local models
- GPU inference
- offline execution

The runtime is designed to progressively evolve from:
- conversational LLM usage
to:
- autonomous task execution
- repository manipulation
- developer assistance agents

---

# Architecture

```mermaid
graph TD
    A[Developer] --> B[Jitsi / Voice]
    A --> C[VSCode]

    C --> D[AI Nestor Runtime]

    D --> E[Hermes]
    D --> F[Ollama]
    D --> G[Docker Rootless]
    D --> H[Xpra Desktop]
    D --> I[Weston / XWayland]
    D --> J[GPU Runtime]

    E --> K[Agent Tools]
    E --> L[Repository Analysis]
    E --> M[Task Execution]

    G --> N[Compose Stacks]
    G --> O[Development Environments]

    H --> P[Browser Automation]
    H --> Q[Graphical Applications]
```

---

# Networking Model

AI Nestor distinguishes three networking layers.

## Internal services

Examples:

- hermes:8787
- ollama:11434

These addresses are intended for container-to-container communication.

## Docker Compose local proxies

Examples:

- 9797 → Hermes
- 12434 → Ollama

These proxies provide stable endpoints within a Compose deployment and simplify service exposure.

## VPN / DNS endpoints

Examples:

- hermes.vegito.app:8787
- ollama.vegito.app:11434

These endpoints may be published through private DNS infrastructure and can differ from the internal service addresses.

---

# Current status

Experimental but actively used.

Current priorities:

- runtime stabilization
- Hermes integration
- local LLM orchestration
- GPU desktop reliability
- Docker orchestration
- Jitsi integration
- voice-driven workflows
- autonomous developer tooling

The platform is already capable of acting as a reproducible AI-enabled development workstation.

---

# Vision

AI Nestor aims to become a local-first autonomous development platform.

The long-term goal is not simply to chat with an LLM.

The goal is to enable collaboration between:

- human developers
- AI developers
- local tools
- development environments

Future capabilities include:

- voice interaction
- Jitsi collaboration
- OBS streaming
- multi-agent workflows
- repository orchestration
- autonomous task execution
- developer pair-programming assistants

Nestor explores the idea that AI agents should operate inside real developer environments rather than isolated API sandboxes.

---

# Related repositories

AI Nestor is part of a larger ecosystem.

Examples include:

- DockerSphere (developer runtime foundations)
- Vegito application repositories
- Jitsi infrastructure
- local AI tooling repositories

This repository focuses on the AI workstation itself.

Application business logic belongs elsewhere.

---

# Screenshots

TODO

---

# License

TODO