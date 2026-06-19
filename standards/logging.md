# Logging Standards

Structured logging with SLF4J and Logback for all Spring Boot services.

## Logger Declaration

- Use SLF4J with Lombok `@Slf4j` or explicit `LoggerFactory`.
- Never use `System.out.println`, `e.printStackTrace()`, or `java.util.logging`.

```java
@Slf4j
@Service
@RequiredArgsConstructor
public class CandidateServiceImpl implements CandidateService {

    public CandidateResponse create(CreateCandidateRequest request) {
        log.info("Creating candidate with email={}", request.getEmail());
        // ...
        log.debug("Candidate created with id={}", saved.getId());
        return candidateMapper.toResponse(saved);
    }
}
```

## Log Levels

| Level   | Usage                                                    |
|---------|----------------------------------------------------------|
| `ERROR` | Unexpected failures requiring immediate attention        |
| `WARN`  | Recoverable issues, deprecated usage, auth failures      |
| `INFO`  | Significant business events (create, update, delete)     |
| `DEBUG` | Detailed flow information for troubleshooting            |
| `TRACE` | Very verbose internals (disabled in production)          |

### Environment Defaults

| Environment | Root Level | Application Level |
|-------------|------------|-------------------|
| `local`     | INFO       | DEBUG             |
| `dev`       | INFO       | DEBUG             |
| `staging`   | WARN       | INFO              |
| `prod`      | WARN       | INFO              |

## Structured Logging

Use key-value pairs in log messages for searchability. In production, prefer JSON structured logging.

```java
log.info("Order placed orderId={} customerId={} amount={}", orderId, customerId, amount);
```

### JSON Logging (Production)

Configure Logback with `logstash-logback-encoder` for JSON output:

```xml
<!-- logback-spring.xml -->
<appender name="JSON" class="ch.qos.logback.core.ConsoleAppender">
    <encoder class="net.logstash.logback.encoder.LogstashEncoder">
        <includeMdcKeyName>traceId</includeMdcKeyName>
        <includeMdcKeyName>spanId</includeMdcKeyName>
        <includeMdcKeyName>userId</includeMdcKeyName>
    </encoder>
</appender>
```

## MDC (Mapped Diagnostic Context)

Propagate correlation IDs across the request lifecycle.

```java
@Component
@Order(Ordered.HIGHEST_PRECEDENCE)
public class CorrelationIdFilter extends OncePerRequestFilter {

    private static final String CORRELATION_ID_HEADER = "X-Request-Id";
    private static final String CORRELATION_ID_MDC_KEY = "traceId";

    @Override
    protected void doFilterInternal(HttpServletRequest request,
                                    HttpServletResponse response,
                                    FilterChain filterChain) throws ServletException, IOException {
        String correlationId = request.getHeader(CORRELATION_ID_HEADER);
        if (correlationId == null || correlationId.isBlank()) {
            correlationId = UUID.randomUUID().toString();
        }
        MDC.put(CORRELATION_ID_MDC_KEY, correlationId);
        response.setHeader(CORRELATION_ID_HEADER, correlationId);
        try {
            filterChain.doFilter(request, response);
        } finally {
            MDC.clear();
        }
    }
}
```

## What to Log

| Event                    | Level | Example                                          |
|--------------------------|-------|--------------------------------------------------|
| Service method entry     | DEBUG | `Finding candidate id={}`                        |
| Resource created         | INFO  | `Candidate created id={} email={}`               |
| Resource updated         | INFO  | `Candidate updated id={}`                        |
| Resource deleted         | INFO  | `Candidate deleted id={}`                        |
| Validation failure       | WARN  | `Validation failed field={} reason={}`         |
| Auth failure             | WARN  | `Authentication failed ip={}`                    |
| External API call        | DEBUG | `Calling external service url={} status={}`      |
| Unexpected exception     | ERROR | `Unexpected error method={} error={}` + stack    |

## What NOT to Log

- Passwords, tokens, API keys, or secrets
- Full credit card numbers or SSNs
- Complete request/response bodies containing PII
- JWT token values
- Database connection strings with credentials

## Performance Logging

- Log method execution time for slow operations at DEBUG level.
- Use Spring AOP or Micrometer timers for systematic performance tracking.
- Alert on operations exceeding defined SLAs (e.g., > 2 seconds).

```java
long start = System.currentTimeMillis();
// ... operation ...
long duration = System.currentTimeMillis() - start;
if (duration > 2000) {
    log.warn("Slow operation detected method={} durationMs={}", "findAll", duration);
}
```

## Log Configuration

```yaml
# application.yml
logging:
  level:
    root: WARN
    com.company: INFO
    org.springframework.web: WARN
    org.hibernate.SQL: DEBUG        # local/dev only
    org.hibernate.type.descriptor.sql: TRACE  # local only
  pattern:
    console: "%d{ISO8601} [%thread] %-5level %logger{36} traceId=%X{traceId} - %msg%n"
```

## Prohibited

- `System.out.println` or `System.err.println`
- Logging at ERROR for expected business exceptions (use WARN)
- String concatenation in log messages — use parameterized logging
- Logging entire objects that may contain sensitive data
- Leaving DEBUG level enabled in production for framework packages
