package com.rajesh.capitalmarkets.order;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "trade_orders", indexes = {
    @Index(name = "idx_trade_orders_customer", columnList = "customer_id"),
    @Index(name = "idx_trade_orders_created", columnList = "created_at")
})
public class TradeOrder {
    @Id
    private UUID id;

    @Column(name = "customer_id", nullable = false, length = 64)
    private String customerId;

    @Column(nullable = false, length = 16)
    private String symbol;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 8)
    private OrderSide side;

    @Column(nullable = false, precision = 19, scale = 4)
    private BigDecimal quantity;

    @Column(name = "limit_price", nullable = false, precision = 19, scale = 4)
    private BigDecimal limitPrice;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 16)
    private OrderStatus status;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    protected TradeOrder() {}

    public TradeOrder(String customerId, String symbol, OrderSide side,
                      BigDecimal quantity, BigDecimal limitPrice) {
        this.id = UUID.randomUUID();
        this.customerId = customerId;
        this.symbol = symbol.toUpperCase();
        this.side = side;
        this.quantity = quantity;
        this.limitPrice = limitPrice;
        this.status = OrderStatus.RECEIVED;
        this.createdAt = Instant.now();
    }

    public UUID getId() { return id; }
    public String getCustomerId() { return customerId; }
    public String getSymbol() { return symbol; }
    public OrderSide getSide() { return side; }
    public BigDecimal getQuantity() { return quantity; }
    public BigDecimal getLimitPrice() { return limitPrice; }
    public OrderStatus getStatus() { return status; }
    public Instant getCreatedAt() { return createdAt; }
}
