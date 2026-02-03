#!/bin/bash
# ECS服务端快速添加WireGuard Peer配置脚本（Ubuntu/Debian）

set -e

# 定义颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}===== 开始添加WireGuard Peer配置 =====${NC}"

# 1. 交互输入Peer信息
read -p "请输入客户端公钥（内网客户端/平板）：" CLIENT_PUBLIC_KEY
read -p "请输入客户端虚拟IP（内网=10.10.10.2/32，平板=10.10.10.3/32）：" CLIENT_VIRTUAL_IP
read -p "请输入公司内网网段（如192.168.1.0/24）：" INNER_NETWORK

# 2. 追加Peer配置到wg0.conf
echo -e "${YELLOW}步骤1：追加Peer配置到配置文件...${NC}"
sudo cat >> /etc/wireguard/wg0.conf << EOF

[Peer]
# 客户端公钥
PublicKey = ${CLIENT_PUBLIC_KEY}
# 允许的IP段
AllowedIPs = ${CLIENT_VIRTUAL_IP}, ${INNER_NETWORK}
EOF

# 3. 重新加载WireGuard配置
echo -e "${YELLOW}步骤2：重新加载WireGuard配置...${NC}"
sudo wg-quick save wg0

# 4. 验证配置
echo -e "${YELLOW}步骤3：验证Peer配置是否生效...${NC}"
sudo wg show

echo -e "\n${GREEN}===== Peer配置添加完成！=====${NC}"