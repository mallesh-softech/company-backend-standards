# Company Backend Standards

Enterprise Spring Boot development standards for company microservices and monolith applications.

This repository is the backend equivalent of `@company/frontend-standards` — a centralized, version-controlled standards package that teams install into their Spring Boot projects via shell scripts today, and via Maven/Gradle plugins or a Java CLI tomorrow.

Works with **Cursor** and **GitHub Copilot** (VS Code, JetBrains, GitHub.com) from a single `.ai-standards/` source of truth.

## Repository Structure

```text
company-backend-standards/
├── standards/                  # Authoritative standards documents
│   ├── springboot.md
│   ├── architecture.md
│   ├── api-guidelines.md
│   ├── security.md
│   ├── exception-handling.md
│   ├── logging.md
│   ├── database.md
│   └── testing.md
├── templates/
│   ├── company.mdc                 # Cursor rule template
│   ├── copilot-instructions.md     # GitHub Copilot repo-wide instructions
│   ├── springboot.instructions.md  # GitHub Copilot path-specific (Java/Spring)
│   └── AGENTS.md                   # Universal agent file (all AI tools)
├── scripts/
│   ├── common.sh               # Shared config for init.sh and update.sh
│   ├── init.sh                 # First-time installation
│   └── update.sh               # Standards update with diff detection
└── README.md
```

**GitHub:** https://github.com/mallesh-softech/company-backend-standards

## Quick Start

### Step 1 — Clone the standards repository

```bash
git clone https://github.com/mallesh-softech/company-backend-standards.git
```

### Step 2 — Install into a Spring Boot project

```bash
# Install into another project
company-backend-standards/scripts/init.sh /path/to/candidate-service

# Or install into the current directory
cd /path/to/candidate-service
/path/to/company-backend-standards/scripts/init.sh .
```

### Step 3 — Commit installed files in the service project

```bash
cd /path/to/candidate-service
git add .ai-standards .cursor .github AGENTS.md
git commit -m "Add company backend standards"
git push
```

After this, Cursor and Copilot read standards automatically — no manual setup per developer.

### Result in your service

```text
candidate-service/
├── src/
├── pom.xml
├── AGENTS.md                   # Universal — all AI agents
├── .ai-standards/              # Shared standards (8 documents)
│   ├── springboot.md
│   ├── architecture.md
│   └── ...
├── .cursor/
│   └── rules/
│       └── company.mdc         # Cursor entry point
└── .github/
    ├── copilot-instructions.md           # Copilot entry point (repo-wide)
    └── instructions/
        └── springboot.instructions.md    # Copilot entry point (Java files)
```

### Update standards later

```bash
# Update changed files only
company-backend-standards/scripts/update.sh /path/to/your-service

# Force overwrite all files
company-backend-standards/scripts/update.sh --force /path/to/your-service

# Preview what would change
company-backend-standards/scripts/update.sh --dry-run /path/to/your-service
```

## Script Options

### init.sh

| Option | Description |
|--------|-------------|
| `--force` | Overwrite existing standards, Cursor rules, and Copilot instructions |
| `--help` | Show usage |

Idempotent: safe to run multiple times. Without `--force`, existing files are preserved.

### update.sh

| Option | Description |
|--------|-------------|
| `--force` | Overwrite all files regardless of content |
| `--dry-run` | Show changes without modifying files |
| `--help` | Show usage |

Detects added, modified, and orphaned standards files. Requires a prior `init.sh` run.

## Standards Overview

| Standard | Covers |
|----------|--------|
| `springboot.md` | DI, stereotypes, validation, OpenAPI, profiles, prohibited patterns |
| `architecture.md` | Controller → Service → Repository, DTO pattern, package structure |
| `api-guidelines.md` | REST conventions, HTTP status codes, pagination, error format |
| `security.md` | JWT authentication, RBAC, secrets management, CORS |
| `exception-handling.md` | Global handler, domain exceptions, error response DTO |
| `logging.md` | SLF4J, MDC correlation IDs, structured JSON logging |
| `database.md` | JPA entities, Flyway migrations, transactions, indexing |
| `testing.md` | Unit, integration, API tests, coverage thresholds |

## How AI Tools Read the Standards

All tools share one source of truth — `.ai-standards/` — and use tool-specific entry points to load it.

```text
                    .ai-standards/          ← Single source of truth
                    (8 standards files)
                           ↑
          ┌────────────────┼────────────────┐
          │                │                │
   .cursor/rules/    .github/copilot-    AGENTS.md
   company.mdc        instructions.md      (universal)
          │                │
          │         .github/instructions/
          │         springboot.instructions.md
          │                │
     Cursor IDE      GitHub Copilot
                    (VS Code / JetBrains / GitHub.com)
```

### Cursor

```text
Developer prompt: "Create Candidate Service"
        ↓
Cursor reads: .cursor/rules/company.mdc  (alwaysApply: true)
        ↓
Rule references: .ai-standards/*.md
        ↓
Cursor generates code following all standards
```

The `company.mdc` file is a Cursor rule with `alwaysApply: true` and globs targeting Java and Spring Boot files.

### GitHub Copilot

```text
Developer prompt: "Create Candidate Service"
        ↓
Copilot reads: .github/copilot-instructions.md  (repo-wide)
        ↓
When editing Java files, also reads: .github/instructions/springboot.instructions.md
        ↓
Instructions link to: .ai-standards/*.md
        ↓
Copilot generates code following all standards
```

Copilot uses two instruction layers:

| File | Scope | When Applied |
|------|-------|--------------|
| `.github/copilot-instructions.md` | Entire repository | All chat requests in the workspace |
| `.github/instructions/springboot.instructions.md` | Java, XML, Gradle, YAML | When editing matching files (`applyTo` glob) |

Both files reference `.ai-standards/` via Markdown links. Copilot follows linked files when `chat.includeReferencedInstructions` is enabled (default in VS Code).

### AGENTS.md (Universal)

`AGENTS.md` at the project root is recognized by Cursor, GitHub Copilot, and other AI agents. Use it as a portable entry point when developers switch between tools.

### Standards Files (`.ai-standards/`)

The `.ai-standards/` directory contains the detailed standards. All tools read these for context:

- Creating a REST endpoint → `api-guidelines.md` + `architecture.md`
- Adding security → `security.md`
- Writing tests → `testing.md`
- Database changes → `database.md`

### Why Multiple Entry Points?

| Layer | Purpose | Updated By |
|-------|---------|------------|
| `.ai-standards/` | Detailed technical standards with code examples | `standards/` via scripts |
| `company.mdc` | Cursor-specific rules and generation instructions | `templates/company.mdc` |
| `copilot-instructions.md` | Copilot repo-wide instructions | `templates/copilot-instructions.md` |
| `springboot.instructions.md` | Copilot path-specific rules for Java/Spring | `templates/springboot.instructions.md` |
| `AGENTS.md` | Universal agent instructions | `templates/AGENTS.md` |

Standards content lives in one place. Entry-point files are thin wrappers that tell each tool where to find the standards.

## Usage in Development

Once installed, developers use standards through Cursor or GitHub Copilot prompts:

```text
"Create a Candidate module with CRUD endpoints"
```

Both tools will generate:

```text
CandidateController.java     ← @RestController, ResponseEntity, @Valid, OpenAPI
CandidateService.java        ← Interface
CandidateServiceImpl.java    ← @Service, @Transactional, business logic
CandidateRepository.java     ← JpaRepository
Candidate.java               ← JPA entity with auditing
CreateCandidateRequest.java  ← Request DTO with validation
CandidateResponse.java       ← Response DTO
CandidateMapper.java         ← Entity ↔ DTO mapping
CandidateServiceImplTest.java
CandidateControllerTest.java
GlobalExceptionHandler.java  ← If not already present
```

All generated code follows the installed standards.

## Maintaining Standards

### Adding a new standard

1. Create `standards/new-standard.md` in this repository.
2. Reference it in all entry-point templates:
   - `templates/company.mdc`
   - `templates/copilot-instructions.md`
   - `templates/springboot.instructions.md`
   - `templates/AGENTS.md`
3. Run `./scripts/update.sh --force` in all projects, or let teams update on their schedule.

### Modifying an existing standard

1. Edit the file in `standards/`.
2. Commit and tag a release (e.g., `v1.1.0`).
3. Teams run `./scripts/update.sh` to pull changes.

### Versioning

Tag releases of this repository to track which standards version each project uses:

```bash
git tag -a v1.0.0 -m "Initial backend standards release"
```

## Future Evolution

This repository is designed for a clean migration path from shell scripts to enterprise tooling.

### Phase 1: Shell Scripts (Current)

```bash
./scripts/init.sh /path/to/service
./scripts/update.sh /path/to/service
```

**Pros:** Zero dependencies, works immediately, no build tool required.
**Cons:** Manual execution, no version pinning, no CI integration.

### Phase 2: Java CLI

```bash
# Install CLI
curl -sL https://company.com/backend-standards/install.sh | bash

# Use in any project
backend-standards init
backend-standards update --force
backend-standards validate    # Check project compliance
```

Implementation approach:

- Package `standards/` and `templates/` as classpath resources in a fat JAR.
- Use Picocli for command parsing.
- Distribute via GitHub Releases or company artifact repository.
- The CLI wraps the same file-copy logic as `init.sh` and `update.sh`.

```text
backend-standards-cli/
├── src/main/java/com/company/standards/
│   ├── InitCommand.java
│   ├── UpdateCommand.java
│   ├── ValidateCommand.java
│   └── StandardsInstaller.java
└── src/main/resources/
    ├── standards/          # Same files as this repo
    └── templates/
```

### Phase 3: Maven Plugin

```xml
<plugin>
    <groupId>com.company</groupId>
    <artifactId>backend-standards-maven-plugin</artifactId>
    <version>1.0.0</version>
</plugin>
```

```bash
mvn com.company:backend-standards-maven-plugin:init
mvn com.company:backend-standards-maven-plugin:update
mvn com.company:backend-standards-maven-plugin:validate
```

Implementation approach:

- Maven Mojo classes (`AbstractMojo`) delegate to the same `StandardsInstaller` class used by the CLI.
- Bind to Maven lifecycle phases for CI integration.
- Publish to company Maven repository (Nexus/Artifactory).

```text
backend-standards-maven-plugin/
├── src/main/java/com/company/standards/maven/
│   ├── InitMojo.java          # @Mojo(name = "init")
│   ├── UpdateMojo.java        # @Mojo(name = "update")
│   └── ValidateMojo.java    # @Mojo(name = "validate")
└── src/main/resources/
    ├── standards/
    └── templates/
```

### Phase 4: Gradle Plugin

```gradle
plugins {
    id 'com.company.backend-standards' version '1.0.0'
}
```

```bash
./gradlew initBackendStandards
./gradlew updateBackendStandards
./gradlew validateBackendStandards
```

Implementation approach:

- Gradle plugin wraps the same `StandardsInstaller` core library.
- Register tasks via `Plugin<Project>` implementation.
- Publish to Gradle Plugin Portal or company repository.

### Shared Core Library

All distribution methods share one core:

```text
                    ┌─────────────────────┐
                    │  standards/         │
                    │  templates/         │
                    │  (this repository)  │
                    └────────┬────────────┘
                             │
                    ┌────────▼────────────┐
                    │  StandardsInstaller  │
                    │  (shared Java lib)   │
                    └────────┬────────────┘
              ┌──────────────┼──────────────┐
              │              │              │
        ┌─────▼─────┐ ┌─────▼─────┐ ┌─────▼──────┐
        │  init.sh   │ │ Java CLI  │ │ Maven/Gradle│
        │  update.sh │ │           │ │   Plugin    │
        └───────────┘ └───────────┘ └────────────┘
```

The shell scripts (Phase 1) remain supported indefinitely for projects that prefer zero-dependency installation.

## Comparison with Frontend Standards

| Aspect | Frontend (`@company/frontend-standards`) | Backend (`company-backend-standards`) |
|--------|------------------------------------------|-----------------------------------|
| Distribution | npm package | Git repo + shell scripts (→ plugins later) |
| Install command | `npm install @company/frontend-standards` | `./scripts/init.sh` |
| Standards location | `node_modules/@company/frontend-standards/` | `.ai-standards/` |
| Cursor | `.cursor/rules/company.mdc` | `.cursor/rules/company.mdc` |
| GitHub Copilot | `.github/copilot-instructions.md` | `.github/copilot-instructions.md` |
| All agents | `AGENTS.md` | `AGENTS.md` |
| Update command | `npm update @company/frontend-standards` | `./scripts/update.sh` |

## Contributing

1. Propose changes via pull request to this repository.
2. Standards changes require review from at least one senior backend engineer.
3. Tag a new version after merging standards changes.
4. Notify teams to run `update.sh`.

## License

Internal use only — Company Engineering.
