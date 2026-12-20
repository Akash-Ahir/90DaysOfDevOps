# Day 74 -- Node Exporter, cAdvisor, and Grafana Dashboards

## Task
Prometheus is running and you can query metrics. But right now it is only monitoring itself. In production, you need to monitor two critical things: the **host machine** (CPU, memory, disk, network) and the **Docker containers** running on it.

Today you add Node Exporter for host metrics, cAdvisor for container metrics, and set up Grafana to visualize everything in dashboards instead of raw PromQL.

---

## Challenge Tasks

## Task 1: Add Node Exporter for Host Metrics
Node Exporter exposes Linux system metrics (CPU, memory, disk, filesystem, network) in Prometheus format.

Update your `docker-compose.yml` from Day 73 -- add the Node Exporter service:
```yaml
  node-exporter:
    image: prom/node-exporter:latest
    container_name: node-exporter
    ports:
      - "9100:9100"
    volumes:
      - /proc:/host/proc:ro
      - /sys:/host/sys:ro
      - /:/rootfs:ro
    command:
      - '--path.procfs=/host/proc'
      - '--path.sysfs=/host/sys'
      - '--path.rootfs=/rootfs'
      - '--collector.filesystem.mount-points-exclude=^/(sys|proc|dev|host|etc)($$|/)'
    restart: unless-stopped
```

#### [docker-compose.yml](https://github.com/Akash-Ahir/90DaysOfDevOps/blob/master/2026/day-74/observability-stack/docker-compose.yml)<br/>


**Why these volume mounts?**
- `/proc` -- kernel and process information (CPU stats, memory info)
- `/sys` -- hardware and driver details
- `/` -- filesystem usage (disk space)

All mounted read-only (`ro`) -- Node Exporter only reads, never modifies.

Add it as a scrape target in `prometheus.yml`:
```yaml
scrape_configs:
  - job_name: "prometheus"
    static_configs:
      - targets: ["localhost:9090"]

  - job_name: "node-exporter"
    static_configs:
      - targets: ["node-exporter:9100"]
```

#### [prometheus.yml](https://github.com/Akash-Ahir/90DaysOfDevOps/blob/master/2026/day-74/observability-stack/prometheus.yml)<br/>


Restart the stack:
```bash
docker compose up -d
```

Verify Node Exporter is healthy:
```bash
curl http://localhost:9100/metrics | head -20
```
<img width="1367" height="235" alt="1 1" src="https://github.com/user-attachments/assets/9cbe336d-fffc-4081-9851-e13111f3e5f6" />




Check Prometheus Targets page -- `node-exporter` should show as `UP`.

<img width="1907" height="472" alt="1 2" src="https://github.com/user-attachments/assets/899cb0d0-c4ad-4aa3-ab16-3ff9a872edb8" />




Run these queries in Prometheus to see host metrics:
```promql
# CPU: percentage of time spent idle (per core)
node_cpu_seconds_total{mode="idle"}
```
<img width="1910" height="497" alt="1 3 1" src="https://github.com/user-attachments/assets/46e5d94e-bacf-4f72-9f4b-8707f5220b06" />




```

# Memory: total vs available
node_memory_MemTotal_bytes
```
<img width="1900" height="502" alt="1 3 2 a" src="https://github.com/user-attachments/assets/8fcce02c-ed23-4c16-901f-ff77742ac91c" />




```
node_memory_MemAvailable_bytes
```

<img width="1897" height="511" alt="1 3 2 b" src="https://github.com/user-attachments/assets/0a6545c4-5a67-4b05-9601-f3036f347fd0" />




```
# Memory usage percentage
(1 - node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes) * 100
```

<img width="1906" height="457" alt="1 3 3" src="https://github.com/user-attachments/assets/3262f36b-8f1c-4076-b33b-e543b0b1930d" />




```
# Disk: filesystem usage percentage
(1 - node_filesystem_avail_bytes / node_filesystem_size_bytes) * 100
```

<img width="1915" height="767" alt="1 3 4" src="https://github.com/user-attachments/assets/4665c114-7d69-4110-9698-f929b1aaf12c" />




```
# Network: bytes received per second
rate(node_network_receive_bytes_total[5m])
```

<img width="1917" height="432" alt="1 3 5" src="https://github.com/user-attachments/assets/e2c0ee1d-22d8-409e-bd8d-d3d88d428183" />




---

## Task 2: Add cAdvisor for Container Metrics
cAdvisor (Container Advisor) monitors resource usage and performance of running Docker containers.

Add it to your `docker-compose.yml`:
```yaml
  cadvisor:
    image: gcr.io/cadvisor/cadvisor:latest
    container_name: cadvisor
    ports:
      - "8080:8080"
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
      - /sys:/sys:ro
      - /var/lib/docker/:/var/lib/docker:ro
    restart: unless-stopped
```

#### [docker-compose.yml](https://github.com/Akash-Ahir/90DaysOfDevOps/blob/master/2026/day-74/observability-stack/docker-compose.yml)<br/>


**Why these volume mounts?**
- Docker socket (`docker.sock`) -- lets cAdvisor discover and query running containers
- `/sys` -- kernel-level container stats (cgroups)
- `/var/lib/docker/` -- container filesystem information

Add cAdvisor as a Prometheus scrape target:
```yaml
  - job_name: "cadvisor"
    static_configs:
      - targets: ["cadvisor:8080"]
```

#### [prometheus.yml](https://github.com/Akash-Ahir/90DaysOfDevOps/blob/master/2026/day-74/observability-stack/prometheus.yml)<br/>

Restart and verify:
```bash
docker compose up -d
```

Open `http://localhost:8080` to see the cAdvisor web UI. Click on Docker Containers to see per-container stats.

<img width="1741" height="707" alt="2 5" src="https://github.com/user-attachments/assets/41b3f11a-bb7d-4c8e-ab62-5400e263bb39" />




Run these queries in Prometheus:
```promql
# CPU usage per container (in seconds)
rate(container_cpu_usage_seconds_total{id=~".*docker-.*\\.scope"}[5m])
```

<img width="1912" height="576" alt="2 1" src="https://github.com/user-attachments/assets/af5c21ee-78f0-475e-a20d-942be77b2e7a" />




```

# Memory usage per container
container_memory_usage_bytes{id=~".*docker-.*\\.scope"} 
```

<img width="1917" height="587" alt="2 2" src="https://github.com/user-attachments/assets/f11c827b-086b-4e88-9df0-4986c770614b" />




```
# Network received bytes per container
 rate(node_network_receive_bytes_total[5m])
```

<img width="1911" height="472" alt="2 3" src="https://github.com/user-attachments/assets/fedd5b85-db51-4fb6-9ca1-ea396c161c4c" />




```
# Which container is using the most memory?
topk(3, container_memory_usage_bytes{id=~".*docker-.*\\.scope"})
```

<img width="1915" height="572" alt="2 4" src="https://github.com/user-attachments/assets/64d4678f-fa8e-4735-9e3b-55dd9cdf3f12" />




The `{name!=""}` filter removes aggregated/system-level entries and shows only named containers.

**Document:** What is the difference between Node Exporter and cAdvisor? When would you use each?
  `Node Exporter` - Collects host level metrics such as CPU, memory, disk, filesystem, and network usage it helps monitor the health and performance of the Linux server
                  
  
  `cAdvisor` - Collects container level metrics such as CPU and memory usage it helps identify how much resource each Docker container consumes
            

  When would you use each:
    - Use Node Exporter to monitor the server itself
    - cAdvisor to monitor individual containers
    - Together they provide visibility into both host and container performance
    
---

## Task 3: Set Up Grafana
Grafana is the visualization layer. It connects to Prometheus (and later Loki) and lets you build dashboards, set alerts, and share views with your team.

Add Grafana to your `docker-compose.yml`:
```yaml
  grafana:
    image: grafana/grafana-enterprise:latest
    container_name: grafana
    ports:
      - "3000:3000"
    volumes:
      - grafana_data:/var/lib/grafana
    environment:
      - GF_SECURITY_ADMIN_USER=admin
      - GF_SECURITY_ADMIN_PASSWORD=admin123
    restart: unless-stopped
```

#### [docker-compose.yml](https://github.com/Akash-Ahir/90DaysOfDevOps/blob/master/2026/day-74/observability-stack/docker-compose.yml)<br/>


Add the volume at the bottom of your compose file:
```yaml
volumes:
  prometheus_data:
  grafana_data:
```

#### [prometheus.yml](https://github.com/Akash-Ahir/90DaysOfDevOps/blob/master/2026/day-74/observability-stack/prometheus.yml)<br/>


Restart:
```bash
docker compose up -d
```

Open `http://localhost:3000`. Log in with `admin` / `admin123`.

**Add Prometheus as a datasource:**
1. Go to Connections > Data Sources > Add data source
2. Select Prometheus
3. Set URL to `http://prometheus:9090` (use the container name, not localhost -- they are on the same Docker network)
4. Click Save & Test -- you should see "Successfully queried the Prometheus API"

<img width="1442" height="462" alt="3 1" src="https://github.com/user-attachments/assets/2c5dc178-bd85-45c7-a544-f5a3f1418c1e" />




---

## Task 4: Build Your First Dashboard
Create a dashboard that shows the health of your system at a glance.

1. Go to Dashboards > New Dashboard > Add Visualization
2. Select Prometheus as the datasource

**Panel 1 -- CPU Usage (Gauge):**
```promql
100 - (avg(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)
```
- Visualization: Gauge
- Title: "CPU Usage %"
- Set thresholds: green < 60, yellow < 80, red >= 80

**Panel 2 -- Memory Usage (Gauge):**
```promql
(1 - node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes) * 100
```
- Visualization: Gauge
- Title: "Memory Usage %"

**Panel 3 -- Container CPU Usage (Time Series):**
```promql
rate(container_cpu_usage_seconds_total{id=~".*docker-.*\\.scope"}[5m]) * 100
```
- Visualization: Time series
- Title: "Container CPU Usage"
- Legend: `{{id}}`

**Panel 4 -- Container Memory Usage (Bar Chart):**
```promql
container_memory_usage_bytes{id=~".*docker-.*\\.scope"} / 1024 / 1024
```
- Visualization: Bar chart
- Title: "Container Memory (MB)"
- Legend: `{{id}}`

**Panel 5 -- Disk Usage (Stat):**
```promql
(1 - node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"}) * 100
```
- Visualization: Stat
- Title: "Disk Usage %"

Save the dashboard as "DevOps Observability Overview".

<img width="1572" height="803" alt="4" src="https://github.com/user-attachments/assets/211c1f94-d06e-49f8-b10f-ab8cb9ca4911" />




---

## Task 5: Auto-Provision Datasources with YAML
In production, you do not click through the UI to add datasources. You provision them with configuration files so the setup is repeatable.

Create the provisioning directory structure:
```bash
mkdir -p grafana/provisioning/datasources
mkdir -p grafana/provisioning/dashboards
```

Create `grafana/provisioning/datasources/datasources.yml`:
```yaml
apiVersion: 1

datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://prometheus:9090
    isDefault: true
    editable: false
```

#### [datasources.yml](https://github.com/Akash-Ahir/90DaysOfDevOps/blob/master/2026/day-74/observability-stack/grafana/provisioning/datasources/datasources.yml)<br/>


Update the Grafana service in `docker-compose.yml` to mount the provisioning directory:
```yaml
  grafana:
    image: grafana/grafana-enterprise:latest
    container_name: grafana
    ports:
      - "3000:3000"
    volumes:
      - grafana_data:/var/lib/grafana
      - ./grafana/provisioning:/etc/grafana/provisioning
    environment:
      - GF_SECURITY_ADMIN_USER=admin
      - GF_SECURITY_ADMIN_PASSWORD=admin123
    restart: unless-stopped
```

#### [docker-compose.yml](https://github.com/Akash-Ahir/90DaysOfDevOps/blob/master/2026/day-74/observability-stack/docker-compose.yml)<br/>


Restart Grafana:
```bash
docker compose up -d grafana
```

Check Connections > Data Sources -- Prometheus should already be there without any manual setup.

<img width="1575" height="470" alt="5" src="https://github.com/user-attachments/assets/06595a33-4b6e-4db7-8624-b56327f94112" />




**Document:** Why is provisioning datasources via YAML better than configuring them manually through the UI?
  - it makes the configuration repeatable, consistent, and easier to manage

---

## Task 6: Import a Community Dashboard
The Grafana community maintains thousands of pre-built dashboards. Import one for Node Exporter:

1. Go to Dashboards > New > Import
2. Enter dashboard ID: **1860** (Node Exporter Full)
3. Select your Prometheus datasource
4. Click Import

Explore the imported dashboard. It has dozens of panels covering CPU, memory, disk, network, and more -- all built on the same Node Exporter metrics you queried manually.

<img width="1630" height="846" alt="6" src="https://github.com/user-attachments/assets/ba498757-c12d-4068-97df-c9fef039e83c" />




**Try another one:** Import dashboard ID **193** (Docker monitoring via cAdvisor). Select Prometheus as the datasource and explore container-level stats.

<img width="1656" height="857" alt="6 2" src="https://github.com/user-attachments/assets/9163e6bf-bf31-40f5-afc0-5f4028015a8b" />





**Your full `docker-compose.yml` should now have these services:**
- `prometheus`
- `node-exporter`
- `cadvisor`
- `grafana`
- `notes-app` (from Day 73)

Verify all are running:
```bash
docker compose ps
```

<img width="1917" height="162" alt="6 3" src="https://github.com/user-attachments/assets/ed3fbd3d-8110-4ba0-95a9-feb9000c5e87" />





---

## Documentation
Create `day-74-exporters-grafana.md` with:
- Your updated `docker-compose.yml` and `prometheus.yml` with all services
- Difference between Node Exporter and cAdvisor (when to use which)
- Screenshot of Prometheus Targets page with all 3+ targets UP
- Screenshot of your custom Grafana dashboard
- Screenshot of the imported Node Exporter Full dashboard (ID 1860)
- PromQL queries for CPU, memory, disk, and container metrics
- How datasource provisioning works via YAML

---

## Submission
1. Add `day-74-exporters-grafana.md` to `2026/day-74/`
2. Commit and push to your fork

---

## Learn in Public
Share on LinkedIn: "Added Node Exporter for host metrics and cAdvisor for container metrics to my observability stack. Built my first Grafana dashboard from scratch -- CPU, memory, disk, and per-container resource usage all in one view. Imported the community Node Exporter dashboard (ID 1860) and it is packed with insights."

`#90DaysOfDevOps` `#DevOpsKaJosh` `#TrainWithShubham`

Happy Learning!
**TrainWithShubham**
