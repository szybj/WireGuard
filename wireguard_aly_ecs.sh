#!/bin/bash
# 阿里云ECS WireGuard服务端自动化配置脚本（Ubuntu/Debian）
# 运行前请确保已开放ECS安全组51820/UDP端口

set -e  # 脚本执行出错时立即退出

# 定义颜色输出（方便查看日志）
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # 恢复默认颜色

echo -e "${GREEN}===== 开始配置阿里云ECS WireGuard服务端 =====${NC}"

# 1. 系统更新并安装WireGuard
echo -e "${YELLOW}步骤1：更新系统并安装WireGuard...${NC}"
sudo apt update && sudo apt upgrade -y
sudo apt install wireguard wireguard-tools -y

# 2. 创建WireGuard配置目录并生成密钥对
echo -e "${YELLOW}步骤2：生成WireGuard服务端密钥对...${NC}"
sudo mkdir -p /etc/wireguard
cd /etc/wireguard
sudo wg genkey | sudo tee server_private.key | sudo wg pubkey > server_public.key

# 3. 提取密钥内容（后续配置使用）
SERVER_PRIVATE_KEY=$(sudo cat /etc/wireguard/server_private.key)
SERVER_PUBLIC_KEY=$(sudo cat /etc/wireguard/server_public.key)

# 4. 确认ECS公网网卡名称（默认阿里云ECS为eth0，自动验证）
NETWORK_INTERFACE=$(ip route get 1.1.1.1 | awk '{print $5; exit}')
echo -e "${YELLOW}检测到ECS公网网卡名称：${NETWORK_INTERFACE}${NC}"

# 5. 创建WireGuard服务端配置文件wg0.conf
echo -e "${YELLOW}步骤3：创建WireGuard服务端配置文件...${NC}"
sudo cat > /etc/wireguard/wg0.conf << EOF
[Interface]
# WireGuard服务端私钥
PrivateKey = ${SERVER_PRIVATE_KEY}
# WireGuard虚拟网段（请勿修改，避免和内网网段冲突）
Address = 10.10.10.1/24
# WireGuard监听端口（已开放安全组51820/UDP）
ListenPort = 51820
# 开启IP转发并配置NAT转发规则
PostUp = echo 1 > /proc/sys/net/ipv4/ip_forward; iptables -A FORWARD -i wg0 -j ACCEPT; iptables -t nat -A POSTROUTING -o ${NETWORK_INTERFACE} -j MASQUERADE
PostDown = echo 0 > /proc/sys/net/ipv4/ip_forward; iptables -D FORWARD -i wg0 -j ACCEPT; iptables -t nat -D POSTROUTING -o ${NETWORK_INTERFACE} -j MASQUERADE

# 预留Peer配置（后续添加内网客户端和平板客户端，脚本运行后会输出公钥，供客户端使用）
EOF

# 6. 启动WireGuard服务并设置开机自启
echo -e "${YELLOW}步骤4：启动WireGuard服务并设置开机自启...${NC}"
sudo wg-quick up wg0
sudo systemctl enable wg-quick@wg0

# 7. 输出关键信息（供客户端配置使用，务必记录）
echo -e "\n${GREEN}===== WireGuard服务端配置完成！关键信息如下（请妥善保存） =====${NC}"
echo -e "${YELLOW}1. ECS服务端公钥：${NC}${SERVER_PUBLIC_KEY}"
echo -e "${YELLOW}2. ECS公网IP（需你自行补充）：${NC}请查看阿里云控制台"
echo -e "${YELLOW}3. WireGuard监听端口：${NC}51820"
echo -e "${YELLOW}4. WireGuard虚拟网段：${NC}10.10.10.0/24"
echo -e "\n${RED}注意：后续添加内网客户端/平板客户端后，需在/etc/wireguard/wg0.conf中补充Peer配置，并执行 sudo wg-quick save wg0${NC}"