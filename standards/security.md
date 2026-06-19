# Security Standards

JWT-based authentication and authorization for all Spring Boot services.

## Authentication Strategy

- Use **JWT (JSON Web Tokens)** for stateless authentication.
- Issue tokens from a central **Auth Service** or **Identity Provider** (Keycloak, Auth0).
- Validate tokens in each service via a shared `JwtAuthenticationFilter`.
- Never store passwords in plain text — use BCrypt with strength ≥ 12.

## Spring Security Configuration

```java
@Configuration
@EnableWebSecurity
@EnableMethodSecurity
@RequiredArgsConstructor
public class SecurityConfig {

    private final JwtAuthenticationFilter jwtAuthenticationFilter;

    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        return http
                .csrf(AbstractHttpConfigurer::disable)
                .sessionManagement(session ->
                        session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(auth -> auth
                        .requestMatchers("/actuator/health", "/actuator/info").permitAll()
                        .requestMatchers("/swagger-ui/**", "/v3/api-docs/**").permitAll()
                        .requestMatchers("/api/v1/auth/**").permitAll()
                        .requestMatchers("/internal/**").hasRole("SERVICE")
                        .anyRequest().authenticated())
                .addFilterBefore(jwtAuthenticationFilter, UsernamePasswordAuthenticationFilter.class)
                .build();
    }

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder(12);
    }
}
```

## JWT Filter

```java
@Component
@RequiredArgsConstructor
public class JwtAuthenticationFilter extends OncePerRequestFilter {

    private final JwtTokenProvider jwtTokenProvider;

    @Override
    protected void doFilterInternal(HttpServletRequest request,
                                    HttpServletResponse response,
                                    FilterChain filterChain) throws ServletException, IOException {
        String token = resolveToken(request);
        if (token != null && jwtTokenProvider.validateToken(token)) {
            Authentication auth = jwtTokenProvider.getAuthentication(token);
            SecurityContextHolder.getContext().setAuthentication(auth);
        }
        filterChain.doFilter(request, response);
    }

    private String resolveToken(HttpServletRequest request) {
        String bearer = request.getHeader("Authorization");
        if (StringUtils.hasText(bearer) && bearer.startsWith("Bearer ")) {
            return bearer.substring(7);
        }
        return null;
    }
}
```

## Authorization

- Use **role-based access control (RBAC)** with `@PreAuthorize`.
- Define roles as enums or constants — never hardcode role strings inline.

```java
@PreAuthorize("hasRole('ADMIN')")
@DeleteMapping("/{id}")
public ResponseEntity<Void> delete(@PathVariable Long id) { ... }

@PreAuthorize("hasRole('USER') and #id == authentication.principal.id")
@GetMapping("/{id}/profile")
public ResponseEntity<ProfileResponse> getProfile(@PathVariable Long id) { ... }
```

## Role Hierarchy

| Role      | Scope                                      |
|-----------|--------------------------------------------|
| `USER`    | Standard authenticated user operations     |
| `ADMIN`   | Administrative operations within a service |
| `SERVICE` | Machine-to-machine internal API access     |
| `SYSTEM`  | Cross-service administrative operations    |

## Input Validation and Sanitization

- Validate all inputs at the controller boundary (`@Valid`).
- Use parameterized queries (JPA handles this) — never concatenate SQL.
- Sanitize user-provided strings displayed in responses to prevent XSS.
- Reject requests with unexpected content types.

## Secrets Management

- Store secrets in environment variables, Vault, or cloud secret managers.
- Never commit secrets to Git — use `.gitignore` for local override files.
- Rotate JWT signing keys on a defined schedule.
- Use separate signing keys per environment.

```yaml
# application.yml — use placeholders, never real values
jwt:
  secret: ${JWT_SECRET}
  expiration-ms: ${JWT_EXPIRATION_MS:3600000}
```

## HTTPS and Transport

- Enforce HTTPS in all non-local environments.
- Terminate TLS at the load balancer or API gateway.
- Set security headers: `Strict-Transport-Security`, `X-Content-Type-Options`, `X-Frame-Options`.

## CORS Policy

- Configure allowed origins per environment in `SecurityConfig`.
- Do not use wildcard `*` in production.
- Allow only required methods and headers.

## Audit Logging

- Log all authentication failures with IP address and timestamp.
- Log authorization denials at WARN level.
- Never log JWT tokens, passwords, or PII in application logs.

## Dependency Security

- Run `mvn dependency-check:check` or OWASP Dependency-Check in CI.
- Pin dependency versions and review updates before merging.
- Monitor CVE advisories for Spring Boot and Spring Security.

## Prohibited

- Storing JWT in localStorage (frontend concern — use httpOnly cookies or secure storage)
- Disabling CSRF without stateless JWT justification
- `permitAll()` on business endpoints
- Hardcoded credentials in source code or configuration files
- Returning detailed auth failure reasons to clients (use generic messages)
