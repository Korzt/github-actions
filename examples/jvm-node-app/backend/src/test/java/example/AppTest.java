package example;

import com.sun.net.httpserver.HttpServer;
import org.junit.jupiter.api.Test;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;

import static org.junit.jupiter.api.Assertions.assertEquals;

class AppTest {

    @Test
    void servesAGreeting() throws Exception {
        HttpServer server = App.start(0);
        try {
            URI uri = URI.create("http://localhost:" + server.getAddress().getPort() + "/hello?name=Grace");
            HttpResponse<String> response = HttpClient.newHttpClient()
                    .send(HttpRequest.newBuilder(uri).build(), HttpResponse.BodyHandlers.ofString());
            assertEquals(200, response.statusCode());
            assertEquals("Hello, Grace", response.body());
        } finally {
            server.stop(0);
        }
    }
}
