package example;

/** The one piece of logic the sample serves. */
public final class Greeting {

    private Greeting() {}

    public static String forName(String name) {
        if (name == null || name.isBlank()) {
            return "Hello, world";
        }
        return "Hello, " + name.strip();
    }
}
