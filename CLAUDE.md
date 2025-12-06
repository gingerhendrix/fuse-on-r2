# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Cloudflare Workers + Containers project that demonstrates FUSE (Filesystem in Userspace) using ParFuse. The project combines a TypeScript Worker (using Hono framework) with a containerized application running ParFuse (an in-memory FUSE filesystem) and a Go HTTP server.

## Architecture

**Dual Runtime Model:**
- **Worker (TypeScript)**: Entry point that handles HTTP routing and container orchestration using Hono framework
- **Container (Node.js + Go)**: Runs ParFuse (TypeScript/Node.js FUSE filesystem) alongside a Go HTTP server

**Key Components:**
- `src/index.ts`: Main Worker entry point with Hono routes and `FUSEDemo` class definition
- `container_src/main.go`: Go HTTP server that reads from the ParFuse mount
- `container_src/startup.sh`: Starts ParFuse and then the Go server
- `parfuse/`: ParFuse in-memory filesystem (cloned from github.com/paulrobello/ParFuse)
- `Dockerfile`: Multi-stage build (Go + Node.js) for the container image
- `wrangler.jsonc`: Configuration defining container bindings and Durable Object settings

**ParFuse:**
ParFuse is an in-memory FUSE filesystem written in TypeScript using `fuse-native`. It provides:
- Full FUSE callback implementation (read, write, mkdir, symlink, etc.)
- Basic INode and file descriptor tracking
- Virtual /proc/cmd for issuing commands to the filesystem
- Mount point at `/parfuse/mnt` inside the container

**Container Pattern:**
The project uses `@cloudflare/containers` with the `Container` class pattern:
- `FUSEDemo` class extends `Container<Env>` base class
- Configures container behavior (port: 8080, sleep timeout: 10m)
- Note: Unlike the template, this implementation does not define custom lifecycle hooks

**Current Routes:**
- `/` - Lists files from the ParFuse mount point

## Common Commands

**Development:**
```bash
npm run dev          # Start local development server on http://localhost:8787
npm run start        # Alias for dev
```

**Deployment:**
```bash
npm run deploy       # Deploy to Cloudflare Workers
```

**Type Generation:**
```bash
npm run cf-typegen   # Generate worker-configuration.d.ts types via wrangler types
```

## Configuration Details

**Container Configuration (wrangler.jsonc):**
- Project name: `fuse-on-r2`
- Container class: `FUSEDemo` (bound as `FUSEDemo`)
- Image source: `./Dockerfile`
- Max instances: 10
- Durable Object migration tag: `v1` with `new_sqlite_classes: ["FUSEDemo"]`

**Environment Variables (wrangler.jsonc):**
```jsonc
"vars": {
  "R2_BUCKET_NAME": "bin",
  "R2_BUCKET_PREFIX": "",
  "R2_ACCOUNT_ID": "..."
}
```
Note: AWS credentials should be configured via Wrangler secrets for R2 access (`wrangler secret put AWS_ACCESS_KEY_ID`). Currently ParFuse runs as an in-memory filesystem without R2 backend.

**Compatibility:**
- Date: `2025-10-08`
- Flags: `nodejs_compat` enabled
- Observability: enabled

**TypeScript Config:**
- Target: ES2021
- Module: ES2022 with Bundler resolution
- Strict mode enabled
- JSX support: react-jsx
- Types include `worker-configuration.d.ts` and `node`

## Container Communication

The Worker communicates with containers via:
1. Get Durable Object stub via `getContainer(c.env.FUSEDemo)` helper
2. Forward requests via `container.fetch(c.req.raw)`

Environment variables are passed from the `FUSEDemo` class's `envVars` property to the Go container, accessible via `os.Getenv()`.

## Development Notes

**No Testing/Linting:**
- This project has no test framework or linting configured
- No CI/CD pipelines are set up

**Type Generation:**
- Run `npm run cf-typegen` after modifying `wrangler.jsonc` to regenerate `worker-configuration.d.ts`
- This file defines the `Env` interface with Durable Object namespace and variable bindings
