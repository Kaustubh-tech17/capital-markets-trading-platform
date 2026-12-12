package com.rajesh.capitalmarkets.order;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;

public interface TradeOrderRepository extends JpaRepository<TradeOrder, UUID> {
    List<TradeOrder> findByCustomerIdOrderByCreatedAtDesc(String customerId);
}
