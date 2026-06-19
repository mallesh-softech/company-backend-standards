# Spring Boot Standards

Enterprise conventions for all Spring Boot microservices and monolith applications.

## Dependency Injection

- Use **constructor injection** exclusively.
- Do **not** use field injection (`@Autowired` on fields).
- Do **not** use setter injection unless required for framework integration.
- Mark constructor parameters as `final` to enforce immutability.

```java
@Service
@RequiredArgsConstructor
public class CandidateService {

    private final CandidateRepository candidateRepository;
    private final CandidateMapper candidateMapper;
}
```

## Stereotype Annotations

| Layer        | Annotation       | Responsibility                          |
|--------------|------------------|-----------------------------------------|
| REST API     | `@RestController`| HTTP request/response handling only     |
| Business     | `@Service`       | Business logic and orchestration        |
| Persistence  | `@Repository`    | Data access via JPA or custom queries   |
| Configuration| `@Configuration` | Bean definitions and app configuration  |

## Application Structure

```
com.company.{service}/
├── config/           # Security, OpenAPI, Jackson, async
├── controller/       # REST controllers
├── dto/
│   ├── request/      # Incoming request DTOs
│   └── response/      # Outgoing response DTOs
├── entity/           # JPA entities
├── exception/        # Custom exceptions and global handler
├── mapper/           # Entity ↔ DTO mapping
├── repository/       # Spring Data JPA repositories
├── service/          # Business logic interfaces and impls
└── {Service}Application.java
```

## Configuration

- Externalize all environment-specific values in `application.yml` or `application-{profile}.yml`.
- Never hardcode secrets, URLs, or credentials in source code.
- Use `@ConfigurationProperties` for typed, validated configuration groups.
- Enable Spring Boot Actuator for health checks and metrics in all deployed services.

```yaml
spring:
  application:
    name: candidate-service

management:
  endpoints:
    web:
      exposure:
        include: health,info,metrics,prometheus
```

## Validation

- Validate all incoming request DTOs with `@Valid` at the controller layer.
- Use Jakarta Bean Validation annotations (`@NotBlank`, `@Email`, `@Size`, `@Pattern`).
- Create custom validators for complex cross-field rules.

```java
@PostMapping
public ResponseEntity<CandidateResponse> create(
        @Valid @RequestBody CreateCandidateRequest request) {
    return ResponseEntity.status(HttpStatus.CREATED)
            .body(candidateService.create(request));
}
```

## API Documentation

- Use **SpringDoc OpenAPI** (`springdoc-openapi-starter-webmvc-ui`) for Swagger UI.
- Annotate controllers with `@Tag`, `@Operation`, and `@ApiResponse`.
- Document all request/response schemas via DTO annotations.

## Async and Scheduling

- Use `@Async` with a configured `TaskExecutor` bean — never the default unbounded executor.
- Use `@Scheduled` only in dedicated scheduler classes, not in service classes.
- Propagate MDC context into async threads for trace continuity.

## Profiles

| Profile   | Purpose                              |
|-----------|--------------------------------------|
| `local`   | Developer machine, H2 or local DB    |
| `dev`     | Shared development environment       |
| `staging` | Pre-production validation            |
| `prod`    | Production deployment                |

## Versioning

- Pin Spring Boot version in the parent POM or BOM.
- Use a company-wide BOM (`dependencyManagement`) for consistent library versions.
- Run `mvn dependency:analyze` in CI to detect unused or undeclared dependencies.

## Prohibited Patterns

- `@Autowired` on fields
- Business logic in controllers or repositories
- Returning JPA entities directly from controllers
- `System.out.println` — use SLF4J (see `logging.md`)
- Catching `Exception` without rethrowing or mapping (see `exception-handling.md`)
- `@Transactional` on controller methods
