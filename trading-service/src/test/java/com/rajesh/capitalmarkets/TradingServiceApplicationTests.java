package com.rajesh.capitalmarkets;

import com.rajesh.capitalmarkets.order.OrderSide;
import com.rajesh.capitalmarkets.order.OrderStatus;
import com.rajesh.capitalmarkets.order.TradeOrder;
import org.junit.jupiter.api.Test;
import java.math.BigDecimal;
import static org.junit.jupiter.api.Assertions.*;

class TradingServiceApplicationTests {
    @Test
    void createsBuyOrderWithReceivedStatus() {
        TradeOrder order = new TradeOrder(
            "CUST-1001", "infy", OrderSide.BUY,
            new BigDecimal("10"), new BigDecimal("1450.50")
        );
        assertNotNull(order.getId());
        assertEquals("INFY", order.getSymbol());
        assertEquals(OrderStatus.RECEIVED, order.getStatus());
    }
}
