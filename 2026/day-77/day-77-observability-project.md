# Day 77 -- Observability Project: Full Stack with Docker Compose

## Task
Four days of building -- Prometheus, Node Exporter, cAdvisor, Grafana, Loki, Promtail, OpenTelemetry Collector, and alerting. Today you put it all together using a production-ready reference architecture.

You will clone the observability-for-devops reference repo, spin up the complete 8-service stack in one command, validate every data flow end to end, build a unified dashboard, and document the entire setup as if you were handing it off to a teammate.

---

## Expected Output
- The full observability stack running from the reference repository
- All Prometheus targets UP and healthy
- Grafana showing metrics dashboards and log panels from a single interface
- Traces flowing through the OTEL Collector
- A unified "Production Overview" dashboard in Grafana
- A markdown file: `day-77-observability-project.md`

---

## Challenge Tasks

## Task 1: Clone and Launch the Reference Stack
Clone the reference repository that contains the complete observability setup:

```bash
git clone https://github.com/LondheShubham153/observability-for-devops.git
cd observability-for-devops
```

Examine the project structure:
```bash
tree -I 'node_modules|build|staticfiles|__pycache__'
```

```
observability-for-devops/
  docker-compose.yml                    # 8 services orchestrated together
  prometheus.yml                        # Prometheus scrape configuration
  alert-rules.yml                       # (you will add this)
  grafana/
    provisioning/
      datasources/datasources.yml       # Auto-provisioned: Prometheus + Loki
      dashboards/dashboards.yml         # Dashboard provisioning config
  loki/
    loki-config.yml                     # Loki storage and schema config
  promtail/
    promtail-config.yml                 # Docker log collection config
  otel-collector/
    otel-collector-config.yml           # OTLP receivers, processors, exporters
  notes-app/                            # Sample Django + React application
```

<img width="732" height="367" alt="1 1" src="https://github.com/user-attachments/assets/02e5d64f-3443-4e54-afc0-93feffe4bad6" />
<img width="367" height="795" alt="1 2" src="https://github.com/user-attachments/assets/d31bf21d-ecb0-4d5f-939d-7325702676a5" />



Launch the entire stack:
```bash
docker compose up -d
```

Wait for all containers to start:
```bash
docker compose ps
```

<img width="1906" height="610" alt="1 3ng" src="https://github.com/user-attachments/assets/92251fd4-8acc-4545-bdf9-52531aaae658" />



All 8 services should show as running:

| Service | Port | Check |
|---------|------|-------|
| Prometheus | 9090 | `http://localhost:9090` |
| Node Exporter | 9100 | `curl http://localhost:9100/metrics \| head -5` |
| cAdvisor | 8080 | `http://localhost:8080` |
| Grafana | 3000 | `http://localhost:3000` (admin/admin) |
| Loki | 3100 | `curl http://localhost:3100/ready` |
| Promtail | 9080 | Internal only |
| OTEL Collector | 4317/4318 | `docker logs otel-collector` |
| Notes App | 8000 | `http://localhost:8000` |

---

## Task 2: Validate the Metrics Pipeline
Confirm Prometheus is scraping all targets:

### 1. Open `http://localhost:9090/targets`
### 2. Verify all 4 scrape jobs are UP:
   - `prometheus` (self-monitoring)
   - `node-exporter` (host metrics)
   - `docker` / `cadvisor` (container metrics)
   - `otel-collector` (OTLP metrics)



<img width="1881" height="841" alt="2 1" src="https://github.com/user-attachments/assets/fdf8f32f-dc6c-4ece-8850-4b5e229c13cd" />







Run these validation queries:
```promql
# All targets are healthy
up
```

<img width="1917" height="625" alt="2 2" src="https://github.com/user-attachments/assets/1c204697-7fba-4b9a-aa77-a5f6f6be5d67" />


```

# Host CPU usage
100 - (avg(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)
```
<img width="1917" height="427" alt="2 3" src="https://github.com/user-attachments/assets/52cd45cd-6c9d-4a0b-aaf0-2398c2ec4da6" />


```
# Memory usage
(1 - node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes) * 100
```

<img width="1912" height="366" alt="2 4" src="https://github.com/user-attachments/assets/226e5664-6ea8-4081-8bc1-3c5eb986c0b4" />


```
# Container CPU per container
rate(container_cpu_usage_seconds_total{name!=""}[5m]) * 100
```

<img width="1912" height="656" alt="2 5" src="https://github.com/user-attachments/assets/abca4223-61df-4124-9e8f-9b93a77747df" />



```
# Top 3 memory-hungry containers
topk(3, container_memory_usage_bytes{name!=""})
```
<img width="1912" height="766" alt="2 6" src="https://github.com/user-attachments/assets/f53e872d-9936-4c29-b028-8d154c4698db" />


Compare the `prometheus.yml` from the reference repo with the one you built over days 73-76. Note the scrape jobs and intervals.
  - Both are similar

---

## Task 3: Validate the Logs Pipeline
Generate traffic so there are logs to see:

```bash
for i in $(seq 1 50); do
  curl -s http://localhost:8000 > /dev/null
  curl -s http://localhost:8000/api/ > /dev/null
done
```

<img width="1126" height="117" alt="3 1" src="https://github.com/user-attachments/assets/7dd673f2-72a9-4147-9d14-f2c90c5854d5" />


Open Grafana (`http://localhost:3000`) and go to Explore:

### 1. Select Loki as the datasource
### 2. Run these LogQL queries:

```logql
# All container logs
{job="docker"}
```

<img width="1581" height="712" alt="3 2 1" src="https://github.com/user-attachments/assets/251920dc-3ad4-4b97-8179-79e27874d409" />


```

# Only notes-app logs
{container_name="notes-app"}
```


<img width="1561" height="765" alt="3 2 2" src="https://github.com/user-attachments/assets/927a3aee-a4db-46a6-820b-d0255ec39a1f" />



```

# Errors across all containers
{job="docker"} |= "error"
```

<img width="1581" height="777" alt="3 2 3" src="https://github.com/user-attachments/assets/f12f35d0-4083-4f2c-81e1-34e2caddaca9" />



```
# HTTP request logs from the app
{container_name="notes-app"} |= "GET"
```

<img width="1550" height="782" alt="3 2 4" src="https://github.com/user-attachments/assets/93ff3c36-a20b-44a8-9cc5-f66ae3204e6b" />



```
# Rate of log lines per container
sum by (container_name) (rate({job="docker"}[5m]))
```


<img width="1527" height="795" alt="3 2 5" src="https://github.com/user-attachments/assets/e9e1d52a-0887-4960-a691-34cd5dbdb879" />


Check Promtail's targets to see which log files it is watching:
```bash
curl -s http://localhost:9080/targets | head -30
```

<img width="1892" height="592" alt="3 2 6" src="https://github.com/user-attachments/assets/849ace3f-0a31-466d-843c-9c07ce13d904" />


Compare `promtail/promtail-config.yml` from the reference repo with yours from Day 75.
  - makes some changes to match labels

---

## Task 4: Validate the Traces Pipeline
Send OTLP traces to the collector:

```bash
curl -X POST http://localhost:4318/v1/traces \
  -H "Content-Type: application/json" \
  -d '{
    "resourceSpans": [{
      "resource": {
        "attributes": [{
          "key": "service.name",
          "value": { "stringValue": "notes-app" }
        }]
      },
      "scopeSpans": [{
        "spans": [{
          "traceId": "aaaabbbbccccdddd1111222233334444",
          "spanId": "1111222233334444",
          "name": "GET /api/notes",
          "kind": 2,
          "startTimeUnixNano": "1700000000000000000",
          "endTimeUnixNano": "1700000000150000000",
          "attributes": [{
            "key": "http.method",
            "value": { "stringValue": "GET" }
          },
          {
            "key": "http.route",
            "value": { "stringValue": "/api/notes" }
          },
          {
            "key": "http.status_code",
            "value": { "intValue": "200" }
          }],
          "status": { "code": 1 }
        },
        {
          "traceId": "aaaabbbbccccdddd1111222233334444",
          "spanId": "5555666677778888",
          "parentSpanId": "1111222233334444",
          "name": "SELECT notes FROM database",
          "kind": 3,
          "startTimeUnixNano": "1700000000020000000",
          "endTimeUnixNano": "1700000000120000000",
          "attributes": [{
            "key": "db.system",
            "value": { "stringValue": "sqlite" }
          },
          {
            "key": "db.statement",
            "value": { "stringValue": "SELECT * FROM notes" }
          }]
        }]
      }]
    }]
  }'
```

This simulates a two-span trace: an HTTP request that calls a database query.

Check the debug output:
```bash
docker logs otel-collector 2>&1 | grep -A 20 "GET /api/notes"
```


<img width="1492" height="492" alt="4 1" src="https://github.com/user-attachments/assets/dff28160-61ca-4fc2-b4ca-d8ec42bffccb" />


You should see both spans with their attributes, the parent-child relationship, and timing data.

Compare `otel-collector/otel-collector-config.yml` from the reference repo with yours from Day 76.

---

## Task 5: Build a Unified "Production Overview" Dashboard
Create a single Grafana dashboard that gives a complete picture of your system.

Go to Dashboards > New Dashboard. Add these panels:

**Row 1 -- System Health (Node Exporter + Prometheus):**

| Panel | Type | Query |
|-------|------|-------|
| CPU Usage | Gauge | `100 - (avg(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)` |
| Memory Usage | Gauge | `(1 - node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes) * 100` |
| Disk Usage | Gauge | `(1 - node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"}) * 100` |
| Targets Up | Stat | `sum(up)` / `count(up)` |



<img width="1717" height="302" alt="5 1" src="https://github.com/user-attachments/assets/01cd1175-7572-463b-96e5-cceb66c72217" />






**Row 2 -- Container Metrics (cAdvisor):**

| Panel | Type | Query |
|-------|------|-------|
| Container CPU | Time series | `rate(container_cpu_usage_seconds_total{name!=""}[5m]) * 100` (legend: `{{name}}`) |
| Container Memory | Bar chart | `container_memory_usage_bytes{name!=""} / 1024 / 1024` (legend: `{{name}}`) |
| Container Count | Stat | `count(container_last_seen{name!=""})` |



<img width="1687" height="252" alt="5 2" src="https://github.com/user-attachments/assets/8317773e-ca47-4a48-b4cd-0f8cf992c5ee" />







**Row 3 -- Application Logs (Loki):**

| Panel | Type | Query (Loki datasource) |
|-------|------|-------|
| App Logs | Logs | `{container_name="notes-app"}` |
| Error Rate | Time series | `sum(rate({job="docker"} \|= "error" [5m]))` |
| Log Volume | Time series | `sum by (container_name) (rate({job="docker"}[5m]))` |




<img width="1710" height="272" alt="5 3" src="https://github.com/user-attachments/assets/602a3ba2-86a9-4f8c-bb11-634b6e637a7c" />






**Row 4 -- Service Overview:**

| Panel | Type | Query |
|-------|------|-------|
| Prometheus Scrape Duration | Time series | `prometheus_target_interval_length_seconds{quantile="0.99"}` |
| OTEL Metrics Received | Stat | `otelcol_receiver_accepted_metric_points` (if available) |


<img width="1702" height="265" alt="5 4" src="https://github.com/user-attachments/assets/7e6169f0-b906-4c84-8551-0bddade41d9e" />


Save the dashboard as "Production Overview -- Observability Stack".

Set the dashboard time range to "Last 30 minutes" and enable auto-refresh (every 10s).


<img width="1672" height="770" alt="5 5" src="https://github.com/user-attachments/assets/6e5d59c2-7280-480c-8a7c-027bc852a475" />
<img width="1637" height="667" alt="5 6" src="https://github.com/user-attachments/assets/5b9ee11c-6d77-41c6-8adb-b8bb9b5569e4" />





---

## Task 6: Compare Your Stack with the Reference and Document
Now compare what you built over days 73-76 with the reference repository.

| Component | Your Version | Reference Repo | Differences |
|-----------|-------------|----------------|-------------|
| `prometheus.yml` | Day 73-74 | Root directory | Compare scrape jobs |
| `loki-config.yml` | Day 75 | `loki/` directory | Compare storage config |
| `promtail-config.yml` | Day 75 | `promtail/` directory | Compare scrape configs |
| `otel-collector-config.yml` | Day 76 | `otel-collector/` directory | Compare pipelines |
| `datasources.yml` | Day 74 | `grafana/provisioning/` | Compare provisioned sources |
| `docker-compose.yml` | Days 73-76 | Root directory | Compare all 8 services |

**Reflect and document:**

### 1. Map each observability concept to the day you learned it:

| Day | What You Built |
|-----|---------------|
| 73 | Prometheus, PromQL, metrics fundamentals |
| 74 | Node Exporter, cAdvisor, Grafana dashboards |
| 75 | Loki, Promtail, LogQL, log-metric correlation |
| 76 | OTEL Collector, traces, alerting rules |
| 77 | Full stack integration, unified dashboard |

### 2. What would you add for production?
   - Alertmanager for routing alerts to Slack/PagerDuty
   - Grafana Tempo for trace storage (replacing debug exporter)
   - HTTPS/TLS for all endpoints
   - Authentication on Grafana and Prometheus
   - Log retention policies and storage limits
   - High availability (multiple Prometheus/Loki replicas)

### 3. How does this stack compare to managed solutions like Datadog, New Relic, or AWS CloudWatch?
  | Feature | Self-Hosted Stack | Datadog / New Relic / CloudWatch |
|---|---|---|
| Platform | Open-source | Managed services |
| Setup | Manual configuration | Easier setup |
| Maintenance | Self-managed | Vendor-managed |
| Customization | High | Platform-dependent |
| Cost | Infrastructure costs | Subscription / usage-based |
| Best for | Learning and flexibility | Enterprise monitoring and convenience |

**Conclusion:** Self-hosted tools offer greater control and customization, while managed platforms reduce maintenance and simplify monitoring.

**Clean up when done:**
```bash
docker compose down -v
```

The `-v` flag removes named volumes (Prometheus data, Grafana data, Loki data). Only use this if you are done exploring.

---

## Hints
- If a service fails to start, check logs: `docker compose logs <service-name>`
- The reference repo uses a shared `monitoring` network -- all services can communicate by container name
- `restart: unless-stopped` ensures containers come back after a Docker daemon restart
- Grafana dashboard JSON can be exported (Share > Export) and saved as code for dashboard-as-code workflows
- If Grafana shows "No data" for Loki panels, make sure you generated traffic first (`curl` the notes app) and check the time range
- The notes-app is a Django REST API -- browse `http://localhost:8000/api/` for the API endpoints
- Reference repo: https://github.com/LondheShubham153/observability-for-devops

---

## Architecture diagram showing all 8 services and their data flows (metrics, logs, traces)
<img width="902" height="530" alt="architecture" src="https://github.com/user-attachments/assets/3d6c53c8-ee85-45c0-8a16-ac5c546acfce" />




## Key takeaways from the 5-day observability block
  -  three pillars of observability:

      metrics: -- numerical measurements over time (CPU usage, request count, error rate). Tools: Prometheus, Datadog, CloudWatch

      logs: -- timestamped text records of events (application output, error messages). Tools: Loki, ELK Stack, Fluentd

      traces: -- the journey of a single request across multiple services. Tools: OpenTelemetry, Jaeger, Zipkin
  
  -  OpenTelemetry and Alertmanager
  
  -  how these tools work together to identify issues, investigate their root causes, and improve system reliability

## All config files: `docker-compose.yml`, `prometheus.yml`, `loki-config.yml`, `promtail-config.yml`, `otel-collector-config.yml`


  #### [docker-compose.yml](https://github.com/Akash-Ahir/90DaysOfDevOps/blob/master/2026/day-77/observability-for-devops/docker-compose.yml)<br/>
  
  #### [prometheus.yml](https://github.com/Akash-Ahir/90DaysOfDevOps/blob/master/2026/day-77/observability-for-devops/prometheus.yml)<br/>
  
  #### [loki-config.yml](https://github.com/Akash-Ahir/90DaysOfDevOps/blob/master/2026/day-77/observability-for-devops/loki/loki-config.yml)<br/>
  
  #### [promtail-config.yml](https://github.com/Akash-Ahir/90DaysOfDevOps/blob/master/2026/day-77/observability-for-devops/promtail/promtail-config.yml)<br/>
  
  #### [otel-collector-config.yml](https://github.com/Akash-Ahir/90DaysOfDevOps/blob/master/2026/day-77/observability-for-devops/otel-collector/otel-collector-config.yml)<br/>





---

## Submission
1. Add `day-77-observability-project.md` to `2026/day-77/`
2. Commit and push to your fork

---

## Learn in Public
Share on LinkedIn: "Completed the observability block -- 5 days from zero to a full production-style monitoring stack. Prometheus for metrics, Grafana for visualization, Loki and Promtail for logs, OpenTelemetry Collector for traces, Node Exporter and cAdvisor for infrastructure monitoring, plus alerting rules that fire when things go wrong. All running in Docker Compose, all wired into a single unified dashboard. This is what production observability looks like."

`#90DaysOfDevOps` `#DevOpsKaJosh` `#TrainWithShubham`

Happy Learning!
**TrainWithShubham**
