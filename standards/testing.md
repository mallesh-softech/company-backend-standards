# Testing Standards

Unit, integration, and API testing conventions for Spring Boot services.

## Testing Pyramid

```
        ╱  E2E  ╲          Few — critical user journeys
       ╱──────────╲
      ╱ Integration ╲       Some — repository, API layer
     ╱────────────────╲
    ╱    Unit Tests     ╲   Many — service logic, mappers
   ╱──────────────────────╲
```

## Required Dependencies

```xml
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-test</artifactId>
    <scope>test</scope>
</dependency>
<dependency>
    <groupId>org.springframework.security</groupId>
    <artifactId>spring-security-test</artifactId>
    <scope>test</scope>
</dependency>
```

## Unit Tests (Service Layer)

- Test business logic in isolation with mocked dependencies.
- Use JUnit 5, Mockito, and AssertJ.
- Follow Arrange-Act-Assert (AAA) pattern.
- Name tests: `methodName_condition_expectedResult`.

```java
@ExtendWith(MockitoExtension.class)
class CandidateServiceImplTest {

    @Mock
    private CandidateRepository candidateRepository;

    @Mock
    private CandidateMapper candidateMapper;

    @InjectMocks
    private CandidateServiceImpl candidateService;

    @Test
    void findById_existingId_returnsCandidate() {
        // Arrange
        Long id = 1L;
        Candidate entity = new Candidate();
        entity.setId(id);
        CandidateResponse expected = CandidateResponse.builder().id(id).build();

        when(candidateRepository.findById(id)).thenReturn(Optional.of(entity));
        when(candidateMapper.toResponse(entity)).thenReturn(expected);

        // Act
        CandidateResponse result = candidateService.findById(id);

        // Assert
        assertThat(result.getId()).isEqualTo(id);
        verify(candidateRepository).findById(id);
    }

    @Test
    void findById_nonExistingId_throwsNotFoundException() {
        when(candidateRepository.findById(99L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> candidateService.findById(99L))
                .isInstanceOf(ResourceNotFoundException.class)
                .hasMessageContaining("Candidate");
    }

    @Test
    void create_duplicateEmail_throwsDuplicateException() {
        CreateCandidateRequest request = new CreateCandidateRequest();
        request.setEmail("existing@company.com");

        when(candidateRepository.existsByEmail(request.getEmail())).thenReturn(true);

        assertThatThrownBy(() -> candidateService.create(request))
                .isInstanceOf(DuplicateResourceException.class);
    }
}
```

## Integration Tests (Repository Layer)

- Use `@DataJpaTest` with an in-memory H2 or Testcontainers PostgreSQL.
- Test custom queries, constraints, and entity mappings.
- Roll back after each test.

```java
@DataJpaTest
class CandidateRepositoryTest {

    @Autowired
    private CandidateRepository candidateRepository;

    @Test
    void findByEmail_existingEmail_returnsCandidate() {
        Candidate candidate = new Candidate();
        candidate.setFirstName("Jane");
        candidate.setLastName("Doe");
        candidate.setEmail("jane@company.com");
        candidate.setStatus(CandidateStatus.ACTIVE);
        candidateRepository.save(candidate);

        Optional<Candidate> result = candidateRepository.findByEmail("jane@company.com");

        assertThat(result).isPresent();
        assertThat(result.get().getFirstName()).isEqualTo("Jane");
    }
}
```

## API Tests (Controller Layer)

- Use `@WebMvcTest` for controller slice tests with mocked services.
- Use `MockMvc` to perform HTTP requests and assert responses.
- Test security rules with `@WithMockUser`.

```java
@WebMvcTest(CandidateController.class)
class CandidateControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockBean
    private CandidateService candidateService;

    @Test
    @WithMockUser(roles = "USER")
    void getById_existingId_returns200() throws Exception {
        CandidateResponse response = CandidateResponse.builder()
                .id(1L).firstName("Jane").build();

        when(candidateService.findById(1L)).thenReturn(response);

        mockMvc.perform(get("/api/v1/candidates/1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(1))
                .andExpect(jsonPath("$.firstName").value("Jane"));
    }

    @Test
    void getById_unauthenticated_returns401() throws Exception {
        mockMvc.perform(get("/api/v1/candidates/1"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @WithMockUser(roles = "USER")
    void create_invalidRequest_returns400() throws Exception {
        mockMvc.perform(post("/api/v1/candidates")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{}"))
                .andExpect(status().isBadRequest());
    }
}
```

## Full Integration Tests

- Use `@SpringBootTest` with `WebEnvironment.RANDOM_PORT` for end-to-end tests.
- Prefer **Testcontainers** over H2 for production-like database testing.

```java
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@Testcontainers
class CandidateApiIntegrationTest {

    @Container
    static PostgreSQLContainer<?> postgres = new PostgreSQLContainer<>("postgres:16-alpine");

    @Autowired
    private TestRestTemplate restTemplate;

    @Test
    @WithMockUser(roles = "ADMIN")
    void fullCrudLifecycle() {
        // Create → Read → Update → Delete
    }
}
```

## Test Naming and Organization

```
src/test/java/com/company/candidate/
├── controller/
│   └── CandidateControllerTest.java
├── service/
│   └── CandidateServiceImplTest.java
├── repository/
│   └── CandidateRepositoryTest.java
└── integration/
    └── CandidateApiIntegrationTest.java
```

## Coverage Requirements

| Layer       | Minimum Coverage |
|-------------|------------------|
| Service     | 80%              |
| Controller  | 70%              |
| Repository  | 60%              |
| Overall     | 75%              |

Enforce via JaCoCo in the Maven build:

```xml
<plugin>
    <groupId>org.jacoco</groupId>
    <artifactId>jacoco-maven-plugin</artifactId>
    <configuration>
        <rules>
            <rule>
                <element>BUNDLE</element>
                <limits>
                    <limit>
                        <counter>LINE</counter>
                        <value>COVEREDRATIO</value>
                        <minimum>0.75</minimum>
                    </limit>
                </limits>
            </rule>
        </rules>
    </configuration>
</plugin>
```

## Test Data

- Use factory methods or test builders for entity creation.
- Never depend on execution order — tests must be independent.
- Clean up test data via `@Transactional` rollback or `@DirtiesContext` sparingly.

```java
public class CandidateTestFactory {

    public static Candidate activeCandidate() {
        Candidate candidate = new Candidate();
        candidate.setFirstName("Jane");
        candidate.setLastName("Doe");
        candidate.setEmail("jane.doe@company.com");
        candidate.setStatus(CandidateStatus.ACTIVE);
        return candidate;
    }
}
```

## CI Pipeline

- Run unit tests on every commit.
- Run integration tests on pull requests.
- Fail the build if coverage drops below thresholds.
- Publish test reports and coverage to the CI dashboard.

## Prohibited

- Tests without assertions
- `@SpringBootTest` for simple unit tests (too slow)
- Hardcoded ports or URLs — use `@LocalServerPort` or `RANDOM_PORT`
- Shared mutable state between tests
- Disabling tests with `@Disabled` without a linked ticket
