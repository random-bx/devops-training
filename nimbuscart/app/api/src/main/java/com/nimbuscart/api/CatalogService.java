package com.nimbuscart.api;

import java.math.BigDecimal;
import java.util.List;
import java.util.concurrent.atomic.AtomicBoolean;

import org.springframework.dao.DataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

@Service
public class CatalogService {
    private final JdbcTemplate jdbc;
    private final AtomicBoolean schemaReady = new AtomicBoolean(false);

    public CatalogService(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    // The schema belongs to the API. It is initialized before the first catalog operation,
    // which leaves /health usable even when MySQL is unavailable.
    private void ensureSchema() {
        if (schemaReady.get()) return;
        synchronized (schemaReady) {
            if (schemaReady.get()) return;
            jdbc.execute("""
                CREATE TABLE IF NOT EXISTS products (
                    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
                    name VARCHAR(255) NOT NULL,
                    price DECIMAL(10, 2) NOT NULL,
                    stock INT NOT NULL,
                    PRIMARY KEY (id),
                    CONSTRAINT positive_price CHECK (price >= 0),
                    CONSTRAINT positive_stock CHECK (stock >= 0)
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
                """);
            schemaReady.set(true);
        }
    }

    public List<Product> findAll() throws DataAccessException {
        ensureSchema();
        return jdbc.query(
            "SELECT id, name, price, stock FROM products ORDER BY id DESC",
            (row, index) -> new Product(
                row.getLong("id"), row.getString("name"),
                row.getBigDecimal("price"), row.getInt("stock")
            )
        );
    }

    public Product create(ProductRequest request) throws DataAccessException {
        ensureSchema();
        jdbc.update(
            "INSERT INTO products (name, price, stock) VALUES (?, ?, ?)",
            request.name().trim(), request.price(), request.stock()
        );
        return jdbc.queryForObject(
            "SELECT id, name, price, stock FROM products WHERE id = LAST_INSERT_ID()",
            (row, index) -> new Product(
                row.getLong("id"), row.getString("name"),
                row.getBigDecimal("price"), row.getInt("stock")
            )
        );
    }

    public static boolean isValid(ProductRequest request) {
        if (request == null || request.name() == null || request.name().trim().isEmpty()
            || request.name().trim().length() > 255 || request.price() == null || request.stock() == null) {
            return false;
        }
        BigDecimal price = request.price();
        return price.signum() >= 0 && request.stock() >= 0 && price.scale() <= 2;
    }
}
