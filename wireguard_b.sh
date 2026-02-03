#!/bin/bash
# 公司内网WireGuard客户端自动化配置脚本（Ubuntu/Debian）
# 运行前请准备：ECS服务端公钥、ECS公网IP、公司内网网段

set -e

# 定义颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}===== 开始配置公司内网WireGuard客户端 =====${NC}"

# 1. 交互输入必要信息
read -p "请输入阿里云ECS服务端公钥：" ECS_SERVER_PUBLIC_KEY
read -p "请输入阿里云ECS公网IP：" ECS_PUBLIC_IP
read -p "请输入公司内网网段（如192.168.1.0/24）：" INNER_NETWORK

# 2. 安装WireGuard
echo -e "${YELLOW}步骤1：安装WireGuard...${NC}"
sudo apt update && sudo apt upgrade -y
sudo apt install wireguard wireguard-tools -y

# 3. 创建配置目录并生成密钥对
echo -e "${YELLOW}步骤2：生成内网客户端密钥对...${NC}"
sudo mkdir -p /etc/wireguard
cd /etc/wireguard
sudo wg genkey | sudo tee client_inner_private.key | sudo wg pubkey > client_inner_public.key

# 4. 提取密钥内容
CLIENT_INNER_PRIVATE_KEY=$(sudo cat /etc/wireguard/client_inner_private.key)
CLIENT_INNER_PUBLIC_KEY=$(sudo cat /etc/wireguard/client_inner_public.key)

# 5. 创建WireGuard客户端配置文件
echo -e "${YELLOW}步骤3：创建内网客户端配置文件...${NC}"
sudo cat > /etc/wireguard/wg0.conf << EOF
[Interface]
# 内网客户端私钥
PrivateKey = ${CLIENT_INNER_PRIVATE_KEY}
# 内网客户端虚拟IP（固定10.10.10.2，请勿修改）
Address = 10.10.10.2/32
# 开启IP转发
PostUp = echo 1 > /proc/sys/net/ipv4/ip_forward
PostDown = echo 0 > /proc/sys/net/ipv4/ip_forward

[Peer]
# ECS服务端公钥
PublicKey = ${ECS_SERVER_PUBLIC_KEY}
# 允许访问的网段（WireGuard虚拟网段+公司内网网段）
AllowedIPs = 10.10.10.0/24, ${INNER_NETWORK}
# ECS公网IP+监听端口
Endpoint = ${ECS_PUBLIC_IP}:51820
# 30秒发送心跳，保持连接
PersistentKeepalive = 30
EOF

# 6. 启动WireGuard服务并设置开机自启
echo -e "${YELLOW}步骤4：启动WireGuard服务并设置开机自启...${NC}"
sudo wg-quick up wg0
sudo systemctl enable wg-quick@wg0

# 7. 输出关键信息（供ECS服务端添加Peer使用）
echo -e "\n${GREEN}===== 内网客户端配置完成！关键信息如下（请提供给ECS服务端） =====${NC}"
echo -e "${YELLOW}1. 内网客户端公钥：${NC}${CLIENT_INNER_PUBLIC_KEY}"
echo -e "${YELLOW}2. 内网客户端虚拟IP：${NC}10.10.10.2/32"
echo -e "${YELLOW}3. 公司内网网段：${NC}${INNER_NETWORK}"
echo -e "\n${RED}注意：请将上述公钥添加到ECS服务端的/etc/wireguard/wg0.conf的Peer配置中，并执行 sudo wg-quick save wg0${NC}"