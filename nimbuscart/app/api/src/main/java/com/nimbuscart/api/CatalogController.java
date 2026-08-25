package com.nimbuscart.api;

import java.util.List;
import java.util.Map;

import org.springframework.dao.DataAccessException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

@RestController
@CrossOrigin(originPatterns = "http://localhost:*")
public class CatalogController {
    private final CatalogService catalog;

    public CatalogController(CatalogService catalog) {
        this.catalog = catalog;
    }

    @GetMapping("/health")
    public Map<String, String> health() {
        return Map.of("status", "ok");
    }

    @GetMapping("/items")
    public ResponseEntity<?> getItems() {
        try {
            List<Product> products = catalog.findAll();
            return ResponseEntity.ok(products);
        } catch (DataAccessException exception) {
            return unavailable();
        }
    }

    @PostMapping("/items")
    public ResponseEntity<?> createItem(@RequestBody(required = false) ProductRequest request) {
        if (!CatalogService.isValid(request)) {
            return ResponseEntity.badRequest().body(Map.of(
                "error", "name is required; price and stock must be non-negative (price up to 2 decimal places)."
            ));
        }
        try {
            return ResponseEntity.status(HttpStatus.CREATED).body(catalog.create(request));
        } catch (DataAccessException exception) {
            return unavailable();
        }
    }

    private ResponseEntity<Map<String, String>> unavailable() {
        return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE).body(Map.of(
            "error", "The product database is temporarily unavailable."
        ));
    }
}
