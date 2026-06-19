# API Guidelines

REST API design standards for all company Spring Boot services.

## URL Conventions

- Base path: `/api/v1/{resource}`
- Use **plural nouns** for resource names: `/candidates`, `/orders`.
- Use **kebab-case** for multi-word resources: `/job-applications`.
- Nest sub-resources logically: `/candidates/{id}/applications`.
- Internal service-to-service APIs: `/internal/v1/{resource}`.

## HTTP Methods

| Method   | Purpose              | Idempotent | Safe |
|----------|----------------------|------------|------|
| `GET`    | Retrieve resource(s) | Yes        | Yes  |
| `POST`   | Create resource      | No         | No   |
| `PUT`    | Full replace         | Yes        | No   |
| `PATCH`  | Partial update       | No         | No   |
| `DELETE` | Remove resource      | Yes        | No   |

## HTTP Status Codes

| Code | When to Use                                      |
|------|--------------------------------------------------|
| 200  | Successful GET, PUT, PATCH, DELETE with body     |
| 201  | Successful POST (resource created)               |
| 204  | Successful DELETE or action with no body         |
| 400  | Validation failure, malformed request            |
| 401  | Missing or invalid authentication token          |
| 403  | Authenticated but insufficient permissions       |
| 404  | Resource not found                               |
| 409  | Conflict (duplicate email, stale version)        |
| 422  | Semantically invalid (business rule violation)   |
| 500  | Unexpected server error (never expose internals) |

## Response Format

Always return `ResponseEntity<T>` — never raw objects or primitives from controllers.

### Single Resource

```json
{
  "id": 1,
  "firstName": "Jane",
  "lastName": "Doe",
  "email": "jane.doe@company.com",
  "createdAt": "2026-01-15T10:30:00Z"
}
```

### Paginated Collection

```json
{
  "content": [ ... ],
  "page": 0,
  "size": 20,
  "totalElements": 150,
  "totalPages": 8
}
```

Use Spring Data `Page<T>` mapped to a `PagedResponse<T>` wrapper DTO.

### Error Response

```json
{
  "timestamp": "2026-06-19T14:22:00Z",
  "status": 400,
  "error": "Bad Request",
  "message": "Validation failed",
  "path": "/api/v1/candidates",
  "errors": [
    {
      "field": "email",
      "message": "must be a valid email address"
    }
  ]
}
```

Use a consistent `ErrorResponse` DTO across all services (see `exception-handling.md`).

## Pagination

- Query parameters: `?page=0&size=20&sort=createdAt,desc`
- Default page size: 20. Maximum: 100.
- Always return total count and page metadata.

```java
@GetMapping
public ResponseEntity<PagedResponse<CandidateResponse>> list(
        @RequestParam(defaultValue = "0") int page,
        @RequestParam(defaultValue = "20") @Max(100) int size,
        @RequestParam(defaultValue = "createdAt,desc") String sort) {
    return ResponseEntity.ok(candidateService.findAll(page, size, sort));
}
```

## Filtering and Search

- Use query parameters for simple filters: `?status=ACTIVE&department=engineering`.
- Use a dedicated search endpoint for complex queries: `POST /api/v1/candidates/search`.
- Never expose database column names in API parameters.

## Versioning

- URL path versioning: `/api/v1/`, `/api/v2/`.
- Maintain backward compatibility within a major version.
- Deprecate endpoints with `Sunset` response header before removal.

## Request Headers

| Header              | Purpose                              |
|---------------------|--------------------------------------|
| `Authorization`     | Bearer JWT token                     |
| `Content-Type`      | `application/json`                   |
| `Accept`            | `application/json`                   |
| `X-Request-Id`      | Client-provided correlation ID       |
| `X-Idempotency-Key` | Idempotent POST/PUT operations       |

## OpenAPI / Swagger

- Expose Swagger UI at `/swagger-ui.html` (non-prod) or behind auth (prod).
- Every endpoint must have `@Operation`, `@ApiResponse` annotations.
- Group endpoints with `@Tag(name = "Candidates")`.
- Generate OpenAPI spec as part of CI and publish to API portal.

## CORS

- Configure CORS explicitly in `SecurityConfig` — never use `@CrossOrigin` on individual controllers in production.
- Whitelist known frontend origins per environment.

## Rate Limiting

- Apply rate limiting at the API gateway level.
- Return `429 Too Many Requests` with `Retry-After` header when limits are exceeded.

## Prohibited

- Verbs in URLs: `/getCandidate`, `/createOrder`
- Exposing internal IDs of other services without namespacing
- Returning stack traces or SQL errors in responses
- Using `200 OK` for failed operations
