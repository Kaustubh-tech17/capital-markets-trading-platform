# Trading Service API examples

## Create BUY order

```bash
curl -i -X POST http://localhost:8080/api/v1/orders \
  -H 'Content-Type: application/json' \
  -d '{
    "customerId": "CUST-1001",
    "symbol": "INFY",
    "side": "BUY",
    "quantity": 10,
    "limitPrice": 1450.50
  }'
```

## Create SELL order

```bash
curl -i -X POST http://localhost:8080/api/v1/orders \
  -H 'Content-Type: application/json' \
  -d '{
    "customerId": "CUST-1001",
    "symbol": "TCS",
    "side": "SELL",
    "quantity": 2,
    "limitPrice": 3800.00
  }'
```

## List orders / filter by customer

```bash
curl 'http://localhost:8080/api/v1/orders'
curl 'http://localhost:8080/api/v1/orders?customerId=CUST-1001'
```

## Health and Prometheus metrics

```bash
curl http://localhost:8080/actuator/health
curl http://localhost:8080/actuator/prometheus
```
