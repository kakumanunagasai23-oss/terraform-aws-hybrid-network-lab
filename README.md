# AWS Hybrid Network Lab (Terraform)

Terraform code for a small hub-and-spoke cloud network on AWS: three VPCs
connected through a **Transit Gateway**, segmented with TGW route tables,
plus an optional **Site-to-Site IPsec VPN with BGP** to an on-prem Cisco
router. It also renders the matching Cisco IOS-XE config for the on-prem
side.

> **Personal lab project.** I built this in my own AWS account to practise
> hybrid cloud networking. It is not code from, or work done for, any
> employer.

## Topology

```mermaid
flowchart TB
    subgraph AWS["AWS region"]
        TGW["Transit Gateway<br/>ASN 64512"]
        SH["shared VPC<br/>10.10.0.0/16"]
        APP["app VPC<br/>10.20.0.0/16"]
        DATA["data VPC<br/>10.30.0.0/16"]
        SH --- TGW
        APP --- TGW
        DATA --- TGW
    end
    ONP["On-prem router<br/>(CSR1000v / Cat8000v)<br/>ASN 65010<br/>192.168.0.0/16"]
    TGW <-- "2 x IPsec tunnels<br/>eBGP" --> ONP
```

### Who can reach whom

The TGW's default route table is turned off and two route tables are
built instead:

| TGW route table | Associated with | Learns routes from | Result |
|---|---|---|---|
| `core` | shared VPC, VPN | all VPCs and the VPN | shared services and on-prem reach everything |
| `spokes` | app VPC, data VPC | shared VPC and the VPN only | app and data **cannot** talk to each other directly |

| From \ To | shared | app | data | on-prem |
|---|---|---|---|---|
| shared | local | yes | yes | yes |
| app | yes | local | **no** | yes |
| data | yes | **no** | local | yes |
| on-prem | yes | yes | yes | - |

Each VPC's route table sends a summary (`10.0.0.0/11`) and the on-prem
ranges to the TGW, so adding a new spoke never means touching the other
VPCs' route tables. The TGW route tables decide what is really reachable.

## What gets built

- **VPC module** (`modules/vpc`): a VPC per entry in `var.vpcs`, with a
  private /20 per AZ, a dedicated /28 per AZ for the TGW attachment ENIs
  (AWS best practice), and optional public subnets with an internet gateway.
- **Transit Gateway module** (`modules/transit-gateway`): the TGW, the
  `core` and `spokes` route tables, VPC attachments, associations and
  propagations.
- **Site-to-Site VPN module** (`modules/site-to-site-vpn`): customer gateway,
  VPN connection on the TGW with two tunnels, dynamic BGP, IKEv2 with
  AES-256 / SHA-256 / DH group 14 only, associated with `core` and
  propagated to both route tables.
- **On-prem config**: `templates/cisco_ios_xe_vpn.tftpl` renders a
  route-based IOS-XE config (IKEv2 keyrings and profiles, IPsec profiles,
  two tunnel interfaces, eBGP to both AWS endpoints) from the real tunnel
  outputs.

## Usage

Needs Terraform 1.5+ and AWS credentials for a lab account.

```bash
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform plan
terraform apply
```

To add the VPN, set `enable_vpn = true` and `onprem_public_ip` to your lab
router's public IP, apply again, then get the router config:

```bash
terraform output -raw onprem_router_config > onprem-router.cfg   # git-ignored, holds the PSKs
```

Paste it on the router (change `GigabitEthernet1` to your WAN interface)
and check:

```
show crypto ikev2 sa
show ip bgp summary
show ip route bgp
```

In the AWS console, the VPN tunnels should show **UP** and the `core` and
`spokes` TGW route tables should list `192.168.0.0/16` as a propagated
route.

### Cost and clean-up

Transit Gateway attachments and VPN connections are billed per hour, and a
NAT gateway is not created on purpose. Check the AWS pricing page for your
region, keep the lab up only while you use it, and run:

```bash
terraform destroy
```

## CI

GitHub Actions runs `terraform fmt -check`, `terraform init -backend=false`
and `terraform validate` on every push, so no AWS credentials are needed
in CI.

## Ideas to extend it

- Centralised egress: NAT gateway in the shared VPC and a `0.0.0.0/0`
  static route in the `spokes` TGW table.
- Test instances in each VPC with SSM Session Manager to prove the
  reachability table above with `ping`.
- VPC Flow Logs to CloudWatch for troubleshooting.
- A second region with TGW peering.

## Layout

```
versions.tf, variables.tf, main.tf, outputs.tf   root module
modules/vpc/                 VPC, subnets, route tables, IGW
modules/transit-gateway/     TGW, route tables, attachments
modules/site-to-site-vpn/    CGW, VPN, TGW association / propagation
templates/                   on-prem Cisco IOS-XE config template
terraform.tfvars.example     example inputs
```

## License

MIT
