# Company Backend Standards

This project uses company Spring Boot backend standards installed from [company-backend-standards](https://github.com/mallesh-softech/company-backend-standards).

All AI agents (Cursor, GitHub Copilot, and others) must follow the standards in `.ai-standards/`.

## Standards

| Standard | File |
|----------|------|
| Spring Boot conventions | `.ai-standards/springboot.md` |
| Layered architecture | `.ai-standards/architecture.md` |
| REST API design | `.ai-standards/api-guidelines.md` |
| JWT security | `.ai-standards/security.md` |
| Exception handling | `.ai-standards/exception-handling.md` |
| SLF4J logging | `.ai-standards/logging.md` |
| JPA / database | `.ai-standards/database.md` |
| Testing | `.ai-standards/testing.md` |

## Architecture

```
Controller → Service → Repository → Database
```

- No business logic in controllers or repositories.
- Use DTOs for all API input and output — never expose JPA entities.

## Mandatory Patterns

- Constructor injection with `@RequiredArgsConstructor`
- `@Valid` on request DTOs
- `ResponseEntity<T>` on controller methods
- `@Slf4j` for logging
- `@RestControllerAdvice` for exception handling
- JWT stateless security with `@PreAuthorize`
- Flyway for schema migrations
- Pagination on list endpoints

## Tool Integration

| Tool | Entry Point |
|------|-------------|
| Cursor | `.cursor/rules/company.mdc` |
| GitHub Copilot | `.github/copilot-instructions.md` |
| GitHub Copilot (Java files) | `.github/instructions/springboot.instructions.md` |
| All agents | This file (`AGENTS.md`) |
