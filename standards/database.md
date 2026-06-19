# Database Standards

JPA and database best practices for Spring Boot services.

## Entity Design

```java
@Entity
@Table(name = "candidates")
@Getter
@Setter
@NoArgsConstructor
@EntityListeners(AuditingEntityListener.class)
public class Candidate {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, length = 100)
    private String firstName;

    @Column(nullable = false, length = 100)
    private String lastName;

    @Column(nullable = false, unique = true, length = 255)
    private String email;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private CandidateStatus status;

    @CreatedDate
    @Column(nullable = false, updatable = false)
    private Instant createdAt;

    @LastModifiedDate
    @Column(nullable = false)
    private Instant updatedAt;

    @Version
    private Long version;
}
```

## Naming Conventions

| Element        | Convention              | Example                |
|----------------|-------------------------|------------------------|
| Table          | snake_case, plural      | `job_applications`     |
| Column         | snake_case              | `first_name`           |
| Entity class   | PascalCase, singular    | `JobApplication`       |
| Repository     | `{Entity}Repository`    | `JobApplicationRepository` |
| Foreign key    | `{referenced_table}_id`   | `candidate_id`         |

## Repository Guidelines

- Extend `JpaRepository<Entity, ID>` for standard CRUD.
- Use `@Query` with named parameters for complex queries.
- Return `Optional<T>` for single-result lookups.
- Use `@EntityGraph` to control fetch strategy and prevent N+1.

```java
@Repository
public interface CandidateRepository extends JpaRepository<Candidate, Long> {

    Optional<Candidate> findByEmail(String email);

    @EntityGraph(attributePaths = {"applications"})
    @Query("SELECT c FROM Candidate c WHERE c.status = :status")
    List<Candidate> findByStatusWithApplications(@Param("status") CandidateStatus status);

    boolean existsByEmail(String email);
}
```

## Transaction Management

- Place `@Transactional` on **service methods**, never on controllers or repositories.
- Use `readOnly = true` for query-only service methods.
- Default propagation: `REQUIRED`. Use `REQUIRES_NEW` only for independent sub-transactions.
- Keep transactions short — no external API calls inside `@Transactional` methods.

```java
@Service
@Transactional(readOnly = true)
public class CandidateServiceImpl implements CandidateService {

    @Override
    @Transactional
    public CandidateResponse create(CreateCandidateRequest request) {
        // write operation — readOnly=false (default for this method)
    }

    @Override
    public CandidateResponse findById(Long id) {
        // read operation — inherits readOnly=true from class level
    }
}
```

## Migrations

- Use **Flyway** or **Liquibase** for all schema changes — never rely on `ddl-auto=update` in non-local environments.
- Name migration files sequentially: `V001__create_candidates_table.sql`.
- Every migration must be idempotent or explicitly non-repeatable.
- Never modify a migration that has been applied to any shared environment.

```sql
-- V001__create_candidates_table.sql
CREATE TABLE candidates (
    id          BIGSERIAL PRIMARY KEY,
    first_name  VARCHAR(100)  NOT NULL,
    last_name   VARCHAR(100)  NOT NULL,
    email       VARCHAR(255)  NOT NULL UNIQUE,
    status      VARCHAR(20)   NOT NULL DEFAULT 'ACTIVE',
    created_at  TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
    version     BIGINT        NOT NULL DEFAULT 0
);

CREATE INDEX idx_candidates_status ON candidates(status);
CREATE INDEX idx_candidates_email ON candidates(email);
```

## Connection Pooling

- Use **HikariCP** (Spring Boot default) with tuned pool settings.
- Never use the default pool size in production.

```yaml
spring:
  datasource:
    hikari:
      maximum-pool-size: 10
      minimum-idle: 5
      idle-timeout: 300000
      max-lifetime: 1800000
      connection-timeout: 30000
```

## Query Performance

- Add indexes for columns used in WHERE, JOIN, and ORDER BY clauses.
- Use pagination for all list endpoints — never return unbounded result sets.
- Avoid `SELECT *` — use DTO projections or `@EntityGraph` for required fields.
- Monitor slow queries via Hibernate statistics or pg_stat_statements.
- Use `@BatchSize(size = 25)` on collections to reduce N+1 queries.

## Auditing

Enable JPA auditing for `createdAt`, `updatedAt`, and `createdBy` fields:

```java
@Configuration
@EnableJpaAuditing
public class JpaAuditingConfig {
}
```

## Soft Delete

- Use a `deleted` boolean flag or `deleted_at` timestamp for soft deletes.
- Apply `@SQLRestriction("deleted = false")` on entities (Hibernate 6.3+).
- Never physically delete records that require audit trails.

## Multi-Tenancy

- For shared-database multi-tenancy, use a `tenant_id` column with Hibernate filters.
- For database-per-tenant, configure dynamic datasource routing.
- Always scope queries by tenant — never rely on application-level filtering alone.

## Environment Configuration

| Environment | `ddl-auto` | Migration Tool |
|-------------|------------|----------------|
| `local`     | `validate` | Flyway         |
| `dev`       | `validate` | Flyway         |
| `staging`   | `validate` | Flyway         |
| `prod`      | `validate` | Flyway         |

## Prohibited

- `ddl-auto: create` or `create-drop` outside local ephemeral environments
- Native SQL with string concatenation (SQL injection risk)
- `@Transactional` on controller or repository classes
- Unbounded `findAll()` without pagination in production endpoints
- Storing large blobs in the primary database — use object storage
