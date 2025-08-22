# Vue.js on AWS EC2 → ALB + Auto Scaling (Hands-on)

This repo gives you:
- A minimal **Vue 3 + Vite** app (`/app`).
- A ready-to-use **Nginx** config (`/nginx/vue.conf`).
- A **cloud-init** script that installs Node, builds the app, and serves it via Nginx (`/scripts/userdata.sh.tmpl`).
- **Terraform** to provision an **ALB + Target Group + Auto Scaling Group + Launch Template** using the default VPC (`/infra/terraform`).

## Prereqs
- AWS account
- A key pair already created in the AWS EC2 Console (note the key name)
- Terraform >= 1.5 installed (optional if you do Step 1 manually only)
- Git, Node.js 18+ installed locally
- A GitHub repo you can push to

---

## Part A — Get the project and push to your GitHub

1) Unzip this package and `cd app`  
2) Install and run locally:

```bash
npm install --legacy-peer-deps
npm run dev
```
3) Create a new GitHub repo (e.g., `vue-ec2-alb-project`) and push the whole folder:

```bash
git init
git add .
git commit -m "Initial commit: Vue on AWS"
git branch -M main
git remote add origin https://github.com/<your-username>/vue-ec2-alb-project.git
git push -u origin main
```

> Wherever you see `<your-username>` above, replace it with your GitHub handle.

---

## Part B — Step 1: Single EC2 + Nginx (manual)

1) **Launch EC2 (Amazon Linux 2023, t3.micro)**
   - VPC: default, Subnet: any default subnet
   - Security Group inbound: `22` from *your IP*; `80` from `0.0.0.0/0`
   - Key pair: pick your existing key

2) **SSH & install dependencies**

```bash
sudo dnf update -y && sudo dnf install -y nginx git
curl -fsSL https://rpm.nodesource.com/setup_18.x | sudo bash -
sudo dnf install -y nodejs
sudo systemctl enable nginx --now
```

3) **Fetch and build the app**

```bash
cd /opt
sudo git clone https://github.com/<your-username>/vue-ec2-alb-project.git
cd vue-ec2-alb-project/app
sudo npm install --legacy-peer-deps
sudo npm run build
sudo rm -rf /usr/share/nginx/html/*
sudo cp -r dist/* /usr/share/nginx/html/
```

4) **Nginx config for SPA**

```bash
sudo tee /etc/nginx/conf.d/vue.conf >/dev/null <<'EOF'
server {
  listen 80;
  server_name _;
  root /usr/share/nginx/html;
  index index.html;
  location / { try_files $uri $uri/ /index.html; }
}
EOF

sudo nginx -t && sudo systemctl reload nginx
```

5) Open the **EC2 Public IPv4 DNS** in a browser — your app should render.

---

## Part C — Step 2: ALB + Auto Scaling (Terraform)

> This uses the **default VPC** and all its subnets. Change as needed for production.

1) **Edit variables** in `infra/terraform/variables.tf`:
   - `region` (default: `ap-south-1`)
   - `key_name` = name of your existing key pair
   - `allowed_ssh_cidr` = your IP in CIDR (e.g., `203.0.113.10/32`)
   - `repo_url` = your GitHub repo URL

2) **Deploy**

```bash
cd infra/terraform
terraform init
terraform apply -auto-approve
```

3) After a few minutes, Terraform will output:

```
alb_dns_name = xxxxxxxx.ap-south-1.elb.amazonaws.com
```

Open that DNS name in the browser — it should serve your Vue app from an EC2 instance in the ASG.

4) **Update the app** (simple flow)
   - Commit and push changes to `main` in your GitHub repo.
   - Scale-in/out or replace instances (e.g., set desired to 0 then back to 1) so new instances pull the latest code on boot.

5) **Destroy** the stack

```bash
terraform destroy -auto-approve
```

---

## Troubleshooting

- **Nginx shows the default page**: ensure you copied `dist/` files to `/usr/share/nginx/html/` and reloaded Nginx.
- **White screen / 404 on refresh**: make sure the SPA `try_files` rule is present (see `nginx/vue.conf`).
- **ALB health check failing**: Security groups must allow ALB -> EC2 :80, and Nginx must be running. Health check path `/` returns 200.
- **SSH blocked**: set `allowed_ssh_cidr` to your IP or a safe range.

Happy shipping!
