# Day 69 -- Ansible Playbooks and Modules

## Task
Ad-hoc commands are useful for quick checks, but real automation lives in playbooks. A playbook is a YAML file that describes the desired state of your servers -- which packages to install, which services to run, which files to place where. You write it once, run it a hundred times, and get the same result every time.

Today you write your first playbooks and learn the modules that you will use on every project.

---

# Challenge Tasks

## Task 1: Your First Playbook
Create `install-nginx.yml`:

```yaml
---
- name: Install and start Nginx on web servers
  hosts: web
  become: true

  tasks:
    - name: Install Nginx
      yum:
        name: nginx
        state: present

    - name: Start and enable Nginx
      service:
        name: nginx
        state: started
        enabled: true

    - name: Create a custom index page
      copy:
        content: "<h1>Deployed by Ansible - TerraWeek Server</h1>"
        dest: /usr/share/nginx/html/index.html
```

(Use `apt` instead of `yum` if your instances run Ubuntu)

Run it:
```bash
ansible-playbook install-nginx.yml
```

<img width="1215" height="737" alt="1 1" src="https://github.com/user-attachments/assets/d33d5957-a492-48e3-af73-ecf9fb86e1b9" />


Read the output carefully -- every task shows `changed`, `ok`, or `failed`.

Now run it **again**. Notice that tasks show `ok` instead of `changed`. This is **idempotency** -- Ansible only makes changes when needed.

<img width="1217" height="517" alt="1 2" src="https://github.com/user-attachments/assets/fdc37d3e-e16d-4462-bd0b-1cdbb33bdf81" />


**Verify:** Curl the web server's public IP. Do you see your custom page?

<img width="1117" height="115" alt="1 3" src="https://github.com/user-attachments/assets/7d285f5f-c04a-4642-be62-90fea423e7ed" />


---

## Task 2: Understand the Playbook Structure
Open your playbook and annotate each part in your notes:

```yaml
---                                    # YAML document start
- name: Play name                      # PLAY -- targets a group of hosts
  hosts: web                           # Which inventory group to run on
  become: true                         # Run tasks as root (sudo)

  tasks:                               # List of TASKS in this play
    - name: Task name                  # TASK -- one unit of work
      module_name:                     # MODULE -- what Ansible does
        key: value                     # Module arguments
```

```
---
- name: Install and start Nginx on web servers      # PLAY -- targets a group of hosts
  hosts: web                                        # Which inventory group to run on
  become: true                                      # Execute tasks as root user

  tasks:                                            # task name
    - name: Install Nginx                           # TASK -- one unit of work
      apt:                                          # Uses the APT package manager to manage Ubuntu packages
        name: nginx                                 # Package name
        state: present                              # Desired state 

    - name: Start and enable Nginx                     # task name 
      service:                                        # service module
        name: nginx                                   # Specifies the service to manage
        state: started                                # Ensures the Nginx service is running
        enabled: true                                 # Start on boot 

    - name: Create a custom index page                # task name         
      copy:                                           # Uses the copy module to place content on the managed server
        content: "<h1>Deployed by Ansible - TerraWeek Server</h1>"         # File Content
        dest: /var/www/html/index.html                # destination file served by Nginx
```

Answer:
### 1. What is the difference between a play and a task?


  `play` - defines which hosts Ansible should target and what configuration or operations should be performed on those hosts

  `task` - This contains the individual operations that Ansible must perform

### 2. Can you have multiple plays in one playbook?
  - `Yes`

### 4. What does `become: true` do at the play level vs the task level?
  `play level` - privilege escalation is enabled for all tasks in that play by default

  `task level` - root privilege applies only to that particular task other tasks in the same play run without root privilege unless configured 
  
### 6. What happens if a task fails -- do remaining tasks still run?
   - task failure stops further task execution on the affected host but other hosts can continue 

---

## Task 3: Learn the Essential Modules
Practice each of these modules by writing a playbook called `essential-modules.yml` with multiple tasks:

1. **`yum`/`apt`** -- Install and remove packages:
```yaml
- name: Install multiple packages
  yum:
    name:
      - git
      - curl
      - wget
      - tree
    state: present
```

2. **`service`** -- Manage services:
```yaml
- name: Ensure Nginx is running
  service:
    name: nginx
    state: started
    enabled: true
```

3. **`copy`** -- Copy files from control node to managed nodes:
```yaml
- name: Copy config file
  copy:
    src: files/app.conf
    dest: /etc/app.conf
    owner: root
    group: root
    mode: '0644'
```

4. **`file`** -- Create directories and manage permissions:
```yaml
- name: Create application directory
  file:
    path: /opt/myapp
    state: directory
    owner: ec2-user
    mode: '0755'
```

5. **`command`** -- Run a command (no shell features):
```yaml
- name: Check disk space
  command: df -h
  register: disk_output

- name: Print disk space
  debug:
    var: disk_output.stdout_lines
```

<img width="817" height="676" alt="3 1" src="https://github.com/user-attachments/assets/d13f861d-3278-41b9-8368-566a8e3920ea" />





6. **`shell`** -- Run a command with shell features (pipes, redirects):
```yaml
- name: Count running processes
  shell: ps aux | wc -l
  register: process_count

- name: Show process count
  debug:
    msg: "Total processes: {{ process_count.stdout }}"
```

<img width="1260" height="482" alt="3 2" src="https://github.com/user-attachments/assets/97bcdb7d-0305-4847-b3d7-c2f2cbe1c1e0" />






7. **`lineinfile`** -- Add or modify a single line in a file:
```yaml
- name: Set timezone in environment
  lineinfile:
    path: /etc/environment
    line: 'TZ=Asia/Kolkata'
    create: true
```

Create a `files/` directory with a sample `app.conf` file for the copy task. Run the playbook against all servers.

**Document:** What is the difference between `command` and `shell`? When should you use each?
  `command` - Executes commands directly on the managed server without using a shell it does not support shell features 
  
  `shell` - Executes commands through the server's shell It supports shell features
  
---

## Task 4: Handlers -- Restart Services Only When Needed
Handlers are tasks that run only when triggered by a `notify`. This avoids unnecessary service restarts.

Create `nginx-config.yml`:
```yaml
---
- name: Configure Nginx with a custom config
  hosts: web
  become: true

  tasks:
    - name: Install Nginx
      yum:
        name: nginx
        state: present

    - name: Deploy Nginx config
      copy:
        src: files/nginx.conf
        dest: /etc/nginx/nginx.conf
        owner: root
        mode: '0644'
      notify: Restart Nginx

    - name: Deploy custom index page
      copy:
        content: "<h1>Managed by Ansible</h1><p>Server: {{ inventory_hostname }}</p>"
        dest: /usr/share/nginx/html/index.html

    - name: Ensure Nginx is running
      service:
        name: nginx
        state: started
        enabled: true

  handlers:
    - name: Restart Nginx
      service:
        name: nginx
        state: restarted
```

Create `files/nginx.conf` with a basic Nginx config.

Run the playbook:
- First run: handler triggers because the config file is new

<img width="875" height="415" alt="4 1" src="https://github.com/user-attachments/assets/fb7527ed-0edf-41b8-a748-5d604710257a" />


- Second run: handler does NOT trigger because nothing changed

<img width="881" height="402" alt="4 2" src="https://github.com/user-attachments/assets/98495f9f-d773-4233-a6f7-2c458aceb1c2" />


**Verify:** Run it twice and compare the output. Does the handler run both times? -`No`, the handler runs only when the configuration file changes

---

## Task 5: Dry Run, Diff, and Verbosity
Before running playbooks on production, always preview changes first.

1. **Dry run (check mode)** -- shows what would change without changing anything:
```bash
ansible-playbook install-nginx.yml --check
```

<img width="950" height="577" alt="5 1" src="https://github.com/user-attachments/assets/cba3a336-0636-4ed0-a9dd-77fb5e4c5e73" />


2. **Diff mode** -- shows the actual file differences:
```bash
ansible-playbook nginx-config.yml --check --diff
```

<img width="866" height="517" alt="5 2" src="https://github.com/user-attachments/assets/8b8b9b45-dbf7-450c-876b-d4d890813eca" />


3. **Verbosity** -- increase output detail for debugging:
```bash
ansible-playbook install-nginx.yml -v       # verbose
ansible-playbook install-nginx.yml -vv      # more verbose
ansible-playbook install-nginx.yml -vvv     # connection debugging
```

<img width="907" height="420" alt="5 3" src="https://github.com/user-attachments/assets/b0e5529c-56ff-4743-b3e9-3ea4d887b882" />


4. **Limit to specific hosts:**
```bash
ansible-playbook install-nginx.yml --limit web-server
```

<img width="907" height="420" alt="5 3" src="https://github.com/user-attachments/assets/4cb53045-d98c-4f44-ae4e-59f1e6aa10af" />


5. **List what would be affected without running:**
```bash
ansible-playbook install-nginx.yml --list-hosts
ansible-playbook install-nginx.yml --list-tasks
```

<img width="892" height="150" alt="5 5" src="https://github.com/user-attachments/assets/178ed343-6964-40a5-9d37-d0f285ad8456" />


<img width="735" height="162" alt="5 6" src="https://github.com/user-attachments/assets/5164cb2b-9f13-46ba-a9b8-c5ddf4f21845" />


**Document:**
  Why is `--check --diff` the most important flag combination for production use?
    
  `--check`- runs the playbook in check mode it predicts which tasks would make changes without applying of those changes
  
  `--diff`- displays the differences between the current configuration and the configuration Ansible intends to apply 
  
---

## Task 6: Multiple Plays in One Playbook
Write `multi-play.yml` with separate plays for each server group:

```yaml
---
- name: Configure web servers
  hosts: web
  become: true
  tasks:
    - name: Install Nginx
      yum:
        name: nginx
        state: present
    - name: Start Nginx
      service:
        name: nginx
        state: started
        enabled: true

- name: Configure app servers
  hosts: app
  become: true
  tasks:
    - name: Install Node.js dependencies
      yum:
        name:
          - gcc
          - make
        state: present
    - name: Create app directory
      file:
        path: /opt/app
        state: directory
        mode: '0755'

- name: Configure database servers
  hosts: db
  become: true
  tasks:
    - name: Install MySQL client
      yum:
        name: mysql
        state: present
    - name: Create data directory
      file:
        path: /var/lib/appdata
        state: directory
        mode: '0700'
```

Run it:
```bash
ansible-playbook multi-play.yml
```

Watch the output -- each play targets a different group, and tasks run only on the relevant hosts.



**Verify:** Is Nginx only installed on web servers? Is MySQL only on db servers?

<img width="1066" height="206" alt="6" src="https://github.com/user-attachments/assets/b3e4ad6d-dd5b-4349-ac09-3824196d9f86" />


---
