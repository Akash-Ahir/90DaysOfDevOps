# Day 68 -- Introduction to Ansible and Inventory Setup

## Task
Terraform provisions infrastructure. But who installs packages, configures services, manages users, and keeps servers in the desired state after they exist? That is the job of a configuration management tool, and Ansible is the industry standard.

Today you install Ansible, set up an inventory of servers, and run your first ad-hoc commands -- all without installing a single agent on the target machines. Ansible is agentless. SSH is all it needs.

---

## Expected Output
- Ansible installed on your control node
- 2-3 EC2 instances running as managed nodes
- A working inventory file with grouped hosts
- Successful ad-hoc commands run against remote servers
- A markdown file: `day-68-ansible-intro.md`

---

## Challenge Tasks

## Task 1: Understand Ansible
Research and write short notes on:

1. What is configuration management? Why do we need it?
  - Configuration management helps automate the setup and maintenance of servers For example configuring 1,000 servers manually would take a lot of time and could lead to inconsistent settings
  - With configuration management tools like Ansible we can define the required server configuration and apply it across multiple machines automatically
    
2. How is Ansible different from Chef, Puppet, and Salt?
  - Ansible is agentless by default and generally uses SSH to communicate with Linux managed nodes. Its playbooks are written in YAML, which makes automation instructions relatively easy to read
  - The main advantage of Ansible is that it can manage Linux servers without installing a continuously running Ansible agent on every managed machine
  - Chef commonly uses a client server architecture with Chef Infra Client
  - Puppet commonly uses an agent based architecture in which agents communicate with a Puppet Server
  - Salt supports both agent based and agentless execution

3. What does "agentless" mean? How does Ansible connect to managed nodes?
  - Agentless means that Ansible does not require a continuously running Ansible agent on managed nodes
  - Ansible normally connects to Linux servers using SSH transfers and executes the required module code and collects the execution results

4. Draw or describe the Ansible architecture:

<img width="1536" height="573" alt="Ansible Architecture_ Control to Managed Nodes" src="https://github.com/user-attachments/assets/d7a148ed-d971-4bd4-a055-8d7cee9f1d08" />

  
   - **Control Node** -- the machine where Ansible runs (your laptop or a jump server)
   - **Managed Nodes** -- the servers Ansible configures (your EC2 instances)
   - **Inventory** -- the list of managed nodes
   - **Modules** -- units of work Ansible executes (install a package, copy a file, start a service)
   - **Playbooks** -- YAML files that define what to do on which hosts

---

### Task 2: Set Up Your Lab Environment
You need 2-3 EC2 instances to practice on. Choose one approach:

**Option A: Use Terraform (recommended -- you just learned this)**
Use your TerraWeek skills to provision 3 EC2 instances with:
- Amazon Linux 2 or Ubuntu 22.04
- `t2.micro` instance type
- A security group allowing SSH (port 22)
- A key pair for SSH access

Label them mentally:
- **Instance 1:** web server
- **Instance 2:** app server
- **Instance 3:** db server

<img width="1571" height="225" alt="2 1" src="https://github.com/user-attachments/assets/e87212b6-9c8d-4c2c-997d-d535ea7e2361" />


Verify you can SSH into each one from your control node:
```bash
ssh -i ~/your-key.pem ec2-user@<public-ip-1>
ssh -i ~/your-key.pem ec2-user@<public-ip-2>
ssh -i ~/your-key.pem ec2-user@<public-ip-3>
```
<img width="937" height="687" alt="2 1 b" src="https://github.com/user-attachments/assets/47cc5b35-1de5-4633-9239-23a35d33b887" />

<img width="747" height="667" alt="2 1 c" src="https://github.com/user-attachments/assets/d49cf58b-5864-4a11-9a14-87f9fb9440f7" />

<img width="766" height="522" alt="2 1 d" src="https://github.com/user-attachments/assets/b8b6d5c7-0bc7-423d-b80d-23577e399b97" />



---

### Task 3: Install Ansible
Install Ansible on your **control node** (your laptop or one dedicated EC2 instance):

```bash
# macOS
brew install ansible

# Ubuntu/Debian
sudo apt update
sudo apt install ansible -y

# Amazon Linux / RHEL
sudo yum install ansible -y
# or
pip3 install ansible

# Verify
ansible --version
```

Confirm the output shows the Ansible version, config file path, and Python version.

<img width="1096" height="347" alt="3" src="https://github.com/user-attachments/assets/51fb3002-efad-46df-b117-3a47fc165d53" />


**Document:** On which machine did you install Ansible? Why is it only needed on the control node?
  - I installed Ansible on my Ubuntu EC2 control node The control node is responsible for processing automation instructions and connecting to managed servers through SSH
  - This allows me to manage multiple EC2 instances from one central machine

---

### Task 4: Create Your Inventory File
The inventory tells Ansible which servers to manage. Create a project directory and your first inventory:

```bash
mkdir ansible-practice && cd ansible-practice
```

Create a file called `inventory.ini`:
```ini
[web]
web-server ansible_host=<PUBLIC_IP_1>

[app]
app-server ansible_host=<PUBLIC_IP_2>

[db]
db-server ansible_host=<PUBLIC_IP_3>

[all:vars]
ansible_user=ec2-user
ansible_ssh_private_key_file=~/your-key.pem
```

Verify Ansible can reach all hosts:
```bash
ansible all -i inventory.ini -m ping
```

You should see green `SUCCESS` with `"ping": "pong"` for each host.


<img width="1017" height="631" alt="4" src="https://github.com/user-attachments/assets/6d100ac0-937e-4dfa-8fd6-b60ed4a6af9f" />


**Troubleshoot:** If ping fails:
- Check the SSH key path and permissions (`chmod 400 your-key.pem`)
- Check the security group allows SSH from your IP
- Check the `ansible_user` matches your AMI (ec2-user for Amazon Linux, ubuntu for Ubuntu)

---

### Task 5: Run Ad-Hoc Commands
Ad-hoc commands let you run quick one-off tasks without writing a playbook.

1. **Check uptime on all servers:**
```bash
ansible all -i inventory.ini -m command -a "uptime"
```

2. **Check free memory on web servers only:**
```bash
ansible web -i inventory.ini -m command -a "free -h"
```

<img width="1122" height="346" alt="5 a" src="https://github.com/user-attachments/assets/78f9090a-d5d8-4de4-a940-d42c58214f3b" />


3. **Check disk space on all servers:**
```bash
ansible all -i inventory.ini -m command -a "df -h"
```

<img width="557" height="542" alt="5 b" src="https://github.com/user-attachments/assets/66ca3eff-b8b1-4185-b109-ca26eb9206ad" />



4. **Install a package on the web group:**
```bash
ansible web -i inventory.ini -m yum -a "name=git state=present" --become
```
(Use `apt` instead of `yum` if running Ubuntu)

<img width="1012" height="260" alt="5 c" src="https://github.com/user-attachments/assets/db1cb59d-a5b5-412a-b897-d0fb7f805b86" />


5. **Copy a file to all servers:**
```bash
echo "Hello from Ansible" > hello.txt
ansible all -i inventory.ini -m copy -a "src=hello.txt dest=/tmp/hello.txt"
```



6. **Verify the file was copied:**
```bash
ansible all -i inventory.ini -m command -a "cat /tmp/hello.txt"
```

<img width="1061" height="322" alt="5 d" src="https://github.com/user-attachments/assets/545a5161-7b15-4a24-97db-30d45d999778" />

**Document:** What does `--become` do? When do you need it?
  - It execute a command as a root user
  - whenever we need to act as a root user or command  need superiour permission to execute

---

### Task 6: Explore Inventory Groups and Patterns
1. **Create a group of groups** -- add this to your `inventory.ini`:
```ini
[application:children]
web
app

[all_servers:children]
application
db
```

2. Run commands against different groups:
```bash
ansible application -i inventory.ini -m ping     # web + app servers
ansible db -i inventory.ini -m ping               # only db server
ansible all_servers -i inventory.ini -m ping      # everything
```

<img width="782" height="217" alt="6 1" src="https://github.com/user-attachments/assets/2f534cc8-3cc7-4d33-ab24-c52521799721" />

<img width="850" height="560" alt="6 2" src="https://github.com/user-attachments/assets/bd24e65d-6c40-4796-88ad-fb811ad9926f" />



3. **Use patterns:**
```bash
ansible 'web:app' -i inventory.ini -m ping        # OR: web or app
ansible 'all:!db' -i inventory.ini -m ping        # NOT: all except db
```

<img width="942" height="747" alt="6 3" src="https://github.com/user-attachments/assets/8f5a03f3-267a-4145-a6cc-8a71ae6384e0" />


4. **Create an `ansible.cfg`** to avoid typing `-i inventory.ini` every time:
```ini
[defaults]
inventory = inventory.ini
host_key_checking = False
remote_user = ec2-user
private_key_file = ~/your-key.pem
```

Now you can simply run:
```bash
ansible all -m ping
```

**Verify:** Does `ansible all -m ping` work without specifying the inventory file?
<img width="747" height="542" alt="6 4" src="https://github.com/user-attachments/assets/0123927c-c932-4ada-b60e-3c767bc14bd8" />

---

## Learn in Public
Share on LinkedIn: "Started the Ansible journey today -- set up a control node, created an inventory with three EC2 instances, and ran ad-hoc commands to manage all servers from one terminal. No agents installed anywhere. Ansible just works over SSH."
