#!/bin/bash

PUBLIC_IP="3.107.90.190"

echo ""
echo "------ CONFIGURING EXISTING EC2 ------"
echo "Instance IP: $PUBLIC_IP"

echo ""
echo "------ Installing Docker, Java and Maven ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP \
    "sudo apt update -qq && \
     sudo apt install docker.io maven -y -qq && \
     sudo systemctl enable --now docker"

echo ""
echo "------ Creating Java Application ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP "mkdir -p java-db-app/src"

ssh -i ver.pem ubuntu@$PUBLIC_IP 'cat > java-db-app/src/Main.java <<EOF
import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;

import java.io.IOException;
import java.net.InetSocketAddress;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.sql.*;
import java.util.HashMap;
import java.util.Map;

public class Main {

    static final String DB_URL =
        "jdbc:mysql://mysql:3306/mysql";

    static final String DB_USER = "root";
    static final String DB_PASSWORD = "root123";

    public static void main(String[] args) throws Exception {

        HttpServer server =
            HttpServer.create(new InetSocketAddress(8080), 0);

        server.createContext("/", Main::home);
        server.createContext("/create", Main::createDatabase);

        server.start();

        System.out.println("Java application running");
    }

    static void home(HttpExchange exchange)
            throws IOException {

        String html =
            "<html>" +
            "<head><title>Database Creator</title></head>" +
            "<body>" +
            "<h1>Create Database</h1>" +
            "<form method='POST' action='/create'>" +
            "Username: " +
            "<input type='text' name='username' required>" +
            "<button type='submit'>Create Database</button>" +
            "</form>" +
            "</body>" +
            "</html>";

        send(exchange, html);
    }

    static void createDatabase(HttpExchange exchange)
            throws IOException {

        String body =
            new String(
                exchange.getRequestBody().readAllBytes(),
                StandardCharsets.UTF_8);

        Map<String, String> params = parse(body);

        String username = params.get("username");

        if (username == null || username.isEmpty()) {
            send(exchange, "Username is required.");
            return;
        }

        String databaseName =
            username.replaceAll("[^a-zA-Z0-9_]", "_");

        try {

            Class.forName("com.mysql.cj.jdbc.Driver");

            Connection connection =
                DriverManager.getConnection(
                    DB_URL,
                    DB_USER,
                    DB_PASSWORD);

            Statement statement =
                connection.createStatement();

            statement.executeUpdate(
                "CREATE DATABASE IF NOT EXISTS `" +
                databaseName + "`");

            connection.close();

            send(exchange,
                "<h1>Database Created Successfully</h1>" +
                "<p>Username: " + username + "</p>" +
                "<p>Database: " + databaseName + "</p>" +
                "<a href='/'>Go Back</a>");

        } catch (Exception e) {

            send(exchange,
                "<h1>Database Creation Failed</h1>" +
                "<p>" + e.getMessage() + "</p>");
        }
    }

    static Map<String, String> parse(String body) {

        Map<String, String> result = new HashMap<>();

        for (String pair : body.split("&")) {

            String[] parts = pair.split("=", 2);

            if (parts.length == 2) {

                result.put(
                    URLDecoder.decode(
                        parts[0],
                        StandardCharsets.UTF_8),

                    URLDecoder.decode(
                        parts[1],
                        StandardCharsets.UTF_8));
            }
        }

        return result;
    }

    static void send(
            HttpExchange exchange,
            String response)
            throws IOException {

        byte[] data =
            response.getBytes(StandardCharsets.UTF_8);

        exchange.getResponseHeaders()
            .set("Content-Type", "text/html");

        exchange.sendResponseHeaders(
            200,
            data.length);

        exchange.getResponseBody()
            .write(data);

        exchange.close();
    }
}
EOF'

echo ""
echo "------ Creating Maven Configuration ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP 'cat > java-db-app/pom.xml <<EOF
<project xmlns="http://maven.apache.org/POM/4.0.0">

    <modelVersion>4.0.0</modelVersion>

    <groupId>example</groupId>
    <artifactId>java-db-app</artifactId>
    <version>1.0</version>

    <properties>
        <maven.compiler.source>17</maven.compiler.source>
        <maven.compiler.target>17</maven.compiler.target>
    </properties>

    <dependencies>
        <dependency>
            <groupId>com.mysql</groupId>
            <artifactId>mysql-connector-j</artifactId>
            <version>9.4.0</version>
        </dependency>
    </dependencies>

    <build>
        <plugins>

            <plugin>
                <groupId>org.apache.maven.plugins</groupId>
                <artifactId>maven-assembly-plugin</artifactId>
                <version>3.8.0</version>

                <configuration>
                    <archive>
                        <manifest>
                            <mainClass>Main</mainClass>
                        </manifest>
                    </archive>

                    <descriptorRefs>
                        <descriptorRef>
                            jar-with-dependencies
                        </descriptorRef>
                    </descriptorRefs>
                </configuration>

                <executions>
                    <execution>
                        <id>make-assembly</id>
                        <phase>package</phase>
                        <goals>
                            <goal>single</goal>
                        </goals>
                    </execution>
                </executions>

            </plugin>

        </plugins>
    </build>

</project>
EOF'

echo ""
echo "------ Creating Dockerfile ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP 'cat > java-db-app/Dockerfile <<EOF
FROM maven:3.9-eclipse-temurin-17 AS build

WORKDIR /app

COPY pom.xml .
COPY src ./src

RUN mvn package -q

FROM eclipse-temurin:17-jre

WORKDIR /app

COPY --from=build /app/target/java-db-app-1.0-jar-with-dependencies.jar app.jar

EXPOSE 8080

CMD ["java", "-jar", "app.jar"]
EOF'

echo ""
echo "------ Creating Docker Compose ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP 'cat > java-db-app/docker-compose.yml <<EOF
services:

  mysql:
    image: mysql:8.0
    container_name: mysql
    environment:
      MYSQL_ROOT_PASSWORD: root123
    volumes:
      - mysql_data:/var/lib/mysql

  app:
    build: .
    container_name: java-app
    ports:
      - "80:8080"
    depends_on:
      - mysql

volumes:
  mysql_data:
EOF'

echo ""
echo "------ Building and Starting Containers ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP \
    "cd java-db-app && sudo docker compose up -d --build"

echo ""
echo "------ Waiting for Application ------"

sleep 30

echo ""
echo "------ Checking Application ------"

for i in {1..10}; do

    STATUS=$(curl -s -o /dev/null -w "%{http_code}" \
        "http://$PUBLIC_IP")

    if [ "$STATUS" = "200" ]; then
        echo "Application is running."
        echo "URL: http://$PUBLIC_IP"
        break
    fi

    sleep 5
done