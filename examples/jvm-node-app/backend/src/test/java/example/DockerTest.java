package example;

import org.junit.jupiter.api.Test;
import org.testcontainers.containers.GenericContainer;
import org.testcontainers.containers.startupcheck.OneShotStartupCheckStrategy;
import org.testcontainers.junit.jupiter.Testcontainers;

import java.time.Duration;

import static org.junit.jupiter.api.Assertions.assertTrue;

/** Proves the workflow's runner can start containers, as Testcontainers-based suites need. */
@Testcontainers
class DockerTest {

    @Test
    void runsAContainer() {
        try (GenericContainer<?> container = new GenericContainer<>("alpine:3.20")
                .withCommand("echo", "container-ok")
                .withStartupCheckStrategy(new OneShotStartupCheckStrategy().withTimeout(Duration.ofSeconds(60)))) {
            container.start();
            assertTrue(container.getLogs().contains("container-ok"));
        }
    }
}
