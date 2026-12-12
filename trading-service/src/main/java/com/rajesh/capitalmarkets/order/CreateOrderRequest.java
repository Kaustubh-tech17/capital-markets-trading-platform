package com.rajesh.capitalmarkets.order;

import jakarta.validation.constraints.*;
import java.math.BigDecimal;

public record CreateOrderRequest(
    @NotBlank @Size(max = 64) String customerId,
    @NotBlank @Pattern(regexp = "[A-Za-z0-9.-]{1,16}") String symbol,
    @NotNull OrderSide side,
    @NotNull @DecimalMin(value = "0.0001") @Digits(integer = 15, fraction = 4) BigDecimal quantity,
    @NotNull @DecimalMin(value = "0.0001") @Digits(integer = 15, fraction = 4) BigDecimal limitPrice
) {}
