$outputFile = "pmcommon.csv"
$awsProfile = "pmcommon"
$region = "us-east-2"

"ResourceType,Region,Name,ResourceID,PrivateIP,PublicIP,EndpointDNS" | Out-File -Encoding utf8 $outputFile

Write-Host "Scanning region: $region"

# EC2 Instances
$ec2Instances = aws --profile $awsProfile ec2 describe-instances --region $region `
    --query "Reservations[].Instances[].[InstanceId,PrivateIpAddress,PublicIpAddress,Tags[?Key=='Name']|[0].Value]" --output text
$ec2Instances -split "`n" | ForEach-Object {
    $fields = $_ -split "`t"
    $instanceId, $privateIp, $publicIp, $name = $fields
    "EC2,$region,$name,$instanceId,$privateIp,$publicIp,-" | Out-File -Append -Encoding utf8 $outputFile
}

# Elastic IPs
$eips = aws --profile $awsProfile ec2 describe-addresses --region $region `
    --query "Addresses[].[PublicIp,PrivateIpAddress,InstanceId]" --output text
$eips -split "`n" | ForEach-Object {
    $fields = $_ -split "`t"
    $publicIp, $privateIp, $instanceId = $fields
    "ElasticIP,$region,N/A,$instanceId,$privateIp,$publicIp,-" | Out-File -Append -Encoding utf8 $outputFile
}

# NAT Gateways
$natIps = aws --profile $awsProfile ec2 describe-nat-gateways --region $region `
    --query "NatGateways[].NatGatewayAddresses[].PublicIp" --output text
$natIps -split "\s+" | ForEach-Object {
    "NATGateway,$region,N/A,N/A,N/A,$_,-" | Out-File -Append -Encoding utf8 $outputFile
}

# ALB / NLB (ELBv2)
$elbv2 = aws --profile $awsProfile elbv2 describe-load-balancers --region $region `
    --query "LoadBalancers[].{Name:LoadBalancerName,DNS:DNSName,Type:Type}" --output text
$elbv2 -split "`n" | ForEach-Object {
    $fields = $_ -split "`t"
    $name, $dns, $type = $fields
    "ELBv2 ($type),$region,$name,N/A,N/A,N/A,$dns" | Out-File -Append -Encoding utf8 $outputFile
}

# Classic ELBs
$elbClassic = aws --profile $awsProfile elb describe-load-balancers --region $region `
    --query "LoadBalancerDescriptions[].{Name:LoadBalancerName,DNS:DNSName}" --output text
$elbClassic -split "`n" | ForEach-Object {
    $fields = $_ -split "`t"
    $name, $dns = $fields
    "ClassicELB,$region,$name,N/A,N/A,N/A,$dns" | Out-File -Append -Encoding utf8 $outputFile
}

# RDS Instances
$rds = aws --profile $awsProfile rds describe-db-instances --region $region `
    --query "DBInstances[].{ID:DBInstanceIdentifier,Endpoint:Endpoint.Address}" --output text
$rds -split "`n" | ForEach-Object {
    $fields = $_ -split "`t"
    $id, $endpoint = $fields
    "RDS,$region,$id,N/A,N/A,N/A,$endpoint" | Out-File -Append -Encoding utf8 $outputFile
}

# Lambda (VPC-attached only)
$functions = aws --profile $awsProfile lambda list-functions --region $region `
    --query 'Functions[].FunctionName' --output text
$functions -split "\s+" | ForEach-Object {
    $fn = $_
    try {
        $vpcId = aws --profile $awsProfile lambda get-function-configuration `
            --function-name $fn --region $region --query 'VpcConfig.VpcId' --output text
        if ($vpcId -and $vpcId -ne "None" -and $vpcId -ne "null") {
            "Lambda(VPC),$region,$fn,N/A,N/A,N/A,VPC: $vpcId" | Out-File -Append -Encoding utf8 $outputFile
        }
    } catch {
        # Skip inaccessible functions
    }
}

# Transit Gateways
$tgws = aws --profile $awsProfile ec2 describe-transit-gateways --region $region `
    --query "TransitGateways[].TransitGatewayId" --output text
$tgws -split "\s+" | ForEach-Object {
    "TransitGateway,$region,N/A,$_,-,-,-" | Out-File -Append -Encoding utf8 $outputFile
}

# VPC Peering Connections
$peers = aws --profile $awsProfile ec2 describe-vpc-peering-connections --region $region `
    --query "VpcPeeringConnections[].VpcPeeringConnectionId" --output text
$peers -split "\s+" | ForEach-Object {
    "VPCPeering,$region,N/A,$_,-,-,-" | Out-File -Append -Encoding utf8 $outputFile
}

# ENIs (Elastic Network Interfaces)
$enis = aws --profile $awsProfile ec2 describe-network-interfaces --region $region `
    --query "NetworkInterfaces[].{ID:NetworkInterfaceId,Type:InterfaceType,PrivateIP:PrivateIpAddress,PublicIP:Association.PublicIp,Attachment:Attachment.InstanceId}" --output text
$enis -split "`n" | ForEach-Object {
    $fields = $_ -split "`t"
    $eniId, $type, $privateIp, $publicIp, $attachedId = $fields
    "ENI ($type),$region,N/A,$eniId,$privateIp,$publicIp,AttachedTo: $attachedId" | Out-File -Append -Encoding utf8 $outputFile
}

Write-Host "`n✅ Report saved to $outputFile"
