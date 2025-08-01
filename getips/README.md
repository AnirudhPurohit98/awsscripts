# AWS IP Inventory Script

This PowerShell script collects all public and private IP addresses (and related metadata) for a wide range of AWS resources in a given region.

It generates a consolidated CSV report containing:

- EC2 Instances
- Elastic IPs
- NAT Gateways
- Application Load Balancers (ALB) & Network Load Balancers (NLB)
- Classic ELBs
- RDS Instances
- Lambda Functions (attached to a VPC)
- Transit Gateways
- VPC Peering Connections
- Elastic Network Interfaces (ENIs) with interface types (e.g., `lambda`, `vpc_endpoint`, `nat_gateway`)

---

## 📂 Output

The script generates:

```plaintext
aws_ips_report.csv
