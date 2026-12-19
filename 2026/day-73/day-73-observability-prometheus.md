# Day 73 -- Introduction to Observability and Prometheus

## Task
You have built infrastructure with Terraform, configured servers with Ansible, and containerized applications with Docker. But once everything is running -- how do you know it is healthy? How do you find out why something broke at 3 AM?

That is where observability comes in. Today you learn the three pillars of observability -- metrics, logs, and traces -- and set up Prometheus, the most widely used metrics collection tool in the DevOps ecosystem.

---

## Challenge Tasks

## Task 1: Understand Observability
Research and write short notes on:

### 1. What is observability? How is it different from traditional monitoring?
  **Monitoring** - tells you _when_ something is wrong (alerts, thresholds)
     
  **Observability** - tells you _why_ something is wrong (explore, query, correlate)
   | **Monitoring** | **Observability** |
   |----------------|-------------------|
   | Tells what is wrong? | Tells why is it wrong |
   | CPU exceeds 90%| Which service caused the issue |
   | Memory usage is high | Why did the error occur |
   |Application is down | Which request is slow |
   |Error rate exceeds a threshold | Where did the failure happen |

 
   
        
### 2. The three pillars of observability:
   - **Metrics** -- numerical measurements over time (CPU usage, request count, error rate). Tools: Prometheus, Datadog, CloudWatch
   - **Logs** -- timestamped text records of events (application output, error messages). Tools: Loki, ELK Stack, Fluentd
   - **Traces** -- the journey of a single request across multiple services. Tools: OpenTelemetry, Jaeger, Zipkin

### 3. Why do DevOps engineers need all three?
   - Metrics tell you _what_ is broken (high error rate on `/api/users`)
   - Logs tell you _why_ it broke (stack trace showing a database timeout)
   - Traces tell you _where_ it broke (the payment service call took 12 seconds)

### 4. Draw or describe this architecture -- this is what you will build over the next 5 days:
   ```
   [Your App] --> metrics --> [Prometheus] --> [Grafana Dashboards]
   [Your App] --> logs    --> [Promtail]   --> [Loki] --> [Grafana]
   [Your App] --> traces  --> [OTEL Collector] --> [Grafana/Debug]
   [Host]     --> metrics --> [Node Exporter] --> [Prometheus]
   [Docker]   --> metrics --> [cAdvisor] --> [Prometheus]
   ```

   <img width="1107" height="577" alt="architecture observability" src="https://github.com/user-attachments/assets/d73bcacc-6f1b-405e-ba56-92487bb0a3e7" />

---

## Task 2: Set Up Prometheus with Docker
Create a project directory for this entire observability block -- you will keep adding to it over the next 5 days.

```bash
mkdir observability-stack && cd observability-stack
```

Create a `prometheus.yml` configuration file:
```yaml
global:
  scrape_interval: 15s
  evaluation_interval: 15s

scrape_configs:
  - job_name: "prometheus"
    static_configs:
      - targets: ["localhost:9090"]
```

#### [prometheus.yml](https://github.com/Akash-Ahir/90DaysOfDevOps/blob/master/2026/day-73/observability-stack/prometheus.yml)<br/>


This tells Prometheus to scrape its own metrics every 15 seconds.

Create a `docker-compose.yml` to run Prometheus:
```yaml
services:
  prometheus:
    image: prom/prometheus:latest
    container_name: prometheus
    ports:
      - "9090:9090"
    volumes:
      - ./prometheus.yml:/etc/prometheus/prometheus.yml
      - prometheus_data:/prometheus
    command:
      - '--config.file=/etc/prometheus/prometheus.yml'
    restart: unless-stopped

volumes:
  prometheus_data:
```

#### [docker-compose.yml](https://github.com/Akash-Ahir/90DaysOfDevOps/blob/master/2026/day-73/observability-stack/docker-compose.yml)<br/>


Start Prometheus:
```bash
docker compose up -d
```

<img width="1877" height="182" alt="2 1" src="https://github.com/user-attachments/assets/cf9617c3-f3d7-4abf-9c11-e5354c8e1700" />


Open `http://localhost:9090` in your browser. You should see the Prometheus web UI.

**Verify:** Go to Status > Targets. You should see one target (`prometheus`) with state `UP`.

<img width="1896" height="472" alt="2 2" src="https://github.com/user-attachments/assets/b285196f-b142-4e49-989b-e49d9cbba6a8" />


---

## Task 3: Understand Prometheus Concepts
Explore the Prometheus UI and understand these concepts:

### 1. **Scrape targets** -- endpoints that Prometheus pulls metrics from at regular intervals (pull-based model)
### 2. **Metrics types:**
   - `Counter` -- only goes up (total requests served, total errors)
   - `Gauge` -- goes up and down (current CPU usage, memory in use, active connections)
   - `Histogram` -- distribution of values in buckets (request duration: how many took <100ms, <500ms, <1s)
   - `Summary` -- similar to histogram but calculates percentiles on the client side
### 3. **Labels** -- key-value pairs that add dimensions to metrics (e.g., `http_requests_total{method="GET", status="200"}`)
### 4. **Time series** -- a unique combination of metric name + labels

Go to the Prometheus UI graph page (`http://localhost:9090/graph`) and run these queries:

```
# How many metrics is Prometheus collecting about itself?
count({__name__=~".+"})
```
<img width="1891" height="717" alt="3 1" src="https://github.com/user-attachments/assets/6f6bdfe4-f7db-4519-8f7f-38f771d93e45" />

```

# How much memory is Prometheus using?
process_resident_memory_bytes
```
<img width="1901" height="762" alt="3 2" src="https://github.com/user-attachments/assets/eb7f3447-0577-473c-9888-8518a1474d82" />



```
# Total HTTP requests to the Prometheus server
prometheus_http_requests_total
```
<img width="1886" height="707" alt="3 3" src="https://github.com/user-attachments/assets/a4775b1e-e12d-4e8e-a915-74e2c717aff2" />


```
# Break it down by handler
prometheus_http_requests_total{handler="/api/v1/query"}
```

<img width="1891" height="702" alt="3 4" src="https://github.com/user-attachments/assets/84372d28-12da-44b3-8aca-0d7fbf083df1" />


**Document:** What is the difference between a counter and a gauge? Give one real-world example of each.

   `Counter` -- only goes up (total requests served, total errors)
             - used to count events
             - To calculate the rate of events
             
   `Gauge` -- goes up and down (current CPU usage, memory in use, active connections)
           - It represents the current value
           - It is useful for monitoring resources and current conditions
             

---

## Task 4: Learn PromQL Basics
PromQL (Prometheus Query Language) is how you ask questions about your metrics. Run these queries in the Prometheus UI:

### 1. **Instant vector** -- current value of a metric:
```promql
up
```
<img width="1912" height="337" alt="4 1" src="https://github.com/user-attachments/assets/b38651f5-928f-48e6-893f-c591cf5a4e68" />


This returns 1 (up) or 0 (down) for each scrape target.

### 2. **Range vector** -- values over a time window:
```promql
prometheus_http_requests_total[5m]
```
Returns all values from the last 5 minutes.

<img width="1907" height="602" alt="4 2" src="https://github.com/user-attachments/assets/3e1976ab-71f7-458d-a0df-4d465703e0b9" />


### 3. **Rate** -- per-second rate of a counter over a time window:
```promql
rate(prometheus_http_requests_total[5m])
```
This is the most common function you will use. Counters always go up -- `rate()` converts them to a useful per-second speed.

<img width="1901" height="385" alt="4 3" src="https://github.com/user-attachments/assets/88584842-5ee9-4c1c-94d2-ca680f592ce0" />


### 4. **Aggregation** -- sum across all label combinations:
```promql
sum(rate(prometheus_http_requests_total[5m]))
```

<img width="1907" height="297" alt="4 4" src="https://github.com/user-attachments/assets/c3777069-3fb0-4e2b-8e9d-780efd3a8084" />


### 5. **Filter by label:**
```promql
prometheus_http_requests_total{code="200"}
```
<img width="1901" height="431" alt="4 5 a" src="https://github.com/user-attachments/assets/ba58521e-b78d-4b7c-8774-80b559d352c2" />


```
prometheus_http_requests_total{code!="200"}
```

<img width="1917" height="401" alt="4 5 b" src="https://github.com/user-attachments/assets/1d32226a-56b1-4dd9-8d9b-b331163465e3" />


### 6. **Arithmetic:**
```promql
process_resident_memory_bytes / 1024 / 1024
```

<img width="1915" height="362" alt="4 6" src="https://github.com/user-attachments/assets/f00585b4-d459-4bd7-94b2-b7e7e2241284" />

This converts bytes to megabytes.

### 7. **Top-K:**
```promql
topk(5, prometheus_http_requests_total)
```

<img width="1912" height="472" alt="4 7" src="https://github.com/user-attachments/assets/2c2a5d1c-8f03-4e82-83b4-712ed6f51550" />


**Try this exercise:** Write a PromQL query that shows the per-second rate of non-200 HTTP requests to Prometheus over the last 5 minutes. (Hint: use `rate()` with a label filter on `code!="200"`)
<img width="1907" height="432" alt="4 8" src="https://github.com/user-attachments/assets/17143948-0f68-43e5-ab70-bf4f99f8e17a" />

---

## Task 5: Add a Sample Application as a Scrape Target
Prometheus needs something to monitor. Add a simple metrics-generating service.

Update your `docker-compose.yml` to include a sample app that exposes Prometheus metrics:
```yaml
services:
  prometheus:
    image: prom/prometheus:latest
    container_name: prometheus
    ports:
      - "9090:9090"
    volumes:
      - ./prometheus.yml:/etc/prometheus/prometheus.yml
      - prometheus_data:/prometheus
    command:
      - '--config.file=/etc/prometheus/prometheus.yml'
    restart: unless-stopped

  notes-app:
    image: trainwithshubham/notes-app:latest
    container_name: notes-app
    ports:
      - "8000:8000"
    restart: unless-stopped

volumes:
  prometheus_data:
```

Update `prometheus.yml` to scrape the app:
```yaml
global:
  scrape_interval: 15s
  evaluation_interval: 15s

scrape_configs:
  - job_name: "prometheus"
    static_configs:
      - targets: ["localhost:9090"]

  - job_name: "notes-app"
    static_configs:
      - targets: ["notes-app:8000"]
```

Restart the stack:
```bash
docker compose up -d
```

<img width="1905" height="357" alt="5 1" src="https://github.com/user-attachments/assets/5a9281d7-fe5b-462e-8d23-f3c530e11da7" />


Go back to Status > Targets. You should now see two targets. Generate some traffic to the app:
```bash
curl http://localhost:8000
curl http://localhost:8000
curl http://localhost:8000
```

<img width="1917" height="452" alt="5 2" src="https://github.com/user-attachments/assets/dc276ba4-d633-46d0-971b-db3d132776b4" />

**Note:** Not all applications expose Prometheus metrics natively. In later days you will learn how Node Exporter, cAdvisor, and OTEL Collector act as metric exporters for systems that do not have built-in Prometheus support.

---

## Task 6: Explore Data Retention and Storage
Understand how Prometheus stores data:

### 1. Check how much disk space Prometheus is using:
```bash
docker exec prometheus du -sh /prometheus
```

<img width="1072" height="121" alt="6 1" src="https://github.com/user-attachments/assets/dfe314a5-31b4-402a-a029-160066c3fb3a" />


### 2. Prometheus stores data in a local time-series database (TSDB). Default retention is 15 days. You can change it:
```yaml
command:
  - '--config.file=/etc/prometheus/prometheus.yml'
  - '--storage.tsdb.retention.time=30d'
  - '--storage.tsdb.retention.size=1GB'
```

### 3. Check the TSDB status in the UI: Status > TSDB Status

<img width="1751" height="365" alt="6 2" src="https://github.com/user-attachments/assets/dc6e1217-bf64-4f74-aebf-1b3c0b654393" />


**Document:** What happens when retention is exceeded? Why is a volume mount important for Prometheus data?

---

## Documentation
Create `day-73-observability-prometheus.md` with:
- The three pillars of observability in your own words
- Your `prometheus.yml` and `docker-compose.yml`
- Screenshot of Prometheus Targets page showing all targets UP
- Five PromQL queries you ran and what they returned
- Explanation of counter vs gauge with examples
- Architecture diagram of what you will build over days 73-77

---

## Learn in Public
Share on LinkedIn: "Started the observability block today -- learned the three pillars (metrics, logs, traces), set up Prometheus in Docker, wrote my first PromQL queries, and started monitoring a sample app. Observability is what separates running services from actually understanding them."

`#90DaysOfDevOps` `#DevOpsKaJosh` `#TrainWithShubham`

