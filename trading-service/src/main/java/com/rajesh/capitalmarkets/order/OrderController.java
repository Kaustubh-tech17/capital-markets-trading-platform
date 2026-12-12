package com.rajesh.capitalmarkets.order;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/orders")
public class OrderController {
    private final TradeOrderRepository repository;

    public OrderController(TradeOrderRepository repository) {
        this.repository = repository;
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public TradeOrder create(@Valid @RequestBody CreateOrderRequest request) {
        TradeOrder order = new TradeOrder(
            request.customerId(), request.symbol(), request.side(),
            request.quantity(), request.limitPrice()
        );
        return repository.save(order);
    }

    @GetMapping
    public List<TradeOrder> list(@RequestParam(required = false) String customerId) {
        if (customerId != null && !customerId.isBlank()) {
            return repository.findByCustomerIdOrderByCreatedAtDesc(customerId);
        }
        return repository.findAll();
    }

    @GetMapping("/{id}")
    public TradeOrder get(@PathVariable UUID id) {
        return repository.findById(id)
            .orElseThrow(() -> new OrderNotFoundException(id));
    }
}
