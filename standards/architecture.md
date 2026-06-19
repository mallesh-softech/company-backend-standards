# Architecture Standards

Layered architecture for Spring Boot services with clear separation of concerns.

## Layer Model

```
Client (HTTP / Message Queue)
        ↓
   Controller          ← HTTP mapping, validation trigger, response wrapping
        ↓
    Service            ← Business logic, transactions, orchestration
        ↓
   Repository          ← Data access only
        ↓
   Database / External API
```

## Layer Responsibilities

### Controller Layer

- Map HTTP verbs and paths to service methods.
- Accept and validate request DTOs (`@Valid`).
- Return `ResponseEntity<T>` with correct HTTP status codes.
- **No** business logic, database access, or transaction management.

```java
@RestController
@RequestMapping("/api/v1/candidates")
@RequiredArgsConstructor
@Tag(name = "Candidates")
public class CandidateController {

    private final CandidateService candidateService;

    @GetMapping("/{id}")
    @Operation(summary = "Get candidate by ID")
    public ResponseEntity<CandidateResponse> getById(@PathVariable Long id) {
        return ResponseEntity.ok(candidateService.findById(id));
    }
}
```

### Service Layer

- Implement all business rules and domain logic.
- Own transaction boundaries (`@Transactional`).
- Coordinate between repositories and external services.
- Map entities to DTOs via dedicated mapper classes.
- Throw domain-specific exceptions (never raw `RuntimeException`).

```java
@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class CandidateServiceImpl implements CandidateService {

    private final CandidateRepository candidateRepository;
    private final CandidateMapper candidateMapper;

    @Override
    @Transactional
    public CandidateResponse create(CreateCandidateRequest request) {
        Candidate entity = candidateMapper.toEntity(request);
        Candidate saved = candidateRepository.save(entity);
        return candidateMapper.toResponse(saved);
    }
}
```

### Repository Layer

- Extend `JpaRepository<Entity, ID>` or define custom `@Query` methods.
- **No** business logic — only data retrieval and persistence.
- Use `@EntityGraph` or fetch joins to avoid N+1 queries.
- Return `Optional<T>` for single-entity lookups.

```java
@Repository
public interface CandidateRepository extends JpaRepository<Candidate, Long> {

    Optional<Candidate> findByEmail(String email);

    boolean existsByEmail(String email);
}
```

## DTO Pattern

Never expose JPA entities outside the service layer.

| Type              | Package              | Purpose                        |
|-------------------|----------------------|--------------------------------|
| Request DTO       | `dto.request`        | Incoming API payloads          |
| Response DTO      | `dto.response`       | Outgoing API representations   |
| Entity            | `entity`             | JPA persistence model          |

Use dedicated mapper classes (MapStruct recommended) — do not map inline in controllers.

## Package-by-Feature (Preferred for Microservices)

For microservices, organize by feature within each layer:

```
service/candidate/
├── CandidateController.java
├── CandidateService.java
├── CandidateServiceImpl.java
├── CandidateRepository.java
├── Candidate.java
├── CandidateMapper.java
├── CreateCandidateRequest.java
└── CandidateResponse.java
```

## Cross-Cutting Concerns

| Concern            | Location                          |
|--------------------|-----------------------------------|
| Security / JWT     | `config/SecurityConfig.java`      |
| Exception handling | `exception/GlobalExceptionHandler`|
| Logging / MDC      | `config/LoggingFilter.java`       |
| OpenAPI            | `config/OpenApiConfig.java`       |
| Auditing           | `config/JpaAuditingConfig.java`   |

## Inter-Service Communication

- **Synchronous**: Use `RestTemplate` or `WebClient` with circuit breaker (Resilience4j).
- **Asynchronous**: Use message brokers (Kafka, RabbitMQ) for event-driven flows.
- Always define explicit DTOs for inter-service contracts — never share JPA entities.
- Version internal APIs (`/internal/v1/...`) separately from public APIs.

## Monolith vs Microservice

| Aspect           | Monolith                          | Microservice                      |
|------------------|-----------------------------------|-----------------------------------|
| Package layout   | Package-by-feature within modules | One repo per bounded context      |
| Database         | Shared schema with clear ownership| Database per service              |
| Transactions     | `@Transactional` across modules   | Saga / eventual consistency       |
| Shared code      | Common library JAR                | Published client SDK or events    |

## Design Principles

1. **Single Responsibility** — each class has one reason to change.
2. **Dependency Inversion** — depend on interfaces, not implementations.
3. **Open/Closed** — extend behavior via composition, not modification.
4. **No circular dependencies** between layers or packages.
5. **Idempotent APIs** — PUT and DELETE must be safely repeatable.
