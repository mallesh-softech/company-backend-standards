---
name: Spring Boot Backend Standards
description: Company Spring Boot coding standards for Java, Maven, Gradle, and configuration files.
applyTo: "**/*.{java,xml,gradle,yml,yaml}"
---

# Spring Boot Backend Standards

Apply company backend standards when working on Java source files, build files, or Spring configuration.

## Standards Reference

Read the relevant standard before generating or modifying code:

- [springboot.md](../../.ai-standards/springboot.md) — DI, stereotypes, validation, profiles
- [architecture.md](../../.ai-standards/architecture.md) — Controller → Service → Repository
- [api-guidelines.md](../../.ai-standards/api-guidelines.md) — REST, HTTP status codes, pagination
- [security.md](../../.ai-standards/security.md) — JWT, RBAC, secrets
- [exception-handling.md](../../.ai-standards/exception-handling.md) — Global handler, domain exceptions
- [logging.md](../../.ai-standards/logging.md) — SLF4J, MDC, structured logging
- [database.md](../../.ai-standards/database.md) — JPA, Flyway, transactions
- [testing.md](../../.ai-standards/testing.md) — Unit, integration, API tests

## Layer Rules

- Controllers: HTTP mapping, `@Valid` on request DTOs, `ResponseEntity<T>` responses only.
- Services: business logic, `@Transactional`, throw domain exceptions.
- Repositories: data access only, return `Optional<T>` for single lookups.

## Prohibited

- Field injection (`@Autowired` on fields)
- Business logic in controllers or repositories
- Returning JPA entities from controllers
- `System.out.println` or `e.printStackTrace()`
- Catching `Exception` in services without rethrowing
- `ddl-auto: create` or `create-drop` outside local environments

## Review Checklist

- No JPA entities exposed in API responses
- Correct HTTP status codes per api-guidelines.md
- All exceptions handled by GlobalExceptionHandler
- No passwords, tokens, or PII in logs
- Tests cover happy path and error cases
