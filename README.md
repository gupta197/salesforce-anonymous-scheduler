# 📅 Salesforce Anonymous Scheduler

> A complete solution for anonymous appointment booking using 
> Salesforce Scheduler — includes setup guide, automation 
> scripts & demo flow.

## 🌟 What This Solves
Standard Salesforce Scheduler requires authenticated users.
This solution enables **anonymous end users** to book 
appointments without needing a Salesforce login.

## ✨ Features
- ✅ Anonymous booking for external users
- ✅ Automated Scheduler configuration script
- ✅ Demo flow: `Scheduler` for testing
- ✅ Aligns users, locations & services seamlessly
- ✅ Step-by-step setup documentation

## 🏗️ Architecture
Anonymous User → LWC Booking Form 
→ Salesforce Experience Cloud
→ Scheduler Flow
→ Salesforce Scheduler (Users + Locations + Services)

## 🚀 Setup Guide

### Step 1 — Enable Salesforce Scheduler
- Go to **Setup → Salesforce Scheduler Settings**
- Enable Scheduler & configure Service Territories

### Step 2 — Deploy the Flow
- Deploy `Scheduler` flow from `/force-app/flows`
- Activate the flow in Flow Builder

### Step 3 — Run Automation Script
```bash
# Deploy to your org
sf project deploy start --source-dir force-app
```

### Step 4 — Configure Anonymous Access
- Set up Experience Cloud site
- Assign guest user profile permissions

## 📸 Screenshots
<!-- Add screenshots here -->

## 🛠️ Tech Stack
![Salesforce](https://img.shields.io/badge/Salesforce-%2300A1E0.svg?style=for-the-badge&logo=salesforce&logoColor=white)
![Apex](https://img.shields.io/badge/Apex-00A1E0?style=for-the-badge&logo=salesforce&logoColor=white)
![LWC](https://img.shields.io/badge/LWC-%2300A1E0.svg?style=for-the-badge&logo=salesforce&logoColor=white)

## 📫 Author
Built by [Vikas Gupta](https://www.linkedin.com/in/vikas-appsec)  
Senior Software Engineer | Salesforce & CRM Automation
