# Exception Handling Standards

Centralized, consistent error handling across all Spring Boot services.

## Principles

1. **One global handler** — all exceptions flow through `@RestControllerAdvice`.
2. **Domain exceptions** — services throw typed exceptions, never generic `RuntimeException`.
3. **Consistent error response** — every error returns the same `ErrorResponse` structure.
4. **No stack traces in responses** — log internally, return safe messages to clients.
5. **Correct HTTP status codes** — map each exception type to the appropriate status.

## Error Response DTO

```java
@Getter
@Builder
public class ErrorResponse {

    private Instant timestamp;
    private int status;
    private String error;
    private String message;
    private String path;
    private List<FieldError> errors;

    @Getter
    @Builder
    public static class FieldError {
        private String field;
        private String message;
        private Object rejectedValue;
    }
}
```

## Domain Exception Hierarchy

```java
public abstract class DomainException extends RuntimeException {

    private final String errorCode;

    protected DomainException(String message, String errorCode) {
        super(message);
        this.errorCode = errorCode;
    }

    public String getErrorCode() {
        return errorCode;
    }
}

public class ResourceNotFoundException extends DomainException {
    public ResourceNotFoundException(String resource, Object id) {
        super("%s not found with id: %s".formatted(resource, id), "RESOURCE_NOT_FOUND");
    }
}

public class DuplicateResourceException extends DomainException {
    public DuplicateResourceException(String message) {
        super(message, "DUPLICATE_RESOURCE");
    }
}

public class BusinessRuleViolationException extends DomainException {
    public BusinessRuleViolationException(String message) {
        super(message, "BUSINESS_RULE_VIOLATION");
    }
}
```

## Global Exception Handler

```java
@RestControllerAdvice
@Slf4j
public class GlobalExceptionHandler {

    @ExceptionHandler(ResourceNotFoundException.class)
    public ResponseEntity<ErrorResponse> handleNotFound(
            ResourceNotFoundException ex, HttpServletRequest request) {
        log.warn("Resource not found: {}", ex.getMessage());
        return buildResponse(HttpStatus.NOT_FOUND, ex.getMessage(), request.getRequestURI(), null);
    }

    @ExceptionHandler(DuplicateResourceException.class)
    public ResponseEntity<ErrorResponse> handleDuplicate(
            DuplicateResourceException ex, HttpServletRequest request) {
        log.warn("Duplicate resource: {}", ex.getMessage());
        return buildResponse(HttpStatus.CONFLICT, ex.getMessage(), request.getRequestURI(), null);
    }

    @ExceptionHandler(BusinessRuleViolationException.class)
    public ResponseEntity<ErrorResponse> handleBusinessRule(
            BusinessRuleViolationException ex, HttpServletRequest request) {
        log.warn("Business rule violation: {}", ex.getMessage());
        return buildResponse(HttpStatus.UNPROCESSABLE_ENTITY, ex.getMessage(), request.getRequestURI(), null);
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<ErrorResponse> handleValidation(
            MethodArgumentNotValidException ex, HttpServletRequest request) {
        List<ErrorResponse.FieldError> fieldErrors = ex.getBindingResult()
                .getFieldErrors()
                .stream()
                .map(error -> ErrorResponse.FieldError.builder()
                        .field(error.getField())
                        .message(error.getDefaultMessage())
                        .rejectedValue(error.getRejectedValue())
                        .build())
                .toList();

        return buildResponse(HttpStatus.BAD_REQUEST, "Validation failed",
                request.getRequestURI(), fieldErrors);
    }

    @ExceptionHandler(AccessDeniedException.class)
    public ResponseEntity<ErrorResponse> handleAccessDenied(
            AccessDeniedException ex, HttpServletRequest request) {
        return buildResponse(HttpStatus.FORBIDDEN, "Access denied",
                request.getRequestURI(), null);
    }

    @ExceptionHandler(Exception.class)
    public ResponseEntity<ErrorResponse> handleUnexpected(
            Exception ex, HttpServletRequest request) {
        log.error("Unexpected error on {}: {}", request.getRequestURI(), ex.getMessage(), ex);
        return buildResponse(HttpStatus.INTERNAL_SERVER_ERROR,
                "An unexpected error occurred", request.getRequestURI(), null);
    }

    private ResponseEntity<ErrorResponse> buildResponse(
            HttpStatus status, String message, String path,
            List<ErrorResponse.FieldError> errors) {
        ErrorResponse body = ErrorResponse.builder()
                .timestamp(Instant.now())
                .status(status.value())
                .error(status.getReasonPhrase())
                .message(message)
                .path(path)
                .errors(errors)
                .build();
        return ResponseEntity.status(status).body(body);
    }
}
```

## Exception-to-Status Mapping

| Exception                          | HTTP Status |
|------------------------------------|-------------|
| `ResourceNotFoundException`        | 404         |
| `DuplicateResourceException`       | 409         |
| `BusinessRuleViolationException`   | 422         |
| `MethodArgumentNotValidException`  | 400         |
| `AccessDeniedException`            | 403         |
| `AuthenticationException`          | 401         |
| `Exception` (catch-all)            | 500         |

## Service Layer Rules

- Throw `ResourceNotFoundException` when `Optional` is empty.
- Throw `DuplicateResourceException` when uniqueness constraints are violated.
- Throw `BusinessRuleViolationException` for domain rule failures.
- Never catch exceptions in services unless adding context and rethrowing.

```java
public CandidateResponse findById(Long id) {
    return candidateRepository.findById(id)
            .map(candidateMapper::toResponse)
            .orElseThrow(() -> new ResourceNotFoundException("Candidate", id));
}
```

## Controller Layer Rules

- Do **not** use try-catch in controllers — let the global handler manage all errors.
- Use `@Valid` to trigger validation exceptions automatically.

## Logging on Exceptions

| Level   | When                                    |
|---------|-----------------------------------------|
| `WARN`  | Expected business exceptions (404, 409) |
| `ERROR` | Unexpected exceptions (500) with stack  |
| `DEBUG` | Validation failures in development      |

## Prohibited

- Empty catch blocks
- Catching `Exception` in service methods without rethrowing
- Returning different error JSON shapes per endpoint
- Including stack traces or SQL errors in API responses
- Using HTTP 200 with an error body
