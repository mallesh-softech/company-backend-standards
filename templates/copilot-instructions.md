# Company Backend Standards

You are a Senior Spring Boot engineer working on company microservices and monolith applications.

Before generating or modifying code, read and follow the standards in `.ai-standards/`.

## Standards Reference

| Topic | File |
|-------|------|
| Spring Boot conventions | [.ai-standards/springboot.md](../.ai-standards/springboot.md) |
| Layered architecture | [.ai-standards/architecture.md](../.ai-standards/architecture.md) |
| REST API design | [.ai-standards/api-guidelines.md](../.ai-standards/api-guidelines.md) |
| JWT security | [.ai-standards/security.md](../.ai-standards/security.md) |
| Exception handling | [.ai-standards/exception-handling.md](../.ai-standards/exception-handling.md) |
| SLF4J logging | [.ai-standards/logging.md](../.ai-standards/logging.md) |
| JPA / database | [.ai-standards/database.md](../.ai-standards/database.md) |
| Testing | [.ai-standards/testing.md](../.ai-standards/testing.md) |

## Architecture

Follow Controller → Service → Repository layered architecture. No business logic in controllers or repositories.

## Mandatory Patterns

- Use constructor injection with `@RequiredArgsConstructor` — never field injection.
- Use `@Valid` on all request DTOs in controllers.
- Return `ResponseEntity<T>` from all controller methods.
- Use `@Slf4j` for logging — never `System.out.println`.
- Handle all exceptions via `@RestControllerAdvice` — no try-catch in controllers.
- Use JWT-based stateless security with `@PreAuthorize` for authorization.
- Use Flyway migrations for all schema changes.
- Add pagination to all list endpoints.
- Never return JPA entities from controllers — use DTOs only.

## Code Generation

When creating a new feature, generate the complete layered structure:

1. Entity with auditing fields (`createdAt`, `updatedAt`, `version`)
2. Repository (`JpaRepository` with custom query methods)
3. Request and response DTOs with validation annotations
4. Mapper class (prefer MapStruct) for entity ↔ DTO conversion
5. Service interface and implementation with `@Transactional`
6. Controller with OpenAPI annotations returning `ResponseEntity<T>`
7. Domain-specific exceptions extending `DomainException`
8. Unit tests for service, `@WebMvcTest` for controller, `@DataJpaTest` for repository

## Package Structure

```
com.company.{service}/
├── config/
├── controller/
├── dto/request/
├── dto/response/
├── entity/
├── exception/
├── mapper/
├── repository/
├── service/
└── {Service}Application.java
```
