package example;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;

class GreetingTest {

    @Test
    void greetsByName() {
        assertEquals("Hello, Ada", Greeting.forName("  Ada "));
    }

    @Test
    void defaultsToWorld() {
        assertEquals("Hello, world", Greeting.forName(null));
        assertEquals("Hello, world", Greeting.forName(" "));
    }
}
