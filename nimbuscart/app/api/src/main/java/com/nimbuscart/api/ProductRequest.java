package com.nimbuscart.api;

import java.math.BigDecimal;

public record ProductRequest(String name, BigDecimal price, Integer stock) { }
